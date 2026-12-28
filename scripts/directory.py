"""Generate the single human-readable CSV tying all deliverables together."""
from pathlib import Path
import argparse,csv
from ledger import ROOT,read_rows,table,CHAPTERS,addresses,pages,filename,evidence,synonyms,parents

def build():
    rows=read_rows()
    pages_by_id=addresses(rows)
    leaf={}
    seq=3
    for group in CHAPTERS:
        for tray in pages([r for r in rows if r['group']==group]):
            for r in tray:leaf[r['id']]=seq
            seq+=1
    components={r['id']:r for r in table('components.csv')}
    glb={r['id']:r for r in table('glb.csv')}
    similar={r['id']:r['same_layout'] for r in table('distinct.csv')}
    matches={r['id']:r['url'] for r in table('secondary.csv') if r['id']}
    assert set(components)==set(glb)==set(similar)==set(pages_by_id)==set(leaf)
    assert set(matches).issubset(leaf)
    fields=['编号','名称','栏位','分册','期别','收录方式','检索别名','对应基础款','核对册页码','Blender分册文件',
            'Blender场景','Blender单件路径','单件GLB','渲染图','网格部件','三角面','其他同网格条目','资料日期','资料用语',
            '资料类型','资料标题','日期来源','图鉴或活动来源','7k7k补充来源','备注']
    yield fields
    for r in sorted(rows,key=lambda x:x['id']):
        key=r['id']
        f,num=pages_by_id[key]
        ref=evidence(r)
        family=parents(r)
        assert components[key]['triangles']==glb[key]['triangles']
        values=[key,r['name'],r['slot'],r['group'],r['period'],r['evidence'],' / '.join(synonyms(r)),
                family[-1] if family else '',str(leaf[key]),f+'.blend',f"{f[:2]}   {r['group']}   /   {num:02d}",
                'studio/'+f+'/'+filename(r),key+'.glb',key+'.png',components[key]['parts'],components[key]['triangles'],similar[key],
                ref['date'],ref['term'],ref['evidence'],ref['title'],ref['url'],r['source'],matches.get(key,''),r['note']]
        assert len(values)==len(fields) and not any(v.startswith(('=','+','-','@','\t','\r','\n')) for v in values)
        yield values

def main():
    p=argparse.ArgumentParser()
    p.add_argument('--out',type=Path,default=ROOT/'catalog'/'directory.csv')
    p.add_argument('--check',action='store_true')
    args=p.parse_args()
    wanted=list(build())
    if args.check:
        with args.out.open(encoding='utf-8-sig') as f:assert list(csv.reader(f))==wanted
    else:
        with args.out.open('w',encoding='utf-8-sig',newline='') as f:
            csv.writer(f,lineterminator='\n').writerows(wanted)
    print('DIRECTORY_OK',len(wanted)-1,'rows',len(wanted[0]),'columns')

if __name__=='__main__':main()
