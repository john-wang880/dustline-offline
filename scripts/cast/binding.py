"""Recover individual hand props from display layouts and bind their moving parts.

All figures are offsets in the local coordinates of the decorative meshes.
No internal or functional weapon components are modelled.
"""
from .rig import *
from dataclasses import dataclass,field
import sys,csv,json
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def rows(name):
    with (ROOT/'catalog'/name).open(encoding='utf-8-sig') as f:return list(csv.DictReader(f))
ITEMS={r['id']:r for r in rows('armory.csv')}
RULES={r['编号']:r for r in rows('gameplay.csv')}
HUES={r['编号']:r for r in rows('fx.csv')}
TWINS={'uzi':(19.5,23,2.75,-3,0),'fmg':(24.5,24,3.2,-1,1.6),
       'maul':(21.45,19.56,2.97,-1.2,0),'antlers':(18.91,24.19,4.07,-6,0),
       'fang':(14.89,13.42,2.91,-2.6,0),'tonfa':(11.88,22.73,3.67,-2.21,0),
       'gauntlet':(20.91,17.81,4.14,-5.76,4.19),'claw':(23.17,22.13,4.36,-1.47,2.11),
       'talon':(23.17,22.13,4.36,-1.47,2.11)}
BLADE_GRIPS={'axe':(-31,0,0),'shovel':(-29,0,0),'bat':(-31.6,0,0),'saber':(-11.1,0,0),
              'pickaxe':(-43,0,-1.28),'crowbar':(-22,0,0),'flail':(-30,0,0),
              'club':(-33,0,0),'bottle':(-11.06,0,0),'hero':(-12,0,0),
              'scythe':(-63,0,0),'sickles':(-34,0,0),'tonfa':(-8,0,-8.24),
              'nunchaku':(-19,0,8.71),'antlers':(-11,0,0),'brick':(-4,0,0),
              'saw':(-24.04,0,3.23),'mechsword':(-12,0,0)}
GRIPS={'awm':(-3,0,-2.19),'svd':(-2.76,0,-3.76),'scout':(-6.32,0,-1.08),
       'm3':(-5.95,0,-1.2),'p90':(-3.72,0,-2.15),'kac':(-16.56,0,4.33),
       'rotary':(-24.83,-4.54,5.81),'lever':(-7.38,0,-1.26),
       'compound':(.44,0,-3.01),'sling':(0,0,-8.57),'mauser':(-3.94,0,-4.78),
       'flint':(-9.56,0,-5.63),'pod':(-17,0,-11.2),'cannon':(-16,0,-8.97),
       'mk':(-2.51,0,-5.33),'rage':(-2.42,0,-6.02),'launcher':(-2.24,0,-5.84)}
SUPPORT={'rotary':(-.91,0,21.36),'kac':(21.92,0,14.96),'m3':(27,0,1.8),
         'lever':(19,0,3.27),'pp19':(22.6,0,-2.48),'p90':(16.75,0,3.81),
         'mk':(33.32,0,-5.13),'rage':(34.12,0,-4.23),'cross':(21,0,2.95),
         'm249':(24.32,0,2.6),'barrett':(22,0,4.18),'scout':(17,0,4.13),
         'stg':(18,0,4.42),'judge':(23,0,3.08),'tommy':(25,0,2.24),
         'mp5':(21.15,0,4.56),'awm':(21.21,0,3.28),'svd':(24,0,5.38),
         'saw':(-1.4,0,12.71),'pod':(1,0,-11.2),'cannon':(4,0,-9.01)}
MAG={'弹匣','弹鼓','下方螺旋筒外观','外置箱与带饰','顶部透明仓外观','转轮外壳','轮形组件'}
MITTS=('gloves','gauntlet','claw','talon','paw','knuckle')
def nominal(sh):
    if sh=='saw':return 'saw'
    if sh in MITTS:return 'fist'
    if sh in ('tonfa',):return 'stick'
    return 'blade'
def centre(points):
    lo=V(min(v) for v in zip(*points));hi=V(max(v) for v in zip(*points))
    return (hi+lo)*.5
def initial(h,sh):
    if not h:
        if sh=='scythe':return T((15,0,1))@R('Y',-74)@R('Y',-90)
        if sh=='sling':return R('Z',90)
        if sh=='cross':return R('X',26)
        return M.Identity(4)
    s=1 if h=='左' else -1
    if sh=='viper':
        return (at((0,2.84,5.14),(0,-7,0)) if h=='手枪' else at((9.73,-2.67,-7.48),(0,-10,0))@S(.89))
    if sh in ('gloves','paw'):
        return at((-s*10.69,s*1.64,-s*4.61),(14 if s==1 else -119,-78 if s==1 else -92,0))@S(1,1,s)@R('Y',-90)
    if sh=='sickles':
        return at((-s*25.61,s*3.56,s*10.41),(0,-81 if s==1 else 99,0))@R('Y',-90)
    dx,dz,dy,tilt,twist=TWINS.get(sh,(15.16,16.35,2.49,-2.2,1))
    return at((-s*dx/2,s*dy,s*dz/2),(0,s*tilt,s*twist))@S(1,s,1)
def profile(row,h,parts):
    sh=row['shape'];uid=row['id']
    if sh in ('compound','sling'):kind='pull'
    elif uid[0]=='D':kind='toss'
    elif uid[0]=='C' or uid in ('E002','E004','E007','E008') or h=='配刃':kind=nominal(sh)
    elif uid[0]=='B':kind='pistol'
    else:kind='rifle'
    hand=1 if h in ('左','配刃') or kind=='pull' else -1
    origin=initial(h,sh).inverted()
    a={key:[origin@v for v in pts] for key,pts in parts.items()}
    mag=None
    scale=1.
    if kind in ('stick','blade','saw'):
        grip=V(BLADE_GRIPS.get(sh,(-7.91,0,0)))
        if sh=='viper':grip=V((-8.62,0,0))
    elif kind=='fist':
        grip=V((0,0,0))
        if sh in ('claw','talon','gauntlet'):grip=V((.43,0,.7));scale=.934
        if sh=='knuckle':grip=V((0,0,1.49));scale=.447
        if sh in ('gloves','paw'):grip=V((7,0,0));scale=.93
    elif kind=='toss':
        pts=sum(a.values(),[])
        grip=centre(pts)
        if sh not in ('football','cake','sweet','heart'):grip.z-=.63
        dx=max(p.x for p in pts)-min(p.x for p in pts)
        scale=min(1.,12/dx)
    else:
        handle=next((key for key in ('握把','握柄与底盖','弧形握把') if key in a),None)
        if sh in GRIPS:grip=V(GRIPS[sh])
        elif handle:
            grip=centre(a[handle])
            if handle=='握把' and grip.x>2:grip.x=-2.16
            grip.z-=.39
        else:raise ValueError((uid,sh,h,a.keys()))
        mag=next((key for key in a if key in MAG and sh!='rotary'),None)
        if sh=='g11':mag=None
        if sh=='compound':mag=next(key for key in a if key.startswith('主箭'))
        if sh=='cross':mag='单独弩箭'
        if sh=='sling':mag='独立装饰球'
        if sh=='rotary':mag='补能单元'
        if not mag and kind=='pistol' and sh not in ('snow','flint'):mag='装饰底匣'
        if sh in ('barrett','m96','m200','dsr','q10','lr4','mk','rage','inferno'):scale=.93
        if sh in ('pod','cannon'):scale=.82
    hold=S(scale)@T(-grip)@origin
    xs=[(q.x-grip.x)*scale for k,pts in a.items() for q in pts]
    assist=(V(SUPPORT.get(sh,(23.85,0,4.59)))-grip)*scale
    if sh not in SUPPORT and kind=='rifle':
        external=next((key for key in ('前护木','前护罩','前托','双层外管','木质前护罩','流线式机匣') if key in a),None)
        if external:
            verts=[pt for pt in a[external] if abs(pt.x-24)<8.91]
            if len(verts)>3:assist.z=(clamp(min(pt.z for pt in verts)+3,1,6.65)-grip.z)*scale
    if sh in ('compound','sling'):assist=V((-39.61,-2.33,3.4))-grip if sh=='compound' else V((-8.7,0,16.86))
    center=V((12.77,0,-3.61))
    if mag in a:
        v=a[mag]
        center=(centre(v)-grip)*scale
        if mag=='弹匣' and min(p.z for p in v)<-6.2:
            sub=[p for p in v if p.z<min(p.z for p in v)+6.55]
            if sub:center=(centre(sub)-grip)*scale
    elif mag=='装饰底匣':center=V((-.91,0,-6.51))
    elif mag=='补能单元':center=V((23.6,4.5,-16.97))
    if sh=='sling':center=assist.copy()
    muzzle=max(xs)
    tip=V((muzzle,0,0))
    if '枪口外罩' in a:
        v=a['枪口外罩']
        top=max(p.x for p in v)
        tip=(centre([p for p in v if p.x>top-1.8])-grip)*scale
        tip.x=(top-grip.x)*scale
    elif kind in ('rifle','pistol'):tip.z=(5.56-grip.z)*scale
    if sh=='rotary':tip.y=4.54;tip.z=5.49-grip.z
    return Mount(uid,sh,h,hand,kind,hold,assist,center,tip,-min(xs),mag)
@dataclass
class Mount:
    uid:str
    shape:str
    label:str
    side:int
    kind:str
    matrix:M
    support:V
    center:V
    tip:V
    rear:float
    mag:str
    nodes:dict=field(default_factory=dict)
    @property
    def mode(self):return RULES.get(self.uid,{}).get('换弹方式','整匣换弹')
    @property
    def name(self):return self.uid+' '+(self.label or '主手')
    @property
    def bone(self):return 'Hand'+('.L' if self.side==1 else '.R')
    def __str__(self):return f'{self.name} {self.shape} {self.kind} {self.mag} @{self.center} rear {self.rear:.1f}'
def active(uid):
    import geometry as g
    from workshop import draw,armory_trim,patrol_markings
    row=ITEMS[uid]
    st=g.begin(row);draw(row);armory_trim(row);patrol_markings(row)
    meshes={}
    for (hand,k),bundle in st.parts.items():
        meshes.setdefault(hand,{})[k]=[V(v)/unit for v in bundle.V]
    mounts=[profile(row,h,m) for h,m in meshes.items()]
    return sorted(mounts,key=lambda m:m.side)

def pivot(coll,name,parent=None):
    x=bpy.data.objects.new(name,None);x.empty_display_size=.025
    x.empty_display_type='PLAIN_AXES';coll.objects.link(x)
    if parent:x.parent=parent
    x.rotation_mode='QUATERNION'
    return x
def pivot_of(m,coll,key):
    if key not in m.nodes:
        m.nodes[key]=pivot(coll,m.name+' · '+key,m.nodes.get('Weapon') if key!='Weapon' else None)
    return m.nodes[key]
def mesh_props(uid,coll):
    import geometry as g
    import finishes
    finishes._registry.clear()
    mounts=active(uid)
    groups={a.label:a for a in mounts}
    for a in mounts:pivot_of(a,coll,'Weapon')
    for h,obj in g.make_meshes(coll,uid):
        m=groups[h];part=obj['部件']
        ob=part==m.mag
        track='Weapon'
        if ob:
            track='Feed'
        elif part in ('套筒外观','套筒','宽肩套筒','侧柄','滑动前托','霰弹短机匣'):track='Slide'
        elif part=='六联装外观':track='Spin'
        elif part.startswith('备用箭 · '):track='Spare'
        elif part in ('弓弦','弧形系带'):
            # The two deforming halves are made separately below. Retain the limbs.
            bpy.data.objects.remove(obj,do_unlink=True)
            continue
        elif part in ('上盖与拉环','顶部装置'):track='Pin'
        obj.parent=pivot_of(m,coll,track)
        obj.data.transform(native(m.matrix))
        if m.matrix.to_3x3().determinant()<0:obj.data.flip_normals()
        if track=='Feed' and m.shape=='sling':
            center=centre([v.co/unit for v in obj.data.vertices]);obj.data.transform(T((m.center-center)*unit))
        obj.data.update()
        uv_sides(obj.data)
    for m in mounts:
        if m.kind=='pull':
            sling=m.shape=='sling'
            for key,anchor in string_bases(m):
                node=pivot_of(m,coll,key)
                p=Sculpt(uid,{**BASE})
                p.section(key)
                p.tube(O,Z*10,.57 if sling else .205,'brass' if sling else 'metal',10,be=0)
                if not sling:p.tube(Z*9.06,Z*10,.35,'rubber',9,be=.006)
                for obj in p.finish(None,coll):obj.parent=node
            if not sling:
                p=Sculpt(uid,BASE)
                p.section('交叉副弦')
                for s in (-1,1):p.tube((-33.51,s*.19,3.01-38*s),(-29.45,s*.19,3.01+38*s),.104,'gunmetal',8,be=0)
                for obj in p.finish(None,coll):obj.parent=m.nodes['Weapon']
        custom=m.mag in ('装饰底匣','补能单元')
        if custom or m.mode=='逐发补入' or m.shape in ('snow','flint'):
            p=Sculpt(m.uid,{**BASE,'copper':('d68854',.56,.44),'case':('773738',.13,.52)})
            node=pivot_of(m,coll,'Feed')
            if m.mag=='装饰底匣':
                p.section('道具匣底 '+m.label)
                with p.local(at(m.center,(0,14,0))):
                    p.box((0,0,4.17),(4.64,2.67,9.26),'gunmetal',.37,cut=.61)
                    p.box((0,0,-.02),(5.31,3.79,1.16),'rubber',.31,cut=.63)
                    p.box((0,0,-.53),(4.43,2.88,.48),'welt',.12)
                    for s in (-1,1):
                        p.box((0,s*1.29,4.87),(.92,.32,5.47),'rubber',.14)
                        for i in range(4):p.orb((0,s*1.42,2.87+i*1.27),(.24,.11,.24),'metal',8,5)
            elif m.mag=='补能单元':
                p.section('虚构能源盒')
                p.box(m.center,(11.1,9.31,7.81),'gunmetal',.62,cut=1.16)
                for s in (-1,1):
                    p.box(m.center+Y*(4.71*s),(8.21,.74,5.11),'welt',.24)
                    for i in (-1,0,1):p.box(m.center+Y*(5.08*s)+X*(2.25*i),(1.07,.51,3.42),'glow',.13)
            else:
                p.section('装填指示物')
                m.center=V((10.57,1.17,6.72))
                if m.shape=='snow':
                    m.center=V((18.4,1.32,15.68))
                    p.orb(m.center,3.23,'ceramic')
                elif m.shape=='flint':
                    p.orb(m.center,1.61,'copper')
                else:
                    p.tube(m.center-X*3.42,m.center+X*3.44,1.06,'case',14)
                    p.tube(m.center-X*3.47,m.center-X*1.96,1.14,'copper',14)
                    p.tube(m.center-X*3.69,m.center-X*3.22,1.23,'brass',14)
            for obj in p.finish(None,coll):obj.parent=node
        assert m.mag is None or 'Feed' in m.nodes,(m.uid,m.mag)
        for name,ob in m.nodes.items():
            ob['模型编号']=uid;ob['部件动作']=name
    return mounts

def string_bases(m):
    if m.shape=='sling':return (('StringA',V((-.41,-8.37,20.12))),('StringB',V((-.41,8.37,20.12))))
    return (('StringA',V((-40.06,0,40.08))),('StringB',V((-40.06,0,-35.77))))
