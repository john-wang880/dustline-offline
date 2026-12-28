"""Motion-aware, smooth orthographic framing from actual geometry samples."""
import numpy as np
from math import pi,cos,sin,tau
from .take import View,vec
AXES=np.array([[x,y,z] for x in (-1,0,1) for y in (-1,0,1) for z in (-1,0,1) if x or y or z],'f')
SPHERE=np.array([((1-z*z)**.5*cos(t),(1-z*z)**.5*sin(t),z) for i in range(32)
                 for t,z in [(i*2.3999632,i/16-.969)]],'f')
SUPPORT=np.concatenate([AXES,SPHERE],axis=0)

def outline(draw):
    # Keep directional extremes for each moving part. This makes a long
    # camera move cheap without removing any detail from the actual render.
    ar=draw.vertices
    lead=np.take_along_axis(ar[:,18:22],np.argmax(ar[:,14:18],axis=1)[:,None],axis=1).ravel().astype(int)
    keep=[]
    for k in np.unique(lead):
        ix=np.where(lead==k)[0]
        m=ar[ix,:3]@SUPPORT.T
        keep.append(ix[np.unique(np.argmax(m,axis=0))])
    cloud=ar[np.concatenate(keep)]
    joints=cloud[:,18:22].astype(int)
    coeff=cloud[:,14:18]
    positions=cloud[:,:3]
    chosen=np.zeros((draw.clip.length,len(cloud),3),np.float32)
    for k in range(4):
        valid=coeff[:,k]>.0000001
        ids=joints[valid,k];pts=positions[valid]
        for j in range(0,draw.clip.length,36):
            mats=draw.bank[j:j+36,ids,:3]
            chosen[j:j+36,valid]+=coeff[valid,k,None]*(np.einsum('fvij,vj->fvi',mats[:,:,:,:3],pts)+mats[:,:,:,3])
    seen=np.linalg.norm(draw.bank[:,:,:3,0],axis=-1)[:,joints[:,0]]>.00002
    return chosen,seen,joints[:,0]>=len(draw.clip.joints)
def blur(a,r):
    span=np.linspace(-1.,1.,2*r+1)
    weights=np.exp(-span*span*2.7)
    return np.convolve(np.pad(a,(r,r),mode='edge'),weights/weights.sum(),mode='valid')
def ease(a):
    p=np.clip(a,0,1)
    return p*p*(3.-2*p)
def swing(frames,start,end):
    return ease((frames-start)/(end-start))
def fill(a,w,reduce=np.max):
    mat=np.lib.stride_tricks.sliding_window_view(np.pad(a,(w,w),mode='edge'),2*w+1)
    return reduce(mat,axis=1)
def angles(clip):
    ids=clip.code
    t=np.arange(clip.length)
    x=t/max(1,t[-1])
    yaw=np.full(len(x),-.82)
    pitch=.206+.036*np.sin(2*pi*x)
    if ids[0]=='V':
        side={'V001':-.47,'V002':.39,'V003':.52,'V004':.41,'V005':-.38,'V006':-.31,'V007':.285,'V008':-.51}[ids]
        yaw=np.arctan(side)+.196*np.sin(2.74*pi*x)
        pitch=.145+.093*(.5+.5*np.sin(3*tau*x))
        for key,dx,dy in [('whirl',-.96,.217),('howl',1.145,.165),('snare',1.21,.223),
                ('fade',.736,.12),('gate',.237,.28),('block',-.871,.213),('ward',.061,.54),
                ('evolve',-.617,.21),('switch',-1.085,.215),('beam',-1.59,.17)]:
            if key not in clip.span:continue
            a,b=clip.span[key]
            k=swing(t,a-10,a+11)*(1-swing(t,b-10,b+11))
            yaw=yaw+(np.arctan(dx)-yaw)*k
            pitch=pitch+(np.arctan(dy)-pitch)*k
    elif ids[0]=='P':
        yaw=.52*np.cos(1.62*pi*x)+.265*np.sin(4*pi*x)-.028
        pitch=.118+.091*np.sin(tau*x)**2
    elif ids.startswith('D'):
        yaw=-.58-1.025*swing(x,.18,.61)+.65*swing(x,.773,.995)
        pitch=.128+.12*np.sin(pi*x)
    else:
        bow='pull' in clip.span
        melee='slash' in clip.span
        if melee:
            yaw=(-.48+.31*np.cos(1.5*pi*x)) if ids!='C035' else -.18-.36*np.sin(pi*x)
            pitch=.198+.116*np.sin(tau*x)
        elif bow:
            yaw=-.7-.266*np.sin(pi*x)
            pitch=.087+.107*np.cos(1.75*pi*x)
        else:
            # A broad profile at the magazine change shows both hands.
            yaw=-.85-.341*np.sin(.869*pi*x)-.11*x
            pitch=.123+.183*np.sin(pi*x)
            if ids in ('B036','B039','E007'):yaw*=.636
    return yaw,pitch
def plan(draw,ratio,pad=1.142):
    c=draw.clip
    pts,valid,hard=outline(draw)
    yaw,pitch=angles(c)
    y=np.sin(yaw);z=np.cos(yaw)
    a=np.cos(pitch);b=np.sin(pitch)
    right=np.stack([z,y*0,-y],axis=1)
    up=np.stack([-b*y,a,-b*z],axis=1)
    dirs=np.stack([y*a,b,z*a],axis=1)
    screen=np.einsum('fnk,fjk->fnj',pts,np.stack([right,up],axis=1))
    isgear=c.code[0] in 'ABCDE'
    if isgear and not c.code.startswith('D'):
        depth=.006 if 'slash' in c.span and c.code=='C025' else .018 if c.code=='C038' else .87 if 'slash' in c.span else .953
        valid&=(pts[:,:,1]>(draw.waypoints['Hips'][:,1]*depth)[:,None])|hard[None,:]
    bbox=np.where(valid[:,:,None],screen,np.nan)
    lo,hi=np.nanmin(bbox,axis=1),np.nanmax(bbox,axis=1)
    trail=7 if isgear else 9
    x=blur((fill(lo[:,0],trail,np.min)+fill(hi[:,0],trail))/2,trail)
    y=blur((fill(lo[:,1],trail,np.min)+fill(hi[:,1],trail))/2,trail)
    span=np.maximum.reduce([(hi[:,0]-x)/ratio,(x-lo[:,0])/ratio,hi[:,1]-y,y-lo[:,1]])
    stretch=2*span
    # Retain room to breathe around feet and weapon tips. Look ahead before
    # a large jump or a thrown projectile leaves the hand.
    margin=pad if not isgear else 1.129
    window=13 if not isgear else 9
    size=blur(fill(stretch,window),window)*margin
    size=np.maximum(size,stretch*1.082)
    if not isgear:
        base=np.median(size[:84])
        size=np.maximum(size,base*.936)
    projected=np.maximum((hi[:,1]-y)/size,(y-lo[:,1])/size)
    assert float(np.max(projected))<.48 and float(np.min(size))>.15,c.code
    anchors=x[:,None]*right+y[:,None]*up
    return [View(vec(d),vec(v),float(h)) for d,v,h in zip(dirs,anchors,size)]

