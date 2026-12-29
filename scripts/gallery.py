"""Generate the self-contained search UI, with optional local 3D data.

There are no runtime packages, analytics calls, services or external fonts.
--single makes a single file with all cover images.
--packed makes a ZIP of the same site plus compressed model data, for file://.
By default the project index uses relative paths to renders/, library/, studio/, complete/ and glb/.
"""
import argparse
from base64 import b64encode
import gzip
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import urlsplit
import zipfile
import struct
from edition_index import chosen,source as local_folder
from ledger import ROOT, read_rows, table, addresses, parents, synonyms, evidence, original, CHAPTERS, filename


def url(s):
    u = urlsplit(s)
    if u.scheme not in {'http', 'https'} or not u.hostname:
        raise ValueError(s)
    return s


def upgrade(item,folder,entry):
    key=item['id']
    src=entry['files']['glb']
    with (folder/src['path']).open('rb') as f:
        magic,v,size,n,kind=struct.unpack('<4sIII4s',f.read(20))
        assert magic==b'glTF' and v==2 and size==src['bytes'] and kind==b'JSON'
        gltf=json.loads(f.read(n))
    raw=entry['static']
    parts=sum('mesh' in node for node in gltf['nodes'])
    indices=sum(gltf['accessors'][p['indices']]['count'] for mesh in gltf['meshes'] for p in mesh['primitives'])
    assert parts==len(gltf['meshes'])==raw['meshes'] and indices==raw['triangles']*3,key
    assert gltf['asset']['extras']['id']==key and item['name']==entry['name']
    item.update(edition=2,fileRoot=folder.relative_to(ROOT).as_posix()+'/',studio=key+'.blend',
                design='精修版 · '+raw['work'],work=raw['work'],parts=parts,triangles=indices//3,
                vertices=raw['vertices'],materials=len(gltf['materials']),sha256=src['sha256'],
                bytes=src['bytes'],effectObjects=entry['fx']['effects'],moving=entry['fx']['moving'],
                plate='初版 '+item['plate'])


def model_data(item):
    raw=(ROOT/item.get('fileRoot','')/'glb'/(item['id']+'.glb')).read_bytes()
    if hashlib.sha256(raw).hexdigest()!=item['sha256']:
        raise ValueError('GLB checksum mismatch '+item['id'])
    return enc(gzip.compress(raw,compresslevel=6,mtime=0))


def catalog(arms=None,studies=None):
    rows = read_rows()
    numbers = addresses(rows)
    counts = {r['id']:r for r in table('components.csv')}
    checks = {r['id']:r for r in table('glb.csv')}
    if set(counts) != set(numbers) or set(counts) != set(checks):
        raise ValueError('Mismatched audit tables')
    mapping={x['模型编号']:x for x in table('mapping.csv')}
    if set(mapping)!=set(numbers):raise ValueError('Mismatched mapping')
    items = []
    for r in rows:
        key = r['id']
        if not re.fullmatch('[A-Z][0-9]{3}',key):
            raise ValueError(key)
        c,b = counts[key], checks[key]
        if r['name'] != b['name'] or any(c[k] != b[k] for k in ['parts','name','triangles','materials']):
            raise ValueError('Stale audit '+key)
        item={k:r[k] for k in ('id','name','group','slot','period','note','evidence','finish','shape')}
        match=mapping[key]
        if match['模型名称']!=r['name']:raise ValueError('Stale mapping '+key)
        item['design']=match['本版模型的外观']
        item['gameName']=match['游戏名称或资料用语']
        item['plate']=match['大图']+' · '+match['行']+' 排 '+match['列']+' 列'
        item['source']=url(r['source'])
        item['aliases']=synonyms(r)
        item['parents']=parents(r)
        item['chapter'], item['page'] = numbers[key]
        item['studio'] = filename(r)
        item['sha256'] = b['sha256']
        item['bytes'] = int(b['bytes'])
        item.update({k:int(c[k]) for k in ('parts','triangles','materials','vertices')})
        if (ref:=evidence(r)):
            url(ref['url'])
            item['proof']={k:ref[k] for k in ('date','evidence','term','title','url')}
        if (parent:=original(r)):
            item['base'] = {k:parent[k] for k in ('date','title','url')}
        if studies and key in studies:upgrade(item,arms,studies[key])
        items.append(item)
    return sorted(items, key=lambda r:(r['chapter'],r['id']))


def enc(data):
    return b64encode(data).decode('ascii')


def page(rows, mode, source,partial=False,edition=None,embed=False):
    from rules import build
    from atlas import FX_HIGHLIGHTS
    from profiles import get as mutation_data
    from ballistics import annotations
    game=build()
    game['references']=annotations()
    game['mutation']=mutation_data()
    game['gold']=json.loads((ROOT/'catalog/gold.json').read_text())
    game['opponents']={k:'data:image/webp;base64,'+enc(((edition or ROOT)/'portraits'/(k+'.webp')).read_bytes())
                       for k in game['mutation']['strains']}
    fx_by_id={r['编号']:r for r in table('fx.csv')}
    motion={};fxpics={};fxnames={}
    pics={};embedded={}
    for item in rows:
        key=item['id']
        base=ROOT/item.get('fileRoot','')
        updated=base!=ROOT
        if mode=='single' and embed and updated:embedded[key]=model_data(item)
        fx=base/('flashes' if updated else 'effects')/(key+'.webp')
        if fx.exists():
            fxpics[key]=str(fx.relative_to(ROOT)) if mode=='project' else 'data:image/webp;base64,'+enc(fx.read_bytes())
            fxnames[key]=item.get('work',fx_by_id[key]['特效名称'])
        elif not partial:raise ValueError('Missing effect '+key)
        video=base/'motion'/(key+'.mp4')
        if video.exists():
            if mode=='project':motion[key]=str(video.relative_to(ROOT))
            elif mode=='packed':motion[key]='motion/'+video.name
            elif key in FX_HIGHLIGHTS or updated and embed:motion[key]='data:video/mp4;base64,'+enc(video.read_bytes())
        elif not partial:raise ValueError('Missing movie '+key)
        path=(base/'renders' if updated else source)/(key+'.webp')
        with path.open('rb') as f:
            head=f.read(12)
            if head[:4]!=b'RIFF' or head[-4:]!=b'WEBP':
                raise ValueError(str(path))
        if mode=='project' and updated:pics[key]=path.relative_to(ROOT).as_posix()
        if mode!='project':
            pics[key]='data:image/webp;base64,'+enc(path.read_bytes())
    tracks=[r['道具编号'] for r in table('equipped.csv')] if mode=='project' else []
    if mode=='project':
        assert len(set(tracks))==248 and set(tracks)<={item['id'] for item in rows}
        if not partial:assert (ROOT/'stage.html').is_file()
    data=dict(mode=mode, tracks=tracks, embedded=embedded, rows=rows, groups=CHAPTERS, pics=pics, effects=fxpics, effectNames=fxnames, movies=motion, game=game)
    base=ROOT/'web'
    html=(base/'catalog.html').read_text('utf-8')
    html=html.replace('<!--LAB_UI-->',(base/'lab.html').read_text('utf-8'))
    for token,file in [('LAB_CSS','lab.css'),('STRAIN','strain.js'),('GOLD','gold.js'),('ENGINE','mechanics.js'),('LAB','lab.js'),('CSS','catalog.css'),('SURFACES','surfaces.js'),('VIEWER','viewer.js'),('DUO','compare.js'),('LEDGER','ledger.js'),('APP','catalog.js')]:
        marker='/*#'+token+'#*/'
        body=(base/file).read_text('utf-8')
        if html.count(marker)!=1 or '</script' in body.lower() or '</style' in body.lower():
            raise ValueError(file)
        html=html.replace(marker,body)
    payload=json.dumps(data,ensure_ascii=False,separators=(',',':')).replace('<',r'\u003c')
    if html.count('/*#DATA#*/')!=1:raise ValueError('Bad data slot')
    return html.replace('/*#DATA#*/',payload)


def pack(target,html,items):
    with zipfile.ZipFile(target, 'w', compression=zipfile.ZIP_DEFLATED, compresslevel=3) as z:
        def put(name,text):
            z.writestr('Archive16/'+name,text)
        put('index.html',html)
        put('打开方法.txt',
            '先解压整个文件夹，再用较新的 Chrome、Edge、Firefox 或 Safari 打开 index.html。\n'
            '点击详情中的「对照」可同步查看两件道具。可离线查看 3D 或下载单件 GLB。models 文件夹中是压缩过的原始 GLB 数据。\n'
            '武器试用提供模式、装填、瞄准、技能和目标参数。点击播放查看 motion 文件夹中的 Blender 动画。\n'
            '页面不会自动访问外部网络。历史资料链接需联网查看。\n')
        for item in items:
            key=item['id']
            movie=ROOT/item.get('fileRoot','')/'motion'/(key+'.mp4')
            if movie.exists():put('motion/'+movie.name,movie.read_bytes())
            data=model_data(item)
            put('models/'+key+'.js',f'globalThis.receiveArchiveModel("{key}","{data}")\n')


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--source',type=Path,default=ROOT/'renders')
    ap.add_argument('--index',type=Path)
    ap.add_argument('--single',type=Path)
    ap.add_argument('--packed',type=Path)
    ap.add_argument('--edition',type=Path)
    ap.add_argument('--arms',type=Path)
    ap.add_argument('--arm-ids',help='Comma-separated study IDs')
    ap.add_argument('--embed-updates',action='store_true',help='Include compressed models and all updated movies in --single')
    ap.add_argument('--partial',action='store_true',help='Local test while some animations are not ready yet')
    args=ap.parse_args()
    if not any((args.index,args.single,args.packed)):
        args.index=ROOT/'index.html'
    args.arms=local_folder(args.arms)
    args.edition=local_folder(args.edition)
    studies=chosen(args.arms,args.arm_ids,verify=True)
    rows=catalog(args.arms,studies)
    assert sum(int(r.get('edition')==2) for r in rows)==len(studies)
    for mode,target in (('project',args.index),('single',args.single),('packed',args.packed)):
        if not target:continue
        target.parent.mkdir(parents=True,exist_ok=True)
        html=page(rows,mode,args.source,args.partial,args.edition,args.embed_updates)
        if mode=='packed':
            pack(target,html,rows)
        else:
            target.write_text(html,encoding='utf-8')
        print('BUILT',mode,len(rows),target,target.stat().st_size,flush=True)


if __name__=='__main__':main()
