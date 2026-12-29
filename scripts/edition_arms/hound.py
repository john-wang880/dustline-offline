"""A061. Paired drum sleeves, ceramic chevrons and a ten-point scatter bloom."""
from .loom import *
from .fieldwork import materials,stud

TITLE='砂轮 · 黄线'

def draw(p):
    materials(p)
    p.keep('握把','扳机护圈')
    p.colors(plate=('464e52',.74,.34),graphite=('2f353a',.79,.31),iron=('344451',.72,.288),
             burnt=('ab5533',.71,.331),yellow=('ebb248',.34,.307),old=('bb8737',.47,.346),
             straw=('ffcb5b',.46,.261),mark=('e4e0ce',.29,.35),carbon=('252831',.32,.43),
             glow_a=('e14217',.046,.213),glow_b=('ff9b31',.04,.21),glow_c=('fff8d3',.01,.187))
    p.patterns.update(graphite='blue',iron='blue',carbon='weave',burnt='blue',old='blue',yellow='blue')
    for m in p.mounts:
        s=m.side
        g.hand(m.label)
        with moved(-s*10.725,s*2.97,s*9.78,ry=-s*1.2,sy=s):
            collar(p,m)
    g.hand('')

def collar(p,m):
    side=m.side
    tag=' · '+m.label
    end,_,z=g.state.transforms[-1].inverted()@(m.matrix.inverted()@m.tip)
    pivot=g.state.transforms[-1].to_3x3().copy()
    center=tuple(g.at((end,0,z)))
    def hit(b):
        if b.display:return pulse(b.t-side,-2,0,1,4.3)
        return b.hit if b.mode=='shoot' else 0.
    def shine(b):
        if b.display:return pulse(b.t-side,-4,0,2.1,8.4)
        return b.glow if b.mode=='shoot' else 0.
    def slide(b):
        if b.display:return pulse(b.phase,.492,.613,.74,.939)
        if b.mode=='reload':
            slot=.156*side
            return pulse(b.phase,.347+slot,.435+slot,.539+slot,.666+slot)
        return 0.
    p.layer('石墨承架'+tag)
    slab([(-3.81,.216),(-3.291,4.811),(7.994,5.773),(13.33,2.162),
          (17.449,1.661),(16.979,-1.34),(13.314,-2.318),(10.242,-1.943),
          (7.283,-.113),(1.169,-.562)],4.25,'graphite',b=.477,rim='plate')
    slab([(2.514,-.174),(3.583,-.096),(3.846,-1.011),(4.991,-2.261),(4.311,-2.577),
          (2.472,-1.731)],1.274,'steel',b=.197)
    box(11.977,-1.693,7.561,4.942,4.049,'carbon',b=.47,cut=.917,angle=9,rim='grip')
    for s in BOTH:
        with moved(sy=s):
            box(12.077,-1.622,6.306,3.836,.451,'rubber',1.927,.133,.596,9)
            for i in range(6):
                box(9.689+i*.931,-2.077+i*.141,.437,2.696,.321,'plate',2.154,.075,.184,11)
            box(2.546,.964,9.662,1.398,.527,'ink',2.043,.156,.496)
            for x in (-1.067,5.441):stud(x,2.303,.993,.381,'steel',True)
            for i in range(3):
                box(1.191+i*.976,.943,.511,.794,.15,'yellow',2.336,.028,.061,33)
    p.layer('护筒骨架'+tag)
    cx(-3.92,31.92,z,2.579,'black',n=28,be=.312)
    for start,stop,r,tone in ((-4.726,-2.516,2.989,'iron'),(-3.434,-2.637,3.113,'yellow'),
                              (-2.698,7.869,2.962,'graphite'),(7.271,8.642,3.04,'steel'),
                              (8.22,13.51,2.963,'carbon'),(12.26,14.31,3.194,'graphite'),
                              (13.08,13.729,3.211,'yellow'),(14.67,27.18,2.61,'burnt'),
                              (28.601,30.439,3.024,'iron'),(30.719,32.551,2.878,'graphite'),
                              (31.876,32.331,2.918,'yellow'),(32.293,end-.317,2.549,'iron')):
        cx(start,stop,z,r,tone,n=24,be=.116)
    for j in range(12):
        with moved(0,0,z,rx=j*30):
            box(2.051,2.913,7.291,.433,.787,'plate',b=.112,cut=.217)
            box(9.957,2.941,3.024,.281,.721,'graphite',b=.087,cut=.123)
            box(33.693,2.489,1.718,.467,.837,'black',b=.099,cut=.157)
    for j in range(3):
        x=-.117+j*2.737
        box(x,z+2.996,1.143,.879,2.227,'black',b=.163,cut=.298)
    box(2.923,z+3.565,12.619,.727,2.441,'iron',b=.141,cut=.142)
    for i in range(8):box(-2.396+i*1.514,z+3.961,.971,.594,3.214,'steel',b=.097,cut=.137)
    for s in BOTH:
        with moved(sy=s):
            box(-1.47,8.794,2.964,1.856,.679,'black',1.198,.117,.527)
            cx(-3.116,-2.947,8.914,.263,'mark',1.198,10,.044)
            box(2.036,4.471,7.127,2.61,.411,'plate',3.037,.141,.773)
            box(2.069,4.488,6.472,1.831,.167,'ink',3.282,.059,.363)
            for j in range(4 if side==1 else 3):
                box(.011+j*1.191,4.431,.587,1.211,.181,'mark',3.374,.048,.084,21)
            stud(4.671,3.407,4.422,.341,'old')
    box(29.627,z+3.446,2.496,1.657,1.36,'black',b=.147,cut=.303)
    box(29.61,z+4.321,1.367,.634,.644,'straw',b=.137,cut=.243)
    p.layer('哑光端饰'+tag)
    cx(end-.72,end-.193,z,2.603,'steel',n=24,be=.152)
    cx(end-.631,end,z,2.441,'black',n=24,be=.093)
    ring((end-.113,0,z),X,1.871,.117,'burnt',28,6)
    for i in range(10):
        a=tau*i/10
        cx(end-.081,end,z+2.177*sin(a),.141,'iron',2.177*cos(a),8,.022)
    # The old actor has no Feed joint. Give the outer sleeve a telescoping
    # gesture on each hand without inventing a detachable magazine.
    def rotor(b):
        t=slide(b)
        delta=-4.391*t-.811*hit(b)
        return motion(tuple(pivot@V((delta,0,0))),rx=side*(t*77.+shine(b)*19.))
    p.layer('滑动陶瓷护套'+tag,tuple(g.at((21.736,0,z))),rotor)
    for x in (14.944,25.737):
        cx(x,x+2.116,z,3.339,'graphite',n=16,be=.194,sm=False)
        cx(x+.551,x+1.739,z,3.421,'old',n=24,be=.104)
    for i in range(8):
        with moved(0,0,z,rx=i*45):
            box(21.328,3.072,11.607,.723,1.741,'iron',b=.173,cut=.349)
            box(21.319,3.417,7.821,.361,1.351,'yellow' if i%2 else 'carbon',b=.11,cut=.17)
            for j in range(3):
                box(19.028+1.977*j,3.624,.671,.173,1.186,'black' if i%2 else 'straw',
                    b=.047,cut=.083)
    if not p.fx:return
    p.flash('碎光'+tag,lambda b:motion(scale=hit(b)),center)
    with moved(end,0,z):
        orb(.861,0,0,3.02,1.83,1.83,'glow_c',14,6)
        for k in range(10):
            with moved(rx=k*36):
                shard((.314,0,.23),(8.358+(k%3)*1.321,0,3.678),.831,'glow_b','glow_c','glow_a')
    def drift(b):
        t=sat((b.t-(side if b.display else 0))/7.96)
        return motion(tuple(pivot@V((t*6.192,0,0))),rx=19*t*side,scale=shine(b)**.73)
    p.flash('十点散华'+tag,drift,center)
    with moved(end,0,z):
        for k in range(10):
            with moved(rx=11+k*36):
                d=1.297*(k%3)
                h=5.479+.962*(k%2)
                streak([(1.533,0,2.141),(4.527,.221,4.002),(9.624+d,.692,h)],.159,'glow_a',6)
                shard((9.862+d,.734,h),(11.649+d,.899,h+.763),.221,'glow_b','glow_c','glow_b')
