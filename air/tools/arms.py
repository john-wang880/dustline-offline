"""Compile the project's vertex banks, joint takes and combat landmarks into
little-endian Stage3D buffers. No editor, network or game engine is required.
python air/tools/arms.py path/to/data
"""
from pathlib import Path
from PIL import Image
from strike import overhead
from linked import joined
from pose_pages import PoseTable
import argparse, json, struct, sys, re, zlib
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/"tools"))
from first_person import Library, decompress, encode

ARM = ROOT/"armory"
lib = Library(ARM)
# 38 deformers fit in baseline Stage3D's 128 vertex constant registers.
bones = list(range(7,26))+list(range(27,46))
mapping = np.zeros(47,dtype=int)
mapping[bones] = np.arange(len(bones))*3
mapping[26],mapping[46] = mapping[10],mapping[30]

def rows(filename):
    out={}
    for line in Path(filename).read_text(encoding="utf-8").splitlines():
        if re.match(r'^\s*"[A-Z]\d{3}"\s*:',line):
            name,data = line.strip().rstrip(",").split(":",1)
            out[json.loads(name)] = json.loads(data)
    return out

def marks():
    text=(ROOT/"action_marks.gd").read_text()
    timings=json.loads(re.sub(r",\s*]","]",text.split("const _TIMES = ",1)[1].split("const _PULL",1)[0]))
    guns={k:timings[int(n)] for k,n in re.findall(r'"([AB]\d+)":\[\d+,(\d+),',text.split('const _GUN = {')[1].split("}")[0])}
    cuts={k:list(map(float,v.split(','))) for k,v in re.findall(r'"(\w+)":Vector4\(([^)]+)\)',text)}
    close={k:float(v) for k,v in re.findall(r'"(\w+)":([\d.]+)',text.split("const _CLOSE = {")[1].split('}')[0])}
    mount={k:[float(x),float(y)] for k,x,y in re.findall(r'"(\w+)": return Vector2\(([\d.]+),([\d.]+)\)',(ROOT/"secondary_action.gd").read_text())}
    curves={k:[float(x),float(y)] for k,x,y in re.findall(r'"(\w+)":Vector2\(([\d.]+),([\d.]+)\)',(ROOT/"mounted_motion.gd").read_text())}
    return guns,cuts,close,mount,curves

tips={}
for row in (ROOT/"action_marks.gd").read_text().split("const _GUN = {")[1].split("}")[0].splitlines():
    if not "Vector3" in row:continue
    name=row.split('"')[1]
    values=json.loads(re.sub(r'Vector3\(([^)]+)\)',r'[\1]',row.split(":",1)[1].rstrip(',')))
    tips[name]=[(49,values[3])]+([(values[4],values[6])] if len(values)>4 else [])
table=rows(ARM/"tables.gd")
timing=rows(ARM/"timing.gd")
guns,cuts,close,mount,curves=marks()

class Source:
    def __init__(self,name):
        self.f=(ARM/(name+".dlm")).open("rb")
        magic,n=struct.unpack('<4sI',self.f.read(8))
        assert magic==b'DLM3'
        self.book=json.loads(self.f.read(n))
        self.base=8+n
    def get(self,key):
        pos,length,n,info=self.book[key]
        self.f.seek(self.base+pos)
        return info,decompress(self.f.read(length),n)

motion=Source("fp_motion")
extra=Source("fp_detail")

def matrix(t,q,s=1.):
    q=q/np.linalg.norm(q,axis=1)[:,None]
    x,y,z,w=q.T
    r=np.array([[1-2*(y*y+z*z),2*(x*y-w*z),2*(x*z+w*y)],
                [2*(x*y+w*z),1-2*(x*x+z*z),2*(y*z-w*x)],
                [2*(x*z-w*y),2*(y*z+w*x),1-2*(x*x+y*y)]]).transpose(2,0,1)
    m=np.broadcast_to(np.eye(4),(max(len(t),len(q),1 if np.isscalar(s) else len(s)),4,4)).copy()
    m[:,:3,:3]=r*(s if np.isscalar(s) else s[:,None,:])
    m[:,:3,3]=t
    return m

def geometry(raw,n,ni,off=0):
    f=np.frombuffer(raw,'<f4',n*12,off)
    xyz=f[:3*n].reshape(-1,3)
    normal=f[3*n:6*n].reshape(-1,3)
    paint=f[6*n:10*n].reshape(-1,4)
    uv=f[10*n:].reshape(-1,2)
    ix=np.frombuffer(raw,'<u4',ni,off+n*48)
    return xyz,normal,paint,uv,ix

def vertex(src,indices,skin=None):
    xyz,norm,paint,uv,_=src
    # Remove unused ranges without dropping the discontinuities on the bevels.
    vi,idx=np.unique(indices,return_inverse=True)
    assert 0<len(vi)<65536 and len(indices)%3==0
    # Interleave native floats with normalized byte colours, avoiding AVM2 loops.
    stride=13 if skin is not None else 8
    v=np.zeros((len(vi),stride),'<f4')
    v[:,:3]=xyz[vi]
    v[:,3:6]=norm[vi]
    b=v.view('u1')
    b[:,24:28]=np.rint(np.clip(paint[vi],0,1)*255)
    b[:,28:30]=np.rint(np.clip(uv[vi],0,1)*255)
    if skin is not None:
        joints,weights=skin
        j,w=joints[vi],weights[vi]
        assert not np.any((j>46)&(w>0)) and np.allclose(w.sum(1),1,atol=.001)
        v[:,8:12]=mapping[np.clip(j,0,46)]
        b[:,48:52]=np.rint(w*255)
        b[:,48]+=np.array(255-b[:,48:52].sum(1),dtype='u1')
        assert np.all(b[:,48:52].sum(1)==255)
    return struct.pack("<II",len(v),len(indices))+v.tobytes()+idx.astype('<u2').tobytes()

def skeleton(rig,region):
    meta,raw=lib.read(rig)
    rows=np.array(meta["rest"])
    local=matrix(rows[:,:3],rows[:,3:7])
    for i,parent in enumerate(lib.body["parents"]):
        if parent>=0:local[i]=local[parent]@local[i]
    n,ni=meta["n"],meta["ix"]
    first,count,start,length=region
    src=geometry(raw,n,ni)
    p=48*n+4*ni
    j=np.frombuffer(raw,'<i4',4*n,p).reshape(-1,4)
    w=np.frombuffer(raw,'<f4',4*n,p+16*n).reshape(-1,4)
    ix=src[-1][start:start+length]
    assert ix.min()==first and ix.max()<first+count
    return np.linalg.inv(local[bones]),vertex(src,ix,(j,w))

def smooth(a,b,x):
    u=np.clip((x-a)/(b-a),0,1)
    return u*u*(3-2*u)

def blade_roll(key,record,part,clip,n):
    # Resting edge faces the light. Retract the twist before the attack.
    shape=record['form']
    angle={"hatchet":48,"kukri":42,"chopper":42,"kris":40,"shovel":42,
           "fang":-40,"scythe":48,"sabre":46,"pick":45,"pry":43,"point":38,
           "sword":42,"antler":-40,"sickle":-42,"knife":42}.get(shape,0)
    left=part.startswith('l')
    angle=({"C002":(-56,0),"C038":(43,0),"B036":(0,38),"E007":(34,0),
            "E008":(34,0)}.get(key,(angle,-angle) if key[0]=='C' and key not in ('C007','C033') else (0,0)))[left]
    if not angle:return np.eye(4)
    a=np.ones(n)*np.deg2rad(angle)
    for kind in ('slash','power','alt','link'):
        if kind in clip:
            start,end=clip[kind]
            u=np.linspace(0.,1.,end-start+1)
            a[start:end+1]*=1.-smooth(0,.22,u)+smooth(.8,1,u)
    out=np.broadcast_to(np.eye(4),(n,4,4)).copy()
    out[:,1,1]=out[:,2,2]=np.cos(a)
    out[:,1,2]=-np.sin(a)
    out[:,2,1]=np.sin(a)
    return out

def spec_for(key):
    item=table[key]
    if key[0]=='E':
        sword=key=="E007"
        item=dict(name=item[0],form=item[1],family="英雄",gold=True,hero=True,alt="",ability="",
                  paint=0xffbd45,action="重击",desc="英雄专用",stats=dict(
                      damage=980 if sword else 690,strong=2240 if sword else 1270,
                      reach=3.62 if sword else 3.12,wind=.34 if sword else .226,period=.49 if sword else .32))
    item=dict(item,id=key,t=timing.get(key,[.32,-12,7,5,.17,.62,0,0]),cut=cuts.get(key,[.5,.48,.5,.48]))
    stock=item["alt"]=="butt"
    item['mount']=mount.get(key,[.47,.84] if stock else [.23,.53])
    item['curve']=curves.get(key,[.46 if stock else .23,.12])
    item['point']=close.get(key,.5)
    item['reach']=2.20 if key=='A064' else {'butt':2.21,'saber':3.12,'fang':2.68}.get(item['alt'],2.54)
    if key in guns:item["shots"]=guns[key]
    return item

def clearance(key,n,record,mats):
    """Move the complete arm and every keyed blade fitting together. A close
    wind-up can otherwise put the wrist across the foreground near plane."""
    if key[0] not in "CE":return
    dual=record['stats'].get("style")=="pair" or key in ("C005","C007","C033","E004")
    if dual:return
    if key in ("C032","C021"):return
    w=np.ones(n)
    load=np.zeros(n)
    push=np.zeros(n)
    carry=np.zeros(n)
    for name in ("slash","power"):
        if name not in record["clips"]:continue
        a,b=record["clips"][name]
        u=np.linspace(0,1,b-a+1)
        w[a:b+1]=1-smooth(.02,.44,u)+smooth(.73,1,u)
        load[a:b+1]=smooth(0,.21,u)*(1-smooth(.28,.47,u))
        push[a:b+1]=smooth(.33,.49,u)*(1-smooth(.54,.79,u))
        carry[a:b+1]=smooth(.5,.67,u)*(1-smooth(.74,.98,u))
    # Positive Z rotation tilts the point inward. Keep the forearm behind
    # the grip, with separate controls for the shoulder and palm.
    if key=="C002":
        angle=1.13*w-.40*load+.50*push
        pitch=-.39*w-.46*load+.29*push
        delta=np.array([.325*w+.38*load+.119*push, .022*w-.163*load+.012*push,
                        -.02*w-.295*load-.045*push]).T
    else:
        angle=.26*w-.23*load+.14*push
        pitch=-.045*w
        delta=np.array([.064*w+.105*load+.015*push,.005*w-.035*load,-.007*w-.035*load]).T
    origin=mats[39][:,:3,3]
    x=np.zeros(n)
    for i,m in enumerate(mats):
        if i<1 or 20<=i<39: continue
        if i>=39 and record["sections"][i-39][1]==2:continue
        factor=.18 if i<4 else 1.
        a=angle*factor*.5;b=pitch*factor*.5
        r=matrix(np.zeros((n,3)),np.stack([x,x,np.sin(a),np.cos(a)],1))
        r=matrix(np.zeros((n,3)),np.stack([np.sin(b),x,x,np.cos(b)],1))@r
        r[:,:3,3]=origin+delta-(r[:,:3,:3]@origin[:,:,None])[:,:,0]
        mats[i]=r@m

# Keyed appearances are separate from selectable weapons. Include the
# shooter's live part tracks with each, not a frozen showroom model.
forms=Source("efh")
SHAPES={
    "C035":(1,4,5,6,7,8,9), "A117":(2,10,11,12,13,14,15), "A097":(3,),
    "A118":(16,17,18), "B036":(19,20,21), "A121":(22,23,24), "C038":(25,26,27),
}

def mesh_parts(info,raw):
    offset=0
    parts={}
    for part,nv,ni in info['parts']:
        parts[part]=geometry(raw,nv,ni,offset)
        offset+=48*nv+4*ni
    if offset!=len(raw): raise ValueError("mesh length")
    return parts

def selection(key,look,model,stock,part,start,count):
    # Animated slide and wing ranges are omitted from the fixed receiver.
    # Additional glow or rank pieces belong to the final static segment.
    end=start+count
    if end==len(stock[part][-1]):
        end=len(model[part][-1])
    if end>len(model[part][-1]) or start>=end:
        raise ValueError((key,look,part,start,end))
    return vertex(model[part],model[part][-1][start:end])

def shell_pose(record,mats,model):
    """Keep only the parts still moving with the shell after the spoon drops.
    A throw uses real flight while the mesh on the wrist follows the authored
    take. Cache indices and a pivot, not duplicate vertices or matrices."""
    begin,end=record['clips']['throw']
    at=begin+round(.595*(end-begin))
    later=at+6
    moving=[]
    extent=[]
    for slot,raw in enumerate(model):
        nv=struct.unpack_from('<I',raw)[0]
        pts=np.frombuffer(raw,'<f4',nv*8,8).reshape(-1,8)[:,:3]
        frames=mats[39+slot]
        a=frames[later]
        if abs(np.linalg.det(a[:3,:3]))<.001:continue
        if np.mean(pts,axis=0)@a[2,:3]+a[2,3]>=-1.1:continue
        moving.append(slot)
        b=frames[at]
        if abs(np.linalg.det(b[:3,:3]))>.1:
            extent.append(pts@b[:3,:3].T+b[:3,3])
    points=np.concatenate(extent)
    center=.5*(points.min(axis=0)+points.max(axis=0))
    size=np.linalg.norm(points-center,axis=1).max()
    assert .038<size<.16 and -.57<center[2]<-.18,(record['id'],size,center)
    return dict(at=at,parts=moving,pivot=np.round(center,6).tolist(),scale=round(.089/size,5))


def device(key,bind,record,graph,tracks,meta,look=None):
    n=meta["frames"]
    def track(offset,size):
        if offset<0:return tracks[-1-offset:-1-offset+size][None,:]
        return tracks[offset:offset+size*n].reshape(-1,size)
    world=[]
    limb=[]
    for i,(parent,t,q,s) in enumerate(graph["joints"]):
        local=matrix(track(t,3),track(q,4),track(s,3) if i>=47 else 1.)
        world.append(world[parent]@local if parent>=0 else local)
        limb.append(1 if i==7 else 2 if i==27 else limb[parent] if parent>=0 else 0)
    eye,scope=graph["cameras"]
    view=np.linalg.inv(world[eye[0]])
    aim=np.linalg.inv(world[scope[0]])@world[eye[0]]
    record['clips']={c['key']:[c['start']-1,c['end']-1] for c in meta["clips"]}
    def full(m):return np.broadcast_to(m,(n,4,4))
    mats=[full(aim)]
    for idx,i in enumerate(bones):mats.append(full(view@world[i]@bind[idx]))
    parts=mesh_parts(*lib.read(key))
    linked=look in (1,7,8,9)
    upgraded=mesh_parts(*forms.get("H%03d"%look)) if look and look!=3 else parts
    record['rig']=meta['rig']
    sections=[]
    model=[]
    roll={}
    for part,node,start,count in graph['parts']:
        desc=lib.frames[key][part[0]]
        seat=np.eye(4)
        seat[:3,:]=np.array(desc['frame']).reshape(4,3).T
        roll[node]=blade_roll(key,record,part,record['clips'],n)
        m=world[node]@roll[node]@seat
        if not linked:
            model.append(selection(key,look,upgraded,parts,part,start,count))
        mats.append(full(view@m))
        sections.append([0,limb[node]])
    hold=meta.get('primed') if look==3 else meta.get('focused') if look in (2,13,14,15) else None
    for slot,(code,node,style) in enumerate(graph['extras'],start=len(graph['parts'])):
        if style in (1,2):continue # Gameplay draws contact FX on its own clock.
        info,raw=extra.get(code)
        geo=geometry(raw,info[0],info[1])
        model.append(vertex(geo,geo[-1]))
        w=world[node] if node>=0 else np.eye(4)
        parent=graph["joints"][node][0]
        if hold and slot in hold['mounts']:
            # Latch panels in their local parent frame after activation.
            # Bolts, slides and the rest of the arms remain fully animated.
            ready=hold["frame"]-1
            opened=full(w).copy()
            local=matrix(track(graph["joints"][node][1],3),track(graph["joints"][node][2],4))
            anchor=full(local)[ready]
            opened[:]=world[parent]@anchor
            start=record['clips']['skill' if look==3 else 'zoom'][0]
            opened[start:ready]=full(w)[start:ready]
            w=opened
        if parent in roll and np.ndim(roll[parent])==3 and abs(np.linalg.det(world[parent][:,:3,:3])).min()>.0001:
            w=world[parent]@roll[parent]@np.linalg.inv(world[parent])@w
        mats.append(full(view@w))
        sections.append([style,limb[node] if node>=0 else 0])
    if linked:
        geo=upgraded['r_body']
        mats=joined(mats,bind,record,geo,parts['r_body'])
        model=[vertex(geo,geo[-1])]
        sections=[[0,1]]
    record["sections"]=sections
    record["frames"]=n
    clearance(key,n,record,mats)
    overhead(key,record,mats,bind)
    if key.startswith('D'):
        record['shell']=shell_pose(record,mats,model)
    record['dual']=record['stats'].get('sight')=='dual'
    lights=[e for e in graph["extras"] if e[2]==1]
    fps=np.zeros((n,8))
    fps[:,0]=track(eye[1],1)[:,0]
    fps[:,1]=track(scope[1],1)[:,0]
    for j,(node,tip) in enumerate(tips.get(key,[])):
        fps[:,2+3*j:5+3*j]=(view@world[node]@np.array(tip+[1.]))[:,:3]
    # View delta, 38 skin constants and each keyed socket in row-major order.
    data=np.column_stack((fps,np.stack(mats,axis=1)[:,:,:3,:].reshape(n,-1)))
    assert np.isfinite(data).all()
    return np.round(data,5).astype('<f4').tobytes()+b''.join(model)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output',type=Path)
    parser.add_argument('ids',nargs='*')
    args=parser.parse_args()
    args.output.mkdir(parents=True,exist_ok=True)
    grain=np.asarray(Image.open(ROOT/"surfaces/grain.png").convert("RGBA"))
    (args.output/"finish.dat").write_bytes(zlib.compress(grain[:512,:,[2,1,0,3]].tobytes(),6))
    manifest=dict(banks=[],weapons={},rigs={},forms={})
    banks=[]
    poses=PoseTable()
    def pack(raw):
        block=zlib.compress(raw,6)
        if not banks or len(banks[-1])+len(block)>27_000_000:
            banks.append(bytearray())
            manifest["banks"].append("kit%d.bin"%(len(banks)-1))
        loc=[len(banks)-1,len(banks[-1]),len(block)]
        banks[-1].extend(block)
        return loc
    cache={}
    keys=args.ids or sorted(motion.book)
    for key in keys:
        meta,raw=motion.get(key)
        p=4+struct.unpack('<I',raw[:4])[0]
        graph=json.loads(raw[4:p])
        tracks=np.frombuffer(raw,'<f4',offset=p).astype('f8')
        rig=meta['rig']
        if rig not in cache:
            cache[rig],mesh=skeleton(rig,graph['arms'])
            manifest['rigs'][rig]=pack(mesh)
        rec=spec_for(key)
        raw=device(key,cache[rig],rec,graph,tracks,meta)
        rec["block"]=pack(poses.encode(rec,raw))
        manifest["weapons"][key]=rec
        for alt in SHAPES.get(key,()):
            variant=spec_for(key)
            raw=device(key,cache[rig],variant,graph,tracks,meta,alt)
            manifest["forms"]["H%03d"%alt]=dict(base=key,sections=variant["sections"],
                block=pack(poses.encode(variant,raw)))
        if len(manifest["weapons"])%20==0:print(key,sum(map(len,banks)),flush=True)
    manifest["poses"]=[pack(block) for block in poses.blocks()]
    print("poses",len(poses.ids),"of",poses.count)
    for file,data in zip(manifest["banks"],banks):
        (args.output/file).write_bytes(data)
    (args.output/"kit.json").write_bytes(encode(manifest))
    print(len(keys),"items",len(cache),"hands",sum(map(len,banks)),"bytes")
if __name__=="__main__": main()
