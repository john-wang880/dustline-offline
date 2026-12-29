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
                notes=weapon_data['intro'],mutation=get(),gold=json.loads((ROOT/'catalog/gold.json').read_text()))
def text(data):return json.dumps(data,ensure_ascii=False,indent=1)+'\n'
def ledger(doc,scope):
    if scope=='full':return doc
    import copy
    sub=copy.deepcopy(doc)
    if scope in ('starter','trial','training'):
        keys=PACKS['starter']+('A127 A031 A057 A056 D004 D009'.split() if scope!='starter' else [])
        if scope=='training':
            keys+='A009 A012 A019 A034 A035 A041 A064 A083 A086 A093 A110 A132 B013 B019 B021 B022 B028 B034 B039 C032 D011 D013 D015 D019'.split()
            keys+=[u for u,w in doc['weapons'].items() if w['paired'] or w['leftRight']]
    elif scope=='mutants':keys=[k for k in doc['items'] if k.startswith('V')]
    else:keys=scope.split(',')
    for code in keys:assert code in doc['items'],code
    for field in ['items','weapons']:sub[field]={k:v for k,v in sub[field].items() if k in keys}
    return sub

LIVE=['logic/'+s for s in ['archive_rules.gd','gold_set.gd','mutation_state.gd','weapon_state.gd','parameters.json','example.gd','README.md']]
LIVE+=['trial/'+s for s in ['trial.gd','loadout.gd','trial.tscn','motion_driver.gd','plot.gd','presentation.gd','Trial.otf','OFL.txt','README.md']]
RANGE=['range/'+s for s in ['range.tscn','range.gd','range_shot.gd','target_volume.gd',
                            'bay.gd','bay.gdshader','compact_skin.gd','view_motion.gd','impacts.gd','console.gd','hud.gd',
                            'hand_driver.gd','target_fx.gd','contact.gdshader','README.md']]

def replacements(sub,edition=None,arms=None):
    """Replace sources inside a package without changing the on-disk original.

    Keep runtime paths flat. The Godot loader permits exactly three fixed
    directories and one file per ID. In particular a manifest cannot supply
    a path to a different repository location or escape the model root.
    """
    from revision_set import performances,cameras,load
    remap={}
    if edition:
        lenses,tracks=cameras(edition)
        for row in performances(edition,subset=True):
            uid=row['id']
            if uid not in sub['items']:continue
            ent=sub['items'][uid]
            relative=ent['animation']
            assert relative=='repertory/'+uid+'.glb'
            remap[relative]=ROOT/row['glb']
            assert tracks[uid]['source']==row['sha256_glb']
            assert len(base64.b64decode(tracks[uid]['frames'],validate=True))==26*ent['frames']
            ent.update(animation_sha=row['sha256_glb'],camera=lenses[uid],follow=tracks[uid]['frames'],edition=2)
            if uid=='V004':ent['opacity']=read_glb(remap[relative])['opacity']
    if arms:
        # A weapon replacement is an atomic pair. The new camera track and
        # both hashes are required so a stale animation never replaces a rig.
        arms=arms.resolve(strict=True)
        from arm_updates import reports, cameras as arm_cameras, segments
        data=reports(arms)
        cameras_ii,tracks_ii=arm_cameras(arms,data)
        segments(data)
        for uid in cameras_ii:
            if uid not in sub['items']:continue
            ent=sub['items'][uid]
            info=data[uid]
            assert info['id']==uid and ent['rig']==info['held']['operator']
            assert list(ent['clips'])==[r['key'] for r in info['held']['segments']]
            ent['frames']=info['held']['frames']
            for take in info['held']['segments']:
                ent['clips'][take['key']].update(title=take['title'],start=take['start'],end=take['end'])
            for field,category in [('animation','playback'),('still','glb')]:
                part=info['files'][category]
                assert ent[field]==part['path']==category+'/'+uid+'.glb'
                remap[ent[field]]=arms/part['path']
                ent[field+'_sha']=part['sha256']
            assert tracks_ii[uid]['source']==ent['animation_sha']
            assert len(base64.b64decode(tracks_ii[uid]['frames'],validate=True))==26*ent['frames']
            ent.update(camera=cameras_ii[uid],follow=tracks_ii[uid]['frames'],edition=2)
    return remap

def add_trial(z,base,practice=False):
    from logicpack import parameters
    assert parameters()==(DEST/'logic/parameters.json').read_text()
    for name in LIVE+(RANGE if practice else []):z.write(DEST/name,base+name)
def patch(target,practice=False):
    """Drop-in for users with the first standalone Godot kit. No overwritten files."""
    target.parent.mkdir(exist_ok=True,parents=True)
    with tempfile.TemporaryDirectory(dir=target.parent) as tmp:
        out=Path(tmp)/target.name
        with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=6) as z:
            add_trial(z,'Archive16/integration/godot/',practice)
            if practice:z.writestr('Archive16/训练场.txt',('在原有 Godot 持械包中一并更新 logic、trial、range 三个文件夹。\n'
                     '打开 range/range.tscn，按 F6 进入场景。Tab 配置武器和目标，Esc 释放鼠标。\n'
                     '本补丁提供场景、逻辑和字库，模型使用你已下载的版本。请先另存自行修改过的脚本。\n').encode('utf-8-sig'))
            z.writestr('Archive16/联动试用.txt',(
                '请与含持械模型的 Godot 包配套。将本压缩包解压到原包同级目录。\n'
                '也可将 logic 和 trial 两个文件夹复制到原包 integration/godot 目录下。\n'
                '打开 Godot 编辑器，在项目中选择 trial/trial.tscn，然后按 F6。\n'
                '若已单独使用并修改 logic 文件夹，请先保留修改副本。详细说明见 trial/README.md。\n').encode('utf-8-sig'))
        check_zip(out)
        os.replace(out,target)
    print('GODOT_PATCH_OK',len(LIVE)+(len(RANGE) if practice else 0),target.stat().st_size,digest(target))

def package(doc,scope,target,live=False,practice=False,edition=None,arms=None):
    base='Archive16/'
    folder='integration/godot/'
    sub=ledger(doc,scope)
    if (edition or arms) and sub is doc:
        import copy
        sub=copy.deepcopy(doc)
    if scope=='training' and arms:
        # The focused package also includes all curated replacements from this edition.
        from arm_updates import reports
        chosen=set(sub['items'])|set(reports(arms))
        sub=ledger(doc,','.join(sorted(chosen)))
    remap=replacements(sub,edition,arms)
    if practice:
        live=True
        assert all(k in sub['items'] for k in ('A002','V005')),'Include A002 and V005 for the range'
    if live:assert sub["weapons"],"The live scene needs at least one weapon"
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
                if live and name=='project.godot':
                    source=(DEST/name).read_text()
                    assert source.count('res://studio.tscn')==1
                    source=source.replace('res://studio.tscn','res://range/range.tscn' if practice else 'res://trial/trial.tscn')
                    if practice:source=source.replace('Archive 16 · 模型与动作','Archive 16 · 训练场')
                    z.writestr(base+folder+name,source)
                else:z.write(DEST/name,base+folder+name)
            if live:
                add_trial(z,base+folder,practice)
                key='在编辑器中打开 trial/trial.tscn 后按 F6' if practice else '按 F5'
                if practice:
                    z.writestr(base+'训练场.txt',(
                        '用 Godot 4.7.2 导入 integration/godot/project.godot 后按 F5。\n'
                        '单击进入，WASD 移动，左键主攻击，右键副动作，R 换弹。按 Tab 选择武器和目标，Esc 释放指针。\n'
                        '详细按键见 integration/godot/range/README.md。可以另外选中 studio.tscn 按 F6 打开完整模型库。\n'
                    ).encode('utf-8-sig'))
                z.writestr(base+'联动试用.txt',(
                    key+'打开武器联动试用。先按 G 开盾，左键射击。改为背面后再射击，按 R 换弹。\n'
                    '在右上角打开模型库，可查看完整动作。用法详见 integration/godot/trial/README.md。\n').encode('utf-8-sig'))
            z.writestr(base+'打开方法.txt',('完整解压后用 Godot 4.7.2 导入 integration/godot/project.godot，按 F5。\n'
                '示例从上两层的 glb、playback、repertory 逐个读取文件。用法及接入示例见 integration/godot/README.md。\n'
                '生成素材为独立设计。历史名称只用于索引。样例中的缩放、状态和武器参数仅供对照。\n').encode('utf-8-sig'))
            for i,(path,sha) in enumerate(runtime.items(),1):
                source=remap.get(path,ROOT/path)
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
    a.add_argument('--live',action='store_true')
    a.add_argument('--patch',type=Path)
    a.add_argument('--range',action='store_true',dest='practice',help='Bundle the first-person training scene and use it as the startup scene')
    a.add_argument('--edition',type=Path,help='Replace the eight mutant GLBs in the ZIP')
    a.add_argument('--arms',type=Path,help='Replace the curated weapon pairs in the ZIP')
    opt=a.parse_args()
    data=build();raw=text(data)
    if opt.check or opt.zip or opt.patch:assert raw==MANIFEST.read_text()
    else:MANIFEST.write_text(raw)
    print('ADAPTOR_OK',len(data['items']),'ids',sum(len(c.get('clips',[])) for c in data['items'].values()),'takes',digest(MANIFEST),flush=True)
    if (opt.edition or opt.arms) and not opt.zip:a.error('Use --zip with --edition or --arms')
    if opt.patch:patch(opt.patch,opt.practice)
    if opt.zip:package(data,opt.scope,opt.zip,opt.live,opt.practice,opt.edition,opt.arms)
