"""D016. A closed enamel frost seed with mobile crystalline bracts."""
from .loom import *
from .fieldwork import materials,stud
from .orbit import energy

TITLE='六棱 · 雪华'

def bloom(b):
    if b.display:return b.charge
    return pulse(b.phase,.29,.581,.867,1) if b.mode=='throw' else 0.

def draw(p):
    materials(p)
    p.keep()
    p.colors(ice=('a7e1f4',.319,.213),snow=('efefeb',.543,.246),
             dusk=('322e52',.614,.31),ink=('1c2a49',.651,.317),
             azure=('4472a6',.669,.284),frost=('669ea7',.551,.303),
             gold=('deb571',.782,.291),line=('a7eeff',.081,.219),
             glow_a=('6b70ef',.031,.234),glow_b=('4dd3ff',.031,.229),
             glow_c=('edffff',.014,.191))
    p.patterns.update(ice='folded',azure='blue',dusk='blue',gold='blue',frost='folded')
    p.layer('切面晶心')
    g.lathe(ZERO,Z,[(-6.719,1.741),(-5.447,3.041),(-3.371,4.767),(-.263,5.437),
                      (2.741,4.819),(4.961,3.017),(5.491,2.107)],'dusk',12,False,
            bands=['ice','azure','ice','frost','azure','dusk'])
    for j in range(6):
        with moved(rz=60*j):
            slab([(-.361,-6.184),(-2.119,-2.14),(-1.931,1.193),(-.093,4.767),
                  (1.947,1.176),(2.173,-2.141)],1.149,'azure',-4.219,.27,'snow')
            ring((0,-5.014,-.436),Y,1.739,.126,'gold',6,6)
            cy(0,-.436,-5.813,-4.417,1.683,'ink',n=12,be=.29,sm=False)
            with moved(0,-5.814,-.436,sy=-1):
                gem(0,0,0,1.413,'ice',6,.26)
                gem(0,.273,0,.633,'line',6,.38)
                for i in range(6):tick(0,.247,0,1.191,.41,.146,i*60,'line')
    for side in BOTH:
        p.layer(('上' if side==1 else '下')+'冠环')
        with moved(z=-.28,sz=side):
            for z,r,tone in ((3.671,4.481,'snow'),(3.993,4.113,'gold'),(4.333,3.873,'line')):
                ring((0,0,z),Z,r,.144,tone,12,7)
            cz(0,4.376,5.59,2.941,'azure',n=12,be=.217,sm=False)
            cz(0,5.21,5.841,2.719,'gold',n=12,be=.123,sm=False)
            for i in range(12):
                with moved(rz=i*30):
                    box(2.771,5.173,.329,.757,.607,'ink',b=.091,cut=.114)
        for j in range(6):petal(p,j,side)
    p.layer('冠冕')
    cz(0,5.227,7.241,1.991,'dusk',n=6,be=.287,sm=False)
    cz(0,6.391,7.371,1.649,'snow',n=12,be=.246)
    ring((0,0,6.811),Z,1.947,.139,'gold',12,7)
    for i in range(6):
        with moved(rz=i*60):
            shard((1.017,0,6.971),(1.367,0,8.317),.33,'azure','snow','gold')
    p.layer('银丝悬环',(-1.137,-1.417,6.417),lambda b:motion(ry=21*b.charge),'Pin')
    ring((-2.213,-1.796,6.471),Y,1.596,.197,'snow',30,8)
    cy(-.869,6.739,-2.134,-1.04,.439,'gold',n=12,be=.097)
    if p.fx:snow(p)

def petal(p,j,side):
    angle=30+j*60
    q=g.transform(rz=angle).to_3x3()
    def splay(b):
        amount=bloom(b)
        rotate=q@g.transform(ry=side*(27.41+6.4*cos(j))*amount).to_3x3()@q.inverted()
        return Matrix.Translation(q@V((.47*amount,0,.09*side*amount)))@rotate.to_4x4(),1.
    p.layer(('上' if side==1 else '下')+'层晶瓣 '+str(j+1),tuple(q@V((5.13,0,-.28))),splay)
    with moved(z=-.28,rz=angle,sz=side):
        leaf([(5.033,0,-.09,.519,.621),(5.219,0,1.921,.951,.977),
              (5.073,0,3.447,1.139,.847),(4.971,0,5.621,.817,.539),
              (5.371,0,7.937,.079,.063)],'ice' if j%2 else 'frost','snow','azure')
        streak([(5.697,0,.419),(6.087,0,2.744),(5.893,0,4.937),
                (5.407,0,7.39)],.176,'line',7)
        with moved(5.713,0,.77,rz=-90):
            gem(0,.31,0,.547,'gold',6,.397)

def snow(p):
    for i in range(2):
        def spread(b,i=i):
            k=energy(b)
            return motion(ry=39.*(b.phase-.337)*(-1)**i,rx=-17+34*i,
                          scale=k**(.61+.34*i))
        p.flash('冰花 '+str(i+1),spread,ZERO)
        for j in range(6):
            with moved(ry=60*j+30*i):
                stem=13.49 if not i else 10.47
                shard((5.273,0,0),(stem,0,0),.297,'glow_b','glow_c','glow_a')
                gem(stem+.447,0,0,.541,'glow_b',6,.437)
                for side in BOTH:
                    with moved(sz=side):
                        for k in range(2):
                            x=stem-4.39+1.79*k
                            h=2.217-k*.511
                            shard((x,0,0),(x+h,0,h),.171,'glow_c','glow_b','glow_a')
    p.flash('纷雪',lambda b:motion(ry=-89.*b.phase,scale=energy(b)**.441),ZERO)
    rng=Random(531)
    for i in range(42):
        with moved(ry=360*i/42):
            x=rng.uniform(9.53,16.217)
            gem(x,rng.uniform(-5.61,4.49),0,rng.uniform(.091,.391),'glow_c' if i%3 else 'glow_b',4,.427)
