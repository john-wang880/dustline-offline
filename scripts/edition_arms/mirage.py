"""A091. Openwork sand-coloured stock, burnished metal and a moving side ornament."""
from .loom import *
from .fieldwork import materials,stud,sling

TITLE='风蚀 · 沙砾与烟晶'

def cycle(b):
    if b.mode not in ('show','shoot'):return 0.,0.
    u=(b.phase-.34)*1.331 if b.display else b.phase-.157
    return pulse(u,.081,.181,.519,.647),pulse(u,.173,.309,.377,.546)

def magnify(b):
    if b.display:return b.charge
    return pulse(b.phase,.14,.351,.749,.949) if b.mode=='zoom' else 0.

def draw(p):
    materials(p)
    p.keep('握把','扳机护圈','折叠支架')
    p.colors(sand=('b78f66',.31,.457),shell=('cfac78',.43,.394),ochre=('9e6c44',.44,.427),
             coal=('313737',.717,.406),iron=('20252a',.683,.327),cloth=('705439',.19,.619),
             amber=('fe8331',.161,.263),flint=('5d686f',.827,.296),edge=('b4aa96',.789,.27),
             dusk=('2e3e43',.367,.291),light=('fda640',.189,.274),line=('92c3ad',.21,.259),
             glow_a=('ff871e',.057,.211),glow_b=('f4ca88',.031,.273),
             glow_c=('fff1d1',.017,.14))
    p.patterns.update(sand='rubber',shell='blue',ochre='blue',coal='blue',iron='blue',
                      cloth='weave',flint='blue',dusk='blue')
    p.layer('双梁尾架')
    for z,r in ((5.674,1.637),(-2.337,1.219)):
        cx(-39.217,-6.071,z,r,'coal',n=18,be=.21)
        for x in (-29.117,-18.637):
            cx(x-1.531,x+1.637,z,r+.317,'flint',n=18,be=.239)
            ring((x+.717,0,z),X,r+.347,.197,'iron',18,7)
    box(-39.919,1.671,2.717,15.216,4.669,'rubber',b=.649,cut=1.218,angle=-3.)
    box(-37.738,1.603,2.217,13.713,4.769,'sand',b=.41,cut=.741,angle=-3.)
    box(-31.871,1.641,6.114,10.476,4.086,'sand',b=.491,cut=1.44,angle=-7.91)
    box(-22.079,7.14,24.317,2.817,4.571,'cloth',b=.817,cut=1.031,angle=-1.53)
    box(-13.621,1.427,7.014,8.831,3.941,'iron',b=.63,cut=1.037)
    slab([(-14.347,5.937),(-7.037,5.113),(-4.309,1.197),(-5.963,-.931),
          (-11.713,-3.743),(-13.491,-2.371)],4.137,'sand',b=.519,rim='ochre')
    for s in BOTH:
        with moved(sy=s):
            box(-31.661,1.417,2.117,6.193,.331,'iron',2.057,.146,.719,-7.91)
            box(-31.493,1.671,1.171,4.713,.287,'coal',2.243,.091,.473,-7.91)
            for j in range(7):
                box(-28.981+2.37*j,7.021,.927,.467,.276,'ochre',2.276,.091,.217,-23)
            for x,z,r in ((-37.923,5.136,.419),(-37.713,-2.263,.379),(-10.327,1.651,.917),
                          (-32.061,4.427,.411),(-31.03,-2.047,.411)):
                stud(x,2.339,z,r,'flint',True)
            sling(-36.71,2.139,-2.171,.821)
    p.layer('磨砂护框')
    slab([(-8.831,6.219),(-6.374,8.64),(18.833,8.37),(25.343,7.217),
          (26.493,1.443),(17.711,-2.656),(5.628,-2.869),(3.616,.527),
          (-3.17,.413),(-6.837,1.819)],5.53,'sand',b=.551,rim='shell')
    cx(-8.847,36.471,5.71,2.681,'coal',n=16,be=.276)
    box(9.693,8.374,34.919,1.077,3.647,'iron',b=.231,cut=.369)
    for i in range(15):box(-6.397+2.334*i,8.847,1.63,.459,3.919,'flint',b=.097,cut=.131)
    for s in BOTH:
        with moved(sy=s):
            box(12.041,2.791,19.247,5.719,.781,'ochre',2.74,.297,1.473)
            box(12.173,2.907,17.463,4.39,.431,'shell',3.087,.139,.891)
            box(12.673,3.573,11.41,1.677,.337,'iron',3.317,.121,.597)
            box(12.669,3.611,8.971,.991,.271,'flint',3.441,.117,.316)
            for i in range(3):
                box(10.819+i*1.831,1.671,1.231,.381,.217,'coal',3.347,.091,.163,19)
            for x,z in ((4.91,3.397),(7.319,1.661),(18.21,1.611),(20.391,4.317)):
                stud(x,3.371,z,.39,'flint')
    p.layer('整片匣壳',(12.59,0,-9.56),lambda b:motion((-.716*t,-.441*t,-5.441*t))
            if b.display and (t:=pulse(b.phase,.74,.846,.869,.989)) else motion(),socket='Feed')
    box(12.379,-5.84,9.473,13.47,3.807,'iron',b=.571,cut=.973)
    box(12.379,-12.276,9.977,1.317,4.114,'coal',b=.314,cut=.449)
    for s in BOTH:
        with moved(sy=s):
            for j in range(4):
                box(9.397+j*1.971,-7.131,.797,7.171,.31,'coal',1.897,.117,.34)
            box(12.397,-11.241,6.431,.241,.211,'ochre',1.967,.069,.114)
    p.layer('活动侧柄',(-2.911,0,5.7),lambda b:motion((-5.173*cycle(b)[1],0,0),
             rx=-41.217*cycle(b)[0]),socket='Slide')
    cx(-6.214,1.146,5.7,2.96,'iron',n=18,be=.297)
    with moved(-2.74,0,5.7,rx=24):
        cy(0,0,-6.417,-1.697,.737,'flint',n=16,be=.163)
        cy(0,0,-7.813,-5.397,1.211,'iron',n=14,be=.289)
        for j in range(5):
            ring((0,-5.797-j*.381,0),Y,1.219,.106,'coal',16,6)
        gem(0,-7.807,0,.917,'edge',7,.31)
    optics(p)
    sleeve(p)
    if p.fx:sparks(p)

def optics(p):
    p.layer('烟晶镜筒')
    z=13.661
    g.lathe((0,0,z),X,[(-8.963,2.943),(-8.413,3.447),(-3.163,3.241),(-1.639,2.467),
            (16.437,2.374),(22.116,3.863),(26.413,4.011),(27.141,3.746)],
            'iron',28,True,bands=['coal','coal','iron','iron','sand','coal','flint'])
    for x,r in ((-8.173,3.461),(-4.097,3.269),(19.49,3.424),(22.343,3.961),(26.047,4.073)):
        ring((x,0,z),X,r,.173,'edge' if x==22.343 else 'iron',26,7)
    for x,r in ((-8.976,2.836),(27.19,3.627)):
        orb(x,0,z,.231,r,r,'dusk',24,10)
        orb(x+.207*(-1 if x<0 else 1),-r*.397,z+r*.319,.104,r*.164,r*.067,'edge',12,7)
    for x in (1.147,13.519):
        box(x,10.267,3.946,3.023,4.731,'coal',b=.391,cut=.719)
        cx(x-1.163,x+1.163,z,2.936,'sand',n=18,be=.176)
        for s in BOTH:
            with moved(sy=s):stud(x,2.426,10.416,.41,'flint',True)
    cz(7.407,15.69,18.19,1.777,'coal',n=16,be=.31)
    cy(7.407,z,-3.617,3.611,1.73,'flint',n=16,be=.221)
    for s in BOTH:
        with moved(sy=s):
            gem(7.407,3.716,z,1.673,'iron',14,.176)
            for j in range(8):tick(7.407,4.019,z,1.193,.461,.164,j*45,'edge')
            gem(7.407,4.11,z,.561,'amber',7)
    p.layer('变倍刻度',(-4.19,0,z),lambda b:motion(rx=111.3*magnify(b)))
    cx(-7.197,-3.947,z,3.607,'iron',n=24,be=.263)
    for j in range(24):
        with moved(-5.617,0,z,rx=j*15):
            box(.197,3.567,1.683,.329,.379,'flint',b=.09,cut=.157)
            box(-.957,3.614,.611,.164,.236,'amber' if j%4==0 else 'edge',b=.041,cut=.081)

def sleeve(p):
    t,y,z=p.tip
    p.layer('环形护筒')
    cx(19.617,51.076,z,3.637,'sand',n=12,be=.441,sm=False)
    cx(20.116,50.193,z,3.711,'ochre',n=12,be=.227,sm=False)
    for j in range(8):
        with moved(35.163,0,z,rx=j*45):
            box(0,3.517,29.816,.849,2.637,'sand',b=.21,cut=.741)
            for k in range(6):
                x=-11.797+k*4.731
                box(x,3.927,3.616,.217,1.461,'coal',b=.071,cut=.103)
                box(x,4.013,2.946,.139,.831,'iron',b=.061,cut=.069)
    for x in (20.291,49.919):
        ring((x,0,z),X,3.946,.49,'coal',16,8)
        ring((x+.117,0,z),X,4.386,.107,'shell',16,7)
    cx(46.614,t-8.011,z,1.791,'coal',n=24,be=.397)
    for i in range(7):
        with moved(69.141,0,z,rx=i*360/7):
            box(0,1.764,29.97,.197,.391,'iron',b=.073,cut=.089)
    cx(t-9.191,t-.631,z,2.936,'iron',n=12,be=.417,sm=False)
    cx(t-.964,t-.193,z,2.317,'flint',n=16,be=.163)
    cx(t-.337,t,z,1.667,'ink',n=18,be=.069)
    for i in range(6):
        with moved(t-4.881,0,z,rx=i*60):
            for j in range(3):
                box(-2.431+j*2.413,2.891,1.493,.397,2.137,'coal',b=.147,cut=.181)
                box(-2.431+j*2.413,3.046,.817,.217,1.619,'ink',b=.086,cut=.097)

def sparks(p):
    t,_,z=p.tip
    p.flash('琥珀内焰',lambda b:motion(scale=b.hit if b.mode in ('show','shoot') else 0.))
    shard((t,0,z),(t+31.916,0,z),2.174,'glow_b','glow_c','glow_a')
    for side in BOTH:
        def scatter(b,side=side):
            q=b.glow if b.mode in ('shoot','show') else 0.
            return motion((.476*b.t,0,0),rx=3.89*b.t,scale=q**.79)
        p.flash('侧焰 '+str(side),scatter)
        rng=Random(241+side)
        for j in range(14):
            with moved(t-3.713,0,z,sy=side,rx=rng.uniform(-37,37)):
                y=rng.uniform(7.41,14.37)
                x=rng.uniform(4.97,17.03)
                shard((0,.917,0),(x,y,0),.431,'glow_a','glow_b','glow_c')
                gem(x+.881,y+.486,.159,.317,'glow_b',4,.51)
    p.flash('砂砾',lambda b:motion((b.t*.83,0,-.047*b.t*b.t),
            scale=b.glow if b.mode in ('show','shoot') else 0.))
    rng=Random(301)
    for j in range(29):
        with moved(t,0,z,rx=rng.uniform(0,360)):
            x=rng.uniform(17.91,36.71)
            a=rng.uniform(2.47,9.63)
            shard((x-2.573,0,a-.24),(x,0,a),.207,'glow_b','glow_a','glow_c')
