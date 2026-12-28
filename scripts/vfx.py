"""Independent animated Blender studies for the indexed models.

Each studio file supplies exactly one editable, self-contained collection.
The object instance, the flash, the particles and the background are separate.
All motion is baked as native F-curves. No drivers, media or scripts required.
"""
from pathlib import Path
from math import sin,cos,pi,tau,radians,exp,sqrt
import argparse, itertools, json, random, sys, math, csv, time, os
import bpy
from mathutils import Vector as V, Matrix
sys.path.insert(0,str(Path(__file__).resolve().parent))
from ledger import ROOT, chap, filename, parents, read_rows, table
from workshop import studio,aim
from shelf import screen_style
from finishes import PALETTES

KEY=17
NFR=48
X=V((1,0,0));Y=V((0,1,0));Z=V((0,0,1))
O=V((0,0,0))
THEMES={
 'classic':('ff6c23','ffb437','fff5bc'),
 'flare':('ff201a','ff861b','ffe27a'),
 'shock':('2656ff','1edaff','d3faff'),
 'frost':('337dff','53ebff','e2fffc'),
 'aether':('6e32ff','d34aff','ffedff'),
 'night':('3a31e8','8940ff','c3fcff'),
 'ruby':('e20e35','ff4671','ffebb3'),
 'rose':('de248e','ff7eae','fff1e5'),
 'jade':('00a55e','26ff9a','e3ffb6'),
 'acid':('21b551','a9ff38','ffffa8'),
 'solar':('ff7715','ffc13c','fff3c7'),
 'sky':('169db8','77ffff','f2ffef'),
 'lilac':('6d3acf','b2a2ff','e1fdff'),
 'halo':('fab438','3bd5ff','fffbde'),
 'drake':('3d35ce','4886ff','a7f6ff'),
 'ember':('e42010','ff6119','ffcd55'),
 'silver':('4983c4','92cfff','eafbff'),
 'jadegold':('008a6f','3cffcb','ffdf7a'),
 'spectral':('03bff0','e052ff','ffe683'),
 'mint':('009693','4ee5ce','caffea'),
}
FAMILIES={
 'ember':'ember flame hell infernal cinder',
 'flare':'wildfire blaze cinnabar harvest rust orbit',
 'ruby':'reaper spirit glory banner',
 'silver':'silver nickel moon ivory',
 'shock':'cobalt beam ocean storm sirius marine',
 'halo':'halo lunar trophy',
 'drake':'drake',
 'jade':'jade forest',
 'acid':'raptor acid venom python',
 'rose':'floral wonder candy',
 'aether':'nova plasma pluto pupil star',
 'night':'eclipse phantom',
 'mint':'tide resolve',
 'sky':'aqua gale shark',
 'frost':'ice',
 'solar':'gold sun brass tyrant gate hazard',
 'lilac':'lilac',
 'spectral':'prism',
 'jadegold':'brazil diamond festive',
}
STYLE_NAMES={
 'pulse':'瞬时焰芯','mist':'消光气环','spiral':'转轮火迹','salvo':'扇面火花','plasma':'离子焰流',
 'storm':'电弧冲击','ice':'冰晶棱光','dragon':'双螺旋光流','sun':'日轮贯光','rage':'焰冠迸射',
 'judge':'裂隙脉冲','pierce':'聚束穿光','bow':'蓄能光矢','arc':'月弧刀光','torrent':'双弧旋风',
 'spin':'连环回旋','claw':'交叉爪痕','viper':'青鳞刀影','echo':'棱波冲击','flash':'白光扩散',
 'frostburst':'冰封碎晶','flareup':'二段焰环','splash':'星芒震波','blossom':'彩屑散射',
 'venom':'萤光溅射','dusk':'暗月残影','fury':'风纹尾迹','column':'护盾投影','glint':'展陈光纹',
 'cross':'补给标记','orbit':'星轨跃动','wind':'气流飞散','purple':'光束贯穿','lift':'拾取光环',
 'beam':'光刃拖影','squash':'流金星火','royal':'金色震波','nova':'蓝焰星环','shatter':'碎片冲击','ember':'火羽散射',
}
HEROES={
 'A033':'ember','A034':'ice','A046':'ember','A069':'storm','A078':'ember',
 'A093':'plasma','A097':'judge','A110':'bow','A111':'plasma','A113':'dragon',
 'A117':'pierce','A118':'fury','A120':'sun','A121':'rage','A124':'dusk',
 'A125':'bow','A126':'plasma','B014':'splash','B016':'storm','B019':'salvo',
 'B020':'plasma','B021':'salvo','B028':'ice','B033':'ember','B036':'viper',
 'B037':'dusk','B038':'salvo','C014':'beam','C025':'beam','C032':'shatter',
 'C035':'torrent','C036':'torrent','C038':'spin','D002':'flash','D004':'venom',
 'D005':'blossom','D006':'blossom','D008':'blossom','D009':'royal','D010':'squash',
 'D011':'flareup','D012':'orbit','D013':'royal','D014':'echo','D015':'blossom',
 'D016':'frostburst','D017':'royal','D018':'orbit','D019':'squash',
 'E001':'echo','E002':'claw','E003':'plasma','E004':'claw','E005':'bow','E007':'arc','E008':'beam',
 'E009':'salvo','E010':'plasma','E011':'plasma','E014':'cross','E018':'column','E021':'lift','E022':'lift',
 'E023':'lift','E026':'purple','E027':'orbit','E029':'spin','E030':'arc','E031':'flareup',
 'E033':'salvo','E034':'spiral','E035':'venom','E036':'pulse','E037':'pierce','E038':'torrent',
 'E039':'orbit','E040':'shatter','E041':'echo','E043':'orbit','E044':'nova','E045':'wind',
 'E046':'column','E047':'venom','E048':'column','F013':'wind','F019':'lift',
}
FIRE={'pulse','mist','spiral','salvo','plasma','storm','ice','dragon','sun','rage','judge',
      'pierce','bow','viper','fury','purple','dusk','ember'}
EDGE={'arc','torrent','spin','beam','claw','shatter'}
def profile(row):
    k=row['id'];origin=(parents(row) or [k])[-1]
    sh=row['shape'];slot=row['slot'];flags=row['features'].split()
    theme=next((a for a,b in FAMILIES.items() if row['finish'] in b.split()),'classic')
    if origin in ['D002','B028']:theme='frost'
    if origin in ['C014','E008','E018','D014']:theme='shock'
    if origin in ['A125','A120']:theme='halo'
    if origin=='A086':theme='mint'
    if origin in ['C035','C038'] and 'stage3' in flags:theme='jadegold' if origin=='C035' else 'solar'
    if origin in HEROES:style=HEROES[origin]
    elif row['group']=='弓弩':style='bow'
    elif sh=='rotary':style='spiral'
    elif row['group']=='霰弹枪':style='salvo'
    elif slot=='近战武器':
        style='claw' if sh in ('paw','gloves','gauntlet','knuckle','fang','antlers') else 'shatter' if sh in ('bat','shovel','club','brick','flail') else 'arc'
    elif slot=='投掷武器':style='splash'
    elif slot in ('模式装备','随身道具'):style='glint'
    elif 'can' in flags:style='mist'
    else:style='pulse'
    return style,theme

def rgb(code):
    return tuple((int(code[j:j+2],16)/255)**2.2 for j in (0,2,4))

def emission(label,color,power):
    material=bpy.data.materials.new('FX · '+label)
    material.diffuse_color=(*color,1.0)
    material.use_nodes=True
    tree=material.node_tree
    tree.nodes.clear()
    src=tree.nodes.new('ShaderNodeEmission')
    src.inputs[0].default_value=(*color,1)
    src.inputs[1].default_value=power
    dst=tree.nodes.new('ShaderNodeOutputMaterial')
    dst.location.x=240
    tree.links.new(src.outputs[0],dst.inputs[0])
    try:material.cycles.emission_sampling='NONE'
    except (AttributeError,TypeError):pass
    return material

def animate(ob,prop,keys):
    for frame,value in keys:
        setattr(ob,prop,value)
        ob.keyframe_insert(data_path=prop,frame=frame)
def envelope(ob,frames):
    animate(ob,'scale',[(f,(value if value>.00011 else 0.,)*3) for f,value in frames])

class Geometry:
    """World-space tapered strands and faceted, drifting particles."""
    def __init__(self,stage,label,origin=O):
        self.stage=stage
        self.label=label
        self.org=V(origin)
        self.v=[];self.faces=[];self.materials=[]
    def add(self,p):
        self.v.append(V(p)-self.org)
        return len(self.v)-1
    def face(self,v,m):
        self.faces.append(v)
        self.materials.append(m)
    def jewel(self,point,radius,m=1,direction=X,aspect=1,roll=0):
        d=V(direction).normalized()
        e=d.cross(Y if abs(d.y)<.9 else Z).normalized()
        f=e.cross(d)
        a=e*cos(roll)+f*sin(roll)
        b=d.cross(a)
        head=self.add(point+d*radius*aspect)
        tail=self.add(point-d*radius*aspect)
        corners=[self.add(point+radius*q) for q in [a,b,-a,-b]]
        for j in range(4):
            x=corners[j];y=corners[(j+1)%4]
            self.face((head,x,y),m);self.face((tail,y,x),m)
    def strip(self,points,radius,m=1,plane=Y):
        if len(points)<2:return
        prev=None
        for i,p in enumerate(points):
            t=i/(len(points)-1)
            d=points[min(i+1,len(points)-1)]-points[max(0,i-1)]
            right=d.cross(plane)
            if right.length<1e-8:right=d.cross(Z)
            delta=right.normalized()*max(.00003,(radius(t) if callable(radius) else radius))
            pair=(self.add(p-delta),self.add(p+delta))
            if prev is not None:
                self.face((prev[0],pair[0],pair[1],prev[1]),m(t) if callable(m) else m)
            prev=pair
    def arc(self,center,axis1,axis2,start,span,width,m=1,n=36,bend=0):
        points=[]
        for i in range(n+1):
            t=i/n
            a=start+t*span
            p=center+axis1*cos(a)+axis2*sin(a)+Y*bend*sin(pi*t)
            points.append(p)
        self.strip(points,width,m)
    def bolt(self,p,q,radius,m=1,jitter=.008,n=12):
        rnd=self.stage.rand
        self.strip([p.lerp(q,i/n)+sin(pi*i/n)*V([rnd.uniform(-jitter,jitter) for _ in range(3)])
                    for i in range(n+1)],lambda t:radius*(1-t*.94),m)
    def build(self,frames=None,stable=False):
        assert self.v and self.faces,self.label
        mesh=bpy.data.meshes.new(self.stage.uid+' FX · '+self.label)
        mesh.from_pydata(self.v,[],self.faces)
        for mat in self.stage.mats:mesh.materials.append(mat)
        mesh.polygons.foreach_set('material_index',self.materials)
        mesh.update()
        ob=bpy.data.objects.new(mesh.name,mesh)
        self.stage.vfx.objects.link(ob)
        ob.location=self.org
        ob.parent=self.stage.stand if stable else self.stage.pivot
        ob['作用']=self.label
        ob.visible_shadow=False
        ob.visible_diffuse=False
        ob.visible_glossy=False
        ob.visible_transmission=False
        if frames:envelope(ob,frames)
        return ob

RISE=[(1,.0001),(9,.0001),(13,.32),(17,1),(20,.51),(23,.0001),(48,.0001)]
PEAK=[(1,.0001),(12,.0001),(15,.76),(17,1),(19,.26),(21,.0001),(48,.0001)]
DUST=[(1,.0001),(11,.0001),(14,.25),(17,1),(25,1.16),(31,.0001),(48,.0001)]
ORB=[(1,.0001),(4,.0001),(12,.72),(17,1),(25,1.07),(33,.0001),(48,.0001)]
def taper(t):return sin(t*pi)**.65
def blade(t):return max(.0001,(1-t))**1.12
def wing(t):return sin(t*pi)**.5*(1.4-t)


def object_points(coll):
    result=[]
    for o in coll.objects:
        if o.type!='MESH':continue
        mat=o.matrix_basis.copy()
        obj=o.parent
        hand=''
        while obj:
            if obj.get('部件组'):hand=obj.get('部件组')
            mat=obj.matrix_basis @ mat
            obj=obj.parent
        result.append((hand,o.get('部件',''),[mat@v.co for v in o.data.vertices]))
    return result

def bounds(pts):
    coords=list(zip(*pts))
    return V(map(min,coords)),V(map(max,coords))

def norm_subject(coll):
    data=object_points(coll)
    low,high=bounds(p for _,_,pts in data for p in pts)
    center=(low+high)*.5
    span=max(high-low)
    return [(side,label,[(p-center)/span for p in pts]) for side,label,pts in data],center,span,(high-low)/span

def muzzles(row,shape):
    """Find visual end-caps by their part labels, allowing for a blade in front."""
    uid=row['id']
    origin=(parents(row) or [uid])[-1]
    if origin in ('A110','A125'): return [V((.15,-.012,.015))]
    if origin=='E026':return [V((.27,0,0))]
    preferred=['枪口外罩','长管外形','前端管套','长管与照门','护筒与端盖','双层外管','上方翼饰','六联装外观',
          '圆形外罩','前管与长轨','高能炮外壳','前部散热翼','棱形主壳','方形外套','套筒外观',
          '八角喇叭外筒','筒状前段','前段','前护罩','单独弩箭','外筒','管罩','圆筒外形',
          '并列前端','封闭端板','筒身','上机匣']
    skip=('刃饰','刺刀','读数','配刃','护脊','尾刺','闪电','风翼','辉光','晶片','棱片','光带','呼吸','鳞片',
          '饰件','弹匣','握把','光学','折叠支架','铭牌','提把','铰链','侧板','嵌片')
    groups={}
    for hand,label,pts in shape:
        if '配刃' in hand or any(n in label for n in skip):continue
        if origin=='B036' and '手枪' not in hand:continue
        if origin in ('B014','B020'):return [V((.18,0,.24))]
        key=hand if 'pair' in row['features'] else ''
        if key not in groups:groups[key]=[[],[]]
        groups[key][1].extend(pts)
        if any(k in label for k in preferred):
            groups[key][0].extend(pts)
    positions=[]
    for hand,(good,allpoints) in groups.items():
        q=good or allpoints
        endpoint=max(p.x for p in q)
        if endpoint<.13:q=allpoints;endpoint=max(p.x for p in q)
        tip=[p for p in q if p.x>=endpoint-.005]
        lo,hi=bounds(tip)
        v=(hi+lo)*.5
        positions.append(V((endpoint,v.y,v.z)))
    return positions or [V((.45,0,0))]

class Stage:
    def __init__(self,row,source,width,samples):
        self.row=row;self.uid=row['id']
        self.style,self.theme=profile(row)
        self.rand=random.Random('Ar16.Lumina/'+self.uid)
        self.rank=next((n for n in [1,2,3] if 'stage'+str(n) in row['features']),0)
        self.intensified=('awakened' in row['features'] or 'charged' in row['features'])
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.context.preferences.filepaths.save_version=0
        file=source/chap(row['group'])/filename(row)
        with bpy.data.libraries.load(str(file.resolve()),link=False,assets_only=True) as (read,write):
            assert len(read.collections)==1,read.collections
            write.collections=read.collections
        self.asset=write.collections[0]
        assert self.asset['ID']==self.uid
        scene=bpy.context.scene
        self.scene=scene
        self.subject,self.center,self.span,self.size=norm_subject(self.asset)
        self.mouths=muzzles(row,self.subject) if self.style in FIRE else []
        scene.name=self.uid+'  '+row['name']+'   /   '+STYLE_NAMES[self.style]
        scene['模型编号']=self.uid
        scene['特效类型']=self.style
        scene['特效名称']=STYLE_NAMES[self.style]
        scene['资料链接']=row['source']
        scene['设计说明']='独立的展示特效。时间、位置和色彩仅用于视觉设计，和游戏数值分开。'
        scene.frame_start=1;scene.frame_end=NFR
        scene.render.fps=24
        cam,lights=studio(scene,samples,width,round(width*9/16))
        self.cam=cam;self.lights=lights
        self.configure_camera()
        scene.world.cycles.sampling_method='MANUAL'
        scene.world.cycles.sample_map_resolution=128
        self.vfx=bpy.data.collections.new('02 · 特效层  /  '+STYLE_NAMES[self.style])
        scene.collection.children.link(self.vfx)
        self.model=bpy.data.collections.new('01 · '+self.uid+'  '+row['name'])
        scene.collection.children.link(self.model)
        def empty(name,owner,parent=None):
            e=bpy.data.objects.new(name,None)
            e.empty_display_size=.012
            owner.objects.link(e)
            e.parent=parent
            return e
        self.stand=empty('00 · 陈列基准',self.model)
        self.pivot=empty('01 · 道具动作',self.model,self.stand)
        self.instance=empty('02 · '+self.uid+'  '+row['name'],self.model,self.pivot)
        self.instance.instance_type='COLLECTION'
        self.instance.instance_collection=self.asset
        self.instance.scale=(1/self.span,)*3
        self.instance.location=-self.center/self.span
        self.stand.rotation_euler.y=radians(self.angle)
        self.motion()
        self.configure_style()
    def configure_camera(self):
        scene=self.scene
        fire=self.style in FIRE
        tall=self.size.z>.73
        cam=self.cam
        self.angle=(-6 if fire else -13 if self.style in EDGE else 6) if not tall else -4
        self.ratio=scene.render.resolution_x/scene.render.resolution_y
        target=V((.12,0,.015)) if fire and not tall else O.copy()
        dx=.29 if fire else .36
        dz=.15 if fire else .24
        if tall:dx=.39;dz=.27
        cam.location=target+V((dx,-1,dz)).normalized()*3.2
        aim(cam,target)
        half_z=self.size.z+dz*self.size.y+abs(math.sin(radians(self.angle)))*self.size.x
        cam.data.ortho_scale=max(1.72 if fire else 1.6,
             (half_z+(.18 if fire else .25))*self.ratio)
        if self.style in ('spin','arc','shatter','claw','beam','torrent'):cam.data.ortho_scale=max(1.84,cam.data.ortho_scale)
        if tall:cam.data.ortho_scale=max(cam.data.ortho_scale,2.6)
        cam.data.display_size=.12
        scene.render.film_transparent=False
        scene.cycles.use_adaptive_sampling=True
        scene.cycles.max_bounces=3
        scene.cycles.transparent_max_bounces=4
        scene.view_settings.look='AgX - Medium High Contrast'
        scene.view_settings.exposure=-.25
        for ob in self.lights.objects:
            if ob.type=='LIGHT':
                ob.data.energy*=.72
                ob.hide_select=True
        for frame,label in ((1,'静置'),(9,'起势'),(KEY,'主效果'),(25,'余辉'),(NFR,'复位')):
            scene.timeline_markers.new(label,frame=frame)
        # Separate studio reflections from the camera-visible background.
        world=scene.world
        nt=world.node_tree;n=nt.nodes;link=nt.links.new
        bg=n.get('Background');bg.inputs[1].default_value=.43
        out=next(v for v in n if v.type=='OUTPUT_WORLD')
        path=n.new('ShaderNodeLightPath')
        coords=n.new('ShaderNodeTexCoord')
        dist=n.new('ShaderNodeVectorMath');dist.operation='DISTANCE'
        dist.inputs[1].default_value=(.55,.52,0)
        link(coords.outputs['Window'],dist.inputs[0])
        ramp=n.new('ShaderNodeValToRGB')
        r=ramp.color_ramp
        r.elements[0].position=.025;r.elements[0].color=(.045,.077,.115,1)
        r.elements[1].position=.67;r.elements[1].color=(.0015,.004,.009,1)
        e=r.elements.new(.36);e.color=(.013,.026,.044,1)
        link(dist.outputs['Value'],ramp.inputs[0])
        sky=n.new('ShaderNodeBackground')
        link(ramp.outputs[0],sky.inputs[0])
        group=n.new('ShaderNodeMixShader')
        link(path.outputs['Is Camera Ray'],group.inputs[0]);link(bg.outputs[0],group.inputs[1])
        link(sky.outputs[0],group.inputs[2]);link(group.outputs[0],out.inputs['Surface'])
        for node,x,y in [(coords,-1060,-270),(dist,-800,-280),(ramp,-570,-280),(sky,-230,-260),
                         (bg,-230,-90),(path,-550,260),(group,20,0),(out,240,0)]:
            node.location=(x,y)
        scene.use_nodes=True
        tree=scene.node_tree
        tree.nodes.clear()
        rl=tree.nodes.new('CompositorNodeRLayers');rl.location=(-510,0)
        gl=tree.nodes.new('CompositorNodeGlare')
        gl.glare_type='FOG_GLOW';gl.quality='HIGH';gl.threshold=.88;gl.size=7
        gl.location=(-240,0)
        gl2=tree.nodes.new('CompositorNodeGlare')
        gl2.glare_type='FOG_GLOW';gl2.quality='HIGH';gl2.threshold=1.22;gl2.size=8;gl2.mix=-.68
        gl2.location=(20,0)
        out=tree.nodes.new('CompositorNodeComposite');out.location=(270,0)
        for a,b in [(rl,gl),(gl,gl2),(gl2,out)]:tree.links.new(a.outputs[0],b.inputs[0])
    def motion(self):
        if self.style in FIRE:
            # Quick recoil followed by a damped return to rest.
            phases=[(1,0,0),(12,0,0),(14,.12,.004),(17,1,.044),(20,.48,.022),
                    (24,-.09,-.003),(29,.025,.001),(35,0,0),(48,0,0)]
            animate(self.pivot,'location',[(f,(-d,0,d*.23)) for f,k,d in phases])
            animate(self.pivot,'rotation_euler',[(f,(.011*k,-.045*k,.012*k)) for f,k,d in phases])
        elif self.style in EDGE:
            animate(self.pivot,'rotation_euler',[(f,(radians(b),radians(a),radians(c))) for f,a,b,c in
             [(1,0,0,0),(8,-30,-9,13),(13,-18,-4,9),(17,-3,0,0),(21,23,9,-13),(25,29,12,-17),(39,0,0,0),(48,0,0,0)]])
        else:
            animate(self.pivot,'rotation_euler',[(f,(0,radians(angle),radians(angle*2.1))) for f,angle in
             [(1,0),(10,-3),(17,1.5),(23,4),(36,0),(48,0)]])
            animate(self.pivot,'location',[(f,(0,0,z)) for f,z in [(1,0),(9,-.027),(17,.03),(24,.056),(41,0),(48,0)]])
    def configure_style(self):
        a,b,c=map(rgb,THEMES[self.theme]);self.col=a,b,c
        self.mats=[emission(name,col,gain) for name,col,gain in [
          ('深色边缘',a,1.62),('核心色',b,3.6),('高光',c,7),('白焰',tuple(.44+.56*x for x in c),15),
          ('辉尘',b,.81),('暗辉',a,.33),('掠影',a,4.8),('微光',c,1.65)]]
    def glow(self,center,energy,size=.24):
        l=bpy.data.lights.new('FX · 反照','POINT')
        l.shadow_soft_size=size
        l.color=self.col[1]
        light=bpy.data.objects.new(self.uid+' · 反照',l)
        light.parent=self.pivot
        self.vfx.objects.link(light);light.location=center
        animate(l,'energy',[(f,energy*power if power>.00011 else 0.) for f,power in RISE])
        light.hide_select=True
    def G(self,label,p=O):return Geometry(self,label,p)


    def flecks(self,p,n,extent,axial=0,label='逸散粒子',stable=False):
        rnd=self.rand
        g=self.G(label,p)
        for _ in range(n):
            a=rnd.uniform(-pi,pi)
            d=V((cos(a)+axial,rnd.uniform(-.65,.45),sin(a)*(.63 if axial else 1)))
            t=rnd.uniform(.2,1.04)
            s=p+d*extent*t
            size=extent*rnd.uniform(.002,.014)*(1-.49*t)
            g.jewel(s,size,rnd.choice([0,1,2,4,4,6,7]),d,rnd.choice([1,1.3,2.2,4.4,5.7]),a)
        ob=g.build(DUST,stable)
        animate(ob,'location',[(1,p),(13,p),(17,p),(24,p+V((axial*.023,.018,.045))),(33,p+V((axial*.05,.03,-.04)))])
    def shock_ring(self,p,radius,count=10,axis=0,phase=.0,power=1):
        g=self.G('分段脉冲环',p)
        a=Z*radius
        b=(Y+X*.036)*radius if axis==0 else X*radius
        for i in range(count):
            q=phase+i*tau/count
            g.arc(p,a,b,q,tau/count*(.89-.16*(i%3)),lambda t:.012*radius*(.27+taper(t))*power,1 if i%3 else 2,10)
            if i%2==0:g.arc(p,a*1.10,b*1.10,q,tau/count*.69,.007*radius*power,0,7)
            v=a*cos(q)+b*sin(q)
            g.jewel(p+v*1.17,.012*radius*power,7,v,2.8)
        ob=g.build(ORB)
        animate(ob,'rotation_euler',[(f,(q if axis==0 else 0,q if axis else 0,0)) for f,q in
                                    [(1,-.68),(11,-.23),(17,0),(23,.35),(38,.92)]])
    def wave(self,mouth,factor):
        r=self.rand
        style=self.style
        subtle=style=='mist'
        long=style in ('sun','pierce','dragon','purple','storm','plasma')
        scale=factor*(.59 if subtle else 1)
        p=mouth-X*.003
        # Three independently timed layers: hot core, cooler edge carriers,
        # and the particles that keep moving after the flash has collapsed.
        g=self.G('焰芯',p)
        length=(.30 if long else .215 if style!='salvo' else .18)*scale
        core=(.009 if long else .013)*scale
        center=[p+X*length*(i/16) for i in range(17)]
        g.strip(center,lambda t:core*1.33*blade(t),lambda t:3 if t<.38 else 2)
        g.strip(center,lambda t:core*blade(t),2,Z)
        g.jewel(p+X*.023*scale,core*1.53,3,X,1.48)
        g.build(PEAK)
        g=self.G('脉冲锋面',p)
        branches=9 if style in ('salvo','rage','judge') else 6 if style=='spiral' else 7
        if long:branches=5
        for j in range(branches):
            a=j*tau/branches+r.uniform(-.14,.14)
            dir=Z*cos(a)+Y*sin(a)
            tangent=Z*sin(a)-Y*cos(a)
            width=r.uniform(.014,.036) if long else r.uniform(.045,.115)
            if style=='salvo':width*=1.44
            height=length*r.uniform(.52,1.1)
            control=r.uniform(.02,.08)
            pts=[]
            for k in range(13):
                t=k/12
                d=p+X*height*t+dir*width*scale*(.05+t*.81+sin(t*pi)*.19)
                d+=tangent*scale*(control*.36*sin(pi*t)+.004*sin(4*pi*t+a)*t)
                pts.append(d)
            g.strip(pts,lambda t:scale*(.001+.008*wing(t))*(.65 if long else 1),
                  lambda t:2 if t<.33 else (1 if j%2 else 6) if t<.72 else 0)
            if not long:
                flare=p+X*.033*scale
                d=dir*.045+X*r.uniform(.002,.061)
                g.jewel(flare+d*scale*.73,.0041*scale,1,d,7.2)
        g.build(RISE)
        self.flecks(p,34 if subtle else 70,.15*scale,1.04)
        self.glow(p+V((.03,-.12,.018))*scale,(.48 if subtle else 1.85)*factor,.14)
        if style in ('mist','spiral','solar','plasma','storm','ice','judge','rage','pierce','purple','sun','dragon','fury','dusk'):
            self.shock_ring(p+X*.051*scale,.083*scale,8)
        if long or style in ('judge','dusk','fury','ice','rage','ember'):
            g=self.G('轨迹与余光',p)
            for i in range(3 if long else 2):
                phase=i*tau/(3 if long else 2)
                pts=[]
                for k in range(65):
                    t=k/64
                    a=phase+tau*t*(1.45 if long else .91)
                    radial=(.014+.076*taper(t))*(1-t*.55)
                    pts.append(p+scale*(X*(.30*t)+(Y*sin(a)+Z*cos(a))*radial))
                g.strip(pts,lambda t:scale*.0033*taper(t),1 if i else 6)
            if style in ('dragon','purple','sun','pierce'):
                for t in [-1,1]:
                    g.strip([p+scale*(X*i/200.+Z*.026*t*sin(i/64*pi)+Y*.03*t) for i in range(65)],
                            lambda t:scale*.0013*wing(t),2)
            if style in ('rage','judge','ember','ice'):
                for j in range(15):
                    a=r.uniform(-pi,pi)
                    d=V((r.uniform(.05,.18),sin(a)*.12,cos(a)*.12))
                    point=p+scale*d*r.uniform(.58,1.13)
                    g.jewel(point,scale*r.uniform(.003,.012),r.choice([0,1,2,6]),d,r.uniform(2,5.4),a)
            ob=g.build(RISE)
            animate(ob,'rotation_euler',[(f,(q,0,0)) for f,q in [(9,-1.02),(17,0),(24,1.15)]])
        if style in ('sun','pierce','purple'):
            self.shock_ring(p+X*.202*scale,(.127 if style=='sun' else .072)*scale,14,.0,phase=.23)
    def emblem(self,p,radius,style):
        r=self.rand
        g=self.G('徽记与环晕',p)
        for k in range(12):
            a=k*tau/12
            d=X*cos(a)+Z*sin(a)
            p1=p+d*radius
            g.jewel(p1,radius*(.037 if k%3==0 else .021),1 if k%3 else 2,d,1.9 if k%3 else 4,a)
            if k%2==0:
                g.arc(p,X*radius*.81,Z*radius*.81,a+.14,.78,lambda t:.024*radius*taper(t),2,12)
        for i in range(6):
            a=i*tau/6
            g.arc(p,X*radius*.62,Z*radius*.62,a,.9,.011*radius,1,12)
        g.build(ORB)
    def trail(self):
        r=self.rand;style=self.style
        p=V((-.035,0,0))
        g=self.G('绕身气流',p)
        count=5 if style in ('fury','dragon','storm') else 3
        twist=-1 if style in ['dragon','dusk','rage'] else 1
        for j in range(count):
            phase=tau*j/count
            pts=[]
            for k in range(91):
                t=k/90
                radius=.09+.084*taper(t)
                a=phase+t*tau*twist*(.86 if style!='dragon' else 1.34)
                pts.append(V((-.49+1.03*t,.09+radius*sin(a),
                              -.02+.137*t+radius*cos(a)*(.77 if style=='ice' else 1))))
            g.strip(pts,lambda t:(.00115+.00113*(j%2))*taper(t),4 if j%2 else 0)
            if j==1:g.strip([v+Z*.012 for v in pts[29:67]],lambda t:.00085*taper(t),2)
            if style=='storm':
                for i in range(0,80,15):g.bolt(pts[i],pts[i+10],.0026,2,.015,11)
        g.build(ORB)
        d=self.G('流星与标记',p)
        for i in range(58):
            x=r.uniform(-.57,.54)
            side=r.choice([-1,1])
            q=V((x,r.uniform(-.08,.26),side*r.uniform(.112,.245)+.09*x))
            d.jewel(q,r.uniform(.0009,.0038),r.choice([4,1,0,6,7]),X+Z*.15,r.uniform(1,6),x)
        ob=d.build(ORB)
        animate(ob,'location',[(7,p-X*.156),(17,p),(27,p+X*.16)])
        if style in ('dragon','sun','judge','storm','rage','pierce'):
            self.emblem(V((-.105,.23,.048)),.231 if self.intensified else .188,style)
        if style=='dragon':
            g=self.G('双螺旋飞鳞',p)
            for i in range(24):
                t=i/23;x=-.51+.83*t
                a=t*tau*1.08
                q=V((x,.10+.21*sin(a),.07+.205*cos(a)))
                g.jewel(q,.004+.008*taper(t),1 if i%4 else 2,V((1,.15,.32*sin(a))),2.45,a)
            g.build(ORB)
        if style=='viper':
            for hand,label,pts in self.subject:
                if '配刃' in hand and '弯刃' in label:
                    lo,hi=bounds(pts);center=(lo+hi)*.5-Y*.018
                    g=self.G('配刃回旋',center)
                    for j in range(4):
                        g.arc(center,X*(.35+j*.012),Z*(.09+j*.009),j*.47,.94*pi,lambda t:.005*wing(t),[0,6,1,2][j],35)
                    g.build(RISE)
                    break
    def arrow(self):
        g=self.G('蓄能箭影')
        p=self.mouths[0]
        for j in range(3):
            q=p+Z*(j-1)*.073
            g.strip([q+X*(i*.011-.137) for i in range(33)],lambda t:.004*wing(t),2)
            g.jewel(q+X*.218,.012,3 if j==1 else 1,X,3)
        for i in range(10):
            start=V((-.082,.025,(i-4.5)*.075))
            tip=p+X*.064
            seq=[start.lerp(tip,j/25)+V((0,sin(j*pi/25)*.095,sin(j*pi/25)*.05*(-1)**i)) for j in range(26)]
            g.strip(seq,lambda t:.0023*taper(t),1 if i%2 else 0)
        ob=g.build(RISE)
        animate(ob,'location',[(9,-X*.11),(17,O),(25,X*.45)])
        self.shock_ring(p+X*.11,.187,14)
        self.flecks(p,70,.23,.47)
        self.glow(p-Y*.11,1.54)


    def slash(self):
        rnd=self.rand;style=self.style
        # Curved edge bands wrap around the volume of the prop. Their high
        # points can pass behind the model, leaving its silhouette legible.
        if style in ('torrent','spin'):
            for j in range(3):
                pivot=V((0,.02,(j-1)*.115))
                g=self.G('旋风环带 '+str(j+1),pivot)
                rx=.55-.028*j
                u=X*rx+Z*(j-1)*.083
                v=Y*.46+Z*.126
                phase=tau*j/3
                for k in range(4):
                    amount=1-k*.039
                    g.arc(pivot,u*amount,v*amount,phase+.44*k,pi*1.42,
                          lambda t:(.0029+.006*(k==0))*wing(t),[0,1,2,6][k],72)
                for i in range(17):
                    a=rnd.uniform(0,tau)
                    d=u*cos(a)+v*sin(a)
                    g.jewel(pivot+d*rnd.uniform(.8,1.12),rnd.uniform(.001,.004),rnd.choice([1,4,7]),-u*sin(a)+v*cos(a),4)
                ob=g.build(ORB)
                animate(ob,'rotation_euler',[(f,(.025*k,.05*k,k)) for f,k in [(4,-1.88),(14,-.66),(17,0),(23,1.86),(31,2.78)]])
            self.flecks(O,70,.54)
            self.glow(V((.16,-.23,.13)),1.61)
        elif style=='claw':
            g=self.G('交叉爪痕')
            rad=max(.28,self.size.z*.55)
            for j in range(3):
                for k in [-1,1]:
                    middle=V((k*(.16+j*.056),-.09+.018*j,0))
                    seq=[]
                    for i in range(42):
                        t=i/41
                        seq.append(middle+V((k*(t-.5)*.53,.28*(2*t-1)**2,rad*(1-2*t)+.061*sin(pi*t))))
                    g.strip(seq,lambda t:.012*wing(t),1 if j else 2)
                    g.strip([p+X*.016 for p in seq],lambda t:.002*taper(t),6)
            g.build(PEAK)
            self.flecks(V((0,0,.14)),95,max(.36,rad))
            self.glow(V((0,-.28,.13)),2.17)
        else:
            p=V((.115,.06,.056))
            g=self.G('刀光主弧',p)
            for i in range(5):
                radius=.61-.022*i
                u=X*radius+Z*.199
                v=Z*(.274-.012*i)+Y*.342
                phase=(-.47+i*.088)
                g.arc(p,u,v,phase,-pi*(.86+.122*(i%2)),
                      lambda t:(.019 if i==0 else .005 if i==1 else .002)*taper(t),[1,2,6,0,4][i],82)
            ob=g.build(RISE)
            animate(ob,'rotation_euler',[(f,(0,k,0)) for f,k in [(9,-.42),(17,0),(23,.31)]])
            self.flecks(V((.375,0,-.048)),74,.21,-.05)
            self.glow(V((.42,-.09,-.16)),1.51)
            if style=='shatter':
                g=self.G('撞击碎片',X*.406)
                for i in range(38):
                    a=rnd.uniform(-pi,pi)
                    d=V((cos(a),rnd.uniform(-.6,.8),sin(a)))
                    g.jewel(X*.406+d*rnd.uniform(.09,.22),rnd.uniform(.003,.016),
                            rnd.choice([0,4,6,7]),d,rnd.uniform(1.9,5.1),a)
                g.build(PEAK)
            elif style=='beam':self.trail()
    def burst(self):
        rnd=self.rand;style=self.style
        r=.54 if self.size.z>.77 else .49
        n={'echo':12,'flash':26,'venom':16,'frostburst':6,'flareup':14,'blossom':22,
           'royal':12,'orbit':12,'splash':16,'nova':19}.get(style,10)
        p=V((.006,.22,-.08 if self.size.z>.65 else -.03))
        g=self.G('外放光芒',p)
        for i in range(n):
            a=tau*(i+.2)/n
            d=V((cos(a),rnd.uniform(-.13,.3),sin(a)))
            side=V((-sin(a),0,cos(a)))
            length=r*rnd.uniform(1.05,1.48)
            if style=='flash':length*=1.17
            if style=='squash':length*=1.06+.09*(i%2)
            base=p+d*(.17*r)
            q=p+d*length
            if style=='frostburst':
                for a0 in [-.035,0,.035]:
                    g.strip([base.lerp(q,t/10)+side*a0 for t in range(11)],lambda t:.014*wing(t),2 if not a0 else 1)
                for f in [.48,.68,.85]:
                    for s in [-1,1]:
                        u=base.lerp(q,f);v=u+(d+side*s)*.116
                        g.jewel((u+v)/2,.013,1 if f!=.68 else 2,v-u,6.2)
                        g.bolt(u,v,.007,2,.003,4)
            elif style in ('nova','venom'):
                g.bolt(base,q,.008,2 if i%2 else 6,.044,17)
                g.jewel(q,.015 if style=='venom' else .008,1,d,2.8,a)
            elif style not in ('echo','orbit'):
                spread=.15 if style=='blossom' else .042
                lateral=rnd.uniform(-spread,spread)
                pts=[]
                for j in range(31):
                    t=j/30
                    pts.append(base.lerp(q,t)+side*(lateral*t**2)-Z*(.17*t**3 if style=='blossom' else .0))
                g.strip(pts,lambda t:(.011+.012*(i%4==0))*wing(t),[1,6,2,0][i%4])
                g.jewel(q,.033 if style=='blossom' else .005,[0,1,2,6][i%4],side,.7 if style=='blossom' else 5.2,a)
            else:
                g.jewel(q,.01,1,d,5.9,a)
        g.build(RISE)
        self.shock_ring(p,r,15,1,.05,1.15)
        if style in ('orbit','echo','royal','nova','flash','squash'):
            self.shock_ring(p,.713*r,11,1,.23,1.12)
            self.emblem(p,.99*r,style)
        if style in ('orbit','echo','royal','nova','venom','frostburst'):
            g=self.G('悬浮星轨',p)
            for k in range(3):
                u=X*(.61-k*.023)+Z*((1-k)*.44)
                v=Y*.61+Z*(.146+.021*k)
                g.arc(O,u,v,pi*.5+k,pi*1.83,lambda t:(.005+k*.0006)*taper(t),[2,1,6][k],96)
                for i in range(9):
                    a=tau*i/9
                    g.jewel(u*cos(a)+v*sin(a),rnd.uniform(.006,.021),1 if i%2 else 0,-u*sin(a)+v*cos(a),2.3,a)
            ob=g.build(ORB)
            animate(ob,'rotation_euler',[(f,(0,q,0)) for f,q in [(9,-.34),(17,0),(34,.57)]])
        if style=='flareup':
            g=self.G('第二重焰环',p)
            for i in range(22):
                a=i*tau/22
                d=V((cos(a),.33,sin(a)))
                g.jewel(p+d*.49,.018,6 if i%2 else 2,d,4.2,a)
            g.build([(1,0),(15,0),(17,.31),(24,1.42),(32,0),(48,0)])
        self.flecks(p,164,.77,0)
        self.glow(V((.25,-.16,.18)),2.4,.35)
    def field(self):
        rnd=self.rand;style=self.style
        p=V((0,.05,-self.size.z*.49))
        g=self.G('投影底盘',p)
        for i in range(3):
            base=p+Z*i*.018
            r=max(.39,self.size.x*.67)*(.96-.13*i)
            g.arc(base,X*r,Y*r,0,tau,.0031 if i==0 else .0017,[1,4,2][i],94)
            for j in range(32):
                a=j*tau/32
                d=X*cos(a)+Y*sin(a)
                g.jewel(base+d*r*1.11,.0024,2 if j%4==0 else 4,d,4 if j%4==0 else 1.7,a)
        ob=g.build(ORB,True)
        animate(ob,'rotation_euler',[(f,(0,0,q)) for f,q in [(9,-.43),(17,0),(32,.91)]])
        pivot=V((0,.22,0))
        g=self.G('升起的光迹',pivot)
        for i in range(55):
            a=rnd.uniform(-pi,pi)
            width=.51+.14*rnd.random()
            s=V((cos(a)*width,sin(a)*width*.56,rnd.uniform(-.32,.4)))
            g.jewel(s,.0031 if style=='glint' else .0054,rnd.choice([0,1,4,7]),Z,rnd.uniform(1,6))
        ob=g.build(ORB,True)
        animate(ob,'location',[(f,pivot+Z*k) for f,k in [(4,-.4),(17,0),(34,.51)]])
        if style=='column':self.shock_ring(pivot,.62,12,1)
        if style=='wind':self.trail()
        if style=='cross':
            g=self.G('十字光标',pivot)
            for t in [-1,1]:
                point=pivot+X*.61*t
                for d in (X,Z):g.strip([point-d*.092,point+d*.092],.018,2)
            g.build(RISE)
        self.glow(p-Y*.31,.95)
    def safe_frame(self):
        # Reserve room for trails without shrinking the subject to accommodate
        # empty space in the bounds of rotated mesh parts.
        point_cloud=[p for _,_,pts in self.subject for p in pts]
        cam=self.cam
        inv=cam.matrix_world.inverted()
        minspan=cam.data.ortho_scale
        for frame in (1,8,17,24,32,48):
            self.scene.frame_set(frame)
            transform=inv @ self.pivot.matrix_world
            local=[transform@p for p in point_cloud]
            if frame==KEY:
                for ob in self.vfx.objects:
                    if ob.type!='MESH':continue
                    view=inv @ ob.matrix_world
                    local.extend(view@p.co for p in ob.data.vertices)
            lo,hi=bounds(local)
            k=2.12 if frame==KEY else 2.045
            minspan=max(minspan,k*max(hi.x,-lo.x,self.ratio*hi.y,-self.ratio*lo.y))
        cam.data.ortho_scale=minspan
        self.scene.frame_set(KEY)
    def make(self):
        style=self.style
        if style=='bow':self.arrow()
        elif style in FIRE:
            for idx,m in enumerate(self.mouths):self.wave(m,.81 if len(self.mouths)>1 else 1)
            if style not in ('pulse','mist','salvo','spiral'):self.trail()
        elif style in EDGE:self.slash()
        elif style in ('glint','column','cross','wind','lift'):self.field()
        else:self.burst()
        self.scene.frame_set(KEY)
        self.safe_frame()
        text=bpy.data.texts.new('特效与静态物件.txt')
        text.write(self.scene.name+'\n\n'
            '使用 01 集合中的模型实例。02 集合控制效果网格与反射灯，可独立隐藏。\n'
            '时间线为两秒的原创演示。选择任意帧，使用 F12 渲染。主效果在第 17 帧。\n'
            '按数字键盘 0 查看相机。物件集合已保留在当前文件的资产浏览器内。\n'
            '模型名称用于历史对照。光纹、颜色及演示节奏属于独立设计。陈列光纹不代表游戏技能。\n'
            '原始资料    '+self.row['source']+'\n')
        bpy.context.view_layer.update()
        screen_style()
        for screen in bpy.data.screens:
            for a in screen.areas:
                if a.type!='VIEW_3D':continue
                sp=a.spaces.active;sp.clip_start=.0003;sp.show_gizmo=True
                sp.overlay.show_overlays=False
                sp.shading.color_type='MATERIAL'
                rv=sp.region_3d
                rv.view_perspective='CAMERA'
                rv.view_camera_zoom=7
                rv.view_location=O
                rv.view_distance=2
        for o in self.lights.objects:
            if o.type=='LIGHT':o.hide_set(True)
        for o in self.vfx.objects:
            if o.type=='LIGHT':o.hide_set(True)
    def save(self,dst):
        self.scene.frame_set(KEY)
        self.scene.render.filepath='//output/'+self.uid+'-'
        dst.parent.mkdir(exist_ok=True,parents=True)
        result=bpy.ops.wm.save_as_mainfile(filepath=str(dst),compress=True,check_existing=False)
        assert 'FINISHED' in result
    def render(self,dst,frame):
        self.scene.frame_set(frame)
        dst.parent.mkdir(exist_ok=True,parents=True)
        self.scene.render.filepath=str(dst)
        bpy.ops.render.render(write_still=True)

def args():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--studio',type=Path,default=ROOT/'studio')
    p.add_argument('--scenes',type=Path)
    p.add_argument('--out',type=Path)
    p.add_argument('--samples',type=int,default=10)
    p.add_argument('--width',type=int,default=1280)
    p.add_argument('--frames',default=str(KEY))
    p.add_argument('--only',default='')
    p.add_argument('--resume',action='store_true')
    p.add_argument('--profile',type=Path)
    return p.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])

def main():
    a=args();rows=read_rows();index={r['id']:r for r in rows}
    if a.profile:
        with a.profile.open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.writer(f,lineterminator='\n')
            w.writerow(['编号','名称','特效编号','特效名称','色彩','主色','辅色','高光'])
            for r in rows:
                style,theme=profile(r)
                w.writerow([r['id'],r['name'],style,STYLE_NAMES[style],theme,*THEMES[theme]])
    if not a.out and not a.scenes:return
    beg=time.monotonic()
    ids=a.only.split(',') if a.only else list(index)
    frames=[int(i) for i in a.frames.split(',')]
    count=0
    for uid in ids:
        row=index[uid]
        blend=(a.scenes/chap(row['group'])/(uid+' FX.blend')).resolve() if a.scenes else None
        files=[(f,(a.out/(uid+'.png' if frames==[KEY] else f'{uid}-{f:03d}.png')).resolve()) for f in frames] if a.out else []
        if a.resume and (not blend or blend.is_file()) and all(p.is_file() for f,p in files):continue
        obj=Stage(row,a.studio.resolve(),a.width,a.samples)
        obj.make()
        print('VFX',uid,obj.style,obj.theme,len(obj.vfx.objects),round(obj.cam.data.ortho_scale,4),[tuple(round(x,3) for x in p) for p in obj.mouths],flush=True)
        if blend:obj.save(blend)
        for f,path in files:
            if a.resume and path.is_file():continue
            obj.render(path,f)
        count+=1
    print('VFX_DONE',count,round(time.monotonic()-beg,1),flush=True)

if __name__=='__main__':main()
