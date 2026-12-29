"""Verify Cast and equipped stills against native files before making light WebP previews."""
from pathlib import Path
import argparse,json,csv,os
from PIL import Image,ImageStat
from ledger import ROOT,table
from distribute import digest
from previews import thumb

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--source',required=True,type=Path,help='Parent of mutants, people, powers and extra')
    p.add_argument('--only',default='mutants,powers,extra,people')
    p.add_argument('--out',type=Path,default=ROOT/'catalog/cast_prints.csv')
    p.add_argument('--reuse',action='store_true',help='Verify and register existing WebP images with matching dimensions')
    p.add_argument('--edition',type=Path)
    a=p.parse_args()
    base=ROOT
    if a.edition:
        base=a.edition.resolve(strict=True)
        base.relative_to(ROOT)
        if a.only==p.get_default('only'):a.only='mutants,powers,extra'
        assert 'people' not in a.only
        if a.out==p.get_default('out'):
            assert sorted(a.only.split(','))==['extra','mutants','powers']
            a.out=base/'catalog/cast_prints.csv'
    from revision_set import performances
    people={r['编号']:r for r in table('actors.csv')}
    scenes={r['id']:r for r in performances(a.edition)}
    parts={(r['编号'],r['GLB动作名']):r for r in table('segments.csv')}
    names={'people':[k for k in people if k.startswith('P')],'mutants':[k for k in people if k.startswith('V')],
           'extra':['S%03d'%n for n in range(1,9)]}
    names['powers']=names['mutants']
    groups=a.only.split(',')
    if len(set(groups))!=4 and a.out==p.get_default('out'):raise ValueError('Supply --out when verifying a subset')
    rows=[];seen=set()
    for group in groups:
        isportrait=group in ('mutants','people')
        dest=base/('portraits' if isportrait else 'powers')
        dest.mkdir(parents=True,exist_ok=True)
        for uid in names[group]:
            note=json.loads((a.source/group/(uid+'.json')).read_text())
            source=ROOT/note['source'];id=source.stem
            assert note['id']==uid and note['source']==scenes[id]['blend']
            assert id==(people[uid]['配套编号'] if group=='people' else uid) or group=='extra' and id in names['mutants']
            assert digest(source)==note['scene']==scenes[id]['sha256_blend']
            part=parts[id,note['key']]
            assert int(part['起始帧'])<=note['frame']<=int(part['结束帧'])
            img=a.source/group/(uid+'.png')
            assert digest(img)==note['png'] and note['png'] not in seen,uid
            seen.add(note['png'])
            w,h=note['width'],note['height']
            with Image.open(img) as im:
                assert im.mode=='RGB' and im.size==(w,h) and max(ImageStat.Stat(im).stddev)>8,uid
            target=dest/(uid+'.webp')
            dimensions=(768,960) if isportrait else (912,684)
            if not (a.reuse and target.is_file()):thumb(img,target,max(dimensions),90)
            with Image.open(target) as im:
                assert im.size==dimensions and im.format=='WEBP' and max(ImageStat.Stat(im).stddev)>8,target
            rows.append(dict(group=group,id=uid,actor=uid if group=='people' else id,
                clip=note['key'],frame=note['frame'],source=note['source'],webp=target.relative_to(ROOT).as_posix(),
                w=w,h=h,samples=note['samples'],sha256_scene=note['scene'],sha256_png=note['png'],sha256_webp=digest(target)))
    with a.out.open('w',encoding='utf-8-sig') as f:
        out=csv.DictWriter(f,list(rows[0]),lineterminator='\n')
        out.writeheader();out.writerows(rows)
    print('CAST_PNG_OK',len(rows),','.join(groups),flush=True)
if __name__=='__main__':main()
