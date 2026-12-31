"""B038. Burnished steel, oxblood checkering and a six-rib rotating cylinder."""
from .loom import *
from .fieldwork import materials,stud,profile
from .handart import medallion

TITLE='赤褐木 · 环铁'

def draw(p):
    materials(p)
    p.keep('扳机护圈')
    p.colors(walnut=('61281e',.162,.372),rust=('943e21',.196,.337),grit=('44231f',.209,.491),
             nickel=('918f83',.812,.276),iron=('43444a',.803,.306),
             wire=('afa38e',.773,.246),dark=('212128',.61,.347),case=('7e5642',.679,.32),
             bronze=('b37f47',.786,.263),brass=('d2a560',.82,.228),dot=('ec7942',.29,.259),
             glow_a=('d75a2c',.04,.21),glow_b=('ffb34a',.02,.214),glow_c=('fff1c9',.01,.173))
    p.patterns.update(walnut='walnut',rust='walnut',grit='rubber',nickel='blue',
                      iron='blue',case='blue',dark='blue',bronze='blue')
    p.layer('褐木握片')
    slab([(-6.761,-10.714),(-5.867,-8.101),(-3.816,-4.611),(-3.224,-1.337),
          (-3.714,.61),(2.021,.919),(2.379,-2.213),(1.418,-3.71),(.609,-7.493),
          (.341,-10.743),(-.427,-11.731),(-5.317,-11.223)],3.627,'iron',b=.53,rim='nickel')
    for s in BOTH:
        with moved(sy=s):
            slab([(-6.376,-10.354),(-5.531,-8.273),(-3.415,-4.377),(-2.939,-1.637),
                  (1.661,-1.276),(1.866,-2.353),(.772,-5.047),(-.249,-10.813),(-1.131,-11.091)],
                 1.147,'walnut',1.757,.411,'rust')
            slab([(-5.441,-9.641),(-2.911,-4.931),(-2.437,-2.324),(.827,-2.143),
                  (-.861,-7.134),(-1.049,-10.221)],.371,'rust',2.307,.113,'grit')
            for i in range(12):
                for j in range(7):
                    x=-2.173-.23*i+.397*j
                    z=-3.293-.506*i
                    if (x+2.189)**2+(z+6.047)**2<1.159:continue
                    slab(regular(x,z,.17,4,0,.214),.107,'grit',2.491,.034)
            medallion(-2.189,2.531,-6.047,'brass','grit',.89,11)
            stud(-3.021,2.456,-9.793,.382,'nickel',True)
    p.layer('骨架护缘')
    slab([(-4.199,-.219),(-4.106,3.211),(-2.667,5.947),(-.089,6.381),
          (2.187,5.348),(2.719,2.161),(1.887,-1.586),(-2.117,-1.716)],4.021,'iron',b=.427,rim='nickel')
    box(6.221,6.419,14.832,1.427,3.761,'iron',b=.233,cut=.39)
    box(6.033,-.487,12.777,1.424,3.687,'iron',b=.249,cut=.374)
    box(11.787,3.137,2.164,6.943,4.294,'iron',b=.269,cut=.483)
    slab([(.771,-.611),(2.973,-.231),(3.476,-1.349),(4.116,-2.227),
          (4.846,-2.641),(3.891,-2.993),(2.411,-2.367)],1.279,'bronze',b=.247)
    for s in BOTH:
        with moved(sy=s):
            box(-1.157,2.51,3.401,4.647,.428,'case',2.064,.131,.926,14)
            for x,z in ((-1.716,3.604),(.147,1.057),(11.819,1.74)):stud(x,2.277,z,.413,'nickel',True)
            box(6.019,6.611,10.487,.377,.417,'wire',1.89,.074,.124)
            box(.192,7.179,3.931,1.479,.847,'dark',1.099,.171,.411)
            cx(-1.887,-1.677,7.307,.207,'wire',1.099,10,.039)
    p.layer('外露尾饰',(-2.146,0,4.134),lambda b:motion(ry=-29*b.hit))
    box(-3.489,5.348,1.924,3.687,1.334,'dark',b=.246,cut=.63,angle=-34)
    for i in range(4):box(-5.021+i*.316,6.271+i*.163,.341,.619,1.647,'nickel',b=.094,cut=.109)
    p.layer('铁管外壳')
    x=p.tip.x
    z=p.tip.z
    cx(11.348,x-.269,z,1.941,'iron',n=24,be=.219)
    for k in range(8):
        with moved(0,0,z,rx=k*45):
            box(15.387,1.936,5.688,.401,1.283,'dark',b=.127,cut=.167)
            for j in range(3):
                box(14.153+j*1.367,2.073,.682,.431,.96,'case',b=.096,cut=.194)
    for x1 in (12.449,17.974):
        cx(x1-.431,x1+.571,z,2.293,'nickel',n=16,be=.139,sm=False)
    cx(x-.787,x,z,1.969,'dark',n=24,be=.219)
    ring((x-.144,0,z),X,1.37,.17,'wire',26,7)
    box(16.917,8.079,2.771,1.417,1.114,'dark',b=.136,cut=.321)
    box(16.051,8.381,.746,.991,.834,'dot',b=.119,cut=.19)
    box(14.284,2.829,5.421,1.916,3.199,'iron',b=.197,cut=.473)
    cylinder(p)
    if p.fx:flare(p)

def cylinder(p):
    x,_,z=p.mount.matrix.inverted()@p.mount.center
    def turn(b):
        if b.display:return motion((0,4.99*pulse(b.phase,.496,.601,.767,.913),0),rx=360*b.spin)
        if b.mode=='shoot':
            t=ramp(b.t,-4.,-.381)*ramp(b.phase,1,.923)
            return motion(rx=60*t)
        return motion()
    p.layer('六棱轮鼓',(x,0,z),turn,'Feed')
    cx(x-4.374,x+4.323,z,3.273,'dark',n=36,be=.337)
    cx(x-3.881,x+3.664,z,3.339,'iron',n=24,be=.131)
    for i in range(6):
        with moved(x,0,z,rx=i*60):
            box(.027,3.294,6.627,.899,2.331,'nickel',b=.217,cut=.443)
            box(-.341,3.681,5.012,.326,1.611,'dark',b=.107,cut=.16)
            box(-.457,3.846,4.281,.184,.859,'case',b=.059,cut=.087)
            box(2.691,3.753,.673,.267,1.676,'bronze',b=.083,cut=.081)
            for face in BOTH:
                cx(4.263*face,4.429*face,2.179,.837,'case',n=18,be=.039)
                cx(4.363*face,4.497*face,2.179,.714,'brass',n=18,be=.047)
                cx(4.432*face,4.564*face,2.179,.277,'dark',n=14,be=.044)
    for d in (-3.894,3.739):
        ring((x+d,0,z),X,3.297,.113,'bronze',26,6)

def flare(p):
    p.flash('内焰',lambda b:motion(scale=b.hit))
    with moved(*p.tip):
        orb(1.327,0,0,3.673,1.217,1.217,'glow_c',14,7)
        for k in range(6):
            with moved(rx=60*k):
                shard((1.1,0,.31),(9.921,0,3.291),.784,'glow_b','glow_c','glow_a')
    p.flash('六瓣余芒',lambda b:motion((max(0,b.t)*1.114,0,0),rx=b.t*4,scale=b.glow))
    with moved(*p.tip):
        for k in range(6):
            with moved(rx=k*60+30):
                streak([(1.469,0,.748),(6.442,.589,3.471),(11.12,.95,4.141)],.196,'glow_b')
