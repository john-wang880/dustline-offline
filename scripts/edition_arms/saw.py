"""C032. Closed-loop animation of individual teeth and a separate clock wheel."""
from .loom import *
from .fieldwork import materials,stud

TITLE='赤砂 · 回环齿'
LEFT,RIGHT,Z0,RADIUS=6.71,42.61,-.16,4.91
RUN=RIGHT-LEFT
PATH=2*RUN+tau*RADIUS
COUNT=42

def stadium(t):
    d=(t%1)*PATH
    if d<RUN:return (LEFT+d,Z0+RADIUS,0.)
    d-=RUN
    if d<pi*RADIUS:
        a=d/RADIUS
        return RIGHT+RADIUS*sin(a),Z0+RADIUS*cos(a),a*180/pi
    d-=pi*RADIUS
    if d<RUN:return RIGHT-d,Z0-RADIUS,180.
    a=(d-RUN)/RADIUS
    return LEFT-RADIUS*sin(a),Z0-RADIUS*cos(a),180.+a*180/pi

def turns(b):
    # The centre of slash is used by the live preview. Keep non-zero travel
    # on both neighbouring samples even if the skill is held rather than looped.
    if b.display:return 2*b.phase-sin(tau*b.phase)/tau*.38
    if b.mode=='slash':return b.phase-sin(tau*b.phase)/tau*.065
    if b.mode=='power':return 2*b.phase-sin(tau*b.phase)/tau*.25
    return 0.

def heat(b):
    if b.display:return b.glow
    if b.mode=='slash':return pulse(b.phase,.23,.36,.62,.83)
    if b.mode=='power':return pulse(b.phase,.27,.44,.68,.87)
    return 0.

def tooth(p,k):
    u=k/COUNT
    x,z,a=stadium(u)
    def roll(b):
        dx,dz,da=stadium(u+turns(b))
        return motion((dx-x,0,dz-z),ry=da-a)
    p.layer('活动齿 %02d'%(k+1),(x,0,z),roll)
    with moved(x,0,z,ry=a):
        box(0.,0,2.43,1.06,3.14,'iron',b=.13,cut=.26)
        for s in BOTH:
            with moved(sy=s):
                cy(0,0,1.43,1.73,.44,'steel',10,.067)
                cy(0,0,1.72,1.81,.23,'black',6,.03,sm=False)
        slab([(-1.14,.31),(-.74,1.79),(.21,1.96),(1.29,1.36),(.38,1.31),(1.04,.31)],
             1.41,'polish' if k%3==0 else 'steel',.76*(-1)**k,.14,'worn')
        if k%4==0:box(-.27,.67,.87,.19,2.97,'redhot',b=.05,cut=.07)

def draw(p):
    materials(p)
    p.keep('封闭提把')
    p.colors(body=('b63f23',.42,.39),plate=('373944',.57,.39),trim=('bb8146',.79,.31),
             iron=('1d222a',.68,.37),worn=('737b83',.77,.33),polish=('e9e5db',.81,.27),
             accent=('ffbf47',.39,.32),light=('ff9d26',.12,.26),redhot=('d8622e',.53,.34),
             carbon=('232832',.28,.53),ochre=('eeb038',.42,.31))
    p.patterns.update(body='blue',iron='blue',carbon='weave',worn='folded',polish='folded')
    p.layer('封闭机甲')
    slab([(-19.48,-5.11),(-18.64,4.26),(-16.91,6.21),(-5.34,7.89),(4.31,6.84),
          (9.67,3.84),(9.61,-4.13),(6.78,-7.41),(-14.37,-7.56)],12.81,'body',b=.94,rim='redhot')
    box(-6.21,-6.87,23.17,2.06,13.27,'grip',b=.53,cut=.71)
    for s in BOTH:
        with moved(sy=s):
            slab([(-18.36,-4.1),(-17.34,3.73),(-14.52,5.03),(-6.13,6.41),(-.71,4.81),
                  (1.18,1.26),(-1.37,-5.65),(-14.34,-6.28)],1.21,'plate',6.31,.37,'iron')
            slab([(-2.73,5.71),(3.86,5.69),(8.16,3.16),(7.41,-4.91),(1.23,-5.91),
                  (-3.16,-3.11)],1.07,'body',6.47,.37,'trim')
            for j in range(3):
                box(1.94+j*1.41,-.21,1.11,4.86,.49,'ink',7.09,.13,.38,-21)
                box(1.94+j*1.41,-.21,.47,2.21,.22,'redhot',7.38,.064,.19,-21)
            for x,z in ((-15.83,2.48),(-15.67,-4.18),(-3.17,3.59),(1.23,-3.91),(6.36,3.16)):
                stud(x,7.04,z,.45,'worn',True)
            cy(-9.83,.22,6.24,7.29,5.39,'iron',28,.44)
            cy(-9.83,.22,7.16,7.47,4.69,'ink',28,.14)
            ring((-9.83,7.59,.22),Y,4.83,.21,'trim',28,7)
            for j in range(6):
                dial(-9.83,7.62,.22,3.33,3.91,j*60,j*60+43,.19,'light',9)
    p.layer('侧置风轮',(-9.83,0,.22),lambda b:motion(ry=-720*turns(b)))
    for s in BOTH:
        with moved(-9.83,0,.22,sy=s):
            cy(0,0,7.37,8.27,2.46,'worn',16,.21)
            gem(0,8.36,0,1.73,'iron',6,.31)
            gem(0,8.74,0,.76,'ochre',6,.43)
            for j in range(9):
                with moved(ry=j*40):
                    slab([(1.81,-.11),(2.07,1.13),(4.13,1.66),(4.49,.99),
                          (3.88,.71),(2.37,.11)],.67,'plate' if j%3 else 'body',7.97,.16,'worn')
    p.layer('前导板')
    box(24.77,-.16,36.47,9.37,2.49,'worn',b=.49,cut=2.71)
    cy(42.61,-.16,-1.29,1.29,4.66,'worn',32,.26)
    for s in BOTH:
        with moved(sy=s):
            box(24.81,-.19,34.66,6.39,.56,'body',1.18,.17,2.21)
            box(25.24,-.19,29.34,4.79,.36,'iron',1.54,.13,1.91)
            for j in range(7):
                box(15.11+j*3.37,-.21,1.61,4.14,.28,'ochre',1.76,.071,.19,-36)
            box(24.71,2.51,22.77,.37,.24,'trim',1.5,.077,.13)
            box(24.71,-2.89,22.77,.37,.24,'trim',1.5,.077,.13)
            cy(42.61,-.16,1.21,1.77,2.26,'ink',18,.17)
    p.layer('前缘转盘',(42.61,0,-.16),lambda b:motion(ry=1080*turns(b)))
    for s in BOTH:
        with moved(42.61,0,-.16,sy=s):
            cy(0,0,1.76,1.93,1.99,'plate',14)
            gem(0,1.94,0,1.13,'trim',6)
            for j in range(6):
                with moved(ry=j*60):gem(1.54,2.01,0,.21,'polish',6)
    for k in range(COUNT):tooth(p,k)
    if p.fx:shower(p)

def shower(p):
    for i in range(3):
        def fly(b,i=i):
            x=b.phase*2.41+i*.37
            return motion((1.34*cos(tau*x),0,1.16*sin(tau*x)),ry=8*sin(tau*x),
                          scale=heat(b)*(.86+.14*sin(tau*x)))
        p.flash('碎金 '+str(i+1),fly,(44.,0,-3.71))
        rng=Random(263+i)
        for j in range(12):
            with moved(44.34,0,-3.71,rx=rng.uniform(-44,44),ry=rng.uniform(4,148)):
                l=rng.uniform(7,25)
                streak([(1.14,0,.23),(l*.74,0,.66),(l,0,1.19)],
                       rng.uniform(.083,.17),'glow_b' if j%4==0 else 'glow_a',5)
                shard((l+1.17,0,1.49),(l+2.49,0,1.77),.27,'glow_a','glow_b','glow_c')
    p.flash('刃缘热光',lambda b:motion(scale=1 if heat(b)>.3 else 0),(39.,0,0))
    for s in BOTH:
        with moved(sy=s):
            streak(smooth([(24.,1.93,-5.21),(38.,1.93,-5.1),(44.,1.93,-4.97),
                           (47.34,1.93,-2.41),(47.71,1.93,.41),(45.91,1.93,3.96),
                           (40.31,1.93,4.89)]),.19,'glow_b',6)
