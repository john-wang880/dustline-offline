"""Mesh drafting in XZ. +X faces forward, Y is depth, +Z is up.
All dimensions are visual proportions. The assemblies are static, solid art props.
"""
from math import sin, cos, atan2, pi, tau, sqrt, hypot, radians, ceil
from contextlib import contextmanager
from collections import defaultdict, OrderedDict
from mathutils import Vector, Matrix, Euler
import bpy
import mathutils
from finishes import material, palette_for

SCALE=.01
X=(1,0,0)
Y=(0,1,0)
Z=(0,0,1)
A=Vector
class Build:
    def __init__(self,row):
        self.row=row
        self.finish=row['finish']
        self.shape=row['shape']
        self.flags=set(row['features'].split())
        self.palette=palette_for(self.finish)
        self.parts=OrderedDict()
        self.transforms=[Matrix.Identity(4)]
        self.section="主体"
        self.hand=""
        self.index=0

class Chunk:
    def __init__(self):
        self.V=[]
        self.F=[]
        self.M=[]
        self.smooth=[]
        self.n=0

def begin(row):
    global state
    state=Build(row)
    return state

def part(label):
    state.section=label

def hand(label):
    state.hand=label

def flag(s):
    return s in state.flags

def finish():
    return state.finish

def shape():
    return state.shape

def transform(x=0,y=0,z=0,rx=0,ry=0,rz=0,s=1,sx=1,sy=1,sz=1):
    return Matrix.Translation((x,y,z)) @ Euler(tuple(map(radians,(rx,ry,rz))),'XYZ').to_matrix().to_4x4() @ Matrix.Diagonal((sx*s,sy*s,sz*s,1))

@contextmanager
def moved(*args,**kwargs):
    state.transforms.append(state.transforms[-1] @ transform(*args,**kwargs))
    try:yield
    finally:state.transforms.pop()

def at(p):
    return state.transforms[-1] @ Vector(p)

def send(verts,faces,m,sm=False):
    name=(state.hand,state.section)
    if name not in state.parts:state.parts[name]=Chunk()
    k=state.parts[name]
    mat=state.transforms[-1]
    start=len(k.V)
    k.V.extend(tuple((mat@Vector(p))*SCALE) for p in verts)
    reverse=mat.to_3x3().determinant()<0
    if reverse:
        k.F.extend(tuple(start+i for i in reversed(f)) for f in faces)
    else:
        k.F.extend(tuple(start+i for i in f) for f in faces)
    k.M.extend([m]*len(faces) if isinstance(m,str) else m)
    k.smooth.extend([sm]*len(faces) if isinstance(sm,bool) else sm)
    k.n+=1
    if len(k.F)!=len(k.M) or len(k.F)!=len(k.smooth):
        raise ValueError((name,len(k.F),len(k.M),len(k.smooth)))

def area(p):
    return sum(a[0]*b[1]-a[1]*b[0] for a,b in zip(p,[*p[1:],p[0]]))*.5

def ccw(pts):
    p=[]
    for v in pts:
        if not p or hypot(v[0]-p[-1][0],v[1]-p[-1][1])>1e-5:p.append(v)
    if p[0]==p[-1]:p.pop()
    if len(p)<3 or abs(area(p))<1e-8:raise ValueError(('degenerate',p))
    if area(p)<0:p.reverse()
    return p

def bevel_points(pts,b):
    # Bisectors are bounded by the shortest local edge to handle tapered tips.
    out=[]
    for a,(x,z),c in zip([pts[-1]]+pts[:-1],pts,pts[1:]+[pts[0]]):
        dx,dz=x-a[0],z-a[1]
        ex,ez=c[0]-x,c[1]-z
        la,lc=hypot(dx,dz),hypot(ex,ez)
        dx,dz=dx/la,dz/la
        ex,ez=ex/lc,ez/lc
        fac=max(.02,1+dx*ex+dz*ez)
        u,v=(-dz-ez)/fac,(dx+ex)/fac
        r=min(b,min(la,lc)*.39/max(.001,hypot(u,v)))
        out.append((x+u*r,z+v*r))
    return out

def slab(pts,d,m='body',y=0,b=.1,rim=None,back=None):
    """A planar outline with a real chamfer on either face."""
    p=ccw(list(pts)); n=len(p)
    if d<=0:raise ValueError(('depth',d))
    b=max(0,min(d*.38,b))
    if b>1e-4:
        q=bevel_points(p,b)
        rings=[(q,-d/2),(p,-d/2+b),(p,d/2-b),(q,d/2)]
    else:rings=[(p,-d/2),(p,d/2)]
    v=[(x,h+y,z) for poly,h in rings for x,z in poly]
    f=[tuple(range(n)),tuple(reversed(range(len(v)-n,len(v))))]
    mats=[m,back or m]
    for j in range(len(rings)-1):
        o=j*n
        for i in range(n):
            a=o+i;c=o+(i+1)%n
            f.append((a,a+n,c+n,c))
            mats.append((rim or m) if j!=1 else m)
    send(v,f,mats)

def rect(x,z,w,h,cut=0):
    a,c=x-w/2,x+w/2;l,r=z-h/2,z+h/2
    if cut>0:
        t=min(cut,w*.48,h*.48)
        return [(a+t,l),(c-t,l),(c,l+t),(c,r-t),(c-t,r),(a+t,r),(a,r-t),(a,l+t)]
    return [(a,l),(c,l),(c,r),(a,r)]

def box(x,z,w,h,d,m='body',y=0,b=.095,cut=0,angle=0,rim=None):
    if min(w,h,d)<=0:raise ValueError(('box',w,h,d))
    p=rect(x,z,w,h,cut)
    if angle:
        a=radians(angle);sn,cs=sin(a),cos(a)
        p=[(x+(u-x)*cs-(v-z)*sn,z+(u-x)*sn+(v-z)*cs) for u,v in p]
    slab(p,d,m,y,min(b,w*.35,h*.35),rim)

def panel(p,depth,y,m='plate',b=.04,rim=None):
    # Sink the reverse side of raised reliefs into the supporting material.
    seat=min(.185,abs(y)*.21,depth*4.2)
    for side in (-1,1):slab(p,depth+seat,m,(y-seat/2)*side,b,rim)

def panels(x,z,w,h,d,y,m='plate',b=.05,cut=0,angle=0):
    seat=min(.16,abs(y)*.21,d*3.5)
    for side in (-1,1):box(x,z,w,h,d+seat,m,(y-seat/2)*side,b,cut,angle)

def blade_line(a,b,w,d,m='accent',y=0,edge=.025):
    x,z=a; xx,zz=b
    r=hypot(xx-x,zz-z)
    if r<1e-5:return
    box((x+xx)/2,(z+zz)/2,r+w*.12,w,d,m,y,edge,0,atan2(zz-z,xx-x)*180/pi)

def mark(path,w,y,m='accent',d=.055):
    for a,b in zip(path,path[1:]):
        seat=min(.155,abs(y)*.21,d*3.8)
        for s in (-1,1):blade_line(a,b,w,d+seat,m,s*(y-seat/2),min(.02,w*.24))

def regular(x,z,r,n=8,phase=0,rz=None):
    return [(x+r*cos(i*tau/n+phase),z+(rz if rz else r)*sin(i*tau/n+phase)) for i in range(n)]

def basis(axis):
    t=A(axis).normalized()
    ref=A(Z) if abs(t.z)<.99 else A(Y)
    u=ref.cross(t).normalized()
    return t,u,t.cross(u).normalized()

def lathe(origin,axis,stations,m='metal',n=20,sm=True,phase=0,scale=(1,1),bands=None):
    """Closed solid of revolution. Stations are (distance,radius)."""
    t,u,v=basis(axis)
    u*=scale[0];v*=scale[1]
    base=A(origin)
    dirs=[u*cos(tau*i/n+phase)+v*sin(tau*i/n+phase) for i in range(n)]
    verts=[base+t*d+p*r for d,r in stations for p in dirs]
    end=len(verts)
    f=[tuple(reversed(range(n))),tuple(range(end-n,end))]
    mats=[m,m];smooth=[False,False]
    for j in range(len(stations)-1):
        k=j*n
        mat=bands[j] if bands else m
        for i in range(n):
            a=k+i;b=k+(i+1)%n
            f.append((a,b,b+n,a+n))
            mats.append(mat)
            smooth.append(sm and abs(stations[j][0]-stations[j+1][0])>1e-5)
    send(verts,f,mats,smooth)

def rod(a,b,r,m='metal',n=16,be=.06,r2=None,sm=True):
    axis=A(b)-A(a)
    length=axis.length
    if length<.0001:raise ValueError(('rod',a,b))
    q=r2 if r2 is not None else r
    e=min(r*.45,q*.45,be,length*.38)
    stations=[(0,r-e),(e,r),(length-e,q),(length,q-e)] if e>.001 else [(0,r),(length,q)]
    lathe(a,axis,stations,m,n,sm)

def cx(a,b,z,r,m='metal',y=0,n=20,be=.065,r2=None,sm=True):
    rod((a,y,z),(b,y,z),r,m,n,be,r2,sm)

def cy(x,z,y1,y2,r,m='metal',n=20,be=.05,r2=None,sm=True):
    rod((x,y1,z),(x,y2,z),r,m,n,be,r2,sm)

def cz(x,a,b,r,m='metal',y=0,n=20,be=.065,r2=None,sm=True):
    rod((x,y,a),(x,y,b),r,m,n,be,r2,sm)

def ring(c,axis,R,r,m='steel',n=28,k=8,scale=(1,1)):
    t,u,v=basis(axis)
    p=A(c)
    verts=[];faces=[]
    for i in range(n):
        a=tau*i/n
        loc=p+u*(cos(a)*R*scale[0])+v*(sin(a)*R*scale[1])
        rad=(u*(cos(a)/scale[0])+v*(sin(a)/scale[1])).normalized()
        for j in range(k):
            b=tau*j/k
            verts.append(loc+rad*(cos(b)*r)+t*(sin(b)*r))
            j1=i*k+j;j2=((i+1)%n)*k+j
            faces.append((j1,j2,((i+1)%n)*k+(j+1)%k,i*k+(j+1)%k))
    send(verts,faces,m,True)

def orb(x,y,z,rx,ry,rz,m='plate',n=20,k=12,sm=True):
    v=[(x,y,z-rz)]
    f=[]
    for j in range(1,k):
        a=j*pi/k-pi*.5; s=sin(a);c=cos(a)
        for i in range(n):
            b=i*tau/n
            v.append((x+rx*c*cos(b),y+ry*c*sin(b),z+rz*s))
    v.append((x,y,z+rz))
    for i in range(n):
        a,b=1+i,1+(i+1)%n
        f.append((0,b,a))
        for j in range(k-2):
            f.append((a,b,b+n,a+n));a+=n;b+=n
        f.append((a,b,len(v)-1))
    send(v,f,m,sm)

def cable(path,r,m='rubber',n=10,round_joint=True):
    for a,b in zip(path,path[1:]):rod(a,b,r,m,n,0)
    if round_joint:
        for p in path[1:-1]:orb(*p,r,r,r,m,n,6)

def screws(seq,y,r=.24,m='steel',socket=True):
    for idx,(x,z) in enumerate(seq):
        for s in (-1,1):
            cy(x,z,s*(y-.055),s*(y+.065),r,m,12,.03)
            if socket:cy(x,z,s*(y+.061),s*(y+.078),r*.48,'black',6,0,sm=False)

def vents(x,z,n,step,w,h,y,m='well',slant=0,cut=.1):
    for i in range(n):
        panels(x+i*step,z,w,h,.07,y,m,.017,cut,slant)

def make_meshes(collection,uid):
    """Create one mesh per editable assembly with a predictable local pivot."""
    output=[]
    for (h,label),k in state.parts.items():
        tag=f"{uid} {h+' ' if h else ''}{label}"
        mesh=bpy.data.meshes.new(tag)
        mesh.from_pydata(k.V,[],k.F)
        mesh.update(calc_edges=True)
        roles=list(dict.fromkeys(k.M))
        for role in roles:mesh.materials.append(material(role,state.palette))
        inds={r:i for i,r in enumerate(roles)}
        mesh.polygons.foreach_set('material_index',[inds[x] for x in k.M])
        mesh.polygons.foreach_set('use_smooth',k.smooth)
        if mesh.validate(verbose=False,clean_customdata=False):
            raise ValueError(f"Invalid mesh in {tag}")
        mesh.update()
        obj=bpy.data.objects.new(tag,mesh)
        collection.objects.link(obj)
        obj["部件"]=label
        obj["实体数"]=k.n
        obj["目录编号"]=uid
        output.append((h,obj))
    return output

