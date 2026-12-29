"""A009. Moss-green moulding, canvas cheek pad and a dark objective hood."""
from .loom import *
from .fieldwork import materials,stud,sling,profile,flare

TITLE='苔原 · 帆布与雾绿'

def draw(p):
    import hardware,longarms
    materials(p)
    p.keep('扳机护圈','主机匣','弹匣','上机匣','光学瞄具','长管外形','枪口外罩')
    p.colors(body=('70805d',.27,.53),plate=('555e48',.31,.51),furn=('454c39',.18,.51),
             trim=('85836f',.53,.31),accent=('ead996',.31,.48),welt=('776b4d',.13,.67),
             web=('9f9165',.18,.61),stitch=('c9b890',.09,.66),scratch=('a9a87c',.38,.44),
             anti=('256e7c',.34,.21),lens=('115061',.31,.17))
    p.patterns.update(body='rubber',plate='rubber',web='weave')
    # Keep the original moving handle in its own object. The optic base stays fixed.
    longarms.bolt(.12,5.76)
    p.layer('瞄具座')
    hardware.rail(-3.25,20.44,7.73,2.37)
    p.layer('橄榄绿框架')
    slab([(-32.99,-5.79),(-32.76,4.44),(-30.61,5.64),(-12.66,5.42),
          (-8.36,4.79),(-.57,4.81),(-.56,.67),(-3.2,.44),
          (-6.19,1.32),(-10.43,1.66),(-12.76,.28),(-14.67,-3.97),
          (-13.82,-5.79),(-16.78,-5.25),(-27.18,-3.33),(-29.56,-5.38)],
         4.66,'body',b=.39)
    slab([(-17.21,-3.61),(-11.02,-4.68),(-6.89,-4.79),(-5.48,-7.62),(-7.22,-8.31),
          (-20.28,-5.21)],3.88,'body',b=.31)
    slab([(-6.8,4.),(-1.1,4.44),(.29,1.51),(-2.16,-2.32),(-3.21,-7.16),
          (-5.3,-8.09),(-8.04,-7.5),(-8.06,-5.01),(-5.53,-.45)],3.99,'body',b=.49)
    box(-32.83,-.66,2.13,12.16,5.29,'rubber',b=.41,cut=.71,angle=-2)
    box(-30.39,-.17,1.73,10.17,4.97,'metal',b=.19,cut=.43)
    for j in range(9):box(-33.63+j*.034,-5.47+j*1.19,.58,.56,5.22,'grip',b=.11,cut=.21)
    for s in BOTH:
        with moved(sy=s):
            slab([(-29.17,2.39),(-14.01,2.31),(-14.98,-.23),(-16.07,-3.63),
                  (-28.66,-1.08)],.36,'plate',2.39,.13)
            slab([(-5.14,-.16),(-2.74,.36),(-4.09,-6.54),(-6.91,-6.83)],
                 .42,'grip',1.97,.14)
            for j in range(6):
                box(-4.42-j*.34,-1.46-j*.89,2.14,.37,.29,'furn',2.14,.074,.13,-11)
            for x,z in ((-26.78,.36),(-17.36,.05),(-8.36,2.77),(-13.97,-4.92)):
                stud(x,2.59 if z>=0 else 2.,z,.41,'metal')
            stud(-5.61,-.07+2.34,-5.36,.31,'pin',True)
            box(-29.1,.67,.63,4.07,.27,'ink',2.42,.11,.28)
    p.layer('防磨帆布')
    box(-20.43,5.41,19.32,3.78,5.37,'welt',b=.59,cut=.79)
    for s in BOTH:
        with moved(sy=s):
            box(-20.76,5.43,14.23,2.31,.21,'welt',2.64,.092,.59)
            for j in range(17):
                for z in (4.63,6.23):
                    box(-26.71+j*.74,z,.46,.11,.11,'stitch',2.78,.026,.041)
    for x in (-27.33,-14.67):
        box(x,5.26,1.93,4.48,5.61,'web',b=.26,cut=.29)
        for s in BOTH:
            with moved(sy=s):
                box(x,3.78,2.14,1.54,.53,'black',2.84,.16,.37)
                box(x,3.78,1.66,.93,.24,'plate',3.09,.09,.16)
                box(x,3.78,1.22,.49,.24,'web',3.21,.07,.13)
    p.layer('后托环',(-26.76,0,-3.41),lambda b:motion(ry=b.charge*14*cos(.49*b.t)))
    sling(-26.76,0,-3.41)
    p.layer('前托嵌面')
    for s in BOTH:
        with moved(sy=s):
            slab([(19.04,1.71),(19.61,3.87),(21.13,4.27),(35.41,4.27),
                  (41.76,3.82),(40.13,1.83),(37.38,1.46),(22.13,1.11)],
                 .42,'body',2.56,.13,'plate')
            for j in range(5):
                box(24.17+1.83*j,2.63,1.08,1.19,.21,'plate',2.76,.061,.31,-14)
            for x in (21.73,35.77,39.26):
                stud(x,2.81,2.71,.41,'metal',True)
            box(12.18,1.92,5.31,2.44,.43,'furn',2.58,.11,.24)
            for j in range(4):
                box(11.32,2.52-j*.41,2.71-.21*j,.11,.11,'scratch',2.82,.037,.031)
            for j in range(6):
                box(13.27+j*.19,1.97,.07,.81,.09,'accent',2.83,.026)
    p.layer('倍率环',(0,0,13.1315),lambda b:motion(rx=-64*b.charge if b.mode=='zoom' else 33*b.charge))
    cx(-4.33,-1.82,13.1315,2.71,'metal',n=32,be=.19)
    for j in range(24):
        with moved(z=13.1315,rx=j*15):
            box(-3.02,2.67,1.51,.29,.36,'grip',b=.061,cut=.073)
            box(-2.,2.72,.18 if j%4 else .41,.19,.149,'accent' if j%4==0 else 'steel',
                b=.043,cut=.027)
    p.layer('遮光罩')
    for x,r in ((20.,2.91),(22.11,3.26),(24.32,3.33)):
        ring((x,0,13.13),X,r,.089,'body',24,6)
    ring((26.95,0,13.13),X,2.61,.146,'anti',28,6)
    for j in range(3):
        with moved(8.67,0,13.13,rx=(0,90,-90)[j]):
            for i in range(12):
                with moved(rz=i*30):
                    box(0,2.43,.16,.39,.14,'accent' if i%3==0 else 'pin',1.61,.052,.071)
    cy(26.51,16.43,-1.26,1.26,.47,'metal',16)
    p.layer('镜盖',(26.51,0,16.43),lambda b:motion(ry=17*b.charge if b.mode=='zoom' else 6*b.hit))
    with moved(26.51,0,16.43,ry=-109):
        box(.47,-.46,.91,1.29,1.59,'black',b=.14,cut=.33)
        cx(.31,.88,-3.18,3.14,'grip',n=28,be=.13)
        cx(.18,.41,-3.18,2.33,'rubber',n=24)
        ring((.32,0,-3.18),X,2.84,.16,'plate',24,6)
        box(.33,-6.17,1.31,.91,1.12,'grip',b=.19,cut=.16)
    p.layer('折架基座')
    box(36.91,1.07,4.73,2.11,5.37,'metal',b=.27,cut=.61)
    for s in BOTH:
        with moved(sy=s):
            cy(36.91,.63,2.07,3.39,1.06,'grip')
            stud(36.91,3.47,.63,.64,'steel')
        p.layer('侧架 '+('左' if s<0 else '右'),(36.91,s*2.82,.61),
                lambda b,s=s:motion(ry=(23*b.charge if b.display else 2*b.hit),rz=s*2.61*b.charge))
        with moved(36.91,0,.61,ry=9.,sy=s):
            cx(0,12.,0,.67,'plate',2.82,n=14)
            cx(11.21,15.31,0,.47,'steel',2.82,n=14)
            for j in range(5):cx(7.71+j*.64,8.02+j*.64,0,.74,'black',2.82,n=12)
            cx(14.71,16.48,0,1.01,'grip',2.82,n=16,be=.16,r2=1.17)
            for j in range(3):cx(14.82+j*.51,15.02+j*.51,0,1.14,'rubber',2.82,n=12)
    p.layer('弹匣包边',socket='Feed')
    panels(12.44,-6.21,8.24,.77,.32,1.81,'grip',.11,.21)
    for j in range(3):panels(10.13+2.26*j,-3.56,.44,3.7,.17,1.87,'plate',.039,.13)
    if p.fx:flare(p,'moor')
