"""Fit a small, local model of missed reach from completed 60 Hz bot rounds.

Only observations before the claw's wind-up enter the regression. Death,
loss of the target and early cancellations do not label the reach model.
The tool needs only NumPy and logs produced by tools/bench.py --swipes.
"""
import argparse
import gzip
import json
from pathlib import Path

import numpy as np

SOURCE = Path(__file__).resolve().parents[1] / 'src' / 'dust' / 'ReachFit.as'
DEFAULT = (7577, 42569, 43171, 36457)
FIELDS = (
    'base', 'initial', 'projected', 'escape', 'pursuit', 'crossing',
    'jump', 'ground', 'floor', 'slowed', 'ability', 'rise', 'stride',
    'running', 'across', 'predictedRise', 'difference',
)


HEADER = "seed,gap,rise,wind,tf,ts,ty,vf,vs,vy,ag,bg,slow,skill,alpha,forward,side,vertical"


def snapshot(path, rows, groups):
    """Store only local coordinates, kinematics, status flags and labels."""
    path.parent.mkdir(parents=True, exist_ok=True)
    a = np.column_stack([groups, rows[:, :14], rows[:, 23:26]])
    with path.open('wb') as raw, gzip.GzipFile(filename='', mode='wb', fileobj=raw, mtime=0) as stream:
        stream.write((HEADER+'\n').encode('ascii'))
        np.savetxt(stream, a, fmt=['%d'] + ['%.4f'] * 9 + ['%d'] * 5 + ['%.4f'] * 3, delimiter=',')


def from_snapshot(path):
    with gzip.open(path, 'rt', encoding='ascii') as f:
        if f.readline().strip() != HEADER:
            raise ValueError('Unexpected column order')
        table = np.loadtxt(f, delimiter=',', ndmin=2)
    if table.shape[1] != 18 or not np.isfinite(table).all():
        raise ValueError('Invalid samples')
    rows = np.zeros((len(table), 30))
    rows[:, :14] = table[:, 1:15]
    rows[:, 23:26] = table[:, 15:]
    print(f'{len(rows)} complete claw samples')
    return rows, table[:, 0].astype(int)


def dataset(folder):
    if folder.is_file():
        return from_snapshot(folder)
    samples, groups, games, builds = [], [], set(), set()
    for report in sorted(folder.glob('*.json')):
        rounds = json.loads(report.read_bytes())
        if not rounds or not rounds[0].get('swipes'):
            continue
        r = rounds[0]
        if r['hz'] != 60 or r['hunter'] != 2:
            raise ValueError('Expected 60 Hz, hard hunters in '+report.name)
        builds.add(r['build'])
        for game in rounds:
            key = tuple(game[k] for k in ('seed', 'arena', 'count', 'mode', 'round', 'side'))
            if key in games:
                raise ValueError('Duplicate match '+str(key))
            games.add(key)
        with report.with_suffix('.log').open(encoding='utf-8') as log:
            for line in log:
                if ' SWIPE ' not in line:
                    continue
                _, _, _, values = line.split(' SWIPE ', 1)[1].split()
                row = list(map(float, values.split(',')))
                if len(row) != 30 or not all(map(np.isfinite, row)):
                    raise ValueError('Bad sample in '+report.name)
                if row[22] or row[20] < 9:
                    continue
                samples.append(row)
                groups.append(r['seed'])
    if len(builds) != 1 or not samples:
        raise ValueError('Choose a directory with completed rounds from one build')
    print(f'{len(games)} matches, {len(samples)} complete claw samples')
    return np.array(samples), np.array(groups)


def design(x):
    # Local horizontal basis. Sideways movement is symmetric under reflection.
    gap, h, wind, tf, ts, ty, vf, vs, vy, ag, bg, slow, skill, alpha = x.T[:14]
    heavy = wind > .18
    t = np.where(heavy, 13 / 60, 10 / 60)
    reach = np.where(heavy, 2.10, 1.82)
    d0 = np.hypot(gap, h)
    dh = h + (ty - vy) * t + (bg - ag) * .37
    along = gap + (tf - .68 * vf) * t
    across = (ts - .67 * vs) * t
    d1 = np.sqrt(along**2 + across**2 + dh**2)
    features = [np.ones_like(h), d0-reach, d1-reach, tf*t, vf*t,
                abs(vs)*t, abs(vy)*t, ag, bg, slow, skill*(1-alpha), abs(h),
                tf*t*bg, np.maximum(tf, 0)*t, abs(vs-ts)*t, abs(dh), abs(tf-vf)*t]
    assert len(features) == len(FIELDS)
    return np.array(features).T


def outcome(x):
    reach = np.where(x[:, 2] > .18, 2.10, 1.82)
    return (np.linalg.norm(x[:, 23:26], axis=1) > reach).astype(float)


def sigmoid(score):
    return 1 / (1 + np.exp(-np.clip(score, -32, 32)))


def fit(rows):
    # L2 logistic regression. Newton's method on just 17 parameters.
    x, y = design(rows), outcome(rows)
    w = np.zeros(x.shape[1])
    penalty = np.eye(len(w))
    for _ in range(14):
        p = sigmoid(x @ w)
        h = x.T @ ((p * (1-p))[:, None] * x) + penalty
        dv = np.linalg.solve(h, x.T @ (y-p) - w)
        w += dv
        if abs(dv).max() < 1e-9:
            break
    if not np.all(np.isfinite(w)):
        raise ValueError('Invalid parameters')
    return np.round(w, 6)


def evaluate(rows, w):
    x, y = design(rows), outcome(rows)
    p = sigmoid(x @ w)
    brier = ((p - y)**2).mean()
    base = ((y - y.mean())**2).mean()
    print(f'Evaluation on {len(rows)} claws, Brier {brier:.5f}, constant {base:.5f}')
    for threshold in (.38, .45, .55):
        defer = p >= threshold
        kept = (~defer & (y == 0)).sum()
        print(f'Cut {threshold:.2f}, outside reach {int(y[defer].sum())}/{defer.sum()} '
              f'deferred, within reach retained {kept}/{int((y == 0).sum())}')


def render(w):
    values = [f'        public static const {name}:Number={b:.6f};'
              for name, b in zip(FIELDS, w, strict=True)]
    return '\n'.join(['package dust {',
        '    // Generated by tools/learn_claw.py from offline 60 Hz battles.',
        '    internal final class ReachFit {', *values, '    }', '}', ''])


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('folder', type=Path)
    p.add_argument('--fit-seeds', type=lambda s: tuple(map(int, s.split(','))), default=DEFAULT)
    p.add_argument('--save-samples', type=Path, help='Write a compressed CSV for repeatable offline fitting')
    p.add_argument('--evaluate', type=Path, help='Additional logs with wholly separate seeds')
    p.add_argument('--out', type=Path, default=SOURCE)
    p.add_argument('--check', action='store_true', help='Verify the existing weights without rewriting them')
    a = p.parse_args()
    rows, seeds = dataset(a.folder)
    training = np.isin(seeds, a.fit_seeds)
    if set(a.fit_seeds) - set(seeds) or training.all() or training.sum() < 500:
        p.error('Supply all training seeds with at least 500 examples and a separate evaluation seed')
    print('Fit', training.sum(), 'examples from', a.fit_seeds)
    if a.save_samples:
        snapshot(a.save_samples, rows, seeds)
    w = fit(rows[training])
    evaluate(rows[~training], w)
    if a.evaluate:
        extra, held = dataset(a.evaluate)
        if set(seeds).intersection(held):
            p.error('An evaluation seed also occurs in the original dataset')
        evaluate(extra, w)
    text = render(w)
    if a.check:
        if text != a.out.read_text(encoding='utf-8'):
            raise SystemExit('Weights differ from '+str(a.out))
        print('Weights reproduced')
    else:
        a.out.write_text(text, encoding='utf-8')


if __name__ == '__main__':
    main()
