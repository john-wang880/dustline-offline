"""Re-open one output set. Compare its clip and socket data to the prior edition."""
from pathlib import Path
import argparse
import hashlib
import json
import struct
import sys
import numpy as np

sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from sampler import Clip,tree
from ledger import ROOT
from calibration import OVERRIDES

class Turntable(Clip):
    def __init__(self,path):
        content=path.read_bytes()
        magic,version,total,n,kind=struct.unpack('<4sIII4s',content[:20])
        assert (magic,version,total,kind)==(b'glTF',2,len(content),b'JSON')
        self.doc=json.loads(content[20:20+n])
        self.blob=content[28+n:]
        self.length=self.doc['asset']['extras']['frames']
        self.nodes=self.doc['nodes']
        self.meshes=self.doc['meshes']
        self.names={o['name']:i for i,o in enumerate(self.nodes)}
        self.parents,self.order=tree(self.nodes)
        if self.length==1:
            assert not self.doc.get('animations')
            self.doc['animations']=[{'name':'Preview','channels':[]}]
        self.world=self.evaluate()

def effects(clip):
    result={}
    for i,o in enumerate(clip.nodes):
        if not o.get('extras',{}).get('动态层'):continue
        key=np.linalg.norm(clip.world[:,i,:3,:3],axis=1).max(axis=1)
        active=np.flatnonzero(key>.001)
        assert len(active)>0,(o['name'],'inactive')
        assert active[0]>0 and active[-1]+1<clip.length,(o['name'],'loop')
        result[o['name']]=int(len(active))
    return result

def textures(clip):
    signatures={}
    for image in clip.doc.get('images',[]):
        assert image['mimeType']=='image/png' and 'uri' not in image
        view=clip.doc['bufferViews'][image['bufferView']]
        start=view.get('byteOffset',0)
        png=clip.blob[start:start+view['byteLength']]
        assert png.startswith(b'\x89PNG\r\n\x1a\n')
        signatures[image['name']]=hashlib.sha256(png).hexdigest()
    return signatures

def charts(clip):
    checks={}
    for node,skin,mat,attrs,indices in clip.primitives():
        material=clip.doc['materials'][mat]
        tex=material.get('pbrMetallicRoughness',{}).get('baseColorTexture')
        if not tex:continue
        obj=clip.nodes[node]
        key=(obj['name'].split('.00')[0],material['name'].split('.00')[0])
        assert not skin and tex.get('texCoord',0)==0
        assert {'TEXCOORD_0','TEXCOORD_1','COLOR_0'}<=set(attrs)
        mesh=clip.meshes[obj['mesh']]
        assert mesh['extras']['uv0']=='Grain' and mesh['extras']['uv1']=='Panels'
        for name in ('TEXCOORD_0','TEXCOORD_1'):
            uv=attrs[name]
            assert np.isfinite(uv).all() and uv.min()>=-1e-5 and uv.max()<=1.00001
        assert not np.array_equal(attrs['TEXCOORD_0'],attrs['TEXCOORD_1'])
        assert key not in checks
        # Rest axes can change the order of triangulation in paired grips.
        # Compare complete, paired per-vertex tuples including multiplicity.
        rows=np.column_stack([attrs[k] for k in ('TEXCOORD_0','TEXCOORD_1','COLOR_0')])
        ordered=rows[np.lexsort(rows.T)]
        checks[key]=hashlib.sha256(ordered.tobytes()).hexdigest()
    return checks

def saw_hold(clip):
    """Test the two samples on either side of the held pose without any arm movement."""
    a,b=clip.span['slash']
    k=a+round(.46*(b-a-1))
    mount=clip.names['C032 主手 · Weapon']
    teeth=[i for n,i in clip.names.items() if n.startswith('C032 活动齿 ')]
    assert len(teeth)==42
    local=np.linalg.inv(clip.world[k-1:k+2,mount])[:,None]@clip.world[k-1:k+2][:,teeth]
    steps=np.diff(local[:,:,:3,3],axis=0)
    d=np.linalg.norm(steps,axis=-1)
    assert .065<d.min()<=d.max()<.074,(d.min(),d.max())
    assert np.min(np.sum(steps[0]*steps[1],axis=-1))>0
    return dict(frame=k+1,teeth=len(teeth),min_step=float(d.min()),max_step=float(d.max()))

def pose_check(uid,old,new,first):
    """Audit every unchanged pose and each affected window separately."""
    assert list(old.span)==list(new.span) and new.span==first.span
    assert new.takes==first.takes
    assert [old.nodes[i]['name'] for i in old.joints]==[new.nodes[i]['name'] for i in new.joints]
    assert np.array_equal(new.joint_mats,first.joint_mats)
    for name,i in first.names.items():
        if name in ('07 View','08 Sight'):continue
        assert np.array_equal(new.world[:,new.names[name]],first.world[:,i]),(uid,name,'foreground')
    idx=[o['name'] for o in old.nodes if o['name'].startswith(uid+' ')
         and o['name'].endswith((' · Weapon',' · Feed',' · Slide',' · Pin',' · StringA',' · StringB',' · Spare'))]
    assert idx
    aligned=[]
    strict=[]
    changed={}
    for prev,now in zip(old.takes,new.takes,strict=True):
        key=now['key']
        assert key==prev['key']
        a,b=new.span[key]
        c,d=old.span[key]
        if uid=='A113' and key in ('draw','reload'):
            assert b-a=={'draw':7,'reload':36}[key] and d-c=={'draw':13,'reload':44}[key]
            changed[key]={'old':d-c,'new':b-a}
        elif uid=='A001' and key=='reload':
            assert b-a==49 and d-c==60 and now['seconds']==2. and prev['seconds']==2.44
            changed[key]={'old':d-c,'new':b-a}
        elif uid=='C032' and key=='draw':
            assert b-a==56 and d-c==12 and now['seconds']==2.3
            changed[key]={'old':d-c,'new':b-a}
        else:assert b-a==d-c,(uid,key)
        if uid=='A093' and key=='alt':
            assert now['title']=='下挂霰弹'
            changed[key]=now['title']
        else:assert now['title']==prev['title']
        aligned.extend(np.linspace(c,d-1,b-a))
        if uid in ('A002','A012') and key=='shoot':
            rate={'A002':8.6,'A012':9.09}[uid]
            expected=[]
            for i in range(30):
                instant=round(round(.17*(b-a-1))+24*i/rate)
                if instant>=.69*(b-a-1):break
                expected.append(a+instant+1)
            channel=new.world[:,new.names[uid+' 光效 · 内焰']]
            actual=(1+np.flatnonzero(np.linalg.norm(channel[:,:3,0],axis=1)>.001)).tolist()
            assert actual==expected,(uid,expected,actual)
            changed[key]={'rate':rate,'frames':actual}
            # The cue changes recoil of the arms, never the idle or reset keys.
            strict.extend([a,a+1,b-2,b-1])
        else:strict.extend(range(a,b))
    phase=np.array(aligned)
    nearest=np.rint(phase).astype(int)
    assert len(nearest)==new.length
    old_sel=old.joints+[old.names[n] for n in idx]
    new_sel=new.joints+[new.names[n] for n in idx]
    before=old.world[nearest][:,old_sel]
    if uid=='A001':
        # Compare sampled joint positions at equal reload progress. At the
        # peak of the reach the thumb travels over 6 cm between old samples.
        w=(phase%1)[:,None,None,None]
        def blend(poses):
            a=poses[np.floor(phase).astype(int)]
            b=poses[np.ceil(phase).astype(int)]
            return (1-w)*a+w*b
        before=blend(old.world[:,old_sel])
    after=new.world[:,new_sel]
    dist=np.linalg.norm(before[:,:,:3,3]-after[:,:,:3,3],axis=-1).max(axis=-1)
    rot=np.linalg.norm(before[:,:,:3,:3]-after[:,:,:3,:3],axis=(2,3)).max(axis=-1)
    if uid=='C032':
        # Melee uses a 51 frame breathing period, rifles use 58 below.
        drift=np.abs(np.sin(2*np.pi*nearest/51)-np.sin(2*np.pi*np.arange(new.length)/51))
        dt=np.abs(phase-nearest)
        assert np.max(dist-.008*drift-.071*dt)<1e-5,(uid,'position')
        assert np.max(rot-.06*drift-.93*dt)<1e-5,(uid,'rotation')
        assert np.max(dist)<.03 and np.max(rot)<.13
        assert saw_hold(first)==saw_hold(new)
    elif uid in ('A001','A113'):
        # The authored breathing signal uses absolute time. Its phase changes
        # with a shortened take. Reload also requires fractional resampling.
        drift=np.abs(np.sin(2*np.pi*nearest/58)-np.sin(2*np.pi*np.arange(new.length)/58))
        dt=np.abs(phase-nearest)
        assert np.max(dist-.013*drift-.062*dt)<1e-5,(uid,'position')
        assert np.max(rot-.099*drift-.94*dt)<1e-5,(uid,'rotation')
        assert np.max(dist)<.025 and np.max(rot)<.262
        if uid=='A001':assert np.max(dist)<.012 and np.max(rot)<.064
    else:
        assert old.span==new.span
        assert dist[strict].max()<1e-5 and rot[strict].max()<1e-5,(uid,'unchanged frames')
        if uid in ('A002','A012'):
            assert np.max(dist)<.13 and np.max(rot)<1.31,(uid,'recoil')
    errors=np.max(np.abs(old.joint_mats[nearest]-new.joint_mats),axis=(1,2,3))
    if uid=='A001':
        strict=list(range(new.span['reload'][0]))
        assert len(strict)==55 and np.max(abs(before[:55]-after[:55]))<2e-6
        errors=np.max(np.abs(blend(old.joint_mats)-new.joint_mats),axis=(1,2,3))
    if uid not in ('A113','C032'):assert errors[strict].max()<1e-5,(uid,'skeleton')
    return dict(edits=changed,foreground_error=0,pose_samples=new.length,
                max_delta_t=float(dist.max()),max_delta_matrix=float(errors.max()),
                max_unchanged_matrix=float(errors[strict].max()) if uid not in ('A113','C032') else None)

def rifle_cues(uid,old,new):
    main=new.world[:,new.names[uid+' 光效 · 内焰']]
    shot=old.world[:,old.names[uid+' Shot']]
    def visible(mat):
        return np.flatnonzero(np.linalg.norm(mat[:,:3,0],axis=1)>.001)
    unchanged=visible(main)
    a,b=new.span['shoot']
    assert (a,b)==old.span['shoot']
    assert np.max(abs(main[a:b,:3,3]-shot[a:b,:3,3]))<2.5e-5
    result={'shoot':(unchanged+1).tolist()}
    if uid=='A051':
        name=uid+' 下挂 · 远射'
        track=new.world[:,new.names[name]]
        assert np.allclose(track,old.world[:,old.names[name]],atol=2e-6)
        lower=new.world[:,new.names[uid+' 光效 · 下挂散焰']]
        start,end=new.span['alt']
        active=visible(lower)
        assert len(active)>0 and active.min()>=start and active.max()<end
        launch=visible(track)[0]
        assert np.linalg.norm(lower[launch,:3,3]-track[launch,:3,3])<.00003
        result.update(alt=(active+1).tolist(),arc=(visible(track)+1).tolist())
        unchanged=np.union1d(unchanged,active)
    assert np.array_equal(unchanged,visible(shot))
    return result

def paired_cues(uid,old,new):
    result={}
    for side,suffix in (('右',''),('左','.001')):
        a=old.world[:,old.names[uid+' Shot'+suffix]]
        b=new.world[:,new.names[uid+' '+side+' 光效 · 碎光 · '+side]]
        def events(channel):
            return (1+np.flatnonzero(np.linalg.norm(channel[:,:3,0],axis=1)>.001)).tolist()
        assert events(a)==events(b) and events(b),(uid,side)
        assert np.max(np.abs(a[:,:3,3]-b[:,:3,3]))<.000025,(uid,side,'anchor')
        result[side]=events(b)
    assert not set(result['左']).intersection(result['右'])
    return result

def chain_gap(c):
    # The stationary links were drafted in XZ at distinct small angles.
    # Recover both endpoint positions from the exported rigid transforms.
    previous=None
    worst=0.
    for i in range(9):
        index=c.names['C021 '+('活节 %02d'%(i+1) if i<8 else '星钟')]
        tf=c.world[:,index]
        a=np.deg2rad(14.7-3.31*i)
        direction=tf[:,:3,:3]@np.array([np.cos(a),-np.sin(a),0.])
        center=tf[:,:3,3]
        start=center-direction*(.03393/2 if i<8 else .08473)
        if previous is not None:
            worst=max(worst,float(np.linalg.norm(previous-start,axis=1).max()))
        previous=center+direction*.03393/2
    assert worst<.000004,worst
    if hasattr(c,'span'):
        seams=[a for a,b in c.span.values() if a>0]
        jumps=np.linalg.norm(center[seams]-center[np.array(seams)-1],axis=1)
        assert jumps.max()<.001
    return worst

def check(root,uid):
    doc=json.loads((root/'reports'/(uid+'.json')).read_text(encoding='utf8'))
    for item in doc['files'].values():
        buf=(root/item['path']).read_bytes()
        assert len(buf)==item['bytes'] and hashlib.sha256(buf).hexdigest()==item['sha256']
    model=Turntable(root/'glb'/(uid+'.glb'))
    show=Turntable(root/'actionglb'/(uid+'.glb'))
    assert model.length==1 and show.length==48
    assert effects(show)
    for name,i in model.names.items():
        j=show.names[name]
        delta=np.max(np.abs(model.world[0,i]-show.world[[0,-1],j]))
        assert delta<2e-5,(uid,name,'loop',delta)
    for clip in (model,show):
        for i,_,_,attrs,tris in clip.primitives():
            p=attrs['POSITION']
            assert np.isfinite(p).all() and tris.min()>=0 and tris.max()<len(p)
            uv=attrs['TEXCOORD_0']
            assert np.isfinite(uv).all() and uv.min()>-1e-5 and uv.max()<1.00001
    old=Clip(ROOT/'playback'/(uid+'.glb'))
    new=Clip(root/'playback'/(uid+'.glb'))
    first=Clip(root/'foreglb'/(uid+'.glb'))
    assert effects(first)==effects(new)
    if uid in OVERRIDES:
        profile=first.doc['asset']['extras']['framing']
        assert profile==doc['foreglb']['framing']
        assert all(profile[k]==v for k,v in OVERRIDES[uid].items())
    assert textures(model)==textures(show)==textures(new)==textures(first)
    if uid in ('A002','A012','A009','A093','C035','B003','B013','C032','D001','D010','A117','B036','C002','A125','A086','C021','C025','D016','D002','A091','B010','A040','A061','A001','A051'):assert textures(model)
    maps=charts(model)
    assert maps==charts(show)==charts(new)==charts(first),(uid,'finish coordinates')
    return dict(id=uid,frames=new.length,takes=len(new.takes),joints=len(new.joints),
                **pose_check(uid,old,new,first),preview_fx=effects(show),held_fx=effects(new),
                textures=list(textures(model)),textured_surfaces=len(maps),
                **({'chain_gap_m':max(map(chain_gap,(model,show,new,first)))} if uid=='C021' else {}),
                **({'cues':paired_cues(uid,old,new)} if uid in ('A086','B013','B010','A040','A061') else {}),
                **({'cues':rifle_cues(uid,old,new)} if uid in ('A001','A051') else {}),
                **({'slash_hold':saw_hold(new)} if uid=='C032' else {}))

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,required=True)
    parser.add_argument('--ids',required=True)
    args=parser.parse_args()
    for uid in args.ids.split(','):
        print(json.dumps(check(args.out,uid),ensure_ascii=False),flush=True)
