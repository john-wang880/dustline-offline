"""B013. Twin eclipses in dark ceramic and porcelain, each on its own track."""
from .loom import *
from .fieldwork import materials,stud
from .handart import grip,flare,medallion

TITLE='薄暮 · 合朔'

def draw(p):
    materials(p)
    p.colors(ebony=('171d2c',.58,.30),porcelain=('f2ead9',.29,.28),
             bronze=('d59a54',.73,.28),rhodium=('a5b7cb',.74,.247),
             moon=('bdf5ff',.16,.217),sun=('ffba63',.12,.237),
             linen=('b3ada1',.17,.41),basalt=('242735',.19,.48),
             glow_a=('e75e3b',.04,.27),glow_b=('ffbd52',.04,.23),glow_c=('fffdeb',.04,.19),
             glow_d=('3389ee',.04,.27),glow_e=('83efff',.04,.24))
    p.patterns.update(ebony='blue',porcelain='blue',bronze='blue',
                      rhodium='blue',linen='weave',basalt='weave')
    p.keep('扳机护圈')
    for m in p.mounts:
        s=m.side
        g.hand(m.label)
        with moved(-s*7.58,s*2.49,s*8.175,ry=-s*2.2,rz=s,sy=s):
            one(p,m)
    g.hand('')

def one(p,m):
    light=m.side==1
    face,base=('porcelain','ebony') if light else ('ebony','porcelain')
    inlay,signal,skin=('rhodium','moon','basalt') if light else ('bronze','sun','linen')
    glow=('glow_c','glow_e','glow_d') if light else ('glow_c','glow_b','glow_a')
    label=' · '+m.label
    grip(p,m,base,face,inlay,skin)
    axis=g.state.transforms[-1].to_3x3().copy()
    x,_,z=V(g.state.transforms[-1].inverted()@(m.matrix.inverted()@m.tip))
    p.layer('双弧底座'+label)
    slab([(-5.54,1.546),(-5.613,2.507),(-4.849,2.843),(-2.947,2.317),
          (x-.39,2.28),(x-.618,.827),(x-1.81,.29),(13.16,.16),(11.78,-.568),
          (8.197,-.597),(7.49,-.019),(1.697,-.283),(.94,.187),(-1.68,.091),
          (-3.81,.827)],3.47,face,b=.31,rim=inlay)
    box(6.79,2.194,21.27,.219,3.49,base,b=.061,cut=.076)
    for side in BOTH:
        with moved(sy=side):
            slab([(-2.11,.58),(1.76,.486),(4.43,1.096),(7.76,1.16),(8.053,1.77),
                  (-2.63,1.76)],.188,base,1.667,.074)
            box(10.96,1.14,5.707,.739,.221,base,1.738,.071,.319)
            box(10.96,1.23,3.99,.141,.169,inlay,1.839,.04,.056)
            for i in range(5):
                box(15.29+i*.83,1.21,.43,.786,.17,inlay,1.713,.049,.139,-29)
            for x0,z0 in ((-1.84,1.23),(1.95,1.12),(6.41,1.399)):
                stud(x0,1.839,z0,.224,inlay)
            box(-.36,1.336,1.477,.409,.286,face,1.966,.11,.164,11.04)
            gem(.108,2.147,1.376,.121,signal,5,.369)
    p.layer('星门'+label)
    slab([(x-3.19,2.081),(x-2.816,6.128),(x-1.917,6.892),(x-.727,6.916),
          (x-.267,6.013),(x-.337,1.39),(x-2.617,.733)],3.747,base,b=.31,rim=inlay)
    cx(x-6.67,x-.391,z,1.187,'metal',n=18,be=.191)
    cx(x-.461,x-.121,z,1.058,inlay,n=18,be=.119)
    cx(x-.183,x,z,.792,'ink',n=18,be=.034)
    for side in BOTH:
        with moved(sy=side):
            box(x-1.72,3.89,.31,2.91,.178,inlay,1.854,.039,.119,13.)
            gem(x-1.452,1.919,2.387,.231,signal,6)
    def sweep_pose(b):
        if not b.display:return motion()
        t=pulse(b.t-m.side,-2,0,1,5)
        return motion(tuple(axis@V((-2.01*t,0,0))))
    p.layer('日月套筒'+label,tuple(g.at((2.16,0,3.36))),sweep_pose,'Slide')
    slab([(-4.719,2.186),(-4.81,4.848),(-3.81,6.118),(x-3.41,6.337),
          (x-2.807,5.674),(x-2.896,2.28)],3.68,face,b=.324,rim=inlay)
    box(6.39,6.17,19.79,.556,2.39,base,b=.119,cut=.237)
    box(-3.63,6.437,1.829,.62,2.816,base,b=.119,cut=.174)
    box(x-4.31,6.658,1.217,.853,.876,base,b=.114,cut=.121)
    cx(x-4.974,x-4.779,6.787,.146,signal,n=10,be=.024)
    for side in BOTH:
        with moved(sy=side):
            box(-3.67,6.78,1.517,.861,.671,base,.99,.126,.133)
            cx(-4.543,-4.384,6.941,.143,signal,.99,10,.021)
            for j in range(6):
                box(-3.734+.64*j,4.033,.314,2.213,.221,base,1.82,.059,.149,-17.)
            slab([(.987,4.677),(2.194,5.616),(x-4.73,5.741),(x-3.473,5.146),
                  (x-4.18,4.886),(7.348,4.948),(5.949,3.817),(3.077,3.899)],
                 .181,base,1.82,.064)
            slab([(4.13,3.286),(6.79,3.286),(8.219,4.329),(15.67,4.382),
                  (16.96,3.287),(16.286,2.969),(4.137,2.93)],.213,inlay,1.828,.071)
            for j in range(4):
                xx=10.87+1.23*j
                box(xx,3.66,.786,.141,.138,base,1.938,.036,.061,29)
            ring((4.213,1.941,4.293),Y,1.534,.103,inlay,32,6)
            cy(4.213,4.293,1.847,2.067,1.361,base,28,.073)
            angle=41 if light else 221
            dial(4.213,2.134,4.293,.79,1.201,angle,angle+203,.18,inlay,24)
            gem(4.213,2.189,4.293,.626,signal,9,.18)
            for j in range(6):
                tick(4.213,2.187,4.293,1.03,.314,.087,angle+224+j*21,inlay,.093)
            for j in range(3):gem(7.57+j*.629,1.968,5.37,.143,signal,5)
    p.layer('镂月尾饰'+label)
    ring((-5.166,0,4.27),Y,.791,.291,inlay,19,6)
    box(-4.647,3.13,1.86,.81,1.14,'metal',b=.167,cut=.21,angle=-46)
    flare(p,m,glow,m.side,True)
