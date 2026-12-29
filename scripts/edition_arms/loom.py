"""Drawing and timing helpers for the second set of original display props."""
from math import pi, tau, radians, sin, cos, sqrt, atan2
from dataclasses import dataclass
from mathutils import Matrix, Vector as V
from random import Random

import geometry as g
from geometry import (moved, box, slab, panel, panels, cx, cy, cz, rod, ring, orb,
                      X, Y, Z, part, regular)
from cast.binding import active, HUES

ZERO=(0.,0.,0.)
BOTH=(-1,1)

def sat(t):
    return min(1.,max(0.,t))

def ramp(t,a,b):
    k=sat((t-a)/(b-a))
    return k*k*(3.-2.*k)

def pulse(t,a,b,c,d):
    return ramp(t,a,b)*ramp(t,d,c)

@dataclass(frozen=True)
class Beat:
    t: float         # Time in Blender frames relative to the nearest cue.
    charge: float    # Sustained opening or windup.
    hit: float       # Contact or brightest instant.
    glow: float      # Longer response, including decay.
    spin: float      # Cumulative rotary offset in revolutions.
    mode: str
    phase: float
    display: bool=False

def display():
    return [Beat(i-17, pulse(i,3,15,21,39),pulse(i,14,17,18,25),
                 pulse(i,9,16,20,37),ramp(i,5,39),'show',(i-1)/47,True)
            for i in range(1,49)]

def performance(m,book,samples):
    """Derive signals from each take separately, so transitions never leak."""
    beats=[]
    for take in book.takes:
        seq=samples[take.start-1:take.end]
        flashes=[s.flashes.get(m.side,0.) for s in seq]
        special=take.key in ('skill','alt','zoom','power','slash','link')
        strengths=[max(f,s.event if special else 0.) for f,s in zip(flashes,seq)]
        peaks=[i for i,v in enumerate(strengths)
               if v>0 and (i==0 or strengths[i-1]<v)
               and (i+1==len(seq) or strengths[i+1]<=v)]
        if special and not peaks:
            peaks=[int(.61*take.ticks)]
        for j,(s,amp) in enumerate(zip(seq,strengths)):
            u=j/max(take.ticks,1)
            edge=pulse(u,0,.11,.87,1)
            if peaks:
                k=min(peaks,key=lambda i:abs(i-j))
                t=(j-k)*(1.85 if len(peaks)>1 else 1.28)
                hit=sat(amp)
                charge=max(hit,pulse(t,-10,-1,1,13))
                glow=max(hit,pulse(t,-6,0,2,10))
                if special:
                    charge=max(charge,edge)
                    glow=max(glow,hit)
                spin=sum(ramp(j,i-5,i+8) for i in peaks)
                spin*=ramp(u,1,.77)
            else:
                t,hit,glow,spin=-30,0.,0.,0.
                charge=(.42 if take.key=='reload' else .14 if take.key=='draw' else 0.)*edge
            beats.append(Beat(t,charge*edge,hit*edge,glow*edge,spin,take.key,u))
    assert len(beats)==book.end
    return beats

@dataclass
class Track:
    pivot: tuple
    pose: object
    socket: str
    effect: bool

class Design:
    def __init__(self,uid,include_fx):
        self.uid=uid
        self.fx=include_fx
        self.mounts=active(uid)
        self.mount=self.mounts[0]
        self.patterns={}
        self.tip=self.mount.matrix.inverted()@self.mount.tip
        self.tracks={}
        self.palette=g.state.palette=g.state.palette.copy()
        row=HUES[uid]
        self.palette.update({'glow_'+tag:(row[key],.035,.19)
                           for tag,key in zip('abc',('主色','辅色','高光'))})
        self.palette.update({'shadow':('0b111a',.26,.57),'foil':('f0d69c',.89,.24),
                             'quartz':('dffbff',.25,.18),'ink':('14202c',.35,.42)})
    def colors(self,**entries):
        self.palette.update(entries)
    def keep(self,*names):
        keys=list(g.state.parts)
        assert set(names)<={k for h,k in keys}
        for k in keys:
            if k[1] not in names:del g.state.parts[k]
        if self.mount.shape in ('ak','rpk') and '前护木' in names:
            # The classic fore-end includes a tiny stamp on its old stock.
            cut_where('前护木',lambda v:v[0]<-.09)
    def layer(self,name,pivot=None,pose=None,socket='Weapon',effect=False):
        assert name not in self.tracks
        part(name)
        self.tracks[name]=Track(pivot,pose,socket,effect)
    def flash(self,name,pose,pivot=None):
        self.layer('光效 · '+name,tuple(self.tip) if pivot is None else pivot,pose,effect=True)

def cut_where(name,omit):
    """Remove complete loose islands from an inherited assembly."""
    chunk=g.state.parts['',name]
    kept=[i for i,v in enumerate(chunk.V) if not omit(v)]
    lut={j:i for i,j in enumerate(kept)}
    faces,mats,smooth=[],[],[]
    for f,m,s in zip(chunk.F,chunk.M,chunk.smooth):
        if f[0] in lut:
            faces.append(tuple(lut[k] for k in f))
            mats.append(m)
            smooth.append(s)
        else:
            assert all(k not in lut for k in f)
    chunk.V=[chunk.V[i] for i in kept]
    chunk.F,chunk.M,chunk.smooth=faces,mats,smooth

def motion(move=ZERO,rx=0.,ry=0.,rz=0.,scale=1.):
    return g.transform(*move,rx=rx,ry=ry,rz=rz),scale

def smooth(points,sub=4):
    v=[V(p) for p in points]
    out=[]
    for i in range(len(v)-1):
        a,b,c,d=v[max(0,i-1)],v[i],v[i+1],v[min(len(v)-1,i+2)]
        for j in range(sub):
            t=j/sub
            out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*(b-c)+d-a)*t**3))
    return out+[v[-1]]

def sweep(points,size,m='trim',n=8,facets=False,ratio=1.,normal=Y):
    """Closed tube along a centreline with parallel-transported tangent frames."""
    q=[V(p) for p in points]
    verts=[]
    u=V(normal)
    for i,pt in enumerate(q):
        tangent=(q[min(i+1,len(q)-1)]-q[max(0,i-1)]).normalized()
        u-=tangent*u.dot(tangent)
        if u.length<.0001:u=tangent.orthogonal()
        u.normalize()
        v=tangent.cross(u)
        r=size[i] if isinstance(size,(list,tuple)) else size
        for j in range(n):
            a=tau*j/n
            verts.append(pt+u*(r*ratio*cos(a))+v*(r*sin(a)))
    fs=[tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))]
    sides=[m,m]
    for i in range(len(q)-1):
        for j in range(n):
            a=i*n+j
            b=i*n+(j+1)%n
            fs.append((a,b,b+n,a+n))
            sides.append(facets[j%len(facets)] if isinstance(facets,tuple) else m)
    g.send(verts,fs,sides,[False]*2+[not facets]*(len(fs)-2))

def curve(points,r,m='trim',n=7,sub=4):
    sweep(smooth(points,sub),r,m,n)

def streak(points,r,m='glow_b',n=6,ratio=1.,power=.68):
    sweep(points,[.025+r*max(0,sin(i*pi/(len(points)-1)))**power
                  for i in range(len(points))],m,n,ratio=ratio)

def leaf(rows,m='plate',edge='trim',shade=None):
    """Ridged lacquer fillet. Each row gives x,y,z, half-width, relief."""
    centres=[V(r[:3]) for r in rows]
    verts=[]
    for i,pt in enumerate(centres):
        tangent=centres[min(i+1,len(centres)-1)]-centres[max(0,i-1)]
        across=tangent.cross(V(Y)).normalized()
        w,h=rows[i][-2:]
        for j,k in ((0,1),(.78,.39),(1,0),(.73,-.47),(0,-1),(-.74,-.59),(-1,0),(-.77,.31)):
            verts.append(pt+across*(w*j)+V(Y)*(h*k))
    fs=[tuple(reversed(range(8))),tuple(range(len(verts)-8,len(verts)))]
    mat=[edge,edge]
    for i in range(len(centres)-1):
        for j in range(8):
            a=i*8+j
            b=i*8+(j+1)%8
            fs.append((a,b,b+8,a+8))
            mat.append((m,edge,edge,shade or m,m,edge,edge,shade or m)[j])
    g.send(verts,fs,mat)

def dial(x,y,z,r1,r2,start,end,thick,m='trim',n=15):
    """Annular sector with capped ends, turned on Y."""
    points=[]
    for j in range(n+1):
        a=radians(start+(end-start)*j/n)
        for r in (r1,r2):
            points.append((x+r*cos(a),z+r*sin(a)))
    slab(points[1::2]+points[0::2][::-1],thick,m,y,min(.049,thick*.21,(r2-r1)*.22))

def tick(x,y,z,r,length,width,angle,m='foil',d=.12):
    with moved(x,y,z,ry=-angle):
        box(r,0,length,width,d,m,b=.029,cut=.04)

def gem(x,y,z,r,m='light',n=8,depth=.39):
    g.lathe((x,y,z),Y,[(-r*depth,.6*r),(0,r),(.19*r*depth,.98*r),(r*depth,.52*r)],
            m,n,False,pi/n)

def socket(x,y,z,r):
    cy(x,z,y-r*.4,y,r,'metal',12,r*.17)
    cy(x,z,y-.05*r,y+.031*r,.49*r,'shadow',6,.01,sm=False)

def shard(a,b,width,m,bright,shade,n=5):
    p,q=V(a),V(b)
    sweep((p,p.lerp(q,.26),p.lerp(q,.58),q),[width*.14,width,width*.83,width*.023],
          m,n,(m,bright,m,shade,m,bright),.77)

def fork(points,depth=1,seed=9,amp=.82):
    """Branching stroke in 3D. Fixed seeds keep every sample reproducible."""
    rng=Random(seed)
    tips=[V(p) for p in points]
    for _ in range(depth):
        out=[]
        for p,q in zip(tips,tips[1:]):
            delta=(q-p).normalized()
            normal=V((rng.uniform(-1,1),rng.uniform(-1,1),rng.uniform(-1,1)))
            normal-=delta*delta.dot(normal)
            out.extend((p,p.lerp(q,rng.uniform(.37,.63))+normal*amp))
        tips=out+[tips[-1]]
        amp*=.54
    return tips
