"""Lofted, sweep and hard-surface meshes, joint weights and local palette.

The sculpt is drawn in artist units, facing -Y in Blender's Z-up world.
One unit in this module is .01 Blender units. Custom spine sections and finger
frames can be shared by the sculpt and by the posing solver.
"""
from math import sin,cos,radians,degrees,sqrt,acos,atan2,atan,pi,tau,exp,copysign
from mathutils import Matrix as M, Vector as V, Euler, Quaternion as Q
import bpy
from contextlib import contextmanager
from collections import defaultdict

O=V((0,0,0));X=V((1,0,0));Y=V((0,1,0));Z=V((0,0,1))
unit=.01
def T(v):return M.Translation(v)
def R(axis,a):return M.Rotation(radians(a),4,axis)
def rot(p):return Euler(tuple(map(radians,p)),'XYZ').to_matrix().to_4x4()
def S(x,y=None,z=None):return M.Diagonal((x,x if y is None else y,x if z is None else z,1))
def at(p=(0,0,0),angles=(0,0,0)):return T(p)@rot(angles)
def native(m):
    m=m.copy();m.translation*=unit;return m
def from_native(m):
    m=m.copy();m.translation/=unit;return m
def space(x,y,z,p=O):
    m=M((x,y,z)).transposed().to_4x4()
    m.translation=V(p)
    return m
def forward(y,x=X,p=O):
    y=V(y).normalized()
    x=V(x)
    if abs(x.normalized().dot(y))>.997:x=Y if abs(y.y)<.98 else Z
    z=x.cross(y).normalized()
    return space(y.cross(z),y,z,p)
def upward(z,x=X,p=O):
    z=V(z).normalized()
    x=V(x)
    if abs(x.normalized().dot(z))>.997:x=Y if abs(z.y)<.98 else Z
    y=z.cross(x).normalized()
    return space(y.cross(z),y,z,p)
def clamp(t,lo=0,hi=1):return max(lo,min(t,hi))
def mix(a,b,t):return a+(b-a)*t
def ease(t):
    t=clamp(t)
    return t*t*(3-2*t)
def axis(a,b,hint=X):return upward(V(b)-V(a),hint,a)
def rgb(hex):
    def lin(n):
        c=n/255
        return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
    return tuple(lin(int(hex[k:k+2],16)) for k in range(0,6,2))+(1.,)

BASE={
    'void':('0a0e16',.03,.79),'rubber':('171e28',.05,.65),'welt':('273038',.08,.74),
    'gunmetal':('3a4754',.75,.33),'metal':('88989f',.79,.31),'edge':('b5bec0',.75,.28),
    'brass':('d99752',.64,.31),'white':('eee7d7',.16,.47),
    'ink':('121f2d',.27,.27),'glass':('142737',.64,.145),
    'leather':('483738',.08,.56),'hair':('302837',.01,.44),
    'stitch':('a79979',.01,.81),'tooth':('e2ceb1',.21,.32),
    'ceramic':('d9dfdf',.21,.36),
    'skin':('c28364',.01,.61),'lip':('824a40',.03,.56),
    'visor':('30546b',.47,.24),'glow':('35e0fc',.12,.26,2.9),'light':('fff1c6',.08,.29,2.8),
    'warn':('fd6033',.11,.32,1.5),'back':('304259',.13,.63),
    'gleam':('d3fafb',.29,.2,.72)
}
def shade(code,k):
    return ''.join('%02x'%round(clamp(int(code[i:i+2],16)*k,0,255)) for i in range(0,6,2))
def palette(fabric,armor,accent,bright,lens='304b61',hair='2d2430'):
    return {**BASE,
        'cloth':(fabric,.01,.84),'fold':(shade(fabric,.80),.015,.82),
        'strap':(shade(fabric,1.28),.015,.74),'trim':(shade(armor,1.22),.41,.35),
        'plate':(armor,.31,.39),'under':(shade(armor,.64),.34,.48),
        'accent':(accent,.33,.36),'stripe':(shade(accent,.68),.29,.43),
        'glow':(bright,.12,.28,2.25),'visor':(lens,.6,.19),'hair':(hair,.03,.4),
        'hair2':(shade(hair,1.38),.035,.46),'rib':(shade(armor,.47),.25,.44),
        'flare':(bright,.21,.29,.43)
    }
def material(name,spec):
    color,metal,rough,*extra=spec
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    node=mat.node_tree.nodes.get('Principled BSDF')
    col=rgb(color)
    mat.diffuse_color=col
    mat.metallic=metal;mat.roughness=rough
    for key,value in [('Base Color',col),('Metallic',metal),('Roughness',rough)]:
        node.inputs[key].default_value=value
    if extra:
        node.inputs['Emission Color'].default_value=col
        node.inputs['Emission Strength'].default_value=extra[0]
    return mat

def sq(v,n):return copysign(abs(v)**n,v)
def uv_sides(mesh):
    """Triplanar coordinates for individually tiled textile, trim and armour."""
    uv=mesh.uv_layers.new(name='Local')
    coords=[p.co for p in mesh.vertices]
    data=[0.]*(2*len(mesh.loops))
    for p in mesh.polygons:
        n=p.normal
        i=max(range(3),key=lambda d:abs(n[d]))
        j,k=((1,2),(0,2),(0,1))[i]
        if n[i]<0:j,k=k,j
        for a,l in zip(p.vertices,p.loop_indices):
            v=coords[a];data[2*l]=v[j]/3+.5;data[2*l+1]=v[k]/3+.15
    uv.data.foreach_set('uv',data)
class Bundle:
    def __init__(self):
        self.verts=[];self.faces=[];self.roles=[];self.shades=[]
        self.weights=defaultdict(list);self.prims=0
class Sculpt:
    def __init__(self,code,pal):
        self.code=code;self.pal=pal
        self.sections={};self.mats={}
        self.group='01 · 身体';self.bone='Hips'
        self.tf=M.Identity(4)
    def section(self,name,bone=None):
        self.group=name
        if bone is not None:self.bone=bone
    @contextmanager
    def local(self,m=None,bone=None,group=None):
        before=self.tf,self.bone,self.group
        if m is not None:self.tf=self.tf@m
        if bone is not None:self.bone=bone
        if group is not None:self.group=group
        try:yield self
        finally:self.tf,self.bone,self.group=before
    def mat(self,role):
        if role not in self.mats:self.mats[role]=material(self.code+' '+role,self.pal[role])
        return self.mats[role]
    def emit(self,vs,fs,ms,smooth=False,weights=None):
        if self.group not in self.sections:self.sections[self.group]=Bundle()
        sec=self.sections[self.group]
        t=self.tf;off=len(sec.verts)
        for i,v in enumerate(vs):
            q=t@V(v)
            sec.verts.append(tuple(q*unit))
            weight=self.bone if weights is None else weights[i]
            if callable(weight):weight=weight(q)
            if isinstance(weight,str):sec.weights[(weight,1.)].append(off+i)
            else:
                total=sum(max(0,w) for w in weight.values())
                assert total>0 and len(weight)<=4,weight
                w0={b:round(w/total,4) for b,w in weight.items() if w>0}
                key=max(w0,key=w0.get);w0[key]=round(w0[key]+1-sum(w0.values()),5)
                for b,w in w0.items():
                    if w>0:sec.weights[(b,w)].append(off+i)
        rev=t.to_3x3().determinant()<0
        sec.faces.extend(tuple(off+j for j in (reversed(f) if rev else f)) for f in fs)
        sec.shades.extend(smooth if isinstance(smooth,list) else [smooth]*len(fs))
        sec.roles.extend(ms if isinstance(ms,list) else [ms]*len(fs));sec.prims+=1
        assert len(sec.shades)==len(sec.roles)==len(sec.faces)
    def grid(self,rings,m,sm=True,bands=None,caps=True,weights=None,closed=True):
        n=len(rings[0]);nc=len(rings)
        verts=sum(rings,[]);faces=[];mats=[];smooth=[]
        if caps:
            faces.append(tuple(reversed(range(n))));mats.append(m);smooth.append(False)
        for i in range(nc-1):
            mat=bands[i] if bands and bands[i] else m
            for j in range(n if closed else n-1):
                a=i*n+j;b=i*n+(j+1)%n
                faces.append((a,b,b+n,a+n))
                mats.append(mat[j] if isinstance(mat,list) else mat)
                smooth.append(sm[i] if isinstance(sm,list) else sm)
        if caps:
            faces.append(tuple(range(n*(nc-1),n*nc)));mats.append(m);smooth.append(False)
        self.emit(verts,faces,mats,smooth,[w for w in weights for i in range(n)] if weights else None)
    def loft(self,rows,m,n=20,power=1,sm=True,bands=None,phase=0,weights=None,morph=None):
        """Rows = z, rx, ry, optional centre x,y and squircle exponent."""
        rings=[]
        for i,r in enumerate(rows):
            z,xr,yr,dx,dy,k=(list(r)+[0,0,power][len(r)-3:])[:6]
            ring=[]
            for j in range(n):
                a=tau*(j+phase)/n
                p=V((dx+xr*sq(cos(a),k),dy+yr*sq(sin(a),k),z))
                ring.append(morph(p,i,a) if morph else p)
            rings.append(ring)
        self.grid(rings,m,sm,bands,weights=weights)
    def orb(self,c,r,m,n=16,k=10,sm=True,angles=(0,0,0),power=1):
        if type(r) in (int,float):r=(r,)*3
        x,y,z=r
        with self.local(at(c,angles)):
            # Tiny planar end caps avoid coincident vertices at the poles.
            a=[(pi-.128)*(i/k-.5) for i in range(k+1)]
            self.loft([(z*sq(sin(t),power),x*sq(cos(t),power),y*sq(cos(t),power)) for t in a],m,n,power,sm)
    def box(self,c,d,m,b=.22,angles=(0,0,0),rim=None,cut=None):
        x,y,z=(r*.5 for r in d)
        b=min(b,x*.45,y*.45,z*.82)
        k=min((cut if cut is not None else b*1.62),x*.88,y*.88)
        rows=[]
        def profile(z,p):
            a=x-p;q=y-p;c=min(max(k-p*.5,.001),.88*a,.88*q)
            return [(a-c,q,z),(-a+c,q,z),(-a,q-c,z),(-a,-q+c,z),
                (-a+c,-q,z),(a-c,-q,z),(a,-q+c,z),(a,q-c,z)]
        with self.local(at(c,angles)):
            if b>0:
                self.grid([profile(-z,b),profile(-z+b,0),profile(z-b,0),profile(z,b)],m,False,[rim,m,rim])
            else:self.grid([profile(-z,0),profile(z,0)],m,False)
    def prism(self,points,y,d,m,be=.28,rim=None):
        """Bevel a front view contour along the depth axis."""
        q=[V(v) for v in points]
        if sum(v.x*w.y-v.y*w.x for v,w in zip(q,q[1:]+q[:1]))>0:q.reverse()
        mid=sum(q,V((0,0)))/len(q)
        b=min(be,d*.38)
        def ring(t,amount):
            return [(v.x,t,v.y) for p in q for v in [p+(mid-p).normalized()*amount]]
        if b>0:self.grid([ring(y-d/2,b),ring(y-d/2+b,0),ring(y+d/2-b,0),ring(y+d/2,b)],m,False,[rim,m,rim])
        else:self.grid([ring(y-d/2,0),ring(y+d/2,0)],m,False)
    def tube(self,a,b,r,m,n=12,end=None,be=.12,rim=None,sm=True):
        a,b=V(a),V(b);d=(a-b).length
        if d<.0001:return
        t=r if end is None else end
        h=min(d*.44,be,r*.39,t*.46)
        with self.local(axis(a,b)):
            if h>0:self.loft([(0,r-h,r-h),(h,r,r),(d-h,t,t),(d,t-h,t-h)],m,n,sm=sm,bands=[rim,m,rim])
            else:self.loft([(0,r,r),(d,t,t)],m,n,sm=sm)
    def path(self,pts,r,m,n=10,sm=True,hint=X,weights=None,flute=0,facets=5):
        """Sweep on parallel-transported frames. Radius may taper along a path."""
        vs=list(map(V,pts))
        radii=[r]*len(vs) if isinstance(r,(int,float)) else r
        assert len(radii)==len(vs)>=2
        rings=[];x=V(hint)
        for i,p in enumerate(vs):
            tangent=vs[min(i+1,len(vs)-1)]-vs[max(i-1,0)]
            mat=upward(tangent,x)
            x=mat.to_3x3()@X;y=mat.to_3x3()@Y
            rr=radii[i]
            a,b=(rr,rr) if type(rr) in (int,float) else rr
            rings.append([p+(x*(a*cos(t))+y*(b*sin(t)))*(1+flute*sin(facets*t))
                          for j in range(n) for t in [j*tau/n]])
        self.grid(rings,m,sm,weights=weights)
    def hoop(self,c,normal,r,wire,m,n=26,k=8,ratio=1):
        tf=upward(normal,X,c)
        rings=[]
        for i in range(n+1):
            a=tau*i/n
            rings.append([tf@V(((r+wire*cos(t))*cos(a),(r*ratio+wire*cos(t))*sin(a),-wire*sin(t))) for j in range(k) for t in [j*tau/k]])
        # Weld the ring along its closing seam.
        self.emit(sum(rings[:-1],[]),[(i*k+j,i*k+(j+1)%k,((i+1)%n)*k+(j+1)%k,((i+1)%n)*k+j)
                  for i in range(n) for j in range(k)],m,True)
    def finish(self,rig,coll,make_uv=True):
        objects=[]
        for key,b in self.sections.items():
            name=self.code+' '+key
            mesh=bpy.data.meshes.new(name)
            mesh.from_pydata(b.verts,[],b.faces)
            mesh.update(calc_edges=True)
            ids={m:i for i,m in enumerate(dict.fromkeys(b.roles))}
            for role in ids:mesh.materials.append(self.mat(role))
            mesh.polygons.foreach_set('material_index',[ids[m] for m in b.roles])
            mesh.polygons.foreach_set('use_smooth',b.shades)
            if mesh.validate():raise RuntimeError(name+' had invalid geometry')
            mesh.update()
            if make_uv:uv_sides(mesh)
            obj=bpy.data.objects.new(name,mesh)
            coll.objects.link(obj)
            if rig:
                obj.parent=rig
                assert all(bn in rig.data.bones for bn,w in b.weights),set(b.weights)
                names=dict.fromkeys(k for k,w in b.weights)
                groups={bn:obj.vertex_groups.new(name=bn) for bn in names}
                for (bone,w),indices in b.weights.items():groups[bone].add(indices,w,'REPLACE')
                mod=obj.modifiers.new('Skin','ARMATURE')
                mod.object=rig;mod.use_deform_preserve_volume=False
            obj['造型元件']=b.prims
            obj['设计编号']=self.code
            objects.append(obj)
        return objects
