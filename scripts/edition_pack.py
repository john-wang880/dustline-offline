"""Make a versioned Blender and GLB character kit from checked inputs."""
import argparse,csv,hashlib,json,os,tempfile,zipfile
from pathlib import Path
from ledger import ROOT
from revision_set import FORMS,performances,comparison,actors,cameras,load
from distribute import check_zip,digest

def contents(folder):
    rows=performances(folder,subset=True)
    assert tuple(row['id'] for row in rows)==FORMS
    check=comparison(folder)
    assert len(check)==8
    lenses,follow=cameras(folder)
    for r in rows:
        uid=r['id']
        assert len(lenses[uid]['lenses'])==6 and follow[uid]['source']==r['sha256_glb']
        for key in ('blend','glb'):
            path=ROOT/r[key]
            assert r['sha256_'+key]==digest(path)
            yield path
        yield folder/'reports'/(uid+'.json')
    for name in ['actors.csv','mutants.csv','performances.csv','segments.csv',
                 'scene_compare.csv','lenses.json','follow.json']:
        yield folder/'catalog'/name
    for name in ['continuity.csv','cast_check.csv','khronos.json']:
        yield folder/'reports'/name
    yield folder/'README.md'
    yield folder/'complete/Archive16-Ultimate-II.blend'
    yield ROOT/'catalog/mutation.json'
    yield ROOT/'catalog/cast_sources.csv'

def package(folder,dest):
    folder=folder.resolve(strict=True)
    members={p.relative_to(ROOT).as_posix():p for p in contents(folder)}
    assert len(members)==38,len(members)
    hashes={name:digest(file) for name,file in members.items()}
    root='Archive16/'
    start=folder.relative_to(ROOT).as_posix()
    help_text='完整解压。进入 '+start+'，用 Blender 4.3.2 或更新版本打开 complete/Archive16-Ultimate-II.blend。\n'
    help_text+='单体工程在 cast，动画 GLB 在 repertory。下方说明从 '+start+' 目录起算。\n\n'
    help_text+=(folder/'README.md').read_text(encoding='utf-8')
    dest.parent.mkdir(parents=True,exist_ok=True)
    with tempfile.TemporaryDirectory(dir=dest.parent) as cache:
        archive=Path(cache)/dest.name
        with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=4) as z:
            z.writestr(root+'打开方法.txt',help_text.encode('utf-8-sig'))
            z.writestr(root+'SHA256SUMS.txt',''.join(f'{hashes[n]}  {n}\n' for n in sorted(hashes)))
            for name,file in sorted(members.items()):
                z.write(file,root+name,zipfile.ZIP_STORED if file.suffix=='.blend' else zipfile.ZIP_DEFLATED)
        check_zip(archive)
        with zipfile.ZipFile(archive) as z:
            for name,expected in hashes.items():
                with z.open(root+name) as file:assert hashlib.file_digest(file,'sha256').hexdigest()==expected,name
        os.replace(archive,dest)
    print('CAST_KIT_OK',len(members),'assets',dest.stat().st_size,digest(dest),flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--edition',type=Path,default=ROOT/'editions/02')
    p.add_argument('--out',type=Path,required=True)
    a=p.parse_args()
    package(a.edition,a.out)
