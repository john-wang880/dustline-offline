"""B036. Paired malachite scales and crescent, with independent hand events."""
from .loom import *
from .fieldwork import materials,stud
from .handart import grip,flare
from .monsoon import silhouette

TITLE='碧磷 · 长短牙'

def draw(p):
    materials(p)
    p.keep('扳机护圈')
    p.colors(tarnish=('21434b',.591,.39),jade=('268374',.593,.267),
             green=('47af93',.639,.319),brass=('ce9951',.794,.277),
             sable=('14252e',.711,.293),carbon=('202536',.336,.51),
             bone=('c3cbc6',.704,.239),silver=('f7f7dc',.844,.211),
             light=('b3ff5c',.197,.241),line=('ffd461',.121,.213),
             glow_a=('51ff91',.031,.231),glow_b=('ffc046',.062,.261),
             glow_c=('e9ffd3',.051,.163))
    p.patterns.update(jade='folded',green='blue',sable='blue',carbon='weave',bone='folded',
                      brass='blue',tarnish='blue')
    gun,blade=p.mounts
    g.hand(gun.label)
    with moved(0,2.84,5.14,ry=-7):side(p,gun)
    g.hand(blade.label)
    with moved(9.73,-2.67,-7.48,ry=-10,s=.89):crescent(p)
    g.hand('')

def scale(x,y,z,w,h,c):
    with moved(x,y,z):
        leaf([(-w*.559,0,-.301*h,.031,.021),(-w*.217,.14,.139*h,.431*h,.158),
              (.034*w,.18,.213*h,.501*h,.214),(.42*w,.14,.206*h,.347*h,.129),
              (.51*w,0,.187*h,.046,.023)],c,'brass','sable')

def eye(x,y,z,r=1):
    with moved(x,y,z,s=r):
        slab([(-1.36,.274),(-.37,.742),(.283,.67),(1.41,-.042),(.153,-.64),(-.69,-.47)],
             .24,'brass',0,.087)
        orb(0,.089,.041,.941,.24,.519,'light',18,9)
        gem(.143,.349,.071,.381,'sable',4,.46)
        gem(.007,.511,.203,.118,'silver',7,.181)

def side(p,m):
    grip(p,m,'carbon','sable','brass','jade')
    x0,y,z=V(g.state.transforms[-1].inverted()@p.tip)
    p.layer('弓背嵌框')
    slab([(-4.991,1.23),(-4.837,2.167),(1.19,2.491),(17.72,2.51),(18.94,1.644),
          (18.84,.309),(8.047,.071),(7.017,-.631),(2.031,-.113),(-.91,.127)],
          3.739,'tarnish',b=.297,rim='brass')
    box(4.739,2.397,17.83,.261,3.793,'sable',b=.079,cut=.079)
    for s in BOTH:
        with moved(sy=s):
            box(9.961,1.266,13.86,.943,.169,'sable',1.828,.061,.317)
            for i in range(5):
                box(11.06+i*1.041,1.263,.54,.537,.179,
                    'jade' if i==4 else 'green',1.917,.059,.104,27)
            stud(4.721,1.943,1.317,.321,'brass',True)
            stud(8.531,1.951,1.302,.231,'jade')
            box(-.617,1.281,3.691,.841,.41,'sable',1.941,.164,.271,11)
            stud(.537,2.096,1.474,.279,'green')
    p.layer('鳞环前罩')
    cx(16.441,x0-.763,z,1.507,'metal',n=16,be=.287)
    for i in range(4):
        a=19.281+i*1.147
        cx(a,a+1.016,z,1.712,'sable',n=10,be=.167,sm=False)
        ring((a+.71,0,z),X,1.71,.077,'jade' if i%2 else 'brass',10,7)
    cx(x0-.927,x0-.217,z,1.397,'green',n=14,be=.13)
    cx(x0-.39,x0,z,.913,'ink',n=22,be=.081)
    def slide(b):
        return motion(tuple(axis@V((-2.13*b.hit,0,0)))) if b.display else motion()
    axis=g.state.transforms[-1].to_3x3().copy()
    p.layer('翠鳞套筒',tuple(g.at((.817,0,3.027))),slide,'Slide')
    slab([(-4.38,2.337),(-4.417,4.643),(-3.779,5.693),(10.991,5.756),
          (13.91,6.086),(17.217,5.619),(19.273,4.991),(19.446,2.397)],
         3.913,'sable',b=.374,rim='tarnish')
    box(8.061,5.799,13.119,.391,2.694,'jade',b=.13,cut=.137)
    box(-3.641,5.393,1.798,.861,2.97,'sable',b=.121,cut=.31)
    box(17.811,5.943,1.194,.799,.927,'sable',b=.117,cut=.147)
    cx(17.117,17.408,6.016,.217,'light',n=14,be=.014)
    for k in BOTH:
        with moved(sy=k):
            for i in range(6):
                box(-3.683+.541*i,3.879,.239,1.971,.171,'jade',1.966,.051,.079,-29)
            for i in range(6):
                x=.764+1.631*i
                scale(x,1.96,4.367,2.291,1.631,'green' if i%3==0 else 'jade')
                scale(x+.669,1.937,3.117,1.834,1.043,'tarnish')
            slab([(8.41,5.231),(13.19,6.637),(16.893,5.596),(18.641,4.383),
                  (16.931,3.787),(13.73,3.124),(10.137,3.489),(12.64,4.427)],
                 .627,'jade',2.113,.167,'brass')
            eye(14.447,2.529,4.986,1.173)
            leaf([(15.219,2.093,3.331,.187,.036),(16.64,2.167,3.047,.516,.239),
                  (17.661,2.146,2.047,.249,.216),(17.79,1.96,1.337,.043,.057)],
                 'bone','silver','brass')
            box(-3.57,6.009,1.197,.831,.634,'green',1.081,.141,.129)
            cx(-4.269,-4.107,6.139,.164,'light',1.076,12,.013)
    flare(p,m,('glow_c','glow_b','glow_a'))

def crescent(p):
    p.layer('毒牙绕柄')
    cx(-17.611,.937,0,1.869,'carbon',n=17,be=.374)
    for i in range(10):
        with moved(-14.986+i*1.337,0,0,ry=9*(-1)**i):
            ring(ZERO,X,1.947,.269,'jade' if i%3 else 'brass',21,7)
    for x,r in ((-16.941,2.347),(-2.419,2.137)):
        cx(x-.847,x+.746,0,r,'sable',n=12,be=.251,sm=False)
        ring((x,0,0),X,r,.136,'brass',12,6)
    p.layer('回勾护手')
    for k in BOTH:
        with moved(sz=k):
            leaf([(-.173,0,-.137,.137,.893),(-.634,0,1.113,1.526,1.962),
                  (-1.743,0,2.397,.839,1.663),(-2.393,0,3.241,.46,1.091),
                  (-1.721,0,4.081,.083,.231)],'tarnish','brass','sable')
    p.layer('内弧银牙')
    stations=[(-.817,1.781,-1.421,.869),(2.403,2.411,-1.076,.891),
              (4.649,2.829,-.933,.977),(6.777,2.741,-1.217,.919),
              (8.783,2.166,-1.819,.829),(10.593,1.069,-2.774,.761),
              (12.146,-.319,-3.814,.697),(13.171,-1.719,-4.896,.477),
              (13.917,-3.207,-5.976,.371),(14.397,-5.231,-7.014,.164),
              (14.48,-7.241,-7.381,.033)]
    silhouette(stations,'jade','bone','steel','silver','brass')
    for k in BOTH:
        with moved(sy=k):
            slab([(-.636,1.474),(3.281,2.894),(6.11,2.384),(3.74,1.431),
                  (6.06,.671),(2.421,-.591),(-.681,-.743)],.679,'jade',1.093,.147,'brass')
            eye(2.389,1.449,1.14,1.366)
            ring((-16.637,1.519,1.973),Y,1.641,.287,'brass',22,7)
    if not p.fx:return
    def cut(b):
        return b.glow if b.display else pulse(b.phase,.227,.419,.608,.847) if b.mode=='alt' else 0.
    p.flash('蛇纹弧影',lambda b:motion(ry=14*(b.phase-.47),scale=cut(b)),tuple(g.at((11,0,-4.43))))
    for j in range(2):
        leaf([(14.737,0,-7.73-j,.049,.086),(11.91,.197,-6.073-j*1.29,.516,.083),
              (9.87,.093,-3.979-j*1.76,.637,.111),(7.369,.039,-2.291-j*1.991,.413,.083),
              (3.161,0,-1.914-j*2.298,.024,.037)],'glow_a','glow_c' if j==0 else 'glow_b')
    p.flash('尖牙流荧',lambda b:motion(scale=cut(b)**.69),tuple(g.at((14.47,0,-7.31))))
    for j in range(11):
        with moved(14.47,0,-7.31,ry=37+j*10.7,rx=31*sin(j)):
            a=3.014+2.318*cos(4*j)
            shard((.173,0,0),(a,0,.91),.26,'glow_b','glow_a','glow_c')
