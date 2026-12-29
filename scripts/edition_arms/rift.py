"""A097. A broken astrolabe suspended over a fractured basalt shell."""
from .loom import *

TITLE='终刻 · 碎星仪'

def fault(a,b,c,d,offset=3.33):
    pts=[(x,offset,z) for x,z in (a,b,c,d)]
    streak(fork(pts,1,int(a[0]),.19),.161,'light',5)
    streak(fork([pts[1],(b[0]+1.17,offset,b[1]+1.06),(b[0]+2.19,offset,b[1]+1.24)],
                1,int(b[1]),.21),.083,'magma',5)

def monolith(x,y,z,angle,h,w,m='basalt'):
    with moved(x,y,z,ry=angle):
        sweep([(0,0,0),(.37,0,h*.24),(-.19,0,h*.63),(.06,0,h*.84),(.31,0,h)],
              [w*.51,w*.95,w,w*.72,w*.22],m,5,(m,'obsidian','facet',m,'rimrock'),.73)
        sweep([(.18,w*.5,h*.11),(.37,w*.73,h*.24),(-.31,w*.74,h*.52),(-.16,w*.73,h*.61)],
              [.068,.149,.103,.024],'light',5)

def draw(p):
    from hardware import boxmag, muzzle
    p.keep('握把','扳机护圈','光学瞄具')
    p.colors(body=('252037',.68,.31),plate=('504566',.71,.27),furn=('1b1c27',.31,.39),
             trim=('c08961',.81,.25),accent=('ad32c3',.27,.24),light=('f456fb',.14,.25),
             obsidian=('151420',.53,.24),basalt=('292738',.57,.42),facet=('493b74',.68,.27),
             rimrock=('847291',.66,.23),magma=('de2896',.31,.21),ember=('ff7e4b',.22,.29),
             amethyst=('6d20b3',.38,.19),bronze=('855343',.79,.29))
    # Reissue only the detachable shell. The previous decorative ridge stays off Feed.
    boxmag(16.41,.23,10.51,12.93,4.87,2.76,-9,'plate',4,'mod')
    for s in BOTH:
        with moved(y=s*2.26):muzzle(48.31,5.82,4.37,2.41,'slot','body')
    p.layer('黑曜石主壳')
    slab([(-10.43,.83),(-8.62,8.03),(-3.16,10.37),(18.64,10.37),(25.41,8.73),
          (29.02,3.78),(24.16,-.87),(11.24,-1.06),(7.29,.58),(-3.47,.06)],6.26,
          'body',b=.61,rim='rimrock')
    box(7.31,10.38,13.02,1.09,3.07,'ink',b=.21,cut=.47)
    for s in BOTH:
        with moved(sy=s):
            slab([(-11.94,1.43),(-8.29,8.89),(-4.16,6.71),(2.49,7.48),(5.86,2.17),
                  (.41,-.23),(-5.27,.88)],1.74,'facet',3.13,.34,'basalt')
            slab([(6.71,8.73),(11.56,10.17),(18.49,10.07),(23.89,7.23),
                  (15.74,4.59),(13.87,1.63),(8.37,3.46)],1.63,'basalt',3.11,.34,'rimrock')
            slab([(9.81,2.38),(15.91,1.79),(17.88,3.86),(24.66,6.31),
                  (26.38,2.11),(21.41,.32),(12.57,-.74)],.97,'obsidian',3.19,.22,'trim')
            fault((10.73,3.61),(14.84,5.27),(13.93,6.27),(20.79,8.71),3.99)
            fault((-11.11,1.97),(-8.22,4.94),(-6.28,4.36),(-1.13,5.74),4.06)
            for j in range(3):
                slab([(15.1+1.74*j,1.41),(16.63+1.74*j,3.74),(16.66+1.74*j,2.09)],
                     .32,'trim',3.87,.068)
            for x,z in [(-7.84,6.64),(-6.83,2.4),(11.68,8.28),(20.11,6.59)]:
                socket(x,4.09,z,.42)
            cy(3.41,4.97,2.64,4.09,6.54,'obsidian',28,.32)
            ring((3.41,4.11,4.97),Y,5.93,.31,'bronze',32,7)
            cy(3.41,4.97,4.08,4.44,4.86,'facet',16,.29,sm=False)
            cy(3.41,4.97,4.41,4.54,4.17,'ink',32)
            ring((3.41,4.62,4.97),Y,2.37,.11,'light',28,6)
            orb(3.41,4.81,4.97,2.14,1.07,2.14,'amethyst',10,6,False)
            gem(3.41,5.72,4.97,1.12,'light',6,.52)
    p.layer('天球仪外圈',(3.41,0,4.97),lambda b:motion(ry=360*b.spin))
    for s in BOTH:
        with moved(sy=s):
            for j in range(6):
                a=60*j
                dial(3.41,4.73,4.97,4.76,5.68,a+4,a+55,.52,'trim' if j%3 else 'magma',9)
                for k in range(5):
                    tick(3.41,5.07,4.97,5.11,.6 if k==2 else .29,.13,a+10+10*k,'foil')
                with moved(3.41,4.92,4.97,ry=-a):
                    slab([(4.31,.05),(6.22,.66),(7.69,0),(5.82,-.52)],
                         .74,'obsidian',b=.17,rim='trim')
                    gem(6.,.41,0,.37,'light',4)
    p.layer('天球仪内圈',(3.41,0,4.97),lambda b:motion(ry=-360*b.spin))
    for s in BOTH:
        with moved(3.41,0,4.97,sy=s):
            for j in range(3):
                a=120*j
                with moved(ry=-a):
                    dial(0,5.31,0,3.25,3.67,-7,83,.53,'trim',15)
                    dial(0,5.37,0,2.88,3.11,41,95,.31,'light',9)
                    orb(3.38,5.42,0,.63,.54,.63,'rimrock',10,7)
                    slab([(3.03,-.19),(.46,2.08),(1.98,1.92),(3.54,.43)],
                         .37,'bronze',5.41,.064,'foil')
    p.layer('熔岩尾架')
    slab([(-31.82,-7.34),(-30.26,-.41),(-30.71,8.18),(-27.83,11.77),
          (-25.21,10.91),(-24.1,3.14),(-25.77,-4.82)],5.36,'grip',b=.4,rim='basalt')
    slab([(-27.83,4.41),(-27.42,11.22),(-19.14,8.41),(-9.14,8.09),(-6.01,6.48),
          (-6.61,1.79),(-14.93,3.01),(-20.87,5.61)],5.19,'obsidian',b=.34,rim='rimrock')
    for s in BOTH:
        with moved(sy=s):
            leaf([(-30.17,2.04,-6.33,.19,.26),(-26.81,1.79,-1.26,1.33,1.02),
                  (-21.83,2.04,1.31,.86,1.13),(-15.81,2.11,2.27,.44,.79),
                  (-11.07,1.86,3.71,.18,.24)],'trim','bronze','basalt')
            slab([(-30.74,6.47),(-24.61,9.47),(-18.71,6.01),(-20.53,4.12),
                  (-24.91,3.83),(-27.21,-2.46),(-28.87,.89)],1.11,'facet',2.76,.25,'basalt')
            fault((-27.89,-.87),(-26.47,4.13),(-27.71,4.79),(-22.54,8.23),3.39)
            fault((-20.81,7.31),(-16.21,6.34),(-16.44,5.01),(-9.21,5.11),2.72)
            for j in range(3):box(-25.83+j*4.61,2.24+j*.8,1.29,2.27,.81,'bronze',2.29,.19,.38,-31)
    for i in range(3):
        x=-26.41+i*6.36
        p.layer('浮岩 '+str(i+1),(x,0,7.84),lambda b,i=i:motion(
            (0,0,b.charge*(1.36+.61*i)+.42*b.glow*sin(b.t*.52+i)),ry=(i-1)*9*b.charge))
        monolith(x,0,6.54,-28+9*i,6.6-1.31*i,2.91)
        for s in BOTH:
            with moved(sy=s):
                monolith(x+1.77,2.36,5.38,-41+i*7,4.81,1.3,'facet')
    p.layer('嵌饰匣',socket='Feed')
    for s in BOTH:
        with moved(sy=s):
            slab([(12.98,-1.34),(17.32,-4.11),(20.79,-1.24),(23.56,-6.14),
                  (21.13,-9.87),(16.11,-11.19)],.87,'basalt',2.44,.17,'rimrock')
            fault((14.28,-2.62),(17.81,-6.17),(19.81,-5.33),(20.28,-9.84),2.97)
            dial(18.94,3.1,-7.09,2.23,2.71,-123,76,.31,'bronze',17)
    p.layer('双星台')
    for s in BOTH:
        with moved(sy=s):
            cx(19.34,50.63,5.81,2.26,'metal',2.26)
            for j in range(4):
                x=31.41+4.19*j
                cx(x,x+1.07,5.81,2.66,'bronze',2.26,n=12,sm=False)
                cx(x+1.17,x+1.61,5.81,2.47,'light',2.26,n=12,sm=False)
    box(31.64,1.86,23.08,5.29,7.72,'body',b=.46,cut=1.26)
    for s in BOTH:
        p.layer('天幕 '+('左' if s<0 else '右'),(29.,s*3.61,5.47),
                lambda b,s=s:motion((-.31*b.charge,s*b.charge,0),ry=-11*b.charge,rz=s*8.31*b.charge))
        with moved(sy=s):
            slab([(27.38,4.54),(31.28,8.77),(43.64,10.27),(52.66,13.68),(48.77,7.31),
                  (44.16,5.86),(40.47,6.11),(33.56,3.79)],2.12,'basalt',4.77,.34,'rimrock')
            slab([(32.67,4.94),(37.33,10.91),(42.71,9.68),(47.54,12.46),
                  (42.93,7.13),(39.04,7.39)],.44,'facet',5.97,.14,'trim')
            fault((35.51,6.47),(39.32,8.89),(40.91,8.27),(45.11,10.67),6.29)
            for j in range(3):
                monolith(28.63+j*3.89,4.12,6.22,21-j*14,4.13+j*1.19,1.99)
    p.layer('暮色棱镜')
    for s in BOTH:
        with moved(sy=s):
            slab([(24.89,2.93),(28.63,4.16),(34.66,2.46),(31.47,.49),(27.29,.51)],
                 .62,'facet',3.84,.17,'rimrock')
            for j in range(3):
                box(27.36+j*1.72,2.13,.81,1.77,.24,'bronze',4.14,.064,.24,-24)
                box(27.34+j*1.72,2.13,.21,1.14,.11,'light',4.31,.031,.084,-24)
            ring((7.83,2.41,14.93),Y,1.07,.19,'bronze',16,6)
            gem(7.83,2.62,14.93,.71,'amethyst',6)
    for x in (4.31,11.63):
        ring((x,0,14.94),X,2.04,.16,'trim',22,6)
    p.layer('反弧刃',(33.41,0,1.74),lambda b:motion(
        move=(b.charge*(5.41 if b.mode=='alt' else 1.46),0,-.67*b.charge)))
    for s in BOTH:
        with moved(sy=s):
            leaf([(29.16,3.61,3.13,.24,.19),(35.67,3.86,.27,2.3,1.44),
                  (43.74,3.61,-2.81,2.13,1.47),(51.96,3.09,-3.48,1.27,.68),
                  (57.62,2.03,-1.67,.071,.077)],'obsidian','rimrock','facet')
            sweep([(31.16,4.57,2.17),(35.67,5.33,.27),(43.74,5.13,-2.81),
                   (51.96,3.81,-3.48),(56.62,2.31,-1.97)],[.04,.36,.29,.21,.06],'light',7)
    if p.fx:breakthrough(p)

def breakthrough(p):
    def power(b):
        if b.mode=='skill':return b.hit*1.08
        if b.mode in ('show','shoot'):return b.glow
        return 0.
    p.flash('双核',lambda b:motion(scale=power(b)))
    with moved(*p.tip):
        for s in BOTH:
            sweep([(0,2.26*s,0),(4.,2.26*s,.37),(8.,1.46*s,.11),(14.,.41*s,.01),(36.,0,0)],
                  [.91,1.44,1.19,.76,.063],'glow_c',7)
            for j in range(4):
                with moved(rx=90*j+23*s):
                    streak(fork([(0,0,.51),(9.,.73,3.61),(19.,.34,2.41),
                                 (31.,1.43,5.31)],2,21+j,1.1),.24,'glow_b',5)
    for j in range(2):
        p.flash('断环 '+str(j+1),lambda b,j=j:motion(
            (9+5.71*j+.53*b.t,0,0),rx=(1-j*2)*b.spin*120,ry=19-j*32,scale=power(b)))
        with moved(*p.tip):
            for k in range(6):
                with moved(rx=60*k):
                    r=11.91+3.16*j
                    pts=[(0,r*sin(a*.052),r*cos(a*.052)) for a in range(16)]
                    streak(pts,.41-j*.13,'glow_a' if j else 'glow_b',6)
                    shard((0,-.62,r-.12),(.37,.13,r+4.16),.91,'facet','glow_b','glow_a')
                    shard((0,-1.11,r-2.41),(-.04,.04,r-.41),.41,'glow_b','glow_c','glow_a')
    for i in range(3):
        p.flash('岩屑 '+str(i+1),lambda b,i=i:motion((1.02*max(0,b.t),0,0),rx=(i-1)*b.t*4.14,
                scale=power(b)*(.87+.13*sin(b.t*.28+i))))
        with moved(*p.tip):
            for j in range(4):
                with moved(rx=j*90+i*30):
                    dx=(12+j*8+i*7)%15
                    streak(fork([(1.41,0,2.12),(7.4,1.71,6.77),(11.81,.45,8.67),
                                 (22.+dx,1.41,12.31+i*2.41)],2,12*j+i,1.21),.186,'glow_b',5)
                    shard((23.+dx,1.13,12.74+i*2.41),(28.+dx,1.13,15.46+i*2.41),
                          1.24,'facet','glow_b','glow_a')
    p.flash('反刃光痕',lambda b:motion(ry=-11*b.hit,
            scale=b.hit if b.mode=='alt' else pulse(b.t,2,5,7,13) if b.display else 0.),(45.,0,-3.4))
    for s in BOTH:
        for i in range(3):
            pts=smooth([(27.,s*2.,1.21),(38.,s*4.61,-5.47),(47.,s*4.62,-9.41-i*1.41),
                        (61.,s*3.76,-7.48-i*1.44),(79.,0,2.11-i*.36)])
            streak(pts,.66 if not i else .24,('glow_b','glow_c','glow_a')[i])
