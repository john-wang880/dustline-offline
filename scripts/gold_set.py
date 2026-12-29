"""Build the offline gold-set example from the local ledger and public-source index."""
import argparse
import csv
import json
from collections import Counter
from pathlib import Path

CAT = Path(__file__).resolve().parents[1] / 'catalog'
OUT = CAT / 'gold.json'
LABELS = {'aid': '战场急救', 'jump': '强力跳跃', 'quake': '撼地震击', 'roar': '狂怒咆哮'}


def levels(code):
    """Project tuning only. The articles establish effects, not numeric tuning."""
    for i in range(4):
        row = {'cooldown': 20 - 2 * i}
        if code == 'aid':
            row.update(duration=4 + i, speed=1.2, heal=25 + 10 * i, lifetime=8 + i)
        elif code == 'jump':
            row.update(duration=1, jump=round(1.6 + 0.2 * i, 2))
        elif code == 'quake':
            row.update(duration=0, hit=120 + 40 * i, knockback=2 + i)
        elif code == 'roar':
            row.update(duration=4 + i, speed=1.2, damage=round(1.25 + 0.1 * i, 2))
        yield row


def build(data=None):
    if data is None:
        data = json.loads((CAT / 'simulation.json').read_text(encoding='utf-8'))
    weapons = data['weapons']
    with (CAT / 'gold_sources.csv').open(encoding='utf-8-sig', newline='') as handle:
        records = list(csv.DictReader(handle))
    by_id = {row['id']: row for row in records}
    if len(records) != 30 or set(by_id) != {i for i, w in weapons.items() if '黄金' in w['name']}:
        raise ValueError('黄金清单与当期装备表不符')
    codes = {v: k for k, v in LABELS.items()}
    items = {}
    for key, w in weapons.items():
        record = by_id.get(key)
        if record and record['name'] != w['name']:
            raise ValueError(key + ' 名称不符')
        skill = codes[record['挑战作用']] if record and key[0] == 'A' else ''
        load = w['timing']['load']
        unit = (w['values']['bonusMag'] if load == 'pool' else
                0 if load in ('single', 'none') else w['mag'])
        items[key] = {'name': w['name'], 'gold': bool(record), 'skill': skill,
                      'retained': w['retained'], 'pool': load == 'pool', 'unit': unit}
    if Counter(x['skill'] for x in items.values() if x['skill']) != dict(aid=11, jump=3, quake=2, roar=4):
        raise ValueError('黄金主武器技能分配有误')
    return {
        'version': 1, 'modes': list(data['modes']),
        'defaults': ['A127', 'B006', 'C003', 'D009'],
        'profiles': {
            '2016': {'magazines': [0, 0, 0, 1, 1], 'xpBonus': 0, 'added': []},
            'strong': {'magazines': [0, 0, 2, 3, 4], 'xpBonus': 300, 'added': ['A125']}
        },
        'allBags': [0, 0, 0, 1, 1], 'challengeRevives': 2,
        'estimates': '冷却、持续、生命、回血、倍率、伤害、击退距离及目标上限均为演示设定。',
        'maxTargets': 7, 'maxHP': 100,
        'skills': {k: {'label': label, 'levels': list(levels(k))}
                   for k, label in LABELS.items()},
        'items': items
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    result = build()
    text = json.dumps(result, ensure_ascii=False, separators=(',', ':')) + '\n'
    if args.check:
        if not OUT.exists() or OUT.read_text(encoding='utf-8') != text:
            raise SystemExit('catalog/gold.json 与规则表不符，请重新生成')
    else:
        OUT.write_text(text, encoding='utf-8')
    print('gold.json', len(result['items']), 'items', len(result['skills']), 'skills')


if __name__ == '__main__':
    main()
