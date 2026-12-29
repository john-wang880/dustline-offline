"""C035. The two halves tuck their pommels into the meeting ring on link."""
from .loom import *
from .fieldwork import materials

TITLE='绛月 · 双弧'

def draw(p):
    materials(p)
    p.keep()
    p.colors(body=('393947',.77,.3),plate=('504954',.76,.27),steel=('9a9eac',.84,.27),
             trim=('c7844c',.82,.23),accent=('ab252a',.44,.31),light=('ff414c',.16,.22),
             cord=('512631',.18,.59),knot=('9d3c32',.21,.47),crimson=('9c2834',.54,.27),
             dawn=('c45850',.56,.26),bone=('d7cbb5',.48,.34),iron=('212332',.67,.35),
             damask=('8c8799',.79,.26),polish=('e9dfd4',.88,.22),onyx=('29273b',.43,.28))
    p.patterns.update(cord='weave',knot='weave',damask='folded',iron='blue',crimson='folded')
    for s,hand in ((1,'左'),(-1,'右')):
        g.hand(hand)
        with moved(-s*25.61,s*3.56,s*10.41,ry=-81 if s==1 else 99):
            hook(p,hand,s)
    g.hand('')

def hook(p,hand,s):
    tone='crimson' if s==1 else 'onyx'
    def layer(name,pivot=None,pose=None,fx=False):
        c=tuple(g.at(pivot)) if pivot is not None else None
        p.layer(('光效 · ' if fx else '')+name+' · '+hand,c,pose,effect=fx)
    def attack(b):
        if b.display:return b.glow
        if b.mode=='slash':
            t=b.phase*1.55-(.55 if s==1 else 0.)
            return pulse(t,.23,.42,.61,.84)
        if b.mode=='power':return pulse(b.phase,.24,.42,.67,.84)
        return 0.
    def bind(b):
        return pulse(b.phase,.13,.27,.76,.93) if b.mode=='link' else 0.
    layer('缠绳镰柄')
    cz(0,-46.76,1.2,1.61,'iron',n=16)
    cz(0,-42.56,-15.36,1.91,'cord',n=16)
    for j in range(11):
        z=-42.47+j*2.48
        for k in BOTH:
            a=.51*pi*(1-k)+j*.53
            pts=[(1.97*cos(a+tau*t/16),1.97*sin(a+tau*t/16),z+2.49*t/16) for t in range(17)]
            sweep(pts,.17,'knot' if j%3 and k==1 else 'grip',6)
    for z in (-45.77,-43.71,-17.47,-15.16,-11.63,-8.47):
        cz(0,z,z+1.43,2.27,'body',n=12,be=.18,sm=False)
        cz(0,z+.34,z+.78,2.36,'trim',n=12,be=.089,sm=False)
        if z>-19:cz(0,z+.96,z+1.09,2.31,'light',n=12,be=.04)
    for k in BOTH:
        with moved(sx=k):
            leaf([(.63,0,-17.14,.17,.36),(2.27,0,-12.84,1.29,1.54),
                  (3.21,0,-8.21,1.31,1.46),(1.83,0,-4.71,.64,.87),
                  (.62,0,-3.4,.21,.16)],tone,'trim','iron')
            for yy in BOTH:
                with moved(sy=yy):
                    sweep([(1.13,.97,-15.81),(2.31,1.63,-12.74),
                           (3.19,1.53,-8.17),(1.94,.91,-5.17)],
                          [.047,.21,.16,.03],'light',6)
    layer('回收尾锥',(0,0,-45.31),lambda b:motion(
        move=tuple(g.transform(ry=-81 if s==1 else 99).to_3x3()@V((0,0,6.41*bind(b)))),
        scale=(1.-.23*bind(b))))
    cz(0,-47.1,-44.56,2.58,'plate',n=12,be=.19,sm=False)
    for j in range(6):
        with moved(rz=j*60):
            leaf([(.01,0,-53.63,.031,.04),(1.11,0,-50.83,.38,.51),
                  (2.12,0,-47.61,.54,.71),(2.05,0,-45.49,.42,.42)],
                 tone,'trim','iron')
    cz(0,-53.09,-46.98,.16,'light',n=8,r2=1.51)
    layer('叠打弧刃')
    # A pair of deep flutes run along the rolled ridge. The terminal point stays fixed.
    leaf([(-2.13,0,.17,.59,1.01),(4.58,0,.61,3.91,1.48),(10.29,0,.21,4.33,1.21),
          (16.47,0,-2.11,3.81,.93),(22.69,0,-5.21,3.24,.84),
          (27.51,0,-9.64,2.94,.68),(30.19,0,-15.81,1.83,.47),
          (31.14,0,-20.53,.81,.29),(31.21,0,-24.79,.044,.031)],
         'damask','polish','steel')
    for k in BOTH:
        with moved(sy=k):
            leaf([(1.28,.83,2.48,.36,.46),(6.41,1.07,2.36,2.13,.63),
                  (11.16,1.14,1.21,1.83,.54),(17.41,.93,-.61,1.11,.36),
                  (23.31,.78,-4.71,.91,.26),(28.01,.58,-9.61,.036,.046)],
                 tone,'trim','iron')
            sweep([(3.34,1.69,1.74),(8.71,1.73,1.16),(13.84,1.57,.01),
                   (20.13,1.13,-3.18),(25.18,.87,-7.04),(28.47,.71,-11.61),
                   (30.67,.43,-18.83)],[.06,.23,.26,.24,.18,.13,.036],'light',7)
            for j in range(5):
                with moved(5.27+j*3.41,1.13-j*.067,4.34-.27*j**2,ry=-7+j*8):
                    slab([(-.17,-.84),(2.11,1.17),(4.73,1.43),(2.47,-.89),(.57,-1.34)],
                         .54,tone,b=.15,rim='trim')
                    gem(1.41,.29,.19,.34,'bone',4)
    layer('背钩')
    leaf([(-14.89,0,-2.4,.037,.049),(-10.51,0,.73,1.03,.82),
          (-6.21,0,1.34,2.18,1.22),(-1.09,0,.51,2.06,1.61),(1.81,0,-.43,.39,.57)],
         'iron','trim',tone)
    for k in BOTH:
        with moved(sy=k):
            leaf([(-10.71,.91,.21,.04,.06),(-6.41,1.28,.14,1.01,.49),
                  (-3.11,1.67,-2.39,.03,.19)],'crimson','trim','dawn')
            for j in range(2):
                with moved(-1.77+j*3.06,1.07,1.41,ry=-13+j*24):
                    leaf([(0,0,0,.17,.26),(.31,0,2.96,1.28,.67),(.01,0,5.44,.71,.47),
                          (-1.17,0,8.47-.66*j,.031,.047)],'iron','trim',tone)
    cy(0,0,-2.41,2.41,4.16,'iron',16,.27,sm=False)
    for k in BOTH:
        with moved(sy=k):
            ring((0,2.38,0),Y,3.73,.27,'trim',24,7)
            cy(0,0,2.36,2.71,3.39,'body',16,.19)
            ring((0,2.74,0),Y,2.16,.11,'light',24,6)
            gem(0,2.88,0,1.76,tone,8,.44)
            gem(0,3.39,0,1.16,'light',8,.48)
    layer('日蚀环',ZERO,lambda b:motion(ry=s*(360*b.spin+46*bind(b))))
    for k in BOTH:
        with moved(sy=k):
            for j in range(6):
                with moved(ry=60*j):
                    slab([(1.41,0),(2.71,1.01),(3.93,.91),(3.38,-.17),(2.31,-.34)],
                         .48,'trim',2.97,.12,'foil')
                    gem(2.94,3.23,.31,.36,'crimson',4)
    if not p.fx:return
    layer('斩击',ZERO,lambda b:motion(ry=(-6+16*b.phase)*s,scale=attack(b)),True)
    for k in range(3):
        pts=smooth([(-6.,.34*k,3.61),(6.46,.61*k,7.41+k*1.33),
                    (23.17,.31*k,3.43+k*1.76),(34.18,.79*k,-7.23),
                    (36.33+k*1.19,.34*k,-17.18),(31.28,0,-32.21-k*3.31)])
        streak(pts,.79 if k==0 else .23,('glow_a','glow_c','glow_b')[k],7,ratio=.62)
    layer('火星',(22.,0,-7.41),lambda b:motion(ry=27*b.phase*s,scale=attack(b)),True)
    for j in range(12):
        with moved(0,0,-32.03,ry=-92+j*7):
            r=38.09+2.21*(j%4)
            shard((0,0,r),(-2.74-j*.16,0,r+.37),.41,'glow_a','glow_c','glow_b',5)
    layer('绯色联结',(0,0,-46.86),lambda b:motion(
        scale=bind(b) if not b.display else pulse(b.t,2,6,10,16)),True)
    for j in range(3):
        ring((0,0,-46.5+j*1.61),Z,4.37-j*.61,.19,'glow_a' if j%2 else 'glow_b',28,6)
    for j in range(6):
        with moved(rz=60*j):
            streak([(3.17,0,-46.81),(4.61,0,-45.71),(3.51,0,-44.41)],.18,'glow_c',5)
