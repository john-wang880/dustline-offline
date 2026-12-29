"""Compare reload framing from exported meshes. Stage separate foreground files on request.

The solver only changes the load preset. It scores both views at nine points of
the reload and checks both hands separately. The CSV measures frustum inclusion,
not final pixels. Check overlap with the gloves in a render before publishing.
"""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import sys
import numpy as np

sys.dont_write_bytecode=True
HERE=Path(__file__).resolve().parent
sys.path[:0]=[str(HERE),str(HERE.parent)]
from calibration import OVERRIDES
from ledger import ROOT
from sampler import Clip
import foreglb as front

TIMES=(.25,.32,.36,.43,.5,.61,.68,.724,.80)
VIEWS=('hip','aim')

def read(path):
    return json.loads(path.read_text(encoding='utf-8'))

def dump(path,doc):
    if path.is_symlink():raise ValueError(path)
    path.write_text(json.dumps(doc,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def source(uid,edition):
    report=edition/'reports'/(uid+'.json')
    if report.is_file():
        data=read(report)
        if data['id']!=uid:raise ValueError(uid)
        if 'playback' in data['files']:
            return edition,data
    return ROOT,None

def checked(root,doc,uid,key):
    ext='glb' if key=='playback' else 'blend'
    path=root/key/(uid+'.'+ext)
    if doc is not None:
        expected=doc['files'][key]['sha256']
    else:
        expected=front.SCENES[uid]['sha256_'+ext]
    if digest(path)!=expected:raise ValueError(f'{uid} source changed {key}')
    return path

def geometry(c,frames):
    """Samples per side, not per material, to keep decorative trim from dominating."""
    moving={}
    rigid={}
    for i,node in enumerate(c.nodes):
        if 'mesh' not in node or 'skin' in node or node.get('extras',{}).get('动态层'):continue
        feed=False
        j=i
        while j>=0 and not c.nodes[j]['name'].endswith(' · Weapon'):
            if c.nodes[j]['name'].endswith(' · Feed'):feed=True
            j=c.parents[j]
        if j<0:continue
        part=c.nodes[j]['name'].split(' ')[1]
        tris=c.meshes[node['mesh']]['primitives']
        pts=np.concatenate([c.read(p['attributes']['POSITION']) for p in tris])
        world=c.world[frames,i]
        if np.linalg.norm(world[:,:3,0],axis=1).max()<.001:continue
        pts=pts[::max(1,len(pts)//384)]
        cloud=pts@world[:,:3,:3].transpose(0,2,1)+world[:,None,:3,3]
        (moving if feed else rigid).setdefault(part,[]).append(cloud)
    def stack(groups):
        blocks=[]
        for _,parts in sorted(groups.items()):
            block=np.concatenate(parts,axis=1)
            samples=np.linspace(0,block.shape[1]-1,192,dtype=int)
            blocks.append(block[:,samples])
        return np.stack(blocks) if blocks else None
    return stack(moving),stack(rigid)

def ramps(c,frames):
    """Use the actual foreground timing, including both transition ramps."""
    saved=front.PROFILES[c.code]
    try:
        front.PROFILES[c.code]={'hip':[0.]*6,'load':[1.]*6}
        return front.lenses(c,'hip')[frames,0]
    finally:
        front.PROFILES[c.code]=saved

def project(points,tr):
    # The packed camera is Ry(pi + yaw) Rx(-pitch), forward along local -Z.
    p,yaw=np.moveaxis(tr[...,3:5],-1,0)
    sy,cy,sp,cp=np.sin(yaw),np.cos(yaw),np.sin(p),np.cos(p)
    dir=np.stack((sy*cp,-sp,cy*cp),axis=-1)
    right=np.stack((-cy,np.zeros_like(cy),sy),axis=-1)
    up=np.cross(right,dir)
    basis=np.stack((right,up,dir),axis=-1)
    q=points[None,None]-tr[:,:,None,:,None,:3]
    local=q@basis[:,:,None]
    x,y,z=np.moveaxis(local,-1,0)
    scale=np.tan(np.deg2rad(tr[...,5])*.5)[:,:,None,:,None]
    h=scale*np.maximum(z,.048)
    u,v=x/(h*(16/9)),y/h
    inside=(z>.048)&(abs(u)<=1)&(abs(v)<=1)
    inclusion=inside.mean(axis=-1)
    central=np.maximum(1.-np.maximum(np.abs(u),np.abs(v)),0.).mean(axis=(-1,-2,-3,-4))
    return inclusion,central

def score(target,body,profile,lenses,ramp):
    base=np.asarray([profile[k] for k in VIEWS],float)
    w=ramp[None,None,:,None]
    track=base[None,:,None,:]*(1-w)+lenses[:,None,None,:]*w
    focus,center=project(target,track)
    tool,whole=project(body,track)
    axes=(1,2,3)
    return (focus.mean(axis=axes)*.38+focus.min(axis=axes)*.20+tool.mean(axis=axes)*.23+
            tool.min(axis=axes)*.05+center*.09+whole*.05),focus,tool

def candidates(old):
    base=old['load']
    yield base
    # Bound translations to the space between the sleeves. Wider offsets can
    # show the open end of an arm in the close-up, even with a perfect score.
    for x,dy,z,yaw in ((.012,.005,.071,.022),(-.012,.043,.076,.031),
                       (-.025,.041,.046,.017),(.011,.021,.097,.019),
                       (.019,.007,.036,.033)):
        for fov in (68.,73.,76.):
            for pitch in (.58,.672,.758,.831,.885,.952):
                yield [x,round(base[1]+dy,6),z,pitch,yaw,fov]

def find(c,profile,locked):
    frames=np.asarray([c.sample('reload',x) for x in TIMES])
    ramp=ramps(c,frames)
    feed,body=geometry(c,frames)
    if body is None or (feed is None and len(body)==1):return None
    target=body if feed is None else feed
    choices=list(candidates(profile)) if locked is None else [profile['load'],locked]
    lenses=np.array(choices,float)
    cost=[]
    for a in range(0,len(lenses),16):
        value,_,_=score(target,body,profile,lenses[a:a+16],ramp)
        cost.extend(value)
    # Prefer an existing framing if a different angle offers little benefit.
    gain=np.array(cost)-.018*np.abs(lenses[:,3]-lenses[0,3])-.001*np.maximum(0.,lenses[:,5]-69)
    choice=1 if locked is not None else gain.argmax()
    if locked is None and gain[choice]<gain[0]+.052:choice=0
    picked=lenses[[0,choice]]
    _,focus,tool=score(target,body,profile,picked,ramp)
    fields=[]
    for j,name in enumerate(VIEWS):
        for idx,frame in enumerate(frames):
            fields.append([c.code,name,int(frame+1),'Feed' if feed is not None else 'Weapon',
                           *[round(float(x),5) for x in (
                               *focus[:,j,:,idx].mean(axis=-1),*focus[:,j,:,idx].min(axis=-1),
                               *tool[:,j,:,idx].mean(axis=-1))]])
    return {**profile,'load':picked[1].tolist()},fields

def verify(c,path,profile):
    near=Clip(path)
    assert near.code==c.code and near.takes==c.takes
    assert near.doc['asset']['extras']['framing']==profile
    cams=set(front.SLOTS.values())
    for name,i in near.names.items():
        if name in cams:continue
        diff=np.max(np.abs(near.world[:,i]-c.world[:,c.names[name]]))
        if diff>2e-5:raise ValueError(f'{c.code} transfer difference in {name}')
    first,last=c.span['reload']
    for slot,name in front.SLOTS.items():
        j=near.names[name]
        mat=near.world[:,j]
        off=np.r_[0:first,last:near.length]
        if not np.allclose(mat[off],mat[0],atol=1e-6):raise ValueError(name)
        if not np.allclose(mat[0,:3,3],profile[slot][:3],atol=1e-6):raise ValueError(slot)

def stage(out,root,data,c,profile):
    """Write a foreground-only overlay and update hashes of the two new files."""
    from edition_arms.output import foreground,foreglb
    from edition_arms.calibration import OVERRIDES as active
    uid=c.code
    original_report=data
    if data is None:
        data={'id':uid,'edition':1,'held':{'segments':c.takes},'files':{}}
    original=active.get(uid)
    active[uid]=profile
    try:
        for key,src,method,ext in [('foreground','equipped',foreground,'blend'),
                                    ('foreglb','playback',foreglb,'glb')]:
            dest=out/key/(uid+'.'+ext)
            if dest.is_symlink() or dest.resolve().parent!=out/key:raise ValueError(dest)
            dest.parent.mkdir(parents=True,exist_ok=True)
            source=checked(root,original_report,uid,src)
            data[key]=method(uid,source,dest)
            data['files'][key]={'path':dest.relative_to(out).as_posix(),'bytes':dest.stat().st_size,
                                'sha256':digest(dest)}
            if key=='foreglb':verify(c,dest,profile)
    finally:
        if original is None:active.pop(uid)
        else:active[uid]=original
    (out/'reports').mkdir(exist_ok=True)
    dump(out/'reports'/(uid+'.json'),data)

def run(args):
    out=args.out.resolve()
    edition=args.edition.resolve()
    if out in (ROOT,edition) or out in ROOT.parents or out in edition.parents:
        raise ValueError('Choose a separate overlay directory')
    if args.stage and 'bpy' not in sys.modules:
        raise RuntimeError('--stage requires Blender')
    ids=args.ids.split(',') if args.ids else sorted(front.PROFILES)
    if args.stage and not args.ids:raise ValueError('List the IDs to stage')
    if set(ids)-set(front.PROFILES):raise ValueError(set(ids)-set(front.PROFILES))
    for name in ('reports','foreground','foreglb','framing.json','comparison.csv'):
        if (out/name).is_symlink():raise ValueError(out/name)
    out.mkdir(parents=True,exist_ok=True)
    profiles={}
    with (out/'comparison.csv').open('w',encoding='utf-8-sig',newline='') as fd:
        output=csv.writer(fd)
        output.writerow(['id','view','frame','target','before','after','worst_before','worst_after',
                         'body_before','body_after'])
        for uid in ids:
            root,data=source(uid,edition)
            c=Clip(checked(root,data,uid,'playback'))
            if 'reload' not in c.span:continue
            old=(data or {}).get('foreglb',{}).get('framing',front.PROFILES[uid])
            result=find(c,old,OVERRIDES.get(uid,{}).get('load'))
            if result is None:continue
            profile,rows=result
            output.writerows(rows)
            assert all(profile[k]==old[k] for k in VIEWS)
            if profile['load']!=old['load']:
                profiles[uid]=profile
                if args.stage:stage(out,root,data,c,profile)
    dump(out/'framing.json',profiles)
    print('Reframed',len(profiles),','.join(profiles))

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,required=True)
    parser.add_argument('--edition',type=Path,default=ROOT/'editions/02/arms')
    parser.add_argument('--ids')
    parser.add_argument('--stage',action='store_true')
    run(parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else None))
