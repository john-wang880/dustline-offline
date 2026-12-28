"""Generate the portable Godot catalogue, or package selected runtime assets."""
from pathlib import Path
import sys,hashlib,csv,json,zipfile,struct,os,argparse,tempfile,base64
from ledger import ROOT,table,read_rows
from distribute import check_zip,digest
from profiles import get
DEST=ROOT/'integration'/'godot'
MANIFEST=DEST/'armory.json'
PACKS={'starter':'V001 V002 V003 V004 V005 V006 V007 V008 P001 A002 A069 A097 A113 A117 A120 A125 B036 C025 C035 D010 D016'.split()}
def read_glb(path):
    with path.open('rb') as f:
        h=f.read(20);assert h[:4]==b'glTF' and h[16:]==b'JSON'
        return json.loads(f.read(struct.unpack_from('<I',h,12)[0]))['asset']['extras']
def build():
    roles={r['编号']:r for r in table('actors.csv')}
    objects={r['id']:r for r in read_rows()}
    pair={r['道具编号']:r for r in table('equipped.csv')}
    log={r['id']:r for r in table('performances.csv')}
    optics=json.loads((ROOT/'catalog/lenses.json').read_text())
    tracks=json.loads((ROOT/'catalog/follow.json').read_text())
    items={}
    for code,r in roles.items():
        kind='mutant' if code.startswith('V') else 'operator'
        items[code]=dict(title=r['游戏资料词'] if kind=='mutant' else r['本版代号'],
                         type=kind,term=r['游戏资料词'],alias=r['本版代号'],group=r['归类'],pair=r['配套编号'])
    for row in table('glb.csv'):
        code=row['id'];tag=objects[code]
        items[code]=dict(title=tag['name'],type='prop',group=tag['group'],
           still='glb/'+code+'.glb',still_sha=row['sha256'])
        if code in pair:
            items[code].update(type='equipped',pair=pair[code]['角色编号'])
    clips={}
    for s in table('segments.csv'):
        code=s['编号']
        clips.setdefault(code,{})[s['GLB动作名']]=dict(title=s['动作名称'],start=int(s['起始帧']),end=int(s['结束帧']),loop=s['可循环']=='是')
    for code,ent in log.items():
        r=items[code]
        r.update(animation=ent['glb'],animation_sha=ent['sha256_glb'],rig=ent['rig'],
                 frames=int(ent['frames']),bones=int(ent['bones']),clips=clips[code],camera=optics[code])
        assert tracks[code]['source']==r['animation_sha']
        assert len(base64.b64decode(tracks[code]['frames'],validate=True))==26*r['frames']
        r['follow']=tracks[code]['frames']
        if code=='V004':r['opacity']=read_glb(ROOT/ent['glb'])['opacity']
        assert list(clips[code].values())[-1]['end']==r['frames']
        assert len(clips[code])==int(ent['segments'])
    weapon_data=json.loads((ROOT/'catalog/simulation.json').read_text())
    assert len(items)==381 and len(log)==295 and len(weapon_data['weapons'])==240
    return dict(format_version=1,fps=24,items=items,weapons=weapon_data['weapons'],modes=weapon_data['modes'],
                notes=weapon_data['intro'],mutation=get())
def text(data):return json.dumps(data,ensure_ascii=False,indent=1)+'\n'
def ledger(doc,scope):
    if scope=='full':return doc
    import copy
    sub=copy.deepcopy(doc)
    if scope=='starter':
        keys=PACKS['starter']
    elif scope=='mutants':keys=[k for k in doc['items'] if k.startswith('V')]
    else:keys=scope.split(',')
    for code in keys:assert code in doc['items'],code
    for field in ['items','weapons']:sub[field]={k:v for k,v in sub[field].items() if k in keys}
    return sub

def package(doc,scope,target):
    base='Archive16/'
    folder='integration/godot/'
    sub=ledger(doc,scope)
    runtime={}
    for k,r in sub['items'].items():
        for field in ('animation','still'):
            if field in r:runtime[r[field]]=r[field+'_sha']
    target.parent.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        out=Path(tmp)/target.name
        with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=3) as z:
            z.writestr(base+folder+MANIFEST.name,text(sub))
            for name in ('project.godot','README.md','archive_actor.gd','studio.gd','studio.tscn','Studio.otf','OFL.txt'):
                z.write(DEST/name,base+folder+name)
            z.writestr(base+'打开方法.txt',('完整解压后用 Godot 4.7.2 导入 integration/godot/project.godot，按 F5。\n'
                '示例从上两层的 glb、playback、repertory 逐个读取文件。用法及接入示例见 integration/godot/README.md。\n'
                '生成素材为独立设计。历史名称只用于索引。样例中的缩放、状态和武器参数仅供对照。\n').encode('utf-8-sig'))
            for i,(path,sha) in enumerate(runtime.items(),1):
                source=ROOT/path
                assert digest(source)==sha,path
                z.write(source,base+path)
                if i%60==0:print('RUNTIME_PACK',i,path,flush=True)
        check_zip(out)
        with zipfile.ZipFile(out) as z:
            for path,sha in runtime.items():
                with z.open(base+path) as f:assert hashlib.file_digest(f,'sha256').hexdigest()==sha,path
        os.replace(out,target)
    print('GODOT_PACKAGE_OK',scope,len(sub['items']),len(runtime),target.stat().st_size,digest(target))
if __name__=='__main__':
    a=argparse.ArgumentParser(description=__doc__)
    a.add_argument('--check',action='store_true')
    a.add_argument('--scope',default='starter')
    a.add_argument('--zip',type=Path)
    opt=a.parse_args()
    data=build();raw=text(data)
    if opt.check or opt.zip:assert raw==MANIFEST.read_text()
    else:MANIFEST.write_text(raw)
    print('ADAPTOR_OK',len(data['items']),'ids',sum(len(c.get('clips',[])) for c in data['items'].values()),'takes',digest(MANIFEST),flush=True)
    if opt.zip:package(data,opt.scope,opt.zip)
