"""Mesh builder for the outdoor arenas. All coordinates are in game metres.

Each editable asset is a separate Blender mesh. GPU batches and primitive
hit volumes are derived from the same dimensions. Only the latter are used
for navigation so small face trim never catches a jump.
"""
from collections import defaultdict
from math import sin, cos, sqrt, pi, atan2, ceil, floor
from pathlib import Path
from random import Random
import time
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'arenas'
X, Y, Z = (Vector((1,0,0)), Vector((0,1,0)), Vector((0,0,1)))
ZERO = Vector((0,0,0))
TAU = pi*2
rng = Random(0)
TX = ['flat','seaworn_stone_tiles','plaster_stone_wall_01','sandstone_blocks_05',
      'weathered_brown_planks','wood_planks_dirt','concrete_wall_007','cliff_side',
      'metal_plate_02','worn_corrugated_iron','white_sandstone_blocks_02',
      'plastered_wall_05','sandstone_blocks_08','stone_tiles_02','glow']
# Tile coverage in metres. UVs are projected in the local frame of each part.
TILE = [1.,5.,6.1,3.3,2.6,2.25,4.35,20.,2.,4.2,4.35,5.,5.8,4.,1.]
CHIP=(10,0xe1d4bf)
RUST=(8,0xc49b7d)
RIM=(8,0x9fa3a0)
IRON=(8,0x767979)
WOOD=(5,0xffebc2)
BOARD=(4,0xd9bd97)
BLACK=(0,0x272528)
WHITE=(0,0xe6e2ce)
YELLOW=(0,0xffb329)
RED=(0,0x9e4134)
LAMP=(14,0xffdf9d)
def v(p):
    return p if isinstance(p,Vector) else Vector(p)
def xyz(p):
    return (p.x,-p.z,p.y)
def rgb(code):
    return ((code>>16)/255., ((code>>8)&255)/255., (code&255)/255.)
def linear(c):
    return c/12.92 if c<.04045 else ((c+.055)/1.055)**2.4
def tint(m,k):
    return (m[0],sum(min(255,round(c*255*k))<<i for i,c in zip([16,8,0],rgb(m[1]))))
def fmt(n):
    s=f'{n:.5f}'.rstrip('0').rstrip('.')
    return '0' if s=='-0' else s
def vec(p):
    return 'Vector3('+','.join(map(fmt,p))+')'

class Site:
    def __init__(self,name,seed):
        self.name=name
        self.groups={}
        self.gpu={}
        self.solids=[]
        self.ramps=[]
        self.ladders=[]
        self.verts=[]
        self.polys=[]
        self.materials={}
        self.cameras=[]
        self.lights=[]
        self.spindles={}
        self.t0=time.time()
        self.region('Ground')
        self.part('Floor')
        rng.seed(seed)

    def region(self,name):
        self.place=name

    def part(self,name):
        self.obj=(self.place, name, len(self.groups))
        self.groups[self.obj]=[]
        self.faces=self.groups[self.obj]

    def rotor(self,name,center):
        # Retain a separate pivot for spinning parts, even in the GLB.
        self.part(name)
        self.spindles[name]=xyz(center)

    def face(self,points,mat,uv=None,depth=0,shade=True):
        p=[v(a) for a in points]
        normal=(p[1]-p[0]).cross(p[2]-p[0])
        if normal.length_squared<1e-16: return
        normal.normalize()
        if uv is None:
            # Positive V goes up. Equal projections on adjacent blocks keep
            # coursing continuous across plaster seams and arch pieces.
            u=Z if abs(normal.x)>.72 else X
            w=-Z if abs(normal.y)>.72 else Y
            uv=[(a.dot(u),a.dot(w)) for a in p]
        if depth and len(p)==4:
            center=(p[0]+p[1]+p[2]+p[3])*.25
            n=max(1,ceil((p[0]-p[1]).length/depth))
            m=max(1,ceil((p[0]-p[3]).length/depth))
            if n*m>1 and (center.y>-.05 or abs(normal.y)<.03):
                uv=[Vector(a) for a in uv]
                def grid(items):
                    return [[items[0].lerp(items[1],i/n).lerp(items[3].lerp(items[2],i/n),j/m)
                        for i in range(n+1)] for j in range(m+1)]
                pp,tt=grid(p),grid(uv)
                for j in range(m):
                    for i in range(n):
                        ids=((j,i),(j,i+1),(j+1,i+1),(j+1,i))
                        self.face([pp[y][x] for y,x in ids],mat,[tt[y][x] for y,x in ids],shade=shade)
                return
        start=len(self.verts)
        self.verts.extend(p)
        sides=tuple(range(start,start+len(p)))
        if shade and mat[0]!=14: self.polys.append(sides)
        s=1./TILE[mat[0]]
        self.faces.append((mat,p,normal,[(u*s,w*s) for u,w in uv],shade))

    def box(self,center,dims,mat,axes=(X,Y,Z),detail=0,local=False,shade=True,omit=''):
        p=v(center)
        x,y,z=[v(a)*(b*.5) for a,b in zip(axes,dims)]
        for i,(a,b,c) in enumerate([(x,y,z),(y,z,x),(z,x,y)]):
            for sign in [-1,1]:
                key='xXyYzZ'[i*2+int(sign>0)]
                if key in omit: continue
                pa=p+a*sign
                u=b*sign
                quad=(pa-u-c,pa+u-c,pa+u+c,pa-u+c)
                uv=None
                if local:
                    du,dv=b.length*2,c.length*2
                    uv=[(0,0),(du,0),(du,dv),(0,dv)]
                    if i==0: uv=[(dv-t,s) for s,t in uv]
                    if local=='bar' and i!=0: uv=[(dv-t,s) for s,t in uv] if i==1 else uv
                self.face(quad,mat,uv,detail,shade)

    def beam(self,a,b,w,mat,h=None,ref=Y,shade=True):
        delta=v(b)-v(a)
        if delta.length<.00001: return
        forward=delta.normalized()
        if abs(forward.dot(ref))>.995: ref=Z
        across=forward.cross(ref).normalized()
        up=across.cross(forward)
        self.box((v(a)+v(b))*.5,(delta.length,h or w,w),mat,(forward,up,across),local='bar',shade=shade)

    def pipe(self,a,b,r,mat,n=10,r2=None,cap=True,shade=True):
        a,b=v(a),v(b)
        up=(b-a).normalized()
        across=up.cross(X if abs(up.x)<.95 else Z).normalized()
        side=up.cross(across)
        circle=[across*cos(TAU*j/n)+side*sin(TAU*j/n) for j in range(n)]
        bottom=[a+t*r for t in circle]
        top=[b+t*(r if r2 is None else r2) for t in circle]
        for j in range(n):
            k=(j+1)%n
            self.face([bottom[j],bottom[k],top[k],top[j]],mat,shade=shade)
        if cap:
            self.face(top,mat,shade=shade)
            self.face(bottom[::-1],mat,shade=shade)

    def wire(self,a,b,drop,mat=BLACK,r=.022,n=11):
        a,b=v(a),v(b)
        last=a
        for i in range(1,n+1):
            k=i/n
            here=a.lerp(b,k)-Y*(drop*4*k*(1-k))
            self.beam(last,here,r,mat,shade=False)
            last=here

    def hit(self,p,size,step='step'):
        self.solids.append((v(p),v(size),step))

    def block(self,x,z,w,d,top,mat,base=0,step='step',detail=1.45,visual=True):
        pos=(x,(top+base)/2,z)
        size=(w,top-base,d)
        self.hit(pos,size,step)
        if visual:
            self.box(pos,size,mat,detail=detail,omit='y' if base<=0 else '')

    def floor(self,w,d,mat):
        self.hit((0,-.4,0),(w,.8,d))
        self.face([(-w/2,0,d/2),(w/2,0,d/2),(w/2,0,-d/2),(-w/2,0,-d/2)],mat,depth=.63)

    def rung(self,x,z,top,n,back=None):
        self.part('Access ladder')
        p=Vector((x,0,z))
        n=v(n)
        u=Y.cross(n)
        self.ladders.append((p,n,top))
        if back:
            # A freestanding ladder needs the same physical stop as a wall.
            # This is an actual board, also visible from underneath the deck.
            center=p+Y*(top/2-.015)-n*.184
            self.box(center,(1.306,top-.03,.196),back,(u,Y,n),detail=1.)
            self.hit(center,tuple(1.306*abs(u[i])+(top-.03)*abs(Y[i])+.196*abs(n[i]) for i in range(3)),'rung')
            for side in [-1,1]:
                self.box(center+u*.609*side,(.103,top-.03,.242),RIM,(u,Y,n))
        for side in (-1,1):
            b=p+u*.505*side
            self.beam(b+Y*.065,b+Y*(top+.17),.093,RIM)
            for t in [.14,.62,.88]:
                self.beam(b+Y*(t*top),b+Y*(t*top)-n*.185,.075,IRON)
            self.beam(b+Y*(top-.49),b+Y*(top+.15),.103,YELLOW)
        count=ceil(top/.31)
        for i in range(count):
            q=p+Y*((i+.52)*top/count)
            self.beam(q-u*.5,q+u*.5,.071,RUST if i%4 else RIM,h=.062)

    def stair(self,x,z,w,length,h,out=Z,base=0,steel=False):
        self.part('Stair flight')
        p=Vector((x,base,z))
        out=v(out)
        u=Y.cross(out)
        a=(u,Y,out)
        self.ramps.append((x,z,w,length,h,atan2(out.x,out.z),base,"rung" if steel else "step"))
        count=ceil(h/.184)
        for i in range(count):
            t=h*(i+1)/count
            q=p+out*length*(.5-(i+.5)/count)
            self.box(q+Y*(t-.06)*.5,(w,t+.06,length/count+.01),IRON if steel else (2,0xd9c8ad),a,omit='yzY' if i!=count-1 else 'yY')
            self.box(q+Y*(t-.034),(w+.022,.069,length/count+.04),RIM if steel else CHIP,a,omit='y')
            if steel:
                self.box(q+Y*(t-.023)+out*(length/count*.5+.024),(w*.84,.038,.016),YELLOW if i%3==0 else RUST,a)
        for side in [-1,1]:
            end=p+u*side*w*.5+Y*.025
            self.beam(end+out*length*.5,end-out*length*.5+Y*h,.135,RUST if steel else (3,0xf9e0bb),.16)


    def material(self,i):
        if i in self.materials: return self.materials[i]
        mat=bpy.data.materials.new(f'DL{i:02d}_{TX[i]}')
        self.materials[i]=mat
        mat.use_nodes=True
        node=mat.node_tree.nodes
        link=mat.node_tree.links.new
        shader=node['Principled BSDF']
        shader.inputs['Roughness'].default_value=.82
        c=node.new('ShaderNodeVertexColor')
        c.layer_name='Finish'
        c.location=(-720,10)
        value=c.outputs[0]
        if 0<i<14:
            tex=node.new('ShaderNodeTexImage')
            tex.image=bpy.data.images.load(str(ROOT/'textures'/(TX[i]+'.jpg')),check_existing=True)
            tex.location=(-735,335)
            layer=node.new('ShaderNodeMixRGB')
            layer.location=(-368,338)
            layer.blend_type='MULTIPLY'
            layer.inputs[0].default_value=1.
            link(tex.outputs[0],layer.inputs[1])
            link(value,layer.inputs[2])
            value=layer.outputs[0]
            # Adjust the milled timber and metal stock for linear shading.
            if i in [4,5,7,8,9]:
                k={4:1.86,5:1.91,7:1.38,8:1.89,9:3.14 if self.name=='quarry' else 1.9}[i]
                mul=node.new('ShaderNodeVectorMath')
                mul.operation='SCALE'
                mul.location=(-168,364)
                mul.inputs['Scale'].default_value=k
                link(value,mul.inputs[0])
                value=mul.outputs[0]
        if i==14:
            shader.inputs['Emission Strength'].default_value=1.3
            link(value,shader.inputs['Emission Color'])
        link(value,shader.inputs['Base Color'])
        return mat

    def bake(self,fast):
        # The only baked term is near-field occlusion. No fixed sun or
        # sky colours. The in-game light can still switch to night.
        tree=BVHTree.FromPolygons(self.verts,self.polys,epsilon=.0001)
        cache={}
        steps=14
        samples=[]
        for i in range(steps):
            u=(i+.5)/steps
            phi=2.39996323*i
            samples.append((sqrt(u)*cos(phi),sqrt(u)*sin(phi),sqrt(1-u)))
        limit_x,limit_z=(45,35) if self.name=='harbor' else (32,29)
        def ao(p,n):
            if fast or p.y>11 or abs(p.x)>limit_x or abs(p.z)>limit_z: return 1.
            key=tuple(round(a*25) for a in p)+tuple(round(a*5) for a in n)
            if key in cache: return cache[key]
            u=n.cross(Z if abs(n.z)<.86 else X).normalized()
            w=n.cross(u)
            origin=p+n*.026
            total=0.
            for a,b,c in samples:
                distance=tree.ray_cast(origin,u*a+w*b+n*c,2.45)[3]
                if distance is not None: total+=1.-sqrt(distance/2.45)
            factor=max(.47,1.-total*.79/steps)
            cache[key]=factor
            return factor
        # UV2 packs two independent irradiance weights. Interpolating
        # these lets us keep every wall lamp in the level on low-end GPUs
        # without exceeding the renderer's local light count per object.
        spill={}
        buckets=defaultdict(list)
        for lamp,color,r in self.lights:
            radius=1.213*r
            axis=0 if (color >> 16)>(color&255) else 1
            for i in range(floor((lamp.x-radius)/5),floor((lamp.x+radius)/5)+1):
                for j in range(floor((lamp.z-radius)/5),floor((lamp.z+radius)/5)+1):
                    buckets[(i,j)].append((lamp,axis,radius))
        def lux(p,n):
            group=buckets.get((floor(p.x/5),floor(p.z/5)))
            if fast or not group or p.y>12: return (0,1)
            key=tuple(round(q*23) for q in p)+tuple(round(q*5) for q in n)
            if key in spill: return spill[key]
            value=[0.,0.]
            for source,axis,r in group:
                delta=source-p
                dist=delta.length
                if dist>=r or dist<.017: continue
                direction=delta/dist
                facing=direction.dot(n)
                if facing<-.18: continue
                if tree.ray_cast(p+n*.037,direction,max(.012,dist-.126))[0] is not None: continue
                light=max(.16,facing)*(1-dist/r)**1.57
                value[axis]+=light*2.257
            pair=(min(.999,value[0]),1-min(.999,value[1]))
            spill[key]=pair
            return pair
        for (area,name,index),faces in self.groups.items():
            if not faces: continue
            baked=[]
            for mat,pts,n,uv,shade in faces:
                base=rgb(mat[1])
                colors=[]
                for p in pts:
                    k=ao(p,n) if shade and mat[0]!=14 else 1.
                    if abs(n.y)<.64 and mat[0] not in (0,14):
                        k*=min(1.,.81+max(0.,p.y)*.21)
                    colors.append(tuple(linear(c*k) for c in base)+(1.,))
                baked.append((mat[0],[xyz(p) for p in pts],uv,colors,[lux(p,n) for p in pts]))
            self.groups[(area,name,index)]=baked
            group=name if name in self.spindles or name=='Pennants' else area
            self.gpu.setdefault(group,[]).extend(baked)
        print('Vertex lighting',len(cache),'samples',round(time.time()-self.t0,1),'s',flush=True)

    def mesh(self,label,faces,collection,editable=False):
        if not faces: return
        geo=bpy.data.meshes.new(label)
        pos=[]
        polys=[]
        uvs=[]
        colors=[]
        mats=[]
        slots=sorted(set(f[0] for f in faces))
        for i in slots:
            geo.materials.append(self.material(i))
        second=[]
        for kind,points,uv,rgbas,lights in faces:
            polys.append(tuple(range(len(pos),len(pos)+len(points))))
            pos.extend(points)
            second.extend(lights)
            uvs.extend(uv)
            colors.extend(rgbas)
            mats.append(slots.index(kind))
        if editable or label in self.spindles:
            mid=self.spindles.get(label) or tuple((min(a)+max(a))*.5 for a in zip(*pos))
            pos=[(x-mid[0],y-mid[1],z-mid[2]) for x,y,z in pos]
        if editable:
            # Weld coincident points to support linked selections and edits.
            # UVs and baked colours belong to loops at the material seams.
            lookup={}
            remap=[lookup.setdefault(a,len(lookup)) for a in pos]
            pos=list(lookup)
            polys=[tuple(remap[i] for i in face) for face in polys]
        geo.from_pydata(pos,[],polys,shade_flat=True)
        geo.polygons.foreach_set('material_index',mats)
        layer=geo.uv_layers.new(name='UVMap')
        layer.data.foreach_set('uv',[k for uv in uvs for k in uv])
        illum=geo.uv_layers.new(name='StationLights')
        illum.data.foreach_set('uv',[k for uv in second for k in uv])
        geo.uv_layers.active_index=0
        geo.uv_layers[0].active_render=True
        color=geo.color_attributes.new(name='Finish',type='BYTE_COLOR',domain='CORNER' if editable else 'POINT')
        color.data.foreach_set('color',[u for col in colors for u in col])
        geo.update()
        ob=bpy.data.objects.new(label,geo)
        collection.objects.link(ob)
        if editable or label in self.spindles: ob.location=mid
        return ob

    def editable(self,dest):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version=0
        self.materials={}
        scene=bpy.context.scene
        scene.name=self.name.upper()
        scene.unit_settings.system='METRIC'
        night=self.name in ('quarry','aurora')
        scene.world=bpy.data.worlds.new('Moonrise' if night else 'High desert')
        scene.world.use_nodes=True
        world=scene.world.node_tree.nodes['Background']
        world.inputs[0].default_value=(.194,.317,.605,1) if night else (.52,.71,.97,1)
        world.inputs[1].default_value=.52 if night else .76
        # The environment lights the whole scene. Only the camera sees
        # this second, directional sky gradient above the ridgeline.
        nodes=scene.world.node_tree.nodes
        edge=scene.world.node_tree.links.new
        path=nodes.new('ShaderNodeLightPath')
        path.location=(-265,110)
        coord=nodes.new('ShaderNodeTexCoord')
        coord.location=(-1120,-293)
        sep=nodes.new('ShaderNodeSeparateXYZ')
        sep.location=(-899,-292)
        edge(coord.outputs['Generated'],sep.inputs[0])
        grad=nodes.new('ShaderNodeValToRGB')
        grad.location=(-684,-305)
        edge(sep.outputs[2],grad.inputs[0])
        stops=grad.color_ramp.elements
        stops[0].color=(.123,.176,.33,1) if night else (.883,.834,.717,1)
        stops[1].position=.67
        stops[1].color=(.009,.014,.053,1) if night else (.075,.28,.729,1)
        stops.new(.27).color=(.034,.072,.178,1) if night else (.245,.561,.919,1)
        sky=nodes.new('ShaderNodeBackground')
        sky.location=(-332,-319)
        edge(grad.outputs[0],sky.inputs[0])
        blend=nodes.new('ShaderNodeMixShader')
        blend.location=(117,51)
        world.location=(-337,-157)
        edge(path.outputs['Is Camera Ray'],blend.inputs[0])
        edge(world.outputs[0],blend.inputs[1])
        edge(sky.outputs[0],blend.inputs[2])
        out=next(q for q in nodes if q.type=='OUTPUT_WORLD')
        out.location=(360,51)
        edge(blend.outputs[0],out.inputs[0])
        scene.render.engine='CYCLES'
        scene.cycles.samples=64
        # Some Linux Blender packages ship without OpenImageDenoise.
        scene.cycles.use_denoising=False
        scene.cycles.sample_clamp_indirect=3.
        scene.cycles.max_bounces=4
        scene.view_settings.view_transform='AgX'
        scene.view_settings.exposure=1.28 if night else .25
        scene.render.resolution_x=1920
        scene.render.resolution_y=1080
        collections={}
        for (area,label,_),faces in self.groups.items():
            if area not in collections:
                collection=bpy.data.collections.new(area)
                scene.collection.children.link(collection)
                collections[area]=collection
            self.mesh(label,faces,collections[area],True)
        rig=bpy.data.collections.new('Viewpoints and lighting')
        scene.collection.children.link(rig)
        lamp=bpy.data.lights.new('Moon' if night else 'Sun','SUN')
        lamp.energy=1.17 if night else 3.15
        lamp.angle=.044
        lamp.color=(.37,.61,1.) if night else (1.,.91,.77)
        sun=bpy.data.objects.new(lamp.name,lamp)
        rig.objects.link(sun)
        sun.location=(25.,38.,38.) if night else (33.,-21.,40.35)
        sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
        fixtures=bpy.data.collections.new('Practical lights')
        scene.collection.children.link(fixtures)
        fixtures.hide_render=not night
        for p,c,r in self.lights:
            light=bpy.data.lights.new('Wall lamp','POINT')
            light.energy=r*r*(4.8 if r<8 else 6.8)
            light.color=tuple(linear(v) for v in rgb(c))
            light.shadow_soft_size=min(.46,r*.043)
            obj=bpy.data.objects.new(light.name,light)
            fixtures.objects.link(obj)
            obj.location=xyz(p)
        for name,p,target,lens in self.cameras:
            obj=bpy.data.objects.new(name,bpy.data.cameras.new(name))
            rig.objects.link(obj)
            obj.data.lens=lens
            obj.location=xyz(v(p))
            obj.rotation_euler=(Vector(xyz(v(target)))-obj.location).to_track_quat('-Z','Y').to_euler()
            if not scene.camera: scene.camera=obj
        for screen in bpy.data.screens:
            for area in screen.areas:
                if area.type=='VIEW_3D':
                    view=area.spaces.active
                    view.shading.color_type='VERTEX'
                    view.clip_end=450.
                    view.region_3d.view_distance=42.
                    if scene.camera: view.region_3d.view_perspective='CAMERA'
                    view.overlay.show_overlays=False
        bpy.ops.file.pack_all()
        bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
        print('Blender file',dest,flush=True)

    def build(self,dest=None,fast=False):
        self.bake(fast)
        if dest: self.editable(dest)
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.materials={}
        for area,faces in self.gpu.items():
            self.mesh(area,faces,bpy.context.scene.collection)
        # The engine already ships these texture maps. Preserve the indices
        # in the material names and avoid embedding a second copy in each GLB.
        for mat in self.materials.values(): mat.use_nodes=False
        ART.mkdir(exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=str(ART/(self.name+'.glb')),
            export_format='GLB',export_image_format='NONE',export_vertex_color='ACTIVE',
            export_all_vertex_colors=True,export_yup=True,export_cameras=False,
            export_animations=False,export_extras=False,export_materials='EXPORT')
        out=['# Generated by tools/levels. Coordinates in metres, +Y up.','extends RefCounted','',
             'const SOLIDS=[']
        out += [f'\t[{vec(p)},{vec(s)},"{step}"],' for p,s,step in self.solids]
        out+= [']','const STAIRS=[']+['\t['+','.join(map(fmt,st[:-1]))+',"'+st[-1]+'"],' for st in self.ramps]
        out+= [']','const LADDERS=[']+[f'\t[{vec(p)},{vec(n)},{fmt(h)}],' for p,n,h in self.ladders]
        out+= [']','const LAMPS=[']+[f'\t[{vec(p)},0x{c:06x},{fmt(size)}],' for p,c,size in self.lights]
        out+= [']','']
        (ART/(self.name+'_shape.gd')).write_text('\n'.join(out),encoding='utf-8')
        print('DONE',self.name,len(self.verts),'corners',len(self.solids),'solids',
              len(self.ramps),'ramps',len(self.ladders),'ladders',round(time.time()-self.t0,1),'s')
