"""Reconcile the assembled name list against the archived four-category index."""
from pathlib import Path
from datetime import date
from collections import Counter, defaultdict
from urllib.parse import urlparse
import csv, re, json, argparse

BASE=Path(__file__).resolve().parents[1]
def read(name):
    with (BASE/'catalog'/name).open(encoding='utf-8-sig') as stream:
        return list(csv.DictReader(stream))

def check():
    records=read('armory.csv')
    index=read('index.csv')
    origin={item['图鉴编号']:item for item in index}
    assert len(index)==len(origin)>0
    keys=Counter(r['index_key'] for r in records if r['index_key'])
    assert set(keys)==origin.keys(),(set(keys)-origin.keys(),origin.keys()-set(keys))
    assert set(keys.values())=={1}
    assert len(set(r['name'] for r in records))==len(set(r['id'] for r in records))==len(records)
    lanes=defaultdict(list)
    for row in records:
        uid=row['id']
        assert re.fullmatch(r'[A-Z][0-9]{3}',uid),uid
        lanes[uid[0]].append(int(uid[1:]))
        assert all(row[k].strip() for k in row if k not in ('index_key','note')),(uid,row)
        source=urlparse(row['source'])
        assert source.scheme in ('https','http') and source.netloc and not source.username,uid
        assert (row['period'] in ('早期','待核')) or (row['period'].isdigit() and int(row['period'])<=2016),uid
        if row['evidence']=='图鉴':
            item=origin[row['index_key']]
            name=item['图鉴名称'].removesuffix('（卓越级）')
            assert (row['name'],row['slot'],row['source'])==(name,item['栏位'],item['出处']),(uid,item)
        else:
            assert not row['index_key'],uid
        if row['evidence']=='待核':assert row['group']=='待核年份'
        if row['evidence']=='形态':
            parent=next(r for r in records if r['id']==row['note'][:4])
            assert row['group']=='附加形态' and row['shape']==parent['shape'] and row['source']==parent['source']
    for k,v in lanes.items():
        assert sorted(v)==list(range(1,len(v)+1)),(k,v)
    standard=[r for r in records if r['id'][0] in 'ABCD']
    assert all(r['evidence'] in ('图鉴','补录') for r in standard)
    # A dated secondary mention is distinct from the estimated period of a
    # catalogue record. Track corroborating sources even when they use aliases.
    dated=read('period_sources.csv')
    byid={r['id']:r for r in standard}
    proof={r['id']:r for r in dated}
    assert len(proof)==len(dated) and set(proof)==set(byid)
    for uid,src in proof.items():
        assert src['name']==byid[uid]['name']
        assert src['term'] in [src['name'],*src['aliases'].split('|')],(uid,src['term'])
        assert src['title'] and src['evidence'] in {'标题','正文'}
        assert date(2013,1,1)<=date.fromisoformat(src['date'])<=date(2016,12,31)
        assert urlparse(src['url']).scheme=='https' and urlparse(src['url']).hostname
    appendix=read('appendix_sources.csv')
    supp={r['id']:r for r in appendix}
    assert len(supp)==len(appendix)
    assert set(supp).isdisjoint(proof)
    assert set(supp).union(proof)=={row['id'] for row in records}
    for r in records:
        if r['id'] in proof:continue
        src=supp[r['id']]
        assert src['name']==r['name'] and src['title'] and src['term']
        assert src['evidence'] in {'标题','正文','模式资料','形态资料'}
        assert (r['evidence']=='形态')==(src['evidence']=='形态资料')
        assert date(2013,1,1)<=date.fromisoformat(src['date'])<=date(2016,12,31)
        assert urlparse(src['url']).scheme=='https' and urlparse(src['url']).hostname
    # A second, frozen 40-link selection includes equipment and one character.
    from_secondary=read('secondary.csv')
    assert len({r['url'] for r in from_secondary})==len(from_secondary)
    assert len({r['id'] for r in from_secondary if r['id']})==sum(bool(r['id']) for r in from_secondary)
    for r in from_secondary:
        uid=r['id']
        assert re.fullmatch('https://news[.]7k7k[.]com/content/20160119/[0-9]+[.]html',r['url'])
        if not uid:
            assert (r['term'],r['scope'],r['name'])==('鬼雾','不计入','角色卡')
            continue
        ref=(proof if uid in proof else supp)[uid]
        assert r['name']==ref['name']
        assert r['term'] in [r['name'],*ref['aliases'].split('|')]
        assert r['scope']==('常规武器' if uid in proof else '随身道具')
    # Six archive pages with only a month/day. Compare names, not launch dates.
    more=read('extra_index.csv')
    assert len({(r['url'],r['caption']) for r in more})==len(more)
    for h in more:
        uid=h['id']
        item=byid[uid]
        assert (item['slot'],item['name'])==(h['slot'],h['name'])
        assert h['term'] in [item['name'],*proof[uid]['aliases'].split('|')]
        assert h['term'] in h['caption']
        code={'主武器':'main/list_21553','近战武器':'melee/list_21580'}[h['slot']]
        assert h['url']==f"https://www.07073.com/ssjj/wqk/{code}_{int(h['page'])}.html"
        date.fromisoformat('2016-'+h['month_day'])
    stages=defaultdict(set)
    for r in records:
        if r['evidence']=='形态':
            for key in r['features'].split():
                if key.startswith('stage'):
                    stages[r['note'][:4]].add(key)
    assert all(v=={'stage1','stage2','stage3'} for v in stages.values())
    n=Counter(r['evidence'] for r in records)
    report={'模型总数':len(records),'常规武器':len(standard),'图鉴条目数':len(index),'图鉴对应数':len(keys),
            '补录数':n['补录'],'未对应图鉴编号':sorted(origin.keys()-set(keys)),
            '重复图鉴编号':[k for k,v in keys.items() if v>1],
            '栏位':dict(Counter(r['slot'] for r in records)),
            '分册':dict(Counter(r['group'] for r in records)),
            '常规武器的截止日前资料':{'条目':len(dated),'独立链接':len(set(d['url'] for d in dated)),
                        '名称位置':dict(Counter(d['evidence'] for d in dated))},
            '附录的截止日前资料':{'条目':len(appendix),'独立链接':len(set(r['url'] for r in appendix)),
                         '记录类型':dict(Counter(a['evidence'] for a in appendix))},
            '7k7k首屏辅助对照':dict(Counter(r['scope'] for r in from_secondary)),
            '07073列表标题辅助对照':{'标题':len(more),'对应编号':len({r['id'] for r in more}),
                                '目录页':len({r['url'] for r in more})},
            '全部日期来源去重数':len(set(r['url'] for r in dated+appendix)),
            '核对范围':'仅检查本项目索引内部的编号、名称、栏位及出处对应关系。范围外未收录的历史物品无法凭本测试排除。'}
    return report
if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path)
    args=p.parse_args()
    data=json.dumps(check(),ensure_ascii=False,indent=2)
    if args.out:args.out.write_text(data+'\n',encoding='utf-8')
    print(data)
