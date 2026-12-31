"""A089. Carved walnut, brass inlays, and a separate articulated oval lever."""
from .loom import *
from .fieldwork import materials,profile,stud

TITLE='山胡桃 · 刻金'

def draw(p):
    materials(p)
    p.keep()
    # An actor-only loading indicator is parented directly to the legacy Feed
    # node. The old binder places it after assigning the grip and camera points.
    if p.attached:p.mount.center=V((10.57,1.17,6.72))
    p.colors(walnut=('783d25',.173,.327),umber=('542816',.21,.389),
             honey=('965333',.193,.358),brass=('b18a56',.77,.319),
             gold=('d8b776',.83,.237),nickel=('989796',.83,.233),
             blue=('303440',.79,.273),iron=('43464c',.77,.279),
             dark=('24272d',.74,.31),cold=('535761',.81,.248),bead=('da8e54',.26,.267),
             glow_a=('e96620',.079,.218),glow_b=('ffb34e',.031,.241),glow_c=('fff5ca',.017,.184))
    p.patterns.update(walnut='walnut',umber='walnut',honey='walnut',
                      brass='blue',iron='blue',blue='blue',dark='blue',nickel='blue')
    p.layer('胡桃短托')
    profile([(-20.837,-4.439,1.637,2.42),(-19.739,-4.177,2.369,3.074),
             (-17.143,-3.081,2.444,3.064),(-12.361,-.918,2.214,2.838),
             (-8.331,.821,1.968,2.668),(-6.376,1.99,2.117,2.641),(-3.42,3.497,2.333,2.742),
             (-1.78,3.453,2.197,2.517)],'walnut',24,.793,{0:'dark',1:'umber',5:'honey'})
    with moved(-19.563,0,-4.177,ry=-21):
        cx(-1.693,-.97,0,2.694,'brass',n=24,be=.143)
        cx(-1.926,-1.337,0,2.521,'blue',n=24,be=.167)
        for k in range(9):
            with moved(rx=k*40):cx(-2.,-1.776,1.898,.207,'nickel',n=10,be=.043)
    for side in BOTH:
        with moved(sy=side):
            slab([(-19.47,-4.021),(-17.491,-4.776),(-8.932,-.917),
                  (-7.569,.994),(-8.923,1.917),(-17.611,-2.121)],.43,'umber',1.996,.139,'brass')
            for k in range(9):
                x=-17.711+.981*k
                z=-3.419+.421*k
                box(x,z,.421,1.737,.227,'walnut',2.201,.071,.193,12)
            stud(-17.431,2.271,-3.417,.431,'gold',True)
            stud(-9.91,2.276,-.184,.419,'gold',True)
    p.layer('烤蓝弧壳')
    slab([(-6.901,1.381),(-5.54,5.413),(-3.15,7.179),(-1.472,8.117),
          (9.413,8.227),(12.183,7.153),(12.673,2.293),(9.836,.759),
          (7.831,.259),(1.971,.273),(.192,.877),(-3.143,1.136)],
         5.173,'blue',b=.531,rim='cold')
    box(4.341,7.896,10.741,1.073,3.679,'dark',b=.173,cut=.511)
    for side in BOTH:
        with moved(sy=side):
            slab([(-5.22,2.117),(-3.644,5.334),(-1.037,7.31),(8.89,7.236),
                  (11.381,6.577),(11.757,3.091),(8.76,1.347),(2.46,1.117)],
                 .338,'brass',2.611,.113,'gold')
            slab([(-4.729,2.453),(-3.291,5.183),(-.983,6.876),(8.511,6.849),
                  (11.038,6.071),(11.097,3.414),(8.31,1.758),(2.61,1.547)],
                 .254,'iron',2.784,.083)
            cy(2.839,4.281,2.884,3.071,1.941,'blue',24,.104)
            ring((2.839,3.109,4.281),Y,1.742,.119,'gold',30,6)
            for j in range(7):
                tick(2.839,3.137,4.281,1.11,.913,.176,j*360/7,'brass')
            gem(2.839,3.169,4.281,.533,'gold',8,.41)
            # Curved hand-cut relief follows the rolled edges of the side plate.
            for xx,s in ((4.687,1),(.918,-1)):
                with moved(xx,3.027,4.13,sx=s):
                    curve([(0,0,0),(1.216,0,1.119),(2.711,0,.869),(3.317,0,-.347),
                           (2.497,0,-.881),(1.918,0,-.471),(2.368,0,.181)],.093,'brass',6)
                    for j in range(3):
                        leaf([(1.71+.671*j,0,1.027-.097*j,.063,.041),
                              (2.31+.697*j,.051,1.441-.131*j,.219,.077),
                              (2.739+.766*j,0,2.039-.297*j,.041,.03)],'gold','brass')
            for x,z in ((-2.76,3.891),(-.181,5.874),(8.271,5.411),(9.377,3.616)):
                stud(x,2.961,z,.388,'nickel',True)
    p.layer('扳机饰件')
    slab([(-.553,1.237),(1.13,1.461),(.901,-.316),(1.662,-1.811),
          (2.36,-2.34),(1.331,-2.331),(.207,-1.491)],1.139,'brass',b=.213)
    def opening(b):
        if b.display:return pulse(b.t,1.1,7.81,11.34,21.719)
        if b.mode=='shoot':return pulse(b.t,1.46,8.617,10.271,18.511)
        if b.mode=='reload':
            t=sat((b.phase-.095)/.82)
            return pulse(b.phase,0,.129,.866,1)*(.218+.063*cos(7*t*tau))
        return 0.
    p.layer('椭圆拨环',(6.199,0,1.514),lambda b:motion(ry=-34.1*opening(b)))
    run=[(6.198,0,1.427),(7.779,0,.091),(6.876,0,-2.429),(2.969,0,-4.807),
         (-7.983,0,-9.08),(-11.772,0,-9.832),(-13.941,0,-8.394),
         (-13.759,0,-6.673),(-11.911,0,-4.601),(-5.621,0,-1.639),(-3.233,0,.317)]
    curve(run,.681,'blue',10)
    for s in BOTH:
        with moved(sy=s):
            curve([(x,.547,z) for x,y,z in run],.136,'nickel',6)
    cy(6.211,1.471,-1.271,1.271,1.149,'black',20)
    for j in range(7):
        with moved(-10.619+j*.854,0,-9.664+.291*j,ry=-21):
            ring(ZERO,X,.714,.197,'umber',16,6)
    p.layer('背扣',(-4.073,0,5.58),lambda b:motion(ry=-27*opening(b)))
    box(-4.661,6.617,1.876,3.311,1.213,'dark',b=.247,cut=.364,angle=-33)
    box(-5.916,7.776,2.11,.813,1.679,'nickel',b=.147,cut=.294,angle=-11)
    p.layer('蓝钢与木护片')
    z=p.tip.z
    cx(10.031,p.tip.x-.361,z,1.937,'blue',n=28,be=.237)
    cx(9.44,48.773,2.164,1.576,'dark',n=24,be=.183)
    cx(11.631,31.339,2.316,2.121,'walnut',n=24,be=.439)
    for x in (11.56,29.716,46.779):
        box(x,4.141,1.763,7.851,4.284,'iron',b=.281,cut=.731)
        for a,r in ((z,2.111),(2.164,1.953)):
            cx(x-.891,x+.89,a,r,'iron',n=22,be=.134)
            ring((x+.427,0,a),X,r,.126,'brass',24,6)
    for i in range(13):
        x=13.421+i*1.222
        ring((x,0,2.271),X,2.099,.137,'umber',24,7)
    cx(48.117,49.33,2.164,1.614,'brass',n=20,be=.159)
    cx(48.919,49.679,2.164,1.339,'ink',n=22,be=.083)
    cx(53.927,p.tip.x,z,2.024,'iron',n=28,be=.131)
    cx(p.tip.x-.092,p.tip.x,z,1.673,'ink',n=24,be=.031)
    ring((p.tip.x-.113,0,z),X,1.636,.11,'nickel',24,6)
    box(53.476,8.164,1.253,1.11,.761,'dark',b=.141,cut=.249)
    orb(53.404,0,8.703,.373,.344,.347,'bead',12,6)
    if p.fx:burst(p)

def burst(p):
    p.flash('内焰',lambda b:motion(scale=b.hit))
    with moved(*p.tip):
        orb(.777,0,0,3.34,1.519,1.519,'glow_c',12,6)
        for j in range(7):
            with moved(rx=j*360/7):
                shard((0,0,.714),(9.303,.631,3.741),.873,'glow_b','glow_c','glow_a')
    def cinder(b):
        t=sat(b.t/8.)
        return motion((11.2*t,0,-2.631*t*t),rx=t*9,scale=b.glow*pulse(b.t,-.61,.43,2.179,8.01))
    p.flash('扇形余焰',cinder)
    with moved(*p.tip):
        for i in range(7):
            with moved(rx=i*360/7):
                streak([(1.21,0,.344),(4.731,.14,2.619),(14.143,.58,5.412)],.227,'glow_a',6)
                shard((12.344,.381,5.193),(17.71,.669,6.14),.316,'glow_b','glow_c','glow_b')
