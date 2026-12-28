"""Bind each model to its named item, plate position and visual description."""
from pathlib import Path
import csv, argparse
from ledger import ROOT, read_rows, evidence, parents, table, CHAPTERS

def matchlist():
    keys={r['图鉴编号']:r for r in table('index.csv')}
    by_id={r['id']:r for r in read_rows()}
    cover={}
    with (ROOT/'catalog/design.tsv').open(encoding='utf-8-sig') as f:
        for key,description in list(csv.reader(f,delimiter='\t'))[1:]:
            assert description and description.endswith('。') and key not in cover, key
            cover[key]=description
    assert set(cover)==set(by_id)
    directory={r['编号']:r for r in table('directory.csv')}
    counts=[0,0]
    for r in sorted(by_id.values(),key=lambda item:(CHAPTERS.index(item['group']),item['id'])):
        key=r['id']
        main=key[0] in 'ABCD'
        leaf=int(not main)
        n=counts[leaf]
        line,col=divmod(n,8)
        counts[leaf]+=1
        proof=evidence(r)
        entry=directory[key]
        title=r['name']
        basis='资料用语'
        ref=proof['term']
        parent=''
        if r['evidence']=='图鉴':
            orig=keys[r['index_key']]
            assert orig['出处']==r['source']
            ref=orig['图鉴名称']
            basis='图鉴'
        elif main:
            assert ref==title
            basis='同期资料'
        elif key[0]=='H':
            parent=parents(r)[-1]
            basis='附加形态'
            ref=by_id[parent]['name']
        elif proof['evidence']=='模式资料':
            basis='模式说明'
        assert not any(v.startswith(('=','+','-','@')) for v in (cover[key],ref,title))
        yield {'模型编号':key,'模型名称':title,'游戏名称或资料用语':ref,'类别':r['group'],
               '对照依据':basis,'所属武器编号':parent,'本版模型的外观':cover[key],
               '大图':'常规武器' if main else '附录','行':str(line+1),'列':str(col+1),
               '核对册页码':entry['核对册页码'],'Blender场景':entry['Blender场景'],
               '图鉴编号':r['index_key'],'图鉴或活动链接':r['source'],'资料日期':proof['date'],
               '同期出处':proof['url'],'单件文件':entry['Blender单件路径'].split('/')[-1],'检索别名':entry['检索别名']}
    assert sum(counts)==len(directory)==len(by_id)

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--check',action='store_true')
    args=ap.parse_args()
    rows=list(matchlist())
    assert len({(r['大图'],r['行'],r['列']) for r in rows})==len(rows)
    if args.check:
        assert rows==table('mapping.csv')
    else:
        with (ROOT/'catalog/mapping.csv').open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.DictWriter(f,fieldnames=rows[0].keys(),lineterminator='\n')
            w.writeheader();w.writerows(rows)
    print('MAP_OK',len(rows),'weapons',sum(r['大图']=='常规武器' for r in rows))
if __name__=='__main__':main()
