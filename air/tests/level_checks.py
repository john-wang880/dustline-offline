"""Validate the actual Stage3D buffers, including the shortest LOD index ranges."""
from argparse import ArgumentParser
from collections import Counter
from pathlib import Path
import json
import struct
import sys

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
from field_sites import BUILDERS
from level_data import LEGACY, SPECS, TARGET, free_spawn, metadata


def read(stream, layout):
    fmt = '<' + layout
    return struct.unpack(fmt, stream.read(struct.calcsize(fmt)))


def textures(stream, common=False):
    result = set()
    count, = read(stream, 'I')
    for _ in range(count):
        code, side = read(stream, 'HH')
        assert code not in result and (side & (side-1)) == 0 and 2 <= side <= 2048
        for width in ((side,) if code in (0, 15) else (side, side//4)):
            pixels = np.frombuffer(stream.read(width*width*4), np.uint8)
            assert pixels.size == width*width*4 and (pixels[3::4] == 255).all()
        result.add(code)
    if common:
        assert result == set(range(14))
    else:
        assert result in ({15}, {15, 16}, {15, 17})
    return result


def validate_routes(name, level):
    assert level['id'] == name and len(level['spawns']) >= 16
    if name in SPECS:
        assert metadata(name) == {key: value for key, value in level.items() if key != 'motions'}
    if name in BUILDERS:
        assert all(level[key] == value for key, value in BUILDERS[name]().items())
        for key in ('start', 'reserves', 'posts', 'gallery', 'cache', 'ammo'):
            for point in level[key]:
                assert free_spawn(point,level), (name,key,point)
    for s in level['spawns']:
        assert free_spawn([s['x'], s['y'], s['z']], level), (name, s)
    first = level['spawns'][0]
    assert first['yaw'] == 0. and [first['x'], first['z']] == level['drills'][0]['start'][::2]
    assert all(min(box[3:6]) > 0 for box in level['boxes'])
    targets = []
    for lane in level['drills']:
        x = lane['start'][0]
        assert lane['heights'] and lane['centers']
        for field in ('centers', 'landings'):
            if field not in lane:
                continue
            assert len(lane[field]) == len(lane['heights'])
            for y,z in zip(lane['heights'],lane[field]):
                assert any(abs(cx-x) <= w*.5 and abs(cz-z) <= d*.5 and abs(cy+h*.5-y) < .02
                           for cx,cy,cz,w,h,d,_ in level['boxes']), (name, lane, y, z)
                targets.append((x,y,z))
    return set(targets)


def visible_top(triangles, target):
    x, y, z = target
    close = np.max(np.abs(triangles[:, :, 1]-y), axis=1) < .103
    pts = triangles[close][:, :, (0, 2)] - [x, z]
    # CCW in X/Z is downward in the game's right-handed world.
    following = np.roll(pts, -1, axis=1)
    edges = pts[:, :, 0]*following[:, :, 1]-pts[:, :, 1]*following[:, :, 0]
    return np.any((edges.max(axis=1) <= 1.e-5) & (edges.sum(axis=1) < -1.e-5))


def check(folder, name, library):
    path = folder / (name + '.bin')
    with path.open('rb') as stream:
        magic, size = read(stream, '4sI')
        assert magic == b'DLV1' and size%4 == 0
        level = json.loads(stream.read(size))
        missing = validate_routes(name, level)
        materials = library | textures(stream)
        totals = Counter()
        ground = []
        count, = read(stream, 'I')
        moving = {row['chunk']: row['kind'] for row in level.get('motions', [])}
        expected = {'harbor': {'Beacon', 'Pilot', 'Pennants'}, 'pass': {'Pennants'},
                    'quarry': {'Hoist_L', 'Hoist_R'},
                    'astrolabe': {'Orrery', 'Pennants'}, 'aurora': {'Fan'}}
        assert set(moving.values()) == expected.get(name, set()) and all(0 <= k < count for k in moving)
        for chunk in range(count):
            code, verts, n, medium, far, *extent = read(stream, 'HHIHH6f')
            assert code in materials and 0 < verts < 65536
            assert 0 <= far <= medium <= n//3 and not n%3
            raw = stream.read(verts*24)
            xyz = np.ndarray((verts, 3), '<f4', raw, strides=(24, 4))
            uv = np.ndarray((verts, 2), '<f4', raw, 12, strides=(24, 4))
            assert np.isfinite(xyz).all() and np.isfinite(uv).all()
            if chunk in moving:
                assert code == 0
                if moving[chunk] == 'Pennants':
                    assert uv[:, 1].min() == 0. and uv[:, 1].max() == 1.
                else:
                    assert not uv.any()
            assert np.allclose([*xyz.min(axis=0), *xyz.max(axis=0)], extent)
            indices = np.frombuffer(stream.read(n*2), '<u2')
            stream.read((-n*2)%4)
            assert len(indices) == n and indices.max() < verts
            totals.update(close=n//3, mid=medium, far=far, sky=int(code == 15))
            if code in (15, 16):
                continue
            pts = xyz[indices[:3*far].reshape(-1, 3)]
            if code in (1, 13, 17):
                ground.extend(pts[(np.abs(pts[:, :, 1]) < .0001).all(axis=1)])
            for target in list(missing):
                if visible_top(pts, target):
                    missing.remove(target)
        assert not stream.read(1) and totals['sky'] == 1
        assert not missing, (name, 'collision has no visible landing in far detail tier', missing)
        pts = np.array(ground, np.float64)
        area = np.cross(pts[:, 1]-pts[:, 0], pts[:, 2]-pts[:, 0])[:, 1]*.5
        field = np.ptp(pts, axis=(0, 1))
        assert np.all(area > 0.) and np.isclose(area.sum(), field[0]*field[2]), (name, 'floor holes')
        print(f"{name:7} {len(level['spawns']):2} starts  {count:2} batches  "
              f"{totals['close']:6}/{totals['mid']:6}/{totals['far']:6} triangles")


if __name__ == '__main__':
    cli = ArgumentParser(description=__doc__)
    cli.add_argument('--folder', type=Path, default=TARGET)
    args = cli.parse_args()
    with (args.folder / 'common.bin').open('rb') as library:
        assert library.read(4) == b'DLM1'
        available = textures(library, True)
        assert not library.read(1)
    for key in [*SPECS, *LEGACY, *BUILDERS]:
        check(args.folder, key, available)
