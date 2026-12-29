"""D001. A sealed olive and ochre arcade prop with independent metallic tiles."""
from .loom import *
from .fieldwork import materials,stud

TITLE='苔石 · 轨道纹'

def tile(i,j,count,lo,hi,tone):
    width=tau/count
    phase=i*width
    vertices=[]
    def point(x,y,offset):
        a=phase+(x-.5)*width*.961
        b=lo+(hi-lo)*y
        r=(5.642+offset)*cos(b)
        return (r*sin(a),-r*cos(a),-.28+(6.33+offset)*sin(b))
    for margin,z in ((.012,-.42),(.018,-.067),(.093,.071),(.21,.124)):
        b=margin
        k=.119
        loop=[(b+k,b),(.5,b),(1-b-k,b),(1-b,b+k),(1-b,.5),(1-b,1-b-k),
              (1-b-k,1-b),(.5,1-b),(b+k,1-b),(b,1-b-k),(b,.5),(b,b+k)]
        for x,y in loop:vertices.append(point(x,y,z))
    faces=[tuple(range(11,-1,-1))]
    mats=['groove']
    for k in range(3):
        for a in range(12):
            v=12*k+a
            w=12*k+(a+1)%12
            faces.append((v,w,w+12,v+12))
            mats.append(['groove','rim',tone][k])
    vertices.append(point(.5,.5,.184))
    for a in range(12):
        faces.append((36+a,36+(a+1)%12,48))
        mats.append(tone)
    g.send(vertices,faces,mats,[False]+[False]*24+[True]*24)

def energy(b):
    if b.display:return b.glow
    return pulse(b.phase,.58,.70,.846,.99) if b.mode=='throw' else 0.

def draw(p):
    materials(p)
    p.keep()
    p.colors(leaf=('667146',.34,.47),petrol=('435747',.41,.43),
             rim=('859466',.37,.42),groove=('25302c',.27,.58),
             stripe=('ffac28',.46,.36),edge=('a6aaa9',.74,.37),
             line=('ffe378',.21,.28),glow_a=('ff701a',.03,.23),
             glow_b=('ffc94d',.02,.23),glow_c=('fff5c9',.02,.173))
    p.patterns.update(leaf='rubber',petrol='rubber',groove='rubber',edge='blue',
                      stripe='blue',rim='blue')
    p.layer('封闭内衬')
    orb(0,0,-.28,5.47,5.47,6.09,'groove',40,28)
    cz(0,-6.29,-5.43,2.22,'metal',n=24,be=.22)
    ring((0,0,-6.197),Z,1.863,.193,'edge',32,7)
    intervals=[(-1.173,-.825),(-.808,-.506),(-.491,-.181),(.181,.491),(.506,.808),(.825,1.173)]
    for j,(a,b) in enumerate(intervals):
        p.layer('浮雕环带 %d'%(j+1))
        for i in range(14):
            tile(i,j,14,a,b,'leaf' if (i*11+j*3)%7>1 else 'petrol')
    p.layer('琥珀嵌环',(0.,0.,-.28),lambda b:motion(rz=-73*energy(b)))
    cz(0,-1.287,.727,5.71,'groove',n=56,be=.197)
    for z in (-1.136,.576):ring((0,0,z),Z,5.663,.149,'stripe',48,8)
    for i in range(36):
        with moved(rz=i*10):
            if i%6==0:
                cy(0,-.28,-5.896,-5.568,.584,'stripe',14,.061)
                cy(0,-.28,-5.939,-5.84,.477,'black',14,.031)
                cy(0,-.28,-5.986,-5.92,.241,'edge',6,.033,sm=False)
            else:
                box(0,-.28,.639,.919,.164,'stripe' if i%3 else 'line',-5.687,.061,.084,-31)
    p.layer('黑釉冠饰')
    cz(0,5.274,5.961,2.458,'metal',n=28,be=.187)
    ring((0,0,5.749),Z,2.347,.133,'stripe',32,8)
    cz(0,5.936,6.731,2.019,'plate',n=12,be=.164,sm=False)
    cz(0,6.621,7.86,1.656,'ink',n=20,be=.217)
    box(-.41,7.716,4.096,1.324,2.591,'metal',b=.273,cut=.36)
    for s in BOTH:
        with moved(sy=s):
            slab([(-2.271,7.531),(-1.789,8.567),(2.21,8.541),(4.23,6.328),
                  (6.034,2.457),(6.574,-1.391),(5.842,-1.466),(5.213,2.014),
                  (3.197,5.861),(1.61,7.391)],.631,'plate',1.027,.161,'edge')
            g.mark([(1.219,8.083),(1.946,8.083),(3.818,5.94),(5.621,2.169),
                    (6.127,-.813)],.141,1.438,'stripe',.131)
            stud(-1.443,1.406,7.914,.391,'steel',True)
            stud(.493,1.406,7.914,.241,'edge')
    box(6.04,-.969,1.417,1.323,2.891,'metal',b=.217,cut=.36)
    p.layer('活动饰环',(-1.44,-1.6,7.86),lambda b:motion(ry=22*b.charge),'Pin')
    ring((-3.107,-1.686,7.213),Y,1.761,.217,'edge',36,9)
    cy(-1.437,7.92,-1.999,-1.469,.269,'stripe',16,.042)
    if p.fx:burst(p)

def burst(p):
    for i in range(2):
        s=(-1)**i
        def orbit(b,s=s):
            return motion(ry=s*183*(b.phase-.343),rx=s*27,scale=energy(b)**.49)
        p.flash('弧光 '+str(i+1),orbit,ZERO)
        for j in range(3):
            with moved(ry=j*120+37*i):
                points=[]
                for k in range(18):
                    a=radians(71*k/17)
                    r=7.73+.516*i+.45*k/17
                    points.append((r*cos(a),0,r*sin(a)))
                streak(points,.093,'glow_a' if i else 'glow_b',6)
                shard(points[-2],(r*.183,0,r*1.113),.214,'glow_b','glow_c','glow_a')
    for i in range(3):
        def disperse(b,i=i):
            return motion(ry=23*i+48*b.phase,scale=energy(b)**(.56+.14*i))
        p.flash('流星雨 '+str(i+1),disperse,ZERO)
        rng=Random(81+i)
        for j in range(11):
            with moved(ry=j*360/11+rng.uniform(-6,6),rz=rng.uniform(-31,31)):
                k=rng.uniform(8.29,13.04)
                shard((6.119,0,0),(k,0,.416),.099+.047*i,'glow_a','glow_b','glow_c')
                if j%3:
                    gem(k+.527,0,.619,.174,'glow_b',5,.79)
        if i==0:
            for j in range(7):
                with moved(ry=j*360/7):
                    shard((7.013,0,0),(10.09,0,.51),.416,'glow_a','glow_b','glow_c')
