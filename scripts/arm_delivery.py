"""Distribute a sealed group of paired assets. Partial renders never enter the ZIP."""
from pathlib import Path
import argparse, csv, json, hashlib, tempfile, os, zipfile
from ledger import ROOT
from distribute import digest, check_zip
from arm_updates import reports,segments,arm_rows,equipped,cameras,local
from revision_set import dump_csv

def make(folder,ids,output,plate=None,media=False):
    output.parent.mkdir(parents=True,exist_ok=True)
    folder=folder.resolve()
    group=reports(folder,ids,verify=True)
    base=local(folder)+'/'
    members={}
    def add(name,src):
        assert name not in members and src.is_file() and src.stat().st_size,name
        members[name]=src
    def original(src):add(local(src),src)
    original(folder/'README.md')
    for code,row in group.items():
        for record in row['files'].values():original(folder/record['path'])
        original(folder/'reports'/(code+'.json'))
        if media:
            for part in ('motion','cinema'):original(folder/part/(code+'.mp4'))
    if plate:original(plate)
    indexes=['inventory','foreglb','files']
    if media:indexes+=['motion','cinema']
    with tempfile.TemporaryDirectory(dir=output.parent) as temp:
        cache=Path(temp)
        for name,data in [('equipped',equipped(folder,group)),('performances',arm_rows(folder,group)),
                          ('segments',segments(group))]:
            dst=cache/(name+'.csv')
            dump_csv(dst,data)
            add(base+'catalog/'+dst.name,dst)
        for name in indexes:
            src=folder/'catalog'/(name+'.csv')
            with src.open(encoding='utf-8-sig') as f:
                data=[r for r in csv.DictReader(f) if r.get('编号',r.get('id')) in group]
            assert len(data)==(10 if name=='files' else 1)*len(group),name
            if name in ('motion','cinema'):
                for r in data:
                    uid=r['id'];chapter='actionglb' if name=='motion' else 'playback'
                    assert r['sha256_source']==group[uid]['files'][chapter]['sha256']
                    assert r['decoded']=='yes' and digest(folder/name/(uid+'.mp4'))==r['sha256']
            dst=cache/src.name;dump_csv(dst,data)
            add(base+'catalog/'+dst.name,dst)
        for label,metadata in zip(('lenses','follow'),cameras(folder,group),strict=True):
            dst=cache/(label+'.json')
            dst.write_text(json.dumps(metadata,ensure_ascii=False,indent=1)+'\n',encoding='utf-8')
            add(base+'catalog/'+dst.name,dst)
        text='先完整解压。进入 '+base+'，打开 README.md 查看使用说明。\n\n'
        text+='\n'.join(uid+'    '+r['name']+'    '+r['static']['work'] for uid,r in group.items())
        text+='\n\n'+(folder/'README.md').read_text(encoding='utf-8')
        hashes={k:digest(v) for k,v in members.items()}
        info=cache/'打开方法.txt';info.write_text(text,encoding='utf-8-sig')
        add(info.name,info);hashes[info.name]=digest(info)
        tmp=cache/output.name
        with zipfile.ZipFile(tmp,'w',zipfile.ZIP_DEFLATED,compresslevel=4) as pack:
            for key,source in sorted(members.items()):
                plain=source.suffix in ('.blend','.png','.jpg','.mp4')
                pack.write(source,'Archive16/'+key,zipfile.ZIP_STORED if plain else zipfile.ZIP_DEFLATED)
            pack.writestr('Archive16/SHA256SUMS.txt',''.join(f'{hashes[k]}  {k}\n' for k in sorted(hashes)))
        check_zip(tmp)
        with zipfile.ZipFile(tmp) as pack:
            for path,value in hashes.items():
                with pack.open('Archive16/'+path) as src:
                    assert hashlib.file_digest(src,'sha256').hexdigest()==value,path
        os.replace(tmp,output)
    print('ARM_KIT_OK',len(group),'sets',len(hashes),'checks',output.stat().st_size,digest(output),flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--arms',type=Path,default=ROOT/'editions/02/arms')
    p.add_argument('--ids',default='')
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--plate',type=Path)
    p.add_argument('--media',action='store_true')
    a=p.parse_args()
    make(a.arms,a.ids.split(',') if a.ids else None,a.out,a.plate,a.media)
