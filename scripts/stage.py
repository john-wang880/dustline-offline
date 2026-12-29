"""Build the local 3D take player for the 2016 armory.

The generated page includes the shaders and playback logic. Standalone
mode embeds all eight mutants, including their GLBs and short movies.
The project version looks for the archived videos or a selected GLB folder.
Portable mode also supplies compressed GLB data for all other entries.
"""
from pathlib import Path
import argparse,json,csv,base64,gzip,hashlib,zipfile,os,tempfile,functools,re
from ledger import ROOT,table,read_rows
from distribute import digest,check_zip
from edition_index import Index
CAT=ROOT/'catalog';SRC=ROOT/'web'/'stage';GL=ROOT/'scripts'/'screen'
DEFAULT_VIEWS=[459,517,484,461,513,466,507,596]
CHANNELS=('skin.vert','pbr.frag','depth.frag','quad.vert','blur.frag','develop.frag')
def b64(raw):return base64.b64encode(raw).decode('ascii')
def safe(x):return json.dumps(x,ensure_ascii=False,separators=(',',':')).replace('<',r'\u003c')
def url(path):return 'data:'+({'.webp':'image/webp','.mp4':'video/mp4'})[path.suffix]+';base64,'+b64(path.read_bytes())
def compressed(row):
    data=(ROOT/row['glb']).read_bytes()
    assert hashlib.sha256(data).hexdigest()==row['sha']
    return b64(gzip.compress(data,compresslevel=7 if row['id'].startswith('V') else 4,mtime=0))
def build(args,mode,snapshot):
    slides=snapshot.tracks
    cameras=snapshot.lenses
    profiles=json.loads((CAT/'mutation.json').read_text())
    ids=snapshot.performances
    operators={r['编号']:r for r in snapshot.actors}
    items={r['id']:r for r in read_rows()}
    pairs={r['道具编号']:r for r in snapshot.equipped}
    game={r['编号']:r for r in table('gameplay.csv')}
    takes={}
    for r in snapshot.segments:
        t=dict(key=r['GLB动作名'],name=r['动作名称'],a=int(r['起始帧']),b=int(r['结束帧']),loop=r['可循环']=='是')
        takes.setdefault(r['编号'],[]).append(t)
    book=[]
    for code in list(profiles['strains'])+[k for k in operators if k.startswith('P')]+list(pairs):
        ismutant=code.startswith('V')
        if mode=='mutants' and not ismutant:continue
        if args.only and not any(code.startswith(k) for k in args.only.split(',')):continue
        ent=ids[code]
        rig=ent['rig']
        actor=operators[rig]
        gear=code in pairs
        assert code in slides and slides[code]['source']==ent['sha256_glb'],code
        assert cameras[code]['lenses'] and len(takes[code])==int(ent['segments'])
        entry=dict(id=code,role=rig,alias=actor['本版代号'],term=actor['游戏资料词'],
             description=actor['造型方案'],shape=items[code]['group'] if gear else actor['归类'],
             title=items[code]['name'] if gear else actor['游戏资料词'] if ismutant else actor['本版代号'],
             type='v' if ismutant else 'g' if gear else 'p',pair=actor['配套编号'],arm=actor['配套武器'],
             source=items[code]['source'] if gear else actor['资料网址'],bones=int(ent['bones']),
             glb=ent['glb'],blend=ent['blend'],size=int(ent['glb_bytes']),sha=ent['sha256_glb'],
             count=int(ent['frames']),clips=takes[code],camera=cameras[code],follow=slides[code]['frames'])
        if gear:
            row=game.get(code,{})
            entry['controls']={k:row.get(k,'') for k in ['左键','右键','F技能','换弹方式','弹匣','备弹','弹量依据','换弹秒','切换秒','精准','无甲身伤','功能与限制','评测已知项']}
        if ismutant:
            entry['focus']=profiles['strains'][code]['ability']
            entry['sample']=DEFAULT_VIEWS[int(code[-1])-1]
        else:
            entry['focus']='Preview' if gear else 'guard'
            entry['sample']=entry['camera']['reference'] if gear else 110
        base=snapshot.base(code)
        if base!=ROOT:entry['edition']=2
        if code in snapshot.studies:entry['work']=snapshot.studies[code]['static']['work']
        img=base/('renders' if gear else 'portraits')/(code+'.webp')
        if img.is_file():
            entry['image']=str(img.relative_to(ROOT)) if mode=='project' else url(img)
        elif not args.partial:raise FileNotFoundError(img)
        full=base/'cinema'/(code+'.mp4')
        if mode=='project' and full.is_file():
            entry['film']=full.relative_to(ROOT).as_posix()
        if mode=='project' and not args.partial:assert 'film' in entry,code
        if ismutant:
            movie=base/'skills'/(code+'.mp4')
            if not movie.is_file():raise FileNotFoundError(movie)
            entry['movie']=movie.relative_to(ROOT).as_posix() if mode=='project' else url(movie)
        if mode=='mutants' or (mode=='project' and code in args.embed.split(',')):
            entry['bundle']=compressed(entry)
        book.append(entry)
    if not args.only:assert len(book)==(8 if mode=='mutants' else 295)
    return dict(mode=mode,rows=book,strains=profiles)
def page(info):
    shaders={k:(GL/k).read_text() for k in CHANNELS}
    text=(SRC/'layout.html').read_text()
    for token,file in [('STYLE','stage.css'),('SURFACES','../surfaces.js'),('RIG','rig.js'),('GL','gl.js'),('CAST','../strain.js'),('MAIN','stage.js'),('NUMBERS','numbers.js')]:
        code=(SRC/file).read_text()
        if token=='GL':
            assert code.count('/*#GLSL#*/{}')==1
            code=code.replace('/*#GLSL#*/{}',safe(shaders))
        assert '</script' not in code.lower() and '</style' not in code.lower()
        stamp='/*#'+token+'#*/'
        assert text.count(stamp)==1
        text=text.replace(stamp,code)
    assert text.count('/*#BOOK#*/')==1
    return text.replace('/*#BOOK#*/',safe(info))
def packed(dst,info,html,snapshot):
    with zipfile.ZipFile(dst,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=2) as z:
        z.writestr('Archive16/stage.html',html)
        z.writestr('Archive16/打开方法.txt',('请先完整解压，打开 stage.html。需要使用支持 WebGL 2 和 gzip 解压的浏览器。\n'
          '可按名称、编号、动作搜索。选动作后，拖动时间轴核对帧号。鼠标拖动旋转，滚轮缩放。可在详情中下载原始 GLB。\n'
          'models 中为逐件压缩的原始模型，离线打开时按需读取。未打包的 Blender 原件另见完整工程。\n'
          '三维资产、动作与画面为独立制作。记录中游戏名称仅供参考。作者未使用游戏客户端数据。\n').encode('utf-8-sig'))
        with tempfile.TemporaryDirectory(dir=dst.parent) as work:
            snapshot.export(Path(work))
            for f in sorted(Path(work).glob('*.csv')):
                z.write(f,'Archive16/catalog/'+f.name)
        for j,entry in enumerate(info['rows'],1):
            uid=entry['id']
            data=compressed(entry)
            z.writestr('Archive16/models/'+uid+'.js','globalThis.onArchiveTake("'+uid+'","'+data+'")\n')
            if j%20==0:print('PACKED_TAKES',j,uid,flush=True)
    check_zip(dst)
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--tracks',type=Path,default=CAT/'follow.json')
    ap.add_argument('--edition',type=Path)
    ap.add_argument('--arms',type=Path)
    ap.add_argument('--arm-ids',help='A comma-separated subset of replacement weapons')
    ap.add_argument('--embed',default='V008')
    ap.add_argument('--partial',action='store_true')
    ap.add_argument('--only',default='')
    for kind in ('project','mutants','portable'):ap.add_argument('--'+kind,type=Path)
    a=ap.parse_args()
    snapshot=Index(a.edition,a.arms,a.arm_ids,a.tracks)
    if not (a.project or a.mutants or a.portable):a.project=ROOT/'stage.html'
    for mode in ('project','mutants','portable'):
        dst=getattr(a,mode)
        if not dst:continue
        info=build(a,mode,snapshot);html=page(info)
        dst.parent.mkdir(exist_ok=True,parents=True)
        with tempfile.TemporaryDirectory(dir=dst.parent) as temp:
            p=Path(temp)/dst.name
            if mode=='portable':packed(p,info,html,snapshot)
            else:p.write_text(html,encoding='utf-8')
            os.replace(p,dst)
        print('STAGE',mode,len(info['rows']),dst,dst.stat().st_size,digest(dst),flush=True)
if __name__=='__main__':main()
