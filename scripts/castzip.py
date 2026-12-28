"""Prepare focused downloads from the four animation folders, with a filtered ledger."""
import argparse,io,csv,os,zipfile,hashlib
from pathlib import Path
from ledger import ROOT,table
from distribute import check_zip,digest

def prepare(what,out,images=None):
    prefix='Archive16/'
    rows=table('performances.csv')
    valid={'mutants':'变异体','people':'角色','equipped':'持械'}
    items=[r for r in rows if r['group']==valid[what]]
    assert len(items)==dict(mutants=8,people=39,equipped=248)[what]
    codes={r['id'] for r in items}
    out.parent.mkdir(exist_ok=True,parents=True)
    tmp=out.with_name('.'+out.name)
    with zipfile.ZipFile(tmp,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=3) as z:
        def add(p,name=None):
            p=Path(p)
            name=name or p.relative_to(ROOT).as_posix()
            method=zipfile.ZIP_STORED if p.suffix in {'.blend','.jpg','.webp','.mp4','.png'} else zipfile.ZIP_DEFLATED
            z.write(p,prefix+name,compress_type=method)
        def selection(file,key=None,keep=codes):
            content=table(file)
            buf=io.StringIO()
            writer=csv.DictWriter(buf,list(content[0]),lineterminator='\n')
            writer.writeheader()
            for r in content:
                if r[key or list(r)[0]] in keep:writer.writerow(r)
            z.writestr(prefix+'catalog/'+file,buf.getvalue().encode('utf-8-sig'))
        selection('performances.csv');selection('segments.csv')
        if what=='mutants':
            add(ROOT/'docs/mutation.md');add(ROOT/'docs/Archive16-Skills.jpg')
            add(ROOT/'catalog/mutation.json');add(ROOT/'catalog/mutants.csv')
            selection('actors.csv')
            import json
            refs=json.loads((ROOT/'catalog/mutation.json').read_text())['refs']
            selection('cast_sources.csv',keep=refs)
            text='打开 docs/mutation.md 查看帧号和操作方法。技能总览在 docs/Archive16-Skills.jpg。'
        elif what=='people':
            selection('actors.csv')
            add(ROOT/'catalog/cast_sources.csv')
            text='39 个独立角色。打开 cast 中对应的 .blend 查看原生动作或导入 repertory 内的动画 GLB。每件武器的配套示范单独收录于持械包。'
        else:
            selection('equipped.csv')
            for f in ['gameplay.csv','damage.csv','functions.csv']:add(ROOT/'catalog'/f)
            text='248 个持械演示。打开 equipped 中的 .blend 或导入 playback 内的动画 GLB。相机 01 查看全身，02 查看近景，04 查看主观视角。投掷另有 06 相机。动作是比例与时序示意，试算参数见 catalog/gameplay.csv。'
        text+='\n\n使用 Blender 4.3 或更新版本。时间线为 24 帧每秒。按编号查找 catalog/segments.csv，按空格播放。GLB 文件含完整 Preview 和分段动画。历史名称供查阅，模型和动作独立制作。\n'
        z.writestr(prefix+'打开方法.txt',text.encode('utf-8-sig'))
        for r in items:
            for k in ['blend','glb']:
                source=ROOT/r[k]
                assert digest(source)==r['sha256_'+k]
                add(source)
        if images:
            for p in sorted(images.glob('*.png')):
                if p.stem in codes:add(p,'render/'+p.name)
    check_zip(tmp)
    with zipfile.ZipFile(tmp) as z:
        for r in items:
            for k in ['blend','glb']:
                with z.open(prefix+r[k]) as f:
                    assert hashlib.file_digest(f,'sha256').hexdigest()==r['sha256_'+k]
    os.replace(tmp,out)
    print('BUNDLE_OK',what,len(codes),digest(out))
if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('group',choices=['mutants','people','equipped'])
    ap.add_argument('--out',required=True,type=Path);ap.add_argument('--images',type=Path)
    a=ap.parse_args();prepare(a.group,a.out,a.images)

