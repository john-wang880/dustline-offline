"""Derive close-up glTF 2.0 clips from Archive 16 full-body takes.

The mesh and material blobs for heads, boots, coats and kit are omitted.
The four arm meshes, the entire 55-joint skeleton, all FX and all motion
samples are kept. No extension is required for playback of the cameras.
"""
import argparse,copy,csv,hashlib,json,math,os,struct,sys,tempfile
from pathlib import Path
import numpy as np
from ledger import ROOT,table
from distribute import digest
from sampler import Clip
from dustline.framing import PRESETS

PROFILES=json.loads(PRESETS.read_text())
SCENES={r['id']:r for r in table('performances.csv') if r['group']=='持械'}
GEAR={r['道具编号']:r for r in table('equipped.csv')}
assert len(SCENES)==248 and set(SCENES)==set(PROFILES)==set(GEAR)
SLOTS={'hip':'07 View','aim':'08 Sight'}


def subset(entries,used):
    lut={old:i for i,old in enumerate(sorted(used))}
    return [entries[key] for key in lut],lut


class Payload:
    """Keep only referenced data. Deduplicate accessors when byte-identical."""
    def __init__(self):
        self.blob=bytearray()
        self.views=[]
        self.keys={}
        self.refs=[]
        self.by_value={}

    def add_data(self,view,src):
        header={k:v for k,v in view.items() if k not in ('buffer','byteOffset','byteLength')}
        key=(tuple(sorted(header.items())),hashlib.sha256(src).digest())
        if key in self.keys:return self.keys[key]
        n=len(self.views)
        self.keys[key]=n
        self.views.append(dict(header,buffer=0,byteOffset=len(self.blob),byteLength=len(src)))
        self.blob.extend(src)
        self.blob.extend(b'\0'*(-len(self.blob)%4))
        return n

    def attribute(self,info):
        key=json.dumps(info,sort_keys=True,separators=(',',':'))
        if key not in self.by_value:
            self.by_value[key]=len(self.refs)
            self.refs.append(info)
        return self.by_value[key]

    def track(self,values,size):
        raw=np.asarray(values,dtype='<f4')
        assert raw.shape==(len(values),size)
        idx=self.add_data({},raw.tobytes())
        return self.attribute(dict(bufferView=idx,componentType=5126,type='VEC'+str(size),count=len(raw)))

    def compact(self,doc,src):
        refs=[]
        def record(addr,keys):
            for k in keys:
                if k in addr:refs.append((addr,k))
        for mesh in doc['meshes']:
            for prim in mesh['primitives']:
                assert not prim.get('targets')
                record(prim,['indices'])
                record(prim['attributes'],list(prim['attributes']))
        for skin in doc['skins']:record(skin,['inverseBindMatrices'])
        for anim in doc['animations']:
            for sampler in anim['samplers']:record(sampler,['input','output'])
        relink={}
        for old in sorted({o[key] for o,key in refs}):
            entry=doc['accessors'][old].copy()
            view=doc['bufferViews'][entry['bufferView']]
            start=view.get('byteOffset',0)
            entry['bufferView']=self.add_data(view,src[start:start+view['byteLength']])
            relink[old]=self.attribute(entry)
        for data,key in refs:data[key]=relink[data[key]]
        doc['accessors']=self.refs
        doc['bufferViews']=self.views

    def save(self,path,doc):
        doc['buffers']=[{'byteLength':len(self.blob)}]
        meta=json.dumps(doc,ensure_ascii=False,allow_nan=False,separators=(',',':')).encode()
        meta+=b' '*(-len(meta)%4)
        with path.open('wb') as fd:
            fd.write(struct.pack('<4sIII4s',b'glTF',2,len(meta)+len(self.blob)+28,len(meta),b'JSON'))
            fd.write(meta)
            fd.write(struct.pack('<I4s',len(self.blob),b'BIN\0'))
            fd.write(self.blob)


def foreground(clip):
    doc=copy.deepcopy(clip.doc)
    uid=clip.code
    scene=doc['scenes'][0]
    scene['name']=uid+' · 主观动作'
    scene['extras']['镜头']='07 View / 08 Sight'
    doc['asset']['generator']='Archive 16 / Arms, based on '+doc['asset']['generator']
    doc['asset']['extras']['foreground']=True
    doc['asset']['extras']['source_sha256']=SCENES[uid]['sha256_glb']
    hidden={i for i,o in enumerate(clip.nodes) if 'skin' in o and o['name'][5:7] not in {'04','05'}}
    assert len(hidden)>=12 and not any(clip.nodes[i].get('children') for i in hidden)
    keep=set(range(len(clip.nodes)))-hidden
    doc['nodes'],lut=subset(doc['nodes'],keep)
    scene['nodes']=[lut[i] for i in scene['nodes'] if i in keep]
    doc['meshes'],meshes=subset(doc['meshes'],{o['mesh'] for o in doc['nodes'] if 'mesh' in o})
    for item in doc['nodes']:
        if 'children' in item:
            item['children']=[lut[child] for child in item['children'] if child in keep]
            if not item['children']:del item['children']
        if 'mesh' in item:item['mesh']=meshes[item['mesh']]
    for skin in doc['skins']:
        if 'skeleton' in skin:skin['skeleton']=lut[skin['skeleton']]
        skin['joints']=[lut[j] for j in skin['joints']]
    for anim in doc['animations']:
        for ch in anim['channels']:
            target=ch['target']
            target['node']=lut[target['node']]
    parts=[prim for m in doc['meshes'] for prim in m['primitives']]
    doc['materials'],materials=subset(doc['materials'],{p['material'] for p in parts})
    for part in parts:part['material']=materials[part['material']]
    used=sorted({ext for m in doc['materials'] for ext in m.get('extensions',{})})
    assert set(used)<=set(doc.get('extensionsUsed',[]))
    if used:doc['extensionsUsed']=used
    else:doc.pop('extensionsUsed',None)
    return doc,lut


def lenses(clip,slot):
    """True camera angles; include the native 24 fps zoom as per-frame metadata."""
    profile=PROFILES[clip.code]
    track=np.broadcast_to(np.array(profile[slot],float),(clip.length,6)).copy()
    if 'reload' in clip.span:
        start,end=clip.span['reload']
        u=np.linspace(0.,1.,end-start)
        def ramp(f):
            x=np.clip(f,0,1)
            return x*x*(3.-2.*x)
        k=(ramp((u-.03)/.278)*ramp((.982-u)/.211))[:,None]
        track[start:end]=(1-k)*track[start:end]+k*profile['load']
    return track


def attach(clip,doc,blob):
    doc['cameras']=[]
    for slot,name in SLOTS.items():
        tr=lenses(clip,slot)
        x,y,z,pitch,yaw,fov=tr.T
        a=(np.pi+yaw)*.5
        b=-pitch*.5
        rot=np.column_stack((np.cos(a)*np.sin(b),np.sin(a)*np.cos(b),
                             -np.sin(a)*np.sin(b),np.cos(a)*np.cos(b)))
        p=dict(aspectRatio=16/9,yfov=math.radians(fov[0]),znear=.048,zfar=65.)
        extra={'slot':slot,'fps':24}
        if 'reload' in clip.span and np.ptp(fov)>1e-8:
            start,end=clip.span['reload']
            extra.update(firstFrame=start+1,verticalFovDegrees=fov[start:end].round(6).tolist())
        cam=dict(type='perspective',name=name,perspective=p,extras=extra)
        idx=len(doc['nodes'])
        doc['scenes'][0]['nodes'].append(idx)
        doc['nodes'].append(dict(name=name,camera=len(doc['cameras']),
                             translation=tr[0,:3].tolist(),rotation=rot[0].tolist()))
        doc['cameras'].append(cam)
        # Constant take channels are kept for deterministic seeks between takes.
        for anim in doc['animations']:
            a,b=clip.span[anim['name']]
            stamps=anim['samplers'][0]['input']
            assert doc['accessors'][stamps]['count']==b-a
            for path,size,values in [('rotation',4,rot),('translation',3,tr[:,:3])]:
                index=blob.track(values[a:b],size)
                sampler=dict(input=stamps,output=index,interpolation='LINEAR')
                anim['channels'].append(dict(sampler=len(anim['samplers']),target=dict(node=idx,path=path)))
                anim['samplers'].append(sampler)

def check(source,path,lut):
    prop=Clip(path)
    assert source.code==prop.code and source.span==prop.span
    assert np.array_equal(source.joint_mats,prop.joint_mats)
    assert np.array_equal(source.world[:,list(lut)],prop.world[:,list(lut.values())])
    assert len(prop.joints)==len(source.joints)
    assert len([x for x in prop.nodes if 'skin' in x])==4
    assert not any('skin' in o and o['name'][5:7] not in {'04','05'} for o in prop.nodes)
    assert len(prop.doc['animations'])==len(source.doc['animations'])
    for before,after in zip(source.doc['animations'],prop.doc['animations']):
        assert before['name']==after['name']
        assert len(after['channels'])==len(before['channels'])+4
        for u,v in zip(before['channels'],after['channels']):
            assert lut[u['target']['node']]==v['target']['node'] and u['target']['path']==v['target']['path']
            a=before['samplers'][u['sampler']]
            b=after['samplers'][v['sampler']]
            for key in ('input','output'):
                assert np.array_equal(source.read(a[key]),prop.read(b[key]))
    src=[entry for entry in source.primitives() if entry[0] in lut]
    ready=list(prop.primitives())
    assert len(src)==len(ready)
    triangles=0
    for (i,skin,mat,points,faces),(j,is_skin,index,attrs,tris) in zip(src,ready):
        assert lut[i]==j and skin==is_skin
        assert source.materials[mat]==prop.materials[index]
        assert points.keys()==attrs.keys() and np.array_equal(faces,tris)
        assert all(np.array_equal(points[key],attrs[key]) for key in attrs)
        triangles+=len(tris)//3
    worst=0.
    for slot,name in SLOTS.items():
        id=prop.names[name]
        w=prop.world[:,id]
        camera=prop.doc['cameras'][prop.nodes[id]['camera']]
        assert camera['name']==name
        f=lenses(source,slot)
        x,y,z,b,a,degrees=f.T
        direction=np.stack([np.cos(b)*np.sin(a),-np.sin(b),np.cos(b)*np.cos(a)],axis=-1)
        right=np.stack([-np.cos(a),np.zeros_like(a),np.sin(a)],axis=-1)
        assert camera['extras']['slot']==slot
        cooked=np.full(len(f),math.degrees(camera['perspective']['yfov']))
        if 'firstFrame' in camera['extras']:
            start,end=source.span['reload']
            assert camera['extras']['firstFrame']==start+1
            cooked[start:end]=camera['extras']['verticalFovDegrees']
        worst=max(worst,float(np.max(np.abs(w[:,:3,3]-f[:,:3]))),
                  float(np.max(np.abs(w[:,:3,0]-right))),
                  float(np.max(np.abs(w[:,:3,2]+direction))),
                  float(np.max(np.abs(cooked-degrees))))
    assert worst<1e-6
    return dict(id=prop.code,name=GEAR[prop.code]['名称'],rig=SCENES[prop.code]['rig'],
                frames=prop.length,takes=len(prop.takes),joints=len(prop.joints),
                meshes=len(prop.meshes),triangles=triangles,camera_frames=2*prop.length,
                camera_error=f'{worst:.9g}',pose_delta=0,
                path='foreglb/'+path.name,bytes=path.stat().st_size,sha256=digest(path),
                source_bytes=source.path.stat().st_size,source_sha256=SCENES[prop.code]['sha256_glb'])


def build(uid,out,verify=False):
    source=ROOT/SCENES[uid]['glb']
    assert digest(source)==SCENES[uid]['sha256_glb']
    clip=Clip(source)
    doc,lut=foreground(clip)
    target=out/(uid+'.glb')
    assert source.resolve()!=target.resolve()
    if verify:
        return check(clip,target,lut)
    payload=Payload()
    payload.compact(doc,clip.blob)
    attach(clip,doc,payload)
    with tempfile.TemporaryDirectory(dir=out) as temp:
        path=Path(temp)/target.name
        payload.save(path,doc)
        report=check(clip,path,lut)
        assert report['source_bytes']>report['bytes']
        os.replace(path,target)
    return report


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path,required=True)
    p.add_argument('--report',type=Path)
    p.add_argument('--only')
    p.add_argument('--verify',action='store_true')
    args=p.parse_args()
    out=args.out.resolve()
    assert not out.is_relative_to(ROOT/'playback')
    out.mkdir(parents=True,exist_ok=True)
    codes=args.only.split(',') if args.only else sorted(SCENES)
    assert set(codes)<=set(SCENES) and len(set(codes))==len(codes)
    rows=[]
    for i,uid in enumerate(codes,1):
        r=build(uid,out,args.verify)
        if len(codes)<30 or i%12==0:print('FOREGLB',i,uid,r['bytes'],r['source_bytes'],flush=True)
        rows.append(r)
    if args.report:
        with args.report.open('w',encoding='utf-8-sig',newline='') as f:
            writer=csv.DictWriter(f,fieldnames=rows[0].keys(),lineterminator='\n')
            writer.writeheader()
            writer.writerows(rows)
    print('FOREGLB_OK',len(rows),'models',sum(r['frames'] for r in rows),'frames',
          sum(r['takes'] for r in rows),'takes',sum(r['bytes'] for r in rows),'bytes from',
          sum(r['source_bytes'] for r in rows),'peak',max(float(r['camera_error']) for r in rows),flush=True)


if __name__=='__main__':main()
