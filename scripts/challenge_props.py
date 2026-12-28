"""Sculptures for early challenge maps and mode effects, grouped by the contemporary text.

Silhouettes, motifs and material choices here are independently drawn. Enemy
loadouts do not add any items to the conventional four-slot weapon count.
"""
from blades import hilt, pole, linked
from sidearms import forged
from inlay import *


def star_disc():
    # The aperture stays open all the way through both raised rings.
    part('双层环心')
    ring((0,0,0),Y,2.58,.76,'plate',40,8)
    for s in (-1,1):
        ring((0,s*.66,0),Y,2.47,.17,'trim',40,7)
        ring((0,s*.43,0),Y,1.99,.13,'light',36,7)
    for j in range(4):
        with moved(ry=90*j-19):
            part('四叶旋刃')
            forged([(2.21,1.54,.1,-1.94,.55),(4.33,2.49,.44,-2.34,.62),
                    (6.32,2.63,.76,-1.45,.52),(8.81,2.38,1.1,.08,.37),
                    (11.73,1.27,1.18,1.08,.056)],'body','plate','edge','steel')
            part('羽根与侧刃')
            slab([(2.34,-.16),(3.12,-2.43),(3.58,-4.27),(4.53,-3.87),(5.49,-1.24),(4.49,.01)],
                 .79,'plate',b=.22,rim='trim')
            panel([(2.22,.27),(3.77,1.73),(6.19,1.94),(7.64,1.87),(4.69,.86),(3.86,-.34)],
                  .38,.42,'plate',.074,'trim')
            mark([(3.44,.06),(4.63,1.27),(6.83,1.71)],.17,.64,'light',.091)
            gem(2.98,-.61,.57,.62,'accent','trim')
            gem(3.79,-2.57,.4,.31,'light','body')


def shadow_knife():
    hilt(length=18.1,r=2.27,wrap='bind',end='ring',guard_size=0)
    part('弧面刀刃')
    forged([(-.71,2.41,.21,-2.36,.75),(4.84,2.69,.29,-2.42,.77),
            (14.91,2.84,.38,-2.38,.75),(24.2,3.11,.81,-1.98,.71),
            (31.18,3.65,1.67,-.87,.61),(36.01,4.46,2.91,1.68,.45),
            (42.37,6.73,6.61,6.51,.061)],'steel','plate','chrome','body')
    part('钩形护手')
    cy(.39,.05,-1.86,1.86,2.62,'body',10,.16,sm=False)
    for j in (0,180):
        with moved(ry=j):
            slab([(-.64,1.83),(1.21,1.41),(2.71,4.37),(5.14,5.59),
                  (2.47,5.79),(.83,4.68),(-4.81,2.53),(-2.76,2.25)],2.74,'plate',b=.21,rim='trim')
            mark([(-1.84,2.84),(1.39,3.86),(2.67,5.18)],.19,1.42,'light',.12)
    gem(.33,0,1.87,1.57,'light','trim',8)
    part('刀脊与冷焰')
    panel([(1.98,.44),(3.27,2.97),(9.59,3.32),(12.23,4.76),(11.37,2.77),
           (5.76,1.63),(4.36,.58)],.44,.65,'plate',.107,'trim')
    mark([(3.56,1.58),(5.16,2.47),(8.72,2.72)],.245,.91,'light',.14)
    mark([(9.01,1.22),(16.27,1.49),(24.74,1.83),(30.23,2.7),(34.69,3.57)],.23,.54,'light',.19)
    for i in range(4):
        panels(13.5+1.71*i,1.32+.066*i,.66,2.12,.21,.67,'plate',.041,.14,23)
    part('尾端细绳')
    for i in (-1,1):
        cable([(-22.91,i*.28,-.48),(-24.66,i*.81,-.85),(-26.97,i*.91,-2.81),
               (-28.91,i*.61,-3.38+i*.52)],.26,'accent',8)
        with moved(-28.91,i*.61,-3.38+i*.52,ry=-13+i*15):
            orb(0,0,0,1.14,.91,.85,'trim',12,6)
            cx(-1.67,-.58,0,.65,'metal')
            for j in range(7):
                with moved(rx=j*360/7):
                    rod((-1.62,0,.22),(-5.98+.18*j,0,1.1),.25,'accent',7,.038,.5)


def warning_rift():
    part('环形标记')
    for r in (7.43,10.46,11.43):
        ring((0,0,-5.35),Z,r,.155 if r!=10.46 else .39,'glow_red',48,7)
    for j in range(12):
        with moved(rz=30*j):
            box(9.94,-5.36,2.81,.27,.22,'light',b=.053,cut=.086)
            with moved(8.46,0,-5.35,rx=90):
                slab([(-1.43,0),(.67,.95),(.64,-.95)],.25,'accent',b=.086)
    part('悬浮晶核')
    with moved(z=1.1,ry=9):
        lathe((0,0,0),Z,[(-4.85,.24),(-.41,4.15),(.83,3.86),(5.41,.29)],
              'light',8,False,pi/8,bands=['accent','light','glow_red'])
        for j in range(8):
            with moved(rz=j*45):
                slab([(3.52,-1.43),(4.31,-2.86),(4.82,.39),(3.89,3.61),
                      (3.33,2.41),(2.43,1.26)],2.54,'plate',b=.27,rim='trim')
                rod((4.72,0,-.31),(4.33,0,1.61),.17,'light',7,.054,.29)
    part('上升碎片')
    for i in range(9):
        with moved(rz=i*137.5):
            with moved(5.46+.41*(i%4),0,-2.18+1.053*i,ry=19-5*i):
                slab(diamond(0,0,1.63,.62),.79,'accent' if i%2 else 'body',b=.18,rim='trim')
    part('轨道火光')
    for s in (-1,1):
        with moved(z=1.16,rx=17*s,ry=32*s):
            ring((0,0,0),Z,6.52+.29*s,.143,'glow_orange',40,7)


def skill_station():
    part('倾斜机柜')
    box(0,-3.47,25.22,18.37,15.62,'plate',b=.69,cut=1.71)
    for j in (-1,1):
        box(10.94*j,-5.61,4.78,16.63,16.57,'body',b=.52,cut=1.19)
        box(11.18*j,-12.88,5.48,3.94,17.88,'rubber',b=.62,cut=.85)
        panels(10.91*j,-5.91,2.39,8.31,.68,8.31,'metal',.24,.91)
        panels(10.91*j,-5.92,.68,6.38,.29,8.72,'light',.086,.26)
        screws([(10.93*j,-1),(10.93*j,-10.73)],8.41,.41)
    box(0,3.81,27.94,4.51,17.38,'body',b=.48,cut=.81)
    box(0,5.96,26.71,1.41,16.91,'trim',b=.34,cut=.42)
    box(0,-10.17,18.44,4.54,16.02,'metal',b=.42,cut=.97)
    part('状态面板')
    for s in (-1,1):
        box(0,-3.06,15.47,9.13,1.42,'black',7.99*s,.24,.88)
        box(0,-3.16,14.42,8.31,.42,'lens',8.73*s,.117,.61)
        for j in range(3):
            box(0,1.19,6.21,.49,.74,'light',8.61*s,.11,.15)
    for s in (-1,1):
        for j in range(2):
            with moved(x=3.7*s,z=-4.61+2.81*j):
                panel([(-2.91,-1.49),(0,.26),(2.91,-1.49),(2.91,-.07),
                       (0,1.68),(-2.91,-.07)],.23,8.99,'light',.062)
    for j in range(5):
        panels(-5.07+j*2.61,-10.26,1.73,1.17,.51,8.04,'well',.14,.24,12)
    part('投影底盘')
    for z,r,m in [(6.44,7.49,'plate'),(7.21,6.87,'metal'),(7.82,5.76,'light'),(8.31,4.99,'lens')]:
        cz(0,z,z+.74,r,m,n=12,be=.17,sm=False)
    for i in range(6):
        with moved(rz=60*i):box(6.54,8.01,2.04,1.23,3.09,'body',b=.33,cut=.56)
    part('分支投影')
    ring((0,0,10.38),Z,5.72,.12,'line',36,6)
    for y in (-.51,.51):
        for x in (-6.41,0,6.41):
            height=18.32 if x else 22.67
            cable([(0,y,12.03),(0,y,14.11),(x,y,height-2.81),(x,y,height)],.14,'line',7)
    for x,z in [(0,12.47),(0,22.72),(-6.41,18.41),(6.41,18.41)]:
        slab(diamond(x,z,2.96,2.76),1.21,'body',b=.31,rim='light')
        gem(x,z,.71,1.61,'light','trim',4)


def quadriga():
    """A stylized, capped four-cell cluster with a broad, worn carrying frame."""
    from longarms import carry_loop
    part('后侧箱形护罩')
    box(-19.04,1.23,27.94,21.67,27.62,'plate',b=1.21,cut=3.46)
    box(-31.43,1.04,5.63,23.13,28.52,'furn',b=.92,cut=1.44)
    box(-31.52,1.23,1.57,22.85,29.08,'trim',b=.31,cut=.36)
    for z in (-4.72,7.18):
        for y in (-6.52,6.52):
            cx(-35.66,-33.31,z,5.31,'metal',y,14,.38,sm=False)
            cx(-36.01,-35.56,z,4.19,'well',y,16,.16)
            for jj in range(5):
                box(-35.91,z-2.74+jj*1.37,.51,.68,6.11-.66*abs(jj-2),'plate',y,.11,.13)
    part('四格外壳')
    for z in (-5.82,8.24):
        for y in (-7.19,7.19):
            with moved(0,y,z):
                lathe((0,0,0),X,[(-12.02,5.48),(-7.31,6.32),(12.04,6.32),(15.62,5.71),
                      (31.12,5.71),(33.62,6.46),(39.53,6.46)],'body',12,False,pi/12,
                      bands=['metal','body','plate','body','trim','plate'])
                for a in (-2.33,3.76,9.94,18.32,28.74,34.16):
                    cx(a,a+1.21,0,6.67 if a<11 or a>30 else 6.13,
                       'trim' if a<0 or a>30 else 'metal',n=16,be=.25,sm=False)
                for a in (19.71,27.14):
                    cx(a,a+1.31,0,5.98,'accent',n=16)
                part('封闭端板')
                cx(39.31,40.37,0,6.59,'metal',n=14,be=.21,sm=False)
                cx(40.19,40.61,0,5.61,'trim',n=14,be=.14)
                cx(40.41,40.76,0,5.13,'well',n=18)
                cx(40.68,40.81,0,3.59,'furn',n=16,be=.03)
                ring((40.84,0,0),X,3.04,.21,'accent',24,7)
                cx(40.81,41.14,0,1.74,'metal',n=8,sm=False)
                for j in range(6):
                    with moved(rx=j*60):cx(40.36,40.84,5.97,.32,'steel',n=7,sm=False)
                part('四格外壳')
    part('钢制外框')
    for i in (-5.81,14.7,31.83):
        for s in (-1,1):
            box(i,1.21,3.01,26.38,1.91,'body',s*14.01,.32,.74)
            box(i,1.21+13.61*s,3.31,1.81,29.35,'plate',b=.27,cut=.42)
            panels(i,1.21+10.73*s,3.54,5.69,.54,15.02,'metal',.17,.74)
            screws([(i,1.21+11.46*s)],15.37,.63,'brass')
    part('侧面斜甲')
    panel([(-29.11,-8.31),(-29.11,10.81),(-24.61,13.13),(2.61,12.91),(6.21,7.56),
           (2.37,2.94),(2.69,-4.31),(-4.1,-10.61),(-22.33,-10.61)],2.78,14.99,'body',.51,'metal')
    panels(-14.71,2.09,23.56,15.73,.78,16.61,'plate',.22,2.49)
    panels(-15.01,3.86,19.84,9.08,.32,17.09,'metal',.09,.87)
    vents(-21.83,4.19,6,2.81,1.09,6.66,17.27,'well',-23)
    for i in range(3):
        panels(-19.21+i*4.32,-3.22,2.21,3.16,.26,17.09,'accent',.11,.33,-28)
    screws([(-26.12,9.82),(-25.77,-5.74),(-5.37,-5.76),(-3.62,10.26)],16.59,.55)
    part('框体中线')
    panels(19.12,1.23,33.94,3.38,1.73,13.52,'plate',.36,.73)
    for i in (6.41,14.73,23.23,31.49):
        gem(i,1.21,14.44,.94,'accent','trim',6)
    panels(12.41,1.23,15.32,.56,.11,14.39,'trim',.041,.16)
    part('两侧提架')
    with moved(sy=1.72):carry_loop(-15.11,11.46,16.36,8.53)
    box(6.72,14.79,22.31,2.06,6.51,'metal',b=.44,cut=.72)
    with moved(sy=1.62):carry_loop(6.32,15.71,13.01,5.61)
    part('下托')
    box(-3.29,-12.35,34.83,5.06,12.68,'plate',b=.58,cut=1.31)
    box(-1.23,-15.06,23.44,3.41,10.28,'metal',b=.36,cut=.85)
    seal(-9.01,-12.28,6.46,1.45)


def irradiated_sphere():
    part('放射状晶核')
    orb(0,0,0,5.44,5.44,5.44,'jadeglass',16,10,False)
    part('六瓣结晶')
    for side in (-1,1):
        with moved(sz=side,rz=30*side):
            for i in range(6):
                with moved(rz=60*i):
                    slab([(1.18,5.04),(3.33,4.2),(5.54,.54),(7.53,.18),
                          (6.96,2.66),(5.66,5.78),(2.93,6.62)],2.93,'body',b=.31,rim='trim')
                    cable([(7.41,0,.74),(6.61,0,3.72),(5.28,0,5.69),(3.44,0,6.37)],.24,'light',7)
                    orb(5.84,0,4.87,.54,.56,.91,'glow_mint',8,5,False)
            cz(0,5.01,6.12,2.74,'plate',n=8,be=.22,sm=False)
            cz(0,5.97,6.76,1.75,'light',n=10,r2=.69,sm=False)
    part('荧光带')
    ring((0,0,0),Z,5.94,.58,'light',32,8)
    for j in range(3):
        with moved(rx=j*60+11,ry=32):
            ring((0,0,0),Z,8.41+.37*j,.14,'glow_mint',44,6)
            for i in range(7):
                with moved(rz=360*i/7+71*j):
                    rr=.32+.25*cos(i+2*j)
                    orb(8.51+.37*j,0,0,rr,rr,rr,'accent',8,6,False)
    part('飞散微粒')
    for i in range(18):
        with moved(rx=i*137.5):
            x=-5.7-i*.76
            z=4.71+.247*i+1.7*sin(i*3.47)
            r=1.19-.0467*i
            orb(x,0,z,r*1.23,r,r,'light' if i%3==1 else 'green',10,7,i%2==1)


def patrol_markings(row):
    if row['id']=='E034':
        part('斜纹护环')
        with moved(0,0,5.49):
            for j in range(6):
                with moved(rx=60*j):
                    slab([(14.11,6.36),(20.66,7.46),(44.87,7.31),(49.29,6.78),
                          (42.95,5.94),(27.94,5.97)],3.37,'plate',b=.32,rim='trim')
                    for n in range(5):
                        box(24.93+3.68*n,7.26,1.86,.6,3.59,'accent',b=.14,cut=.23,angle=-12)
            for x in (22.44,41.67):
                cx(x,x+1.77,0,7.47,'metal',n=14,be=.23,sm=False)
                cx(x+.52,x+1.21,0,7.64,'trim',n=14,be=.19,sm=False)
        part('侧面警戒牌')
        panels(-.57,6.41,10.04,5.64,.64,11.69,'plate',.16,.79)
        for j in (-1,0,1):
            panels(-.31+2.66*j,6.36,1.46,3.95,.29,12.09,'yellow',.079,.14,-19)
        part('外置动力匣')
        box(.09,-11.31,19.13,9.66,15.01,'body',b=.47,cut=1.13)
        for x in (-7.47,6.99):box(x,-11.58,2.03,10.61,15.66,'grip',b=.36,cut=.83)
        panels(0,-11.27,11.51,5.16,.68,7.69,'metal',.29,.66)
        seal(0,-11.27,8.11,1.81)
        for sy in (-1,1):
            cable([(-7.81,sy*8.37,1.33),(-11.62,sy*10.31,-1.48),(-13.61,sy*10.02,-8.33),
                   (-12.02,sy*7.24,-12.31),(-8.31,sy*5.22,-12.02)],.76,'rubber',8)
    if row['id']=='E036':
        part('磨损缠带')
        for i in range(4):
            panels(-27.11+1.57*i,.87,1.36,6.25,.31,2.38,'cloth' if i!=1 else 'furn',.083,.17,-12+i*3)
        for i in range(3):
            panels(22.19+1.5*i,4.91,1.32,6.72,.48,2.51,'blackwood' if i==2 else 'grip',.071,.11,12-6*i)
        part('红色识别片')
        panel([(-3.15,6.69),(.53,8.11),(8.59,7.74),(10.03,5.72),
               (7.93,4.17),(.43,4.19)],.37,2.36,'plate',.113,'trim')
        for i in range(3):
            panels(1.28+2.41*i,6.02,1.16,2.14,.15,2.62,'red',.047,.13,-19)
        part('旧布结')
        ring((-30.11,0,-3.51),Y,1.14,.33,'steel',16,7)
        for j in (-1,1):
            with moved(-30.61,j*.39,-4.42,ry=j*22):
                slab([(-.56,.16),(.56,.15),(1.16,-2.79),(.61,-5),(.81,-7.94),
                      (-.03,-6.44),(-.98,-7.13),(-.8,-4.06)],.29,'red' if j>0 else 'cloth',b=.075)



def sentry():
    """A fictional enemy prop; the source does not identify a make or type."""
    part('框架尾托')
    slab([(-36.7,4.72),(-32.29,6.54),(-14.22,6.72),(-7.51,8.12),(-2.81,7.51),
          (1.27,2.87),(-2.63,.46),(-13.41,1.98),(-31.14,1.31),(-34.88,-6.27),(-37.69,-6.17)],
         4.67,'body',b=.53,rim='plate')
    slab([(-36.14,-3.67),(-27.34,-4.91),(-10.41,-5.14),(-5.21,1.94),(-1.36,.37),
          (-7.47,-8.34),(-12.09,-9.28),(-28.61,-7.43),(-36.61,-7.24)],
         3.73,'plate',b=.45,rim='metal')
    box(-37.32,-.49,2.48,15.56,5.31,'grip',b=.52,cut=1.26,angle=-4)
    box(-30.62,-.93,3.46,9.87,3.49,'metal',b=.44,cut=.98,angle=-26)
    box(-23.76,6.88,17.37,3.11,5.27,'rubber',b=.42,cut=1.04,angle=1)
    for j in range(6):
        panels(-29.63+1.78*j,4.17,1.09,4.13,.28,2.39,'cloth' if j%3 else 'furn',.11,.18,11-j)
    screws([(-12.66,4.33),(-31.81,3.89),(-12.24,-6.89)],2.42,.43)
    part('中壳与护盖')
    slab([(-4.79,.26),(-5.41,5.65),(-3.14,8.53),(17.84,8.53),(21.8,6.94),
          (22.27,1.12),(17.86,-1.21),(9.14,-1.31),(7.16,.17)],
         4.79,'plate',b=.26)
    cx(-6.22,25.31,6.26,2.15,'metal',n=16)
    box(9.11,7.32,22.32,2.1,3.94,'body',b=.21,cut=.54)
    panels(7.24,5.36,13.81,2.21,.31,2.46,'well',.154,.39)
    panels(3.75,5.61,6.08,1.13,.18,2.67,'steel',.076,.38)
    screws([(-2.71,5.31),(-2.11,2.21),(17.36,5.21),(16.41,2.16)],2.56,.35)
    panels(7.11,2.56,14.46,1.81,.31,2.51,'body',.12,.28)
    seal(5.88,2.56,2.73,.92)
    cy(1.61,5.22,-4.76,-2.21,.64,'steel')
    rod((1.61,-4.63,5.22),(-.22,-5.72,2.17),.33,'metal')
    orb(-.22,-5.72,2.17,.91,.91,.91,'furn',16,9)
    grip(.11,1.31,.97,'cut','furn',4.11)
    guard(.16,.92,.96)
    boxmag(12.67,-.42,8.67,9.12,3.68,1.22,.51,'furn',3)
    part('长棱护套')
    slab([(18.11,7.85),(20.97,8.69),(37.1,8.69),(47.84,7.92),
          (50.63,4.22),(44.31,2.02),(25.81,1.53),(20.61,.51),(17.83,2.12)],
         5.16,'body',b=.41,rim='plate')
    panel([(21.14,3.73),(24.22,7.18),(44.33,7.18),(46.61,4.2),(38.66,3.31)],
          .53,2.59,'furn',.14,'trim')
    vents(25.61,5.41,8,2.47,1.22,2.41,2.89,'well',-21,.19)
    mark([(20.41,2.16),(24.73,2.71),(35.44,2.81),(44.74,3.14)],.26,2.66,'light',.14)
    rail(-3.71,21.31,8.78)
    part('镜架')
    box(7.61,9.67,18.27,1.12,3.34,'metal',b=.16,cut=.5)
    scope(7.63,10.01,1.18,'long','furn')
    part('长管外表')
    cx(46.37,72.21,5.63,1.37,'black',n=16,be=.12)
    for i in range(9):
        cx(47.49+i*1.83,48.27+i*1.83,5.63,1.69,'plate',n=16,be=.13)
    cx(63.11,65.11,5.63,1.61,'metal')
    cx(64.41,65.33,5.63,1.71,'accent')
    muzzle(71.37,5.63,9.14,1.7,'brake','plate')
    bipod(40.81,2.01,.91)
    part('识别斜纹')
    for j in range(3):panels(-17.36+1.34*j,4.1,.61,3.41,.21,2.37,'accent',.051,.13,-24)
    gem(18.53,5.71,2.71,.72,'light','metal',6)


def crescent_triplet():
    # Adjustable streaks of light, without an implied physical hilt.
    for j in (-1,0,1):
        hand({-1:'下弦',0:'中弦',1:'上弦'}[j])
        with moved(x=-6.31*abs(j),y=1.42*abs(j),z=j*13.49,ry=-13*j,s=1-.14*abs(j)):
            part('弧刃')
            forged([(-22.61,.24,.15,.09,.08),(-15.4,2.63,1.12,.29,.45),
                    (-7.41,4.23,2.49,1.31,.8),(1.25,5.03,3.31,1.62,1.04),
                    (9.67,4.11,2.15,.62,.87),(17.67,1.39,-.21,-2.36,.5),
                    (24.98,-4.68,-4.73,-4.84,.084)],'accent','trim','light','body')
            part('后掠光痕')
            slab([(-26.42,-2.81),(-15.73,-1.04),(-9.33,.4),(-1.6,.47),
                  (3.61,-.04),(-11.35,-1.24)],.32,'light',b=.08)
            slab([(-20.91,-5.41),(-9.72,-2.82),(4.61,-1.41),(12.83,-2.23),
                  (3.62,-2.79),(-3.66,-2.6)],.31,'accent',b=.085)
            mark([(-13.17,1.74),(-7.67,3.17),(.97,3.98),(9.91,3.01),(16.15,.9)],.22,.78,'light',.27)
            for k in range(3):
                slab(diamond(-10.3+3.8*k,-4.69+.42*k,.7,1.41),.54,'trim',b=.12,rim='light')
    hand('')


def void_orb():
    part('箍环支座')
    lathe((0,0,0),Z,[(-14.71,6.92),(-13.68,9.47),(-12.62,9.13),(-11.51,7.17),
          (-9.11,3.34),(-8.53,1.26)],'plate',12,False,pi/12,
          bands=['body','trim','plate','body','light'])
    ring((0,0,-11.47),Z,7.3,.37,'light',36,8)
    for i in range(6):
        with moved(rz=60*i):
            box(7.01,-12.31,4.4,1.87,2.66,'metal',b=.37,cut=.71,angle=-17)
            box(7.91,-11.73,2.16,.32,1.29,'light',b=.13,cut=.14,angle=-17)
    part('中空球芯')
    orb(0,0,1.74,6.61,6.61,6.61,'purple',16,10,False)
    orb(0,0,1.74,5.64,7.41,5.64,'furn',18,12)
    gem(0,1.74,7.39,3.42,'light','trim',8)
    for j in range(12):
        with moved(z=1.74,ry=30*j):
            for s in (-1,1):
                with moved(sy=s):
                    rod((0,-7.03,3.48),(0,-3.77,6.02),.15,'light',7)
                    rod((0,-3.77,6.02),(0,0,7.12),.15,'trim',7)
    part('倾角星轨')
    for j in (-1,1):
        with moved(z=1.74,rx=34*j,ry=-31*j):
            radius=9.77+.59*j
            ring((0,0,0),Y,radius,.39,'trim',46,8)
            ring((0,0,0),Y,radius+.64,.12,'light',46,7)
            for k in range(4):
                with moved(ry=j*23+k*90):
                    slab(diamond(0,radius,1.62,.91),.95,'plate',b=.2,rim='trim')
                    gem(0,radius,.55,.72,'light','trim',4)
    part('双侧悬柱')
    for sign in (-1,1):
        with moved(sx=sign):
            slab([(4.27,-13.01),(9.38,-13.09),(14.31,-3.96),(14.64,6.64),
                  (11.23,13.14),(12.36,5.14),(11.63,-2.32),(8.27,-8.97)],
                 3.53,'body',b=.49,rim='trim')
            mark([(8.42,-10.81),(12.98,-3.71),(13.42,5.1)],.38,1.84,'light',.22)
            gem(12.61,-4.29,1.79,1.56,'light','plate',8)
            with moved(x=11.66,z=14.34,ry=-21):
                slab(diamond(0,0,3.14,1.58),1.97,'plate',b=.35,rim='trim')
                gem(0,0,1.04,1.16,'light','trim',4)



def bull_hammer():
    """Solid ceremonial hammer, separated tail, links, striking head and mask."""
    pole(-42.13,-8.07,2.31,'blackwood','grip',10)
    part('长柄嵌饰')
    cx(-42.61,-40.11,0,3.41,'plate',n=10,be=.26,sm=False)
    cx(-40.42,-39.54,0,3.36,'trim',n=10,be=.2,sm=False)
    cx(-28.73,-27.8,0,3.44,'body',n=12,be=.24,sm=False)
    cx(-10.43,-7.31,0,3.04,'plate',n=10,be=.36,sm=False)
    cx(-8.67,-7.51,0,3.27,'trim',n=10,be=.22,sm=False)
    for j in range(6):
        with moved(rx=60*j):
            slab([(-28.41,1.89),(-25.84,2.69),(-12.32,2.54),
                  (-9.21,1.71),(-19.11,1.91)],.81,'trim',b=.23)
    part('斜置粗链')
    ring((-6.74,0,-.09),Y,2.19,.77,'body',20,8)
    linked([(-3.72+k*3.5,-.118*k*k+1.53*k-.54,-22+3*k) for k in range(6)],1.63)
    ring((16.89,0,4.69),Y,2.51,.86,'body',24,8)
    part('多棱锤身')
    with moved(31.46,0,4.12,ry=-9):
        cx(-13.89,-10.26,0,3.64,'plate',n=12,be=.46,sm=False)
        lathe((0,0,0),Y,[(-9.94,6.71),(-8.74,9.53),(-3.01,13),(.94,13.23),
              (6.46,11.31),(9.34,8.31),(10.11,5.62)],'plate',10,False,pi/10,
              bands=['body','trim','plate','body','trim','metal'])
        for i in range(10):
            with moved(ry=i*36):
                slab([(0,11.66),(3.14,12.32),(2.74,15.91),(-.08,19.84),
                      (-2.67,14.75),(-2.48,12.71)],5.42,'body',b=.79,rim='trim')
                panels(0,13.24,1.42,3.47,.53,2.73,'metal',.167,.36)
                gem(0,13.52,3.11,.81,'accent','trim',6)
                for s in (-1,1):
                    with moved(y=7.74*s,rx=-41*s):
                        cz(0,7.44,11.81,2.06,'metal',n=6,be=.22,sm=False)
                        cz(0,11.44,14.1,1.78,'trim',n=6,r2=.34,sm=False)
        part('牛首浮雕')
        for sy in (-1,1):
            ring((0,9.23*sy,0),Y,8.14,.55,'trim',30,7)
            cy(0,0,sy*8.71,sy*10.91,7.48,'furn',12,.34,sm=False)
        panel([(-5.77,4.07),(-1.51,5.54),(0,4.59),(1.47,5.53),(5.76,4.02),
               (4.72,1.07),(2.81,-1.64),(3.19,-3.56),(1.29,-5.71),
               (-1.41,-5.68),(-3.13,-3.53),(-2.77,-1.59),(-4.82,1.11)],
              1.64,11.37,'body',.33,'trim')
        for side in (-1,1):
            with moved(sx=side):
                panel([(3.44,3.01),(7.51,5.81),(8.64,9.47),(5.73,7.08),
                    (2.62,5.41)],1.71,11.61,'ivory',.29,'trim')
                panel([(.73,.93),(4.97,2.68),(3.52,.38),(1.85,-.42)],
                      .36,12.32,'light',.094)
                gem(1.31,-3.16,12.19,.68,'black','trim',6)
        for s in (-1,1):
            ring((0,s*12.61,-5.11),Y,1.83,.42,'trim',22,7)


def echo_ball():
    part('白色光芯')
    orb(4.61,0,0,6.69,6.69,6.69,'white',28,16)
    for i in range(10):
        with moved(x=4.61,rx=36*i):
            ring((0,0,0),Y,6.76,.111,'light',40,6)
    part('声波外圈')
    for i,(x,r) in enumerate([(9.86,5.77),(6.86,8.81),(2.41,10.41),(-4.72,11.81)]):
        with moved(x=x,ry=-11,rz=19):
            ring((0,0,0),X,r,.26 if i<2 else .14,'light' if i%2 else 'line',46,8)
            for j in range(5):
                with moved(rx=72*j+i*19):
                    ring((0,0,r),Y,.71,.18,'trim',16,6)
                    orb(0,0,r,.58,.54,.58,'glow_azure',10,6,False)
    part('弧形残影')
    for i in range(8):
        with moved(rx=i*45):
            slab([(3.44,6.42),(.71,7.12),(-3.41,7.51),(-14.79-3.89*(i%3),4.47),
                  (-6.38,5.41),(-1.13,5.23)],.54,'light' if i%2 else 'trim',b=.17)
            rod((-14.91-i*.64,0,1.72),(-.63,0,3.16),.113,'line',7,.03,.71)
            for j in range(3):
                orb(-9.8-j*4.27-i*.51,0,8.03-.84*j,.82-.13*j,.27,.27,'glow_cyan',8,5,False)


def resupply_station():
    part('立式补给柜')
    box(0,-1.07,37.62,28.22,20.61,'plate',b=1.12,cut=2.31)
    box(0,-13.39,40.53,5.43,22.91,'furn',b=.81,cut=1.37)
    box(0,-11.33,39.12,1.19,23.13,'trim',b=.31,cut=.52)
    box(0,11.29,40.52,6.21,22.84,'body',b=.83,cut=1.51)
    part('转角护肩')
    for side in (-1,1):
        with moved(sx=side):
            box(17.32,.41,5.02,31.64,23.64,'body',b=.77,cut=1.29)
            box(17.79,-13.79,6.47,6.1,24.67,'metal',b=.73,cut=1.56)
            panels(17.57,-.91,3.72,18.97,1.01,11.87,'metal',.29,1.18)
            panels(17.58,-.3,1.47,14.21,.68,12.39,'trim',.24,.57)
            box(17.67,12.21,6.31,7.14,24.57,'metal',b=.48,cut=1.04)
            box(17.67,13.37,6.59,2.67,24.68,'trim',b=.43,cut=.61)
            for i in range(6):
                box(19.96,-7.44+2.81*i,1.26,1.83,15.31,'plate',b=.27,cut=.43)
            screws([(17.68,-13.31),(17.62,10.31)],12.51,.72)
    part('抽屉与搭扣')
    for side in (-1,1):
        with moved(sx=side):
            panels(10.88,-1.46,7.62,18.13,1.14,10.75,'body',.36,1.12)
            for i in range(4):
                h=-7.83+i*4.17
                panels(10.87,h,5.54,3.13,.68,11.41,'furn',.27,.61)
                panels(10.84,h,3.11,.83,.55,11.94,'trim',.17,.19)
            panels(8.18,11.37,4.67,7.14,1.36,11.74,'plate',.41,.67)
            panels(8.18,11.37,2.24,5.31,.54,12.53,'metal',.16,.57)
            panels(8.18,13.02,2.57,.79,.31,12.84,'light',.093,.19)
    part('补给标记')
    panels(0,-1.21,13.71,18.93,1.14,10.82,'plate',.36,1.39)
    panels(0,-1.24,12.57,17.89,.51,11.44,'well',.16,1.03)
    for i in (-1,0,1):
        with moved(x=3.36*i,z=-1.04+1.42*(1-abs(i))):
            panel([(-1.07,-3.61),(-1.07,1.33),(-.68,2.51),(0,4.61),
                   (.68,2.51),(1.07,1.33),(1.07,-3.61)],.33,11.87,'trim',.103)
            panels(0,-4.39,2.47,.84,.34,11.87,'accent',.13,.19)
    panels(0,11.34,9.42,1.37,.74,11.58,'furn',.18,.34)
    for i in range(6):
        panels(-3.71+i*1.47,11.33,.91,.67,.44,12.02,'light',.12,.18)
    part('垂直标识')
    for side in (-1,1):
        cz(11.37,13.04,16.04,1.11,'steel',side*2.8,n=12)
        cz(-11.37,13.04,16.04,1.11,'steel',side*2.8,n=12)
    box(0,16.22,25.21,1.49,9.81,'metal',b=.39,cut=.63)
    for i in range(2):
        with moved(z=20.89+i*4.76):
            panel([(-7.28,2.11),(0,-1.74),(7.28,2.11),(7.28,-.27),
                   (0,-4.11),(-7.28,-.27)],.62,.42,'light' if i else 'accent',.19,'trim')


CHALLENGE={
    'shuriken':star_disc, 'rogueblade':shadow_knife, 'rift':warning_rift,
    'ability':skill_station, 'quadriga':quadriga, 'spore':irradiated_sphere,
    'sentry':sentry, 'crescent':crescent_triplet, 'voidorb':void_orb,
    'taurus':bull_hammer, 'sonic':echo_ball, 'fieldlocker':resupply_station,
}



def devour():
    part('暗红内核')
    orb(5.11,0,0,7.81,7.81,7.81,'plate',24,14)
    orb(5.11,0,0,5.55,8.93,5.55,'black',16,12)
    for s in (-1,1):
        ring((5.11,7.21*s,0),Y,4.36,.43,'light',32,8)
        ring((5.11,7.59*s,0),Y,5.4,.17,'glow_red',34,8)
        orb(5.11,8.91*s,0,1.14,.38,2.91,'light',12,8,False)
    part('环抱弯角')
    for k in (0,180):
        with moved(x=5.11,ry=k+16):
            forged([(-11.91,4.89,4.81,4.74,.09),(-9.47,8.61,7.31,4.95,1.09),
                    (-6.34,10.31,9.44,5.61,1.61),(-2.41,11.32,9.69,6.17,2.09),
                    (4.01,10.01,8.16,6.06,1.76),(8.36,7.69,5.83,4.49,1.24),
                    (12.71,2.82,2.69,2.57,.08)],'body','trim','light','plate')
            mark([(-8.14,8.07),(-4.27,9.22),(.07,9.49),(5.71,7.58)],.28,1.79,'accent',.41)
            gem(-3.86,9.18,1.93,1.14,'light','trim')
    part('火线尾迹')
    for j in range(6):
        with moved(rx=60*j):
            path=[(3.31,0,7.42),(-1.38,0,6.86),(-9.56,0,7.93),(-13.61,0,5.82),(-26.2+1.24*j,0,6.71)]
            for i,(a,b) in enumerate(zip(path,path[1:])):
                rod(a,b,.65-i*.144,'glow_red' if j%2 else 'light',8,0,.49-i*.14,False)
            for i in range(3):
                with moved(x=-9.11-4.8*i-1.3*j,z=3.21+1.17*sin(i+j*2),ry=4*i-15):
                    slab(diamond(0,0,.49,1.96),.58,'accent',b=.13,rim='light')


def arc_globe():
    part('蓝白球芯')
    orb(0,0,0,6.16,6.16,6.16,'blue',18,12,False)
    for j in range(6):
        with moved(ry=j*30,rx=4*j):
            ring((0,0,0),Z,6.61,.19,'line',34,6)
    part('电弧')
    for i in range(9):
        with moved(ry=40*i):
            pts=[(.53,0,5.44),(-.51,-.62,8.03),(1.17,-.77,8.81),
                 (-.43,.23,11.66),(1.52,-.72,10.87),(.97,1.58*sin(i*3.11),14.28+i%3)]
            cable(pts,.24,'light' if i%2 else 'glow_azure',7)
            rod(pts[2],(-1.91,.61,11.21),.21,'line',7,.044,.052,False)
            orb(*pts[-1],.43,.49,.44,'white',10,6,False)
    part('悬空六角环')
    for j in (-1,1):
        with moved(rx=27*j,ry=19+47*j):
            ring((0,0,0),Y,10.32,.29,'trim',6,8)
            for i in range(6):
                with moved(ry=60*i):
                    slab(diamond(10.32,0,1.27,.84),.73,'body',b=.16,rim='trim')
                    gem(10.32,0,.43,.68,'light','steel',4)
    part('闪电浮雕')
    for s in (-1,1):
        cy(0,0,5.21*s,6.92*s,4.53,'plate',10,.27,sm=False)
        ring((0,7.01*s,0),Y,4.21,.26,'light',26,7)
    panel([(.49,3.56),(-2.45,-.41),(-.27,-.16),(-1.43,-3.51),
           (2.5,.76),(.43,.4),(1.92,3.61)],.34,7.13,'line',.09,'trim')


def flare_fan():
    """Six independent stylized streaks with sealed blunt ends."""
    for j in range(6):
        shift=j-2.5
        hand(f'飞行物 {j+1:02d}')
        with moved(x=7.37-abs(shift)*4.37,y=(-1)**j*2.63,z=shift*5.09,
                   ry=-shift*6.2,rz=(j-3)*2.31):
            part('圆头与色环')
            lathe((0,0,0),X,[(-6.71,1.17),(-6.06,1.62),(-4.17,1.39),(1.27,1.49),
                  (2.19,1.85),(4.18,1.85),(5.39,1.52),(6.47,.82),(6.68,.39)],
                  'body',12,False,pi/12,bands=['plate','metal','ivory','trim','body','accent','body','light'])
            for i in range(3):
                cx(-3.77+.63*i,-3.42+.63*i,0,1.48,'body',n=12,be=.073,sm=False)
            for i in range(3):
                with moved(rx=120*i):
                    box(.11,1.37,2.1,.33,.64,'plate',b=.11,cut=.15)
                    box(.14,1.54,1.39,.14,.31,'light',b=.049,cut=.06)
            part('长短双焰')
            cx(-7.44,-6.44,0,1.56,'metal',n=12,be=.19,sm=False)
            cx(-7.72,-7.24,0,1.31,'light',n=12,be=.12)
            slab([(-7.58,-.94),(-10.34,-1.51),(-14.71,-.31),(-17.91,-.64),
                  (-26.17+.92*j,.36),(-15.71,.48),(-11.47,1.61),(-7.42,.94)],
                 1.19,'accent',b=.19,rim='trim')
            panel([(-7.43,.52),(-11.11,.93),(-19.87,.13),(-12.24,-.11),
                   (-10.74,-.77),(-7.46,-.48)],.37,.61,'light',.087)
    hand('')


CHALLENGE.update({'devour':devour,'arcglobe':arc_globe,'salvo':flare_fan})



def energy_grid():
    part('双侧锚柱')
    for s in (-1,1):
        with moved(sx=s):
            box(24.51,0,5.32,35.91,6.6,'plate',b=.54,cut=1.52)
            box(25.76,0,3.23,30.11,7.03,'body',b=.64,cut=1.37)
            box(22.45,0,1.11,32.54,4.31,'light',b=.23,cut=.48)
            for j in (-1,1):
                with moved(sz=j):
                    box(24.76,14.03,8.14,9.81,9.27,'body',b=.59,cut=1.67)
                    box(24.74,14.47,8.28,1.28,9.51,'trim',b=.15,cut=.35)
                    panels(24.71,16.47,3.3,.53,.56,4.84,'light',.12,.13)
            for k in range(5):
                panels(25.37,6.28-3.13*k,2.34,1.64,.53,3.73,'metal',.14,.44,27)
                panels(25.37,6.28-3.13*k,1.61,.58,.25,4.06,'light',.061,.18,27)
            box(24.61,-18.37,12.63,3.38,14.43,'metal',b=.69,cut=1.12)
            box(24.41,-16.71,10.19,1.63,12.61,'furn',b=.34,cut=.51)
    part('限界光栅')
    for z in (-15.36,15.36):
        cx(-22.74,22.74,z,.41,'light',n=8)
        cx(-22.74,22.74,z*1.08,.161,'glow_azure',n=8)
    for i in range(-5,6):
        for s in (-1,1):
            x=i*6.1
            minimum=max(-15.27,-22.49-x)
            maximum=min(15.27,22.49-x)
            if maximum-minimum>.02:
                rod((x+minimum,s*.16,minimum*s),(x+maximum,s*.16,maximum*s),
                    .143,'line' if s==1 else 'glow_azure',7,.04)
    for i in range(-3,4):
        for j in range(-2,3):
            if (i+j)%2:
                orb(i*6.1,0,j*6.1,.45,.43,.47,'light',8,6,False)
    part('中央标识')
    slab(regular(0,0,7.11,6,pi/6),1.79,'plate',b=.36,rim='trim')
    panel(regular(0,0,5.87,6,pi/6),.31,1.02,'well',.095,'light')
    for s in (-1,1):
        ring((0,1.15*s,0),Y,4.36,.41,'light',30,8)
        box(0,0,8.73,.91,.76,'light',s*1.21,.17,.29,-34)


def green_ribbons():
    # Three looping cords describe the crowd-control visual. Purely decorative.
    part('碧色内珠')
    orb(0,0,0,4.99,4.99,4.99,'jadeglass',20,12)
    for i in range(3):
        with moved(ry=i*60,rx=-12+i*12):
            ring((0,0,0),Z,5.14,.29,'light',28,7)
    part('缠绕光索')
    for i in range(3):
        with moved(rx=120*i+14):
            path=[]
            for j in range(46):
                t=j/45
                a=t*tau*1.31
                radius=5.43+1.28*sin(a*2)
                path.append((7.67-t*18.34,radius*sin(a),radius*cos(a)))
            for j,(a,b) in enumerate(zip(path,path[1:])):
                w=.486+.21*sin(j*.23)
                rod(a,b,w,'accent' if j%5 else 'trim',7,0,w+.021,False)
                orb(*a,w,w,w,'body' if j%5==1 else 'light',7,4,False)
            part('环带末梢')
            for j,x in enumerate([path[0],path[-1]]):
                with moved(*x):
                    orb(0,0,0,.88,.84,.84,'trim',9,6,False)
                    with moved(sx=1 if j==0 else -1):
                        slab([(0,.42),(2.26,1.58),(5.38,1.02),(3.94,.44),
                              (1.68,-.52),(.23,-.38)],.66,'body',b=.18,rim='trim')
                        gem(1.67,.46,.39,.62,'light','trim')
            part('缠绕光索')
    part('三角星芒')
    for j in range(7):
        with moved(rx=360*j/7):
            with moved(x=-1.62+2.58*cos(j),z=7.01+1.22*sin(2*j),ry=-27):
                slab(diamond(0,0,1.37,.71),.63,'light',b=.18,rim='trim')


def hanging_web():
    part('放射悬丝')
    # The radial and ring strands follow the same curved surface in 3D.
    n=11
    def anchor(i,p):
        a=(i%n)*tau/n+.17
        r=17.22*(1+.083*sin(4.3*(i%n)))*p
        d=4.38*(1-p)**2+1.41*p*sin(3*a)
        return A((r*cos(a),d,r*sin(a)*.91-3.77*(1-p)))
    for i in range(n):
        curve=[anchor(i,j/7) for j in range(8)]+[anchor(i,1.27)]
        cable(curve,.21,'edge',7,False)
        orb(*curve[-1],.52,.47,.49,'light',9,5,False)
    part('弯曲横丝')
    for j in range(1,8):
        for i in range(n):
            p,q=anchor(i,j/7),anchor(i+1,j/7)
            c=anchor(i,0)
            mid=(p.lerp(q,.51)).lerp(c,.055+.017*sin(j*3+i))
            mid.y-=.23*j/7
            rod(p,mid,.121,'line' if j%3==0 else 'trim',6,0)
            rod(mid,q,.121,'line' if j%3==0 else 'trim',6,0)
            orb(*p,.243,.196,.244,'chrome',7,5)
    part('蓝色悬珠')
    for i,j in [(1,4),(4,6),(9,5),(7,4),(8,7),(3,4),(5,7)]:
        pos=anchor(i,j/7)
        with moved(*pos):
            lathe((0,0,0),Z,[(-2.06,.16),(-1.61,.81),(-.98,.71),
                  (-.36,.27),(0,.16)],'lens',10,True,bands=['body','blue','light','trim'])
            orb(-.23,-.67,-1.18,.19,.21,.28,'white',8,5)
    part('交点晶结')
    with moved(*anchor(0,0)):
        slab(regular(0,0,1.91,6,pi/6),1.32,'plate',b=.29,rim='trim')
        gem(0,0,.69,1.22,'light','metal',6)


CHALLENGE.update({'lattice':energy_grid,'bindorb':green_ribbons,'starnet':hanging_web})

