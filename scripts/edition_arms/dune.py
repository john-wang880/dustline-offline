"""A051. Sandstone panels, graduated optic, and a lower flare on the legacy arc."""
from .loom import *
from .fieldwork import materials,profile,stud,flare

TITLE='砂岩 · 夜航'

def lamp(fx,book,samples):
    # Preserve the original '下挂 · 远射' projectile and its track in full.
    from cast.bake import anode
    m=book.main
    for obj in fx.objects:
        if obj.type=='LIGHT' and obj.name.startswith(m.uid+' '):
            obj.animation_data_clear()
            poses=[q.get(m,'Weapon')@Matrix.Translation(m.tip+
                   (V((-19,0,-5.67)) if q.mode=='alt' else V(ZERO))) for q in samples]
            anode(obj,range(1,len(samples)+1),poses)

def draw(p):
    materials(p)
    p.keep('握把','扳机','护圈延伸','弹匣','弹匣座')
    p.colors(sand=('b99e73',.26,.39),sand2=('d8c397',.29,.368),drift=('736250',.54,.377),
             leather=('8d7658',.13,.451),weave=('4d443b',.16,.47),warm=('bb6732',.68,.273),
             dark=('24282a',.68,.282),bronze=('b78248',.77,.27),
             harbour=('428692',.38,.217),glass=('215364',.33,.121),
             ink=('111e28',.51,.23),tint=('d1f6ef',.21,.127),mark=('f2ddb7',.11,.38),
             glow_a=('ec7332',.04,.231),glow_b=('ffbc67',.027,.21),glow_c=('fff8d9',.01,.19),
             glow_d=('37c3d3',.07,.209),glow_e=('b8fff1',.04,.18))
    p.patterns.update(sand='rubber',sand2='rubber',drift='blue',leather='rubber',
                      weave='weave',dark='blue',warm='blue',bronze='blue',harbour='blue')
    p.layer('沙色弧面')
    profile([(-34.037,1.471,2.19,5.73),(-32.136,1.879,2.81,6.117),
             (-30.517,2.314,2.791,5.871),(-26.041,2.673,2.711,5.536),
             (-22.117,3.077,2.673,5.157),(-15.784,3.187,2.622,5.178),
             (-9.298,3.476,2.537,5.238),(-4.891,3.779,2.604,5.102),
             (-1.576,3.481,2.742,4.719),(5.266,3.723,2.691,4.211),
             (11.343,3.743,2.514,4.062),(14.381,3.703,2.279,3.117)],
            'sand',24,.542,{0:'grip',1:'leather',8:'leather',9:'drift',10:'plate'})
    box(-33.673,1.627,1.979,12.031,4.433,'rubber',b=.374,cut=.627,angle=-2)
    for j in range(12):
        box(-34.433+(j-6)*.03,-3.381+j*.897,.761,.471,3.631,'grip',b=.112,cut=.163)
    for s in BOTH:
        with moved(sy=s):
            slab([(-32.014,5.551),(-29.67,7.133),(-9.711,7.644),(-5.144,6.869),
                  (-8.1,4.163),(-24.16,3.68),(-28.818,.319),(-31.733,.416)],
                 .846,'sand2',2.37,.293,'leather')
            box(-16.192,5.683,11.834,2.541,.513,'drift',2.651,.157,.633)
            box(-16.157,5.691,10.653,1.817,.446,'dark',2.821,.143,.55)
            box(-17.99,5.69,6.476,1.276,.428,'plate',2.938,.137,.374)
            for k in range(3):
                box(-30.381+k*1.351,4.041,.687,3.736,.299,'leather',2.877,.083,.287,29)
            for x,z in ((-29.121,1.887),(-25.698,3.871),(-9.296,5.464),(-6.279,3.729)):
                stud(x,2.862,z,.412,'drift',True)
            box(-1.824,4.447,5.813,2.776,.491,'dark',2.663,.141,.618)
            for k in range(4):
                box(-3.489+k*1.133,4.462,.684,1.816,.269,'sand2',2.902,.064,.28,18)
            box(4.881,4.317,5.639,2.457,.401,'leather',2.663,.123,.444)
            for k in range(3):
                box(3.648+k*1.387,4.251,.631,1.617,.241,'weave',2.913,.071,.264,-29)
            stud(9.637,2.543,4.391,.457,'plate')
    p.layer('织带靠垫')
    profile([(-32.261,6.679,1.918,.643),(-30.817,7.881,2.821,1.154),
             (-16.81,8.487,2.721,1.238),(-15.181,7.613,2.209,.841)],'weave',18,.681)
    for s in BOTH:
        with moved(sy=s):
            curve([(-31.373,2.328,7.739),(-29.918,2.691,8.116),(-17.337,2.637,8.633),
                   (-15.946,2.236,8.431)],.136,'leather')
            for j in range(12):
                box(-29.513+j*1.061,7.932+j*.043,.551,.107,.193,'sand2',2.771,.039,.041,3)
    p.layer('分度镜桥')
    slab([(-6.389,7.453),(-4.417,10.113),(17.339,10.21),(19.554,8.486),
          (19.308,4.87),(13.639,2.96),(7.641,6.911)],4.12,'plate',b=.41,rim='metal')
    box(6.479,10.019,21.64,1.01,4.138,'dark',b=.181,cut=.241)
    for k in range(15):
        box(-3.519+1.433*k,10.633,.847,.914,4.571,'plate',b=.151,cut=.15)
    for x in (1.034,10.723):
        box(x,11.123,3.189,2.267,4.997,'dark',b=.259,cut=.643)
        ring((x,0,13.517),X,2.013,.418,'plate',24,7)
        for s in BOTH:stud(x,s*2.49,11.471,.391,'steel')
    optic(p)
    p.layer('细密匣面',socket='Feed')
    for s in BOTH:
        with moved(sy=s):
            slab([(-21.753,-4.048),(-15.133,-4.015),(-12.879,-12.491),
                  (-19.819,-13.563)],.42,'weave',1.837,.113,'drift')
            for j in range(3):
                for k in range(4):
                    box(-20.456+j*2.051+k*.428,-5.617-k*1.917,1.523,1.284,.247,
                        'drift',2.081,.086,.274,12)
    z=p.tip.z
    p.layer('前段薄壳')
    for a,b,r,t in ((15.142,21.033,1.927,'black'),(18.378,24.146,1.833,'plate'),
                    (22.631,26.916,1.689,'drift'),(24.181,35.874,1.176,'metal'),
                    (34.639,39.16,1.081,'dark'),(37.62,39.661,1.536,'plate'),
                    (39.367,p.tip.x-.369,1.626,'metal'),(42.813,p.tip.x,1.381,'ink')):
        cx(a,b,z,r,t,n=24,be=.081)
    for k in range(7):
        with moved(0,0,z,rx=360*k/7):
            box(41.248,1.59,2.673,.249,.567,'dark',b=.061,cut=.112)
    ring((p.tip.x-.071,0,z),X,1.129,.091,'steel',22,6)
    lower=p.tip+V((-19,0,-5.67))
    x,_,z=lower
    p.layer('下挂独立饰筒')
    box(14.774,1.463,7.77,5.487,4.613,'dark',b=.351,cut=1.097)
    cx(11.117,x-.047,z,2.473,'dark',n=24,be=.31)
    cx(x-1.681,x-.197,z,2.663,'plate',n=20,be=.149)
    cx(x-.663,x-.31,z,2.702,'warm',n=24,be=.079)
    cx(x-.277,x,z,2.228,'ink',n=24,be=.073)
    ring((x-.157,0,z),X,1.981,.184,'steel',24,6)
    def open_sleeve(b):
        t=pulse(b.t,7,11,14,22) if b.display else b.charge if b.mode=='alt' else 0.
        return motion(move=(-2.07*t,0,0),rx=17.5*t)
    p.layer('下挂滑纹套',(18.321,0,z),open_sleeve)
    cx(14.177,21.686,z,2.824,'weave',n=24,be=.289)
    for k in range(13):
        with moved(0,0,z,rx=k*360/13):
            box(17.881,2.731,6.921,.721,.792,'sand',b=.177,cut=.281)
            box(19.846,3.096,1.311,.227,.743,'drift',b=.061,cut=.087)
    if p.fx:
        flare(p,'sunset')
        p.flash('下挂散焰',lambda b:motion(scale=pulse(b.t,10,12,13,17) if b.display else
                b.hit if b.mode=='alt' else 0.),tuple(lower))
        with moved(*lower):
            orb(1.134,0,0,3.194,1.618,1.618,'glow_e',12,6)
            for i in range(6):
                with moved(rx=i*60):
                    shard((0,0,.717),(6.426,0,3.121),.494,'glow_d','glow_e','glow_c')

def optic(p):
    p.layer('冷光镜筒')
    z=13.517
    cx(-3.171,16.083,z,1.731,'dark',n=28)
    for a,b,r,t in [(-3.787,-.47,2.289,'black'),(-3.114,-2.621,2.39,'bronze'),
                    (3.716,7.466,1.948,'plate'),(11.371,15.35,2.134,'plate'),
                    (13.39,18.628,2.583,'dark'),(16.62,17.224,2.667,'bronze')]:
        cx(a,b,z,r,t,n=28,be=.127)
    for x,s,r in ((-3.779,-1,1.791),(18.623,1,2.118)):
        cx(x-.031,x+.031,z,r,'glass',n=28,be=.011)
        ring((x+s*.04,0,z),X,r*.896,.064,'harbour',26,5)
        with moved(x+s*.059,0,z,rz=90):
            dial(0,0,0,.612*r,.793*r,21,83,.077,'harbour',12)
            gem(.31*r,0,.391*r,.176*r,'tint',9,.21)
    for x,r in ((-1.681,2.283),(14.945,2.576)):
        for k in range(20):
            with moved(0,0,z,rx=k*18):
                box(x,r,1.279,.203,.396,'plate',b=.047,cut=.079)
    p.layer('镜侧转盘',(5.748,0,z),lambda b:motion(ry=55*b.charge))
    for s in BOTH:
        with moved(sy=s):
            cy(5.748,z,1.411,2.813,1.37,'dark',20,.179)
            cy(5.748,z,2.644,3.076,1.279,'plate',24,.179)
            for j in range(14):
                tick(5.748,3.095,z,.949,.429,.099,360*j/14,'mark' if j else 'warm')
            gem(5.748,3.137,z,.611,'dark',8,.226)
