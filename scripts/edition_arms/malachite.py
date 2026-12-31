"""A083. Coil relief and jaw ornaments. Main and underslung cues are independent."""
from .loom import *
from .fieldwork import materials,profile,stud,flare
from .canvas import tabs

TITLE='孔雀石 · 星蚺'

def draw(p):
    materials(p)
    p.keep('握把','扳机护圈')
    p.colors(graphite=('313941',.76,.331),black=('111d24',.57,.36),obsidian=('162831',.711,.287),
             malachite=('126d64',.69,.248),jade=('369687',.75,.236),
             scale=('234c49',.76,.301),brass=('bb8946',.77,.257),
             bronze=('987248',.74,.318),copper=('cf724f',.715,.31),
             gilt=('edc374',.829,.216),eye=('e05637',.31,.208),
             teal=('75e7bd',.21,.249),fibres=('292e34',.219,.401),
             glow_a=('27bf89',.04,.21),glow_b=('6bfdcf',.04,.22),glow_c=('e4fff5',.01,.167),
             glow_d=('fd673a',.03,.234),glow_e=('ffd16d',.02,.181))
    p.patterns.update(graphite='blue',obsidian='blue',scale='blue',malachite='folded',jade='blue',
                      brass='blue',bronze='blue',fibres='weave')
    plate(p)
    quiver(p)
    head(p)
    lower=tuple(p.tip+V((-19,0,-5.67)))
    lower_sleeve(p,lower)
    if p.fx:
        flare(p,'sunset')
        insert(p,lower)

def scales(x,y,z,n,w):
    for i in range(n):
        with moved(x+i*1.74*w,y,z,s=w):
            tone=('scale','malachite','jade','scale')[i%4]
            slab([(-1.097,.511),(-.491,1.205),(.691,.966),(1.513,.043),
                  (.439,-1.017),(-.611,-1.018),(-.024,.036)],.336,tone,0,.123,'brass')
            box(.742,.11,.193,1.179,.176,'gilt' if i%4==2 else 'obsidian',.147,.04,.083,36)

def plate(p):
    p.layer('孔雀石托甲')
    slab([(-34.694,-4.841),(-33.419,7.162),(-27.431,8.211),(-15.641,7.671),(-4.57,6.279),
          (-3.567,1.337),(-12.769,.294),(-22.341,-.316),(-28.316,-4.221)],
         4.941,'obsidian',b=.438,rim='brass')
    box(-33.968,1.46,2.789,12.886,5.123,'fibres',b=.449,cut=.827,angle=-6)
    profile([(-32.321,6.387,1.839,1.619),(-28.884,7.391,2.493,1.639),
             (-17.67,7.694,2.639,1.541),(-14.14,6.931,1.691,1.151)],'fibres',20,.613)
    for s in BOTH:
        with moved(sy=s):
            slab([(-32.411,-3.284),(-31.322,5.11),(-28.137,6.966),
                  (-16.861,6.351),(-9.323,4.861),(-14.58,1.933),(-23.409,.717),(-28.613,-2.88)],
                 .721,'scale',2.427,.219,'gilt')
            slab([(-30.824,1.118),(-29.496,4.983),(-26.376,5.83),(-18.264,5.788),
                  (-13.691,4.811),(-19.397,2.216),(-26.383,1.573)],.411,'black',2.89,.123,'brass')
            scales(-28.31,3.223,3.676,7,1.041)
            leaf([(-31.23,2.829,-2.636,.17,.11),(-27.716,3.119,.319,.67,.343),
                  (-21.387,3.151,1.114,.461,.229),(-15.641,3.491,1.78,.74,.47),
                  (-8.872,3.289,3.431,.091,.063)],'malachite','gilt','scale')
            stud(-28.761,2.957,-1.137,.491,'bronze',True)
    p.layer('交叠背脊')
    profile([(-9.681,3.749,2.313,3.214),(-7.776,4.213,3.039,4.291),
             (4.781,4.419,3.249,4.941),(13.077,4.867,3.297,5.051),
             (20.047,4.411,3.013,4.444),(26.172,4.232,2.674,3.22)],
            'obsidian',20,.47,{1:'scale',3:'black'})
    for s in BOTH:
        with moved(sy=s):
            scales(-7.107,3.226,5.14,14,1.229)
            scales(-3.683,3.249,2.067,11,1.13)
            for layer in range(2):
                points=[(-15.+j*3.72,3.461+layer*.271,
                         4.067+(1.946+.109*j)*sin(.756*j+layer*pi)+.21*j) for j in range(13)]
                path=smooth(points,4)
                sweep(path,.531,'brass' if layer else 'malachite',9)
                sweep([(x,y+.416,z) for x,y,z in path],.121,'gilt' if layer else 'teal',6)
            for x in (-7.161,1.569,13.417,21.391):
                stud(x,3.686,3.939,.514,'bronze')
    for i in range(9):
        x=-6.61+i*3.22
        slab([(x-1.704,7.141),(x-1.141,9.469),(x+1.923,10.496),
              (x+1.731,7.079)],4.377,'malachite',b=.31,rim='brass')
    ring((-6.476,0,10.707),X,1.117,.287,'gilt',20,7)
    box(-6.386,9.379,2.179,1.414,3.323,'black',b=.214,cut=.294)

def quiver(p):
    def drift(b):
        t=pulse(b.phase,.461,.614,.71,.951) if b.display else 0.
        return motion((0,-1.72*t,-6.774*t),rx=-6.41*t)
    p.layer('星纹外箱',(13.686,0,-2.436),drift,'Feed')
    slab([(5.076,-1.143),(6.636,-10.313),(9.937,-13.411),(18.31,-12.49),
          (21.341,-8.863),(21.033,-1.671)],11.839,'fibres',b=.721,rim='brass')
    box(13.296,-1.711,16.611,2.914,12.217,'obsidian',b=.448,cut=.814)
    for s in BOTH:
        with moved(sy=s):
            slab([(6.546,-2.107),(7.346,-9.278),(10.834,-12.164),(17.14,-11.572),
                  (20.213,-8.347),(20.047,-2.741)],.796,'scale',5.811,.243,'gilt')
            cy(13.391,-6.671,6.097,6.677,4.429,'obsidian',10,.231,sm=False)
            ring((13.391,6.744,-6.671),Y,3.951,.151,'brass',10,7)
            for k in range(10):
                with moved(13.391,6.792,-6.671,ry=k*36):
                    slab([(.921,.116),(2.979,.997),(3.763,-.211),(2.706,-.831)],
                         .361,'jade' if k%2 else 'malachite',0,.077,'gilt')
            gem(13.391,6.986,-6.671,1.463,'gilt',10,.32)
            gem(13.391,7.371,-6.671,.971,'teal',5,.336)
            for x in (7.826,18.827):
                stud(x,6.289,-3.186,.426,'brass')
    tabs(12.51,-5.691,-.261,7)

def head(p):
    z=p.tip.z
    p.layer('栉状前饰')
    cx(18.31,48.117,z,1.769,'black',n=24,be=.27)
    cx(25.216,44.281,z,2.171,'scale',n=16,be=.217,sm=False)
    for i in range(7):
        x=24.37+2.113*i
        cx(x,x+1.273,z,2.736,'obsidian',n=12,be=.177,sm=False)
        ring((x,0,z),X,2.624,.169,'brass',12,6)
    for s in BOTH:
        with moved(sy=s):
            leaf([(18.873,2.413,5.899,.681,.441),(22.916,3.039,8.449,1.14,.589),
                  (26.891,3.871,10.421,.847,.433),(30.763,3.879,11.57,.094,.063)],'scale','gilt')
    p.layer('额冠与端饰')
    for a,b,r,t in ((40.321,56.61,1.912,'black'),(54.677,p.tip.x-.263,1.879,'brass'),
                    (56.033,p.tip.x,1.417,'ink')):
        cx(a,b,z,r,t,n=22,be=.171)
    slab([(37.147,5.43),(40.573,9.01),(47.496,10.38),(55.411,8.187),(56.291,6.846),
          (53.869,5.652),(47.117,5.173)],5.286,'malachite',b=.524,rim='brass')
    for s in BOTH:
        with moved(sy=s):
            slab([(40.527,7.431),(46.153,9.233),(54.619,7.427),(52.694,6.544),
                  (46.371,6.18),(44.771,3.674)],.812,'jade',2.494,.211,'gilt')
            gem(47.171,2.934,7.248,1.037,'obsidian',7,.473)
            gem(47.171,3.281,7.248,.757,'eye',7,.337)
            box(47.231,7.211,.226,1.028,.211,'ink',3.534,.063,.097,-12)
            leaf([(47.291,2.967,8.193,.183,.191),(44.683,3.368,9.173,.736,.334),
                  (41.261,3.621,10.184,1.084,.439),(37.187,3.931,12.751,.063,.084)],'jade','gilt')
    p.layer('张合颌饰',(42.663,0,4.227),lambda b:motion(ry=9.991*b.charge))
    for s in BOTH:
        with moved(sy=s):
            slab([(40.796,4.311),(44.364,1.667),(52.299,1.277),(55.742,2.741),
                  (49.117,3.073),(44.517,4.24)],1.466,'scale',1.79,.273,'brass')
            for x in (46.217,49.117,52.177):
                shard((x,2.261,2.423),(x+.716,2.391,4.094),.409,'brass','gilt','bronze')

def lower_sleeve(p,lower):
    x,_,z=lower
    p.layer('下挂 · 鳞甲')
    cx(21.439,x-.497,z,2.817,'black',n=24,be=.313)
    cx(x-2.344,x-.191,z,2.926,'bronze',n=22,be=.251)
    cx(x-.726,x,z,2.638,'ink',n=24,be=.151)
    ring((x-.13,0,z),X,2.368,.163,'gilt',22,6)
    for s in BOTH:
        with moved(sy=s):scales(24.794,2.694,z,5,1.376)
    for k in range(4):
        cx(25.766+k*2.721,26.41+k*2.721,z,3.049,'malachite',n=18,be=.127)
    def travel(b):
        t=pulse(b.t,8,12,14,22) if b.display else (b.charge if b.mode=='alt' else 0.)
        return motion((-2.76*t,0,0),rx=-35.*t)
    p.layer('下挂 · 同心环',(33.057,0,z),travel)
    for j in range(8):
        with moved(0,0,z,rx=j*45):
            box(33.571,3.056,4.201,.591,1.516,'bronze',b=.156,cut=.254)
            box(33.997,3.343,1.711,.319,.831,'gilt',b=.079,cut=.147)

def insert(p,lower):
    def hit(b):
        if b.display:return pulse(b.t,9,12,13,17)
        return b.hit if b.mode=='alt' else 0.
    p.flash('下挂散焰',lambda b:motion(scale=hit(b)),lower)
    with moved(*lower):
        orb(1.263,0,0,3.131,2.187,2.187,'glow_e',14,7)
        for k in range(8):
            with moved(rx=k*45):
                shard((0,0,.241),(7.334,.217,3.647),.636,'glow_d','glow_e','glow_e')
    def after(b):
        t=b.t-12 if b.display else b.t
        k=pulse(t,-.81,.171,1.616,8.129) if b.display or b.mode=='alt' else 0.
        return motion((max(0,t)*1.731,0,.29*max(0,t)),rx=3*t,scale=k)
    p.flash('下挂火星',after,lower)
    with moved(*lower):
        for i in range(12):
            with moved(rx=i*30+9):
                streak([(1.67,0,.573),(3.881,.061,2.346),(9.638,.319,4.413)],.136,'glow_d',6)
                shard((9.86,.36,4.479),(11.196,.461,4.767),.178,'glow_d','glow_e','glow_e')
