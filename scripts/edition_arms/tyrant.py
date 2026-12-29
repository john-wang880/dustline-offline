"""A093. Black ceramic and honey amber, with a separate lower five-ray cue."""
import bpy
from .loom import *
from .fieldwork import materials,stud,flare

TITLE='曜石 · 金蜂巢'
LOWER=(32.51,0,-2.53)

def package(make,role):
    """Reuse the old single-pulse alt gesture while leaving the source ledger alone."""
    from cast.binding import RULES
    import json
    uid='A093'
    old=RULES[uid]
    # The original Routine only recognises its old display string as an alt take.
    # Limit that name to the local pose build. No file or data table is rewritten.
    RULES[uid]={**old,'右键':'下挂榴弹'}
    try:stats,groups,parts=make(uid,role,True)
    finally:RULES[uid]=old
    scene,rig,book,samples=parts
    title='下挂霰弹'
    book.rule=old
    book.alt=title
    take=next(x for x in book.takes if x.key=='alt')
    take.title=title
    next(x for x in stats['segments'] if x['key']=='alt')['title']=title
    scene['段落']=json.dumps(stats['segments'],ensure_ascii=False)
    action=rig.animation_data.action
    action['clip_index']=scene['段落']
    for marker in list(action.pose_markers)+list(scene.timeline_markers):
        if '下挂榴弹' in marker.name:marker.name=marker.name.replace('下挂榴弹',title)
    for text in bpy.data.texts:
        content=text.as_string()
        if '下挂榴弹' in content:text.from_string(content.replace('下挂榴弹',title))
    return stats,groups,parts

def lower_cue(fx,book,samples):
    from cast.bake import anode
    m=book.main
    for o in list(fx.objects):
        if o.name=='A093 下挂 · 远射':bpy.data.objects.remove(o,do_unlink=True)
        elif o.type=='LIGHT' and o.name.startswith('A093 '):
            o.animation_data_clear()
            pts=[q.get(m,'Weapon')@Matrix.Translation(m.matrix@V(LOWER) if q.mode=='alt' else m.tip)
                 for q in samples]
            anode(o,range(1,len(samples)+1),pts)

def comb(x,y,z,rows,cols,w=.58):
    for i in range(cols):
        for j in range(rows-i%2):
            a=x+i*w*1.69
            b=z+(j+i%2*.5)*w*1.93
            cy(a,b,y-.11*w,y+.31*w,w,'ink',6,.11*w,sm=False)
            cy(a,b,y+.29*w,y+.41*w,w*.76,'honey' if (i+j)%4==0 else 'amber',
               6,.076*w,sm=False)

def draw(p):
    import hardware
    materials(p)
    p.keep('尾托与下机匣','握把','扳机','弹匣','弹匣座','护圈延伸','前段')
    p.colors(body=('242a31',.43,.37),plate=('47525c',.68,.31),furn=('353333',.33,.43),
             trim=('d68f39',.72,.23),accent=('c0661c',.53,.29),light=('ff9d23',.09,.25),
             amber=('a94e23',.58,.31),honey=('f8a944',.64,.27),mica=('887466',.57,.31),
             ceramic=('15171b',.31,.23),redhot=('ff510e',.29,.21))
    p.patterns.update(ceramic='rubber',mica='blue',honey='blue')
    p.layer('悬脊')
    slab([(-10.67,8.66),(-5.47,12.57),(6.72,13.19),(20.73,10.35),
          (25.9,6.02),(7,7.26)],4.94,'ceramic',b=.42)
    cx(-7.94,11.18,11.57,1.97,'metal')
    cx(-8.07,-7.82,11.58,1.44,'lens')
    for x in (-7.66,-6.41,5.54,7.51):
        ring((x,0,11.57),X,2.02,.14,'trim' if x>3 else 'plate',20,6)
    hardware.muzzle(35.06,p.tip.z,5.1,1.39,'slot','metal')
    p.layer('肩部金甲')
    for s in BOTH:
        with moved(sy=s):
            slab([(-32.21,6.31),(-29.11,8.83),(-13.77,8.71),(-11.32,6.1),
                  (-18.88,1.04),(-26.11,.21),(-29.23,-1.87)],
                 1.13,'plate',2.91,.31,'trim')
            slab([(-30.66,5.84),(-26.03,7.71),(-16.23,7.77),(-21.38,2.51),
                  (-27.43,2.31)],.77,'ceramic',3.47,.21,'mica')
            comb(-27.11,3.81,3.47,4,7,.46)
            slab([(-28.06,1.13),(-23.58,1.31),(-17.41,4.27),(-12.71,7.36),
                  (-9.13,7.71),(-12.46,4.53),(-19.21,.59),(-25.43,-.74)],
                 .68,'honey',3.71,.19,'trim')
            sweep([(-31.11,3.24,-1.68),(-26.07,3.42,-1.83),(-16.39,3.36,-1.19),
                   (-11.13,3.16,1.51),(-9.43,3.19,3.61)],.19,'light',6)
            slab([(-15.41,7.66),(-9.87,10.71),(-2.41,11.57),(7.23,11.06),
                  (4.74,8.56),(-7.61,8.19),(-11.57,6.01)],.77,'plate',2.96,.18,'mica')
            for j in range(6):
                box(-6.96+1.72*j,9.93,.76,1.84,.36,'ink',3.36,.108,.23,21)
                box(-6.96+1.72*j,9.93,.24,1.29,.17,'amber',3.57,.064,.11,21)
            for x,z in ((-29.14,6.28),(-23.19,1.39),(-15.87,6.1),(-7.44,1.61)):
                stud(x,3.77,z,.36,'mica',True)
    p.layer('蜂巢铭饰')
    for s in BOTH:
        with moved(sy=s):
            slab([(-10.8,2.09),(-6.34,7.27),(1.8,8.87),(10.34,8.36),
                  (14.31,4.6),(11.44,1.62),(-2.47,.44)],
                 .91,'ceramic',2.97,.21,'trim')
            cy(-.74,4.82,3.21,4.14,4.67,'plate',8,.29,sm=False)
            cy(-.74,4.82,4.04,4.37,4.12,'honey',8,.11,sm=False)
            cy(-.74,4.82,4.33,4.59,3.66,'ink',8,.081,sm=False)
            for j in range(3):
                with moved(-.74,4.72,4.82,ry=120*j):
                    slab([(.31,.01),(1.46,-.61),(3.01,.34),(1.17,1.41)],
                         .27,'honey',b=.063,rim='trim')
                    gem(1.61,.16,.34,.34,'light',6)
            for j in range(3):
                box(5.83+j*1.66,5.17,1.07,4.49,.51,'plate',3.61,.17,.41,-17)
                box(5.83+j*1.66,5.17,.33,3.17,.24,'mica',3.91,.081,.16,-17)
    p.layer('扭力环',(-.74,0,4.82),lambda b:motion(ry=360*b.spin))
    for s in BOTH:
        with moved(sy=s):
            for j in range(3):
                dial(-.74,4.91,4.82,3.12,3.42,120*j+5,120*j+92,.27,'light',9)
                with moved(-.74,4.86,4.82,ry=-120*j):
                    gem(-.34,.04,3.17,.43,'trim',6)
    p.layer('前段钢饰')
    for s in BOTH:
        with moved(sy=s):
            slab([(8.76,8.17),(13.03,11.01),(21.84,10.14),(28.36,6.32),
                  (28.73,2.61),(23.61,1.36),(14.19,1.68)],.74,'plate',2.98,.2,'trim')
            slab([(12.17,7.02),(14.91,9.86),(20.11,9.19),(24.36,6.09),
                  (21.32,3.58),(15.04,3.66)],.76,'ceramic',3.31,.17,'mica')
            comb(15.43,3.71,4.66,4,6,.54)
            for j in range(3):
                box(23.77+j*1.47,6.98-.81*j,.81,4.63-.64*j,.54,
                    'honey',3.34,.14,.27,-26)
            sweep([(11.36,3.68,3.44),(14.32,3.61,2.77),(21.83,3.68,2.51),
                   (27.18,3.47,3.73)],.17,'light',6)
    p.layer('后置匣套',socket='Feed')
    for s in BOTH:
        with moved(sy=s):
            slab([(-20.34,-4.09),(-13.58,-4.34),(-12.04,-12.43),(-18.67,-13.11)],
                 .53,'ceramic',1.89,.16,'plate')
            for j in range(4):
                box(-18.61+1.39*j,-8.81,.71,4.93,.32,'plate',2.13,.094,.26,-11)
            box(-15.88,-12.39,7.63,.73,.43,'amber',2.07,.11,.21,-4)
    p.layer('下挂霰弹 · 外壳')
    slab([(11.28,1.36),(28.49,3.05),(28.56,-3.61),(23.52,-6.09),
          (14.72,-5.67),(10.26,-3.34)],5.41,'ceramic',b=.47)
    cx(16.08,31.8,-2.53,2.15,'metal')
    primary=g.state.parts.pop(('', '枪口外罩'))
    hardware.muzzle(30.4,-2.53,2.,2.24,'slot')
    g.state.parts['','下挂霰弹 · 端环']=g.state.parts.pop(('', '枪口外罩'))
    g.state.parts['','枪口外罩']=primary
    p.layer('下挂霰弹 · 独立饰套',(22.,0,-2.53),lambda b:motion(
        move=(-1.64*lower(b),0,0)))
    for s in BOTH:
        with moved(sy=s):
            slab([(12.26,.37),(26.76,.41),(29.31,-1.31),(26.13,-4.07),
                  (23.73,-5.57),(15.63,-5.11),(12.01,-3.49)],
                 1.13,'honey',2.87,.23,'trim')
            slab([(13.91,-1.11),(27.34,-.83),(23.41,-4.67),(16.23,-4.29)],
                 .57,'ink',3.47,.13,'amber')
            for j in range(5):
                box(16.33+1.81*j,-2.59,.97,2.09,.47,'ceramic',3.79,.12,.34,-17)
                box(16.33+1.81*j,-2.59,.43,1.27,.27,'light',4.02,.073,.21,-17)
            stud(13.33,3.49,-1.08,.41)
    if p.fx:
        flare(p,'sunset')
        fan(p)

def lower(b):
    if b.mode=='alt':return b.hit
    if b.display:return pulse(b.t,10,13,14,18)
    return 0.

def fan(p):
    p.flash('下挂散焰',lambda b:motion(scale=lower(b)),LOWER)
    with moved(*LOWER):
        sweep([(0,0,0),(2.41,0,0),(5.36,0,0),(10.,0,0)],[.71,2.01,2.28,.21],'glow_c',9)
        for j in range(10):
            with moved(rx=36*j):
                streak([(0,0,1.),(3.2,.07,2.71),(7.24,0,2.91),(11.67,0,4.21+j%3)],.44,
                       'glow_b' if j%3 else 'glow_a')
    def glow(b):
        if b.display:return pulse(b.t,10,13,16,21)
        if b.mode=='alt':return b.glow*pulse(b.t,-1,0,3,6)
        return 0.
    p.flash('下挂五束',lambda b:motion(move=(2.13*glow(b)*max(0,b.t-(13 if b.display else 0)),0,0),
                                  scale=glow(b)),LOWER)
    with moved(*LOWER):
        for j in range(5):
            with moved(ry=-j*9+18,rz=(-1)**j*7):
                d=21.+(j*7%5)
                sweep([(3.71,0,0),(9.74,.18,0),(d-.84,0,0),(d+1.81,0,0)],
                      [.051,.14,.27,.041],'glow_b',6,True)
                gem(d,0,0,.57,'glow_c',6,.87)
