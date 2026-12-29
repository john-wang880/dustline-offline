"""Fit first-person camera presets to the independent 24 fps GLB performances."""
import sys, json, math
import numpy as np
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from ledger import ROOT,table
from sampler import Clip
VIEW = ROOT/'integration/dustline'
PRESETS = VIEW/'framing.json'

def at_grip(clip,i):
    mounts=[j for key,j in clip.names.items() if key.endswith(' · Weapon')]
    points=[]
    for n,skin,mat,a,tris in clip.primitives():
        if skin or not clip.nodes[n]['name'].startswith(clip.code):continue
        world=clip.world[i,n]
        if np.linalg.norm(world[:3,0])<.0001:continue
        points.append(a['POSITION']@world[:3,:3].T+world[:3,3])
    return np.vstack(points),clip.world[i,mounts]

def config(clip):
    # Pose and field of view live in the actor's local Y-up metrical space.
    # Camera looks in +Z with screen right along -X. Angles are in radians.
    uid=clip.code
    f=clip.sample('aim',.52)
    pts,grips=at_grip(clip,f)
    hand=grips[0,:3,3]
    pair=len(grips)>1
    u,v,w=hand.tolist()
    if 'throw' in clip.span:
        hip=[-.019,v+.233,.021,.256,.005,65]
        kind='throw'
    elif 'slash' in clip.span:
        kind='pair' if pair else 'blade'
        hip=[0.,v+.246,.047,.152,.0 if pair else .027,69]
        if uid=='C020':hip=[.001,v+.169,.063,.211,.051,67]
        if uid=='C032':hip=[.068,v+.334,.059,.205,.128,75]
        if uid=='C031':hip=[0.,v+.193,.038,.218,0,67]
        if uid in ('E002','E004'):hip=[0.,v+.236,.047,.17,0.,67]
    elif 'pull' in clip.span:
        kind='bow'
        hip=[-.039,v+.331,.103,.124,.043,69] if uid[0]=='B' else [-.048,v+.272,.11,.122,.035,70]
    elif pair:
        kind='dual'
        hip=[0.,v+.243,.122,.139,0.,69]
        if uid=='B036':hip=[.012,v+.18,.0,.302,.013,65]
    elif uid[0]=='B':
        kind='side'
        hip=[.04,v+.209,.247,.18,.034,62]
        if uid=='B028':hip=[.129,v+.329,.076,.098,.02,68]
    else:
        kind='long'
        hip=[.024,v+.267,min(.224,w-.15),.162,.035,66]
        if w<.30:hip[1]=max(v+.298,1.48)
        if uid in ('A023','A031','A049','A068','A074','A103'):
            kind='heavy'
            hip=[-.338,v+.321,.246,.328,.076,71]
        if uid in ('A048','A056','E005'):hip=[.038,v+.294,.124,.172,.034,69]
        if uid=='A062':hip=[.056,v+.299,.133,.211,.058,67]
        if uid in ('E009','E010'):
            kind='braced'
            hip=[-.095,v+.412,.125,.301,.128,68]
    ads=hip.copy()
    if kind in ('side','long'):
        # Measure the sight line over *all* solid surfaces in the aimed pose.
        # Ignore the shot pulse and FX that are folded for this pose.
        if 'zoom' in clip.span:pts,grips=at_grip(clip,clip.sample('zoom',.5))
        g=grips[0]
        z=hip[2]-.081
        vec=g[:3,0]
        axis=math.atan2(float(vec[0]),float(vec[2]))
        x=g[0,3]-math.tan(axis)*(g[2,3]-z)
        reach=pts[:,2]-z
        theta=.044
        headroom=.036
        y=float((pts[:,1]+np.maximum(reach,0)*math.tan(theta+headroom)).max())+.007
        ads=[x,y,z,theta,axis,53 if kind=='side' else 56]
    elif kind in ('bow','dual','heavy'):
        ads[-1]=61
        if kind=='heavy':
            ads[0]=-.319
            ads[4]=.102
            ads[3]=.296
    elif kind=='braced':
        ads=[-.154,v+.429,.126,.272,.081,64]
    if uid=='B028':
        ads=[-.073,v+.448,.047,.057,.03,59]
    load=hip.copy()
    if kind=='long' and uid not in ('A048','A056','A062','E005'):
        load=[.03,v+.255,.064,.334,.048,69]
        if w<.317:load=[hip[0],hip[1]+.045,hip[2]-.048,hip[3]+.103,.083,71]
    if kind=='side' and uid!='B028':
        load=[.022,v+.212,.079,.353,.052,68]
    def flat(a):return [round(float(x),6) for x in a]
    return dict(kind=kind,hip=flat(hip),aim=flat(ads),load=flat(load))

def camera_at(clip,profile,f):
    if 'reload' in clip.span:
        a,b=clip.span['reload']
        if a<=f<b:
            part=(f-a)/max(1,b-a-1)
            def ease(x):
                x=max(0,min(1,x))
                return x*x*(3.-2*x)
            t=ease((part-.03)/.278)*ease((.982-part)/.211)
            return [(1-t)*x+t*y for x,y in zip(profile['hip'],profile['load'])]
    return profile['hip']

def generate():
    out={}
    for p in sorted((ROOT/'playback').glob('*.glb')):
        c=Clip(p)
        out[c.code]=config(c)
        if len(out)%25==0:print('CAMERAS',len(out),c.code,flush=True)
    assert len(out)==248
    return ''.join(['{\n',',\n'.join('  "' + uid+'": '+json.dumps(row,ensure_ascii=False) for uid,row in out.items()),'\n}\n'])

if __name__=='__main__':
    value=generate()
    if '--check' in sys.argv:
        assert PRESETS.read_text()==value
    else:PRESETS.write_text(value)
    print('CAMERAS_OK 248',flush=True)
