"""Optional static sculptures for permanent-item stages in the 2016 appendix.
These are separate editable mesh parts. No drivers, playback, or scripts are
embedded in the scene. Each original composition uses the article as a name
and stage reference. The lines and motifs were designed in this project.
"""
from inlay import *

def level_of_finish():
    return next((i for i in (1,2,3) if flag('stage'+str(i))),0)

def phase_ice():
    n=level_of_finish()
    if not n:return
    part('潜能 · 极光纹')
    panel([(23.24,3.06),(26.61,4.93),(33.13,5.23),(40.14,3.11),(48.7,4.79),(44.53,1.69),(30.15,1.52)],.66,3.19,'body',.18,'trim')
    mark([(23.64,3.09),(32.71,3.52),(35.33,2.56),(41.88,2.63),(47.14,4.21)],.47,3.57,'glow_azure',.19)
    for j in range(5):
        panels(26.11+j*2.26,2.57,1.58,.51,.24,3.64,'gold',.067,.14,-27)
    for i in range(4):
        cx(51.41+i*2.36,52.08+i*2.36,5.7,1.94,'glow_azure' if i%2 else 'gold')
    if n<2:return
    part('潜能 · 星冠')
    with moved(14.66,0,4.66):
        for i in range(6):
            with moved(ry=i*60):
                panel([(-.4,3.16),(-1.2,4.08),(-1.04,5.39),(.73,7.41),(.06,5.11),(.81,5.59),(1.36,3.78)],.71,3.47,'plate',.16,'gold')
                mark([(-.53,4.44),(-.49,5.26),(.48,6.58)],.32,3.86,'glow_azure',.13)
        gem(0,0,3.79,1.91,'glow_azure','gold',8)
    for j in range(4):
        with moved(0,0,5.7,rx=45+j*90):
            slab([(72.36,.31),(78.41,2.32),(85.66,1.41),(82.63,.14),(84.81,-1.03),(76.64,-1.31)],.68,'plate',2.49,.17,'gold')
            blade_line((77.36,.46),(83.21,.66),.42,.37,'glow_azure',2.82,.11)
    if n<3:return
    part('潜能 · 极光晶翼')
    for k in range(3):
        with moved(24.83+k*4.81,0,6.84,ry=(k-1)*16,sx=1-.13*k,sz=1-.17*k):
            panel([(-3.01,-.89),(1.72,-.52),(2.53,2.61),(-5.94,11.87),(-4.24,6.31),(-7.81,7.81)],.71,3.91,'plate',.21,'gold')
            panel([(-2.84,-.21),(1.23,.09),(1.52,1.86),(-4.77,9.33),(-3.31,5.04),(-5.67,6.03)],.22,4.27,'glow_azure',.068,'light')
            mark([(-3.51,6.49),(-.32,2.23),(-.07,.17)],.27,4.43,'line',.18)
    part('特效 · 星环')
    for side in (-1,1):
        ring((14.66,side*3.96,4.66),Y,4.04,.26,'line',36,8)

def phase_gale():
    n=level_of_finish()
    if not n:return
    part('特效 · 风纹')
    for j in range(3):
        with moved(-21.31+2.61*j,0,4.91-j*.71,sx=1-.15*j):
            panel([(-7.63,3.31),(-3.32,1.06),(3.41,-.74),(9.71,-.92),(3.13,-1.49),(-4.26,.14)],.34,2.19+.19*j,'glow_cyan',.092)
    mark([(-21.41,-.43),(-13.66,3.44),(-6.34,4.89)],.31,2.01,'line',.17)
    if n<2:return
    part('潜能 · 风筝前罩')
    for j in range(6):
        with moved(0,0,4.21,rx=j*60):
            slab([(28.82,-.43),(33.08,.76),(37.41,.61),(42.84,-.34),(35.13,-.81)],.59,'body',2.19,.19,'trim')
            box(35.26,.03,6.41,.43,.21,'glow_cyan',2.49,.067,.18,angle=-4)
    for xx in (32.12,37.91):
        ring((xx,0,4.21),X,2.32,.26,'plate',24,8)
    if n<3:return
    part('特效 · 日光线')
    for j in range(3):
        with moved(0,0,.82*j):
            mark([(2.94,3.47),(8.79,3.67),(13.18,1.31),(20.94,1.96),(23.13,3.54)],.32,2.93,'glow_sun',.23)
    gem(1.91,4.39,3.16,1.01,'glow_sun','gold',6)
    for j in range(5):
        with moved(13.31+j*2.41,0,4.16+sin(j*1.41)*.94,ry=24):
            panel(diamond(0,0,.91,.43),.36,3.27,'glow_sun',.09)
    for sign in (-1,1):ring((1.91,sign*3.04,4.39),Y,1.87,.24,'glow_sun',24,8)

def phase_viper(knife=False):
    n=level_of_finish()
    if not n:return
    if knife:
        part('特效 · 蓝刃')
        slab([(.29,-1.57),(2.87,-2.01),(7.53,-3.29),(12.71,-5.77),(15.24,-7.87),(14.27,-7.63),(11.77,-6.79),
              (7.36,-4.87),(3.16,-3.86),(-.54,-3.13)],.51,'glow_azure',b=.19,rim='line')
        mark([(1.24,-2.66),(5.11,-3.44),(9.41,-4.99),(12.96,-6.61)],.29,.32,'line',.21)
        if n>1:
            for j in range(7):
                with moved(1.84+1.33*j,0,.66-.037*j*j,ry=3*j):
                    panel([(0,.53),(.79,.32),(.91,-.69),(.46,-1.06),(-.24,-1.24),(-.21,-.43)],.27,.81,
                          'gold' if j%2 else 'teal',.081,'light')
        if n>2:
            part('特效 · 蛇牙弧光')
            for j in range(4):
                with moved(1.84+j*2.17,0,1.46-.074*j*j,ry=42):
                    panel([(-.53,0),(0,3.16),(.51,.26),(.24,-1.19)],.34,.71,'glow_cyan',.11)
            for side in (-1,1):ring((-14.97,.55*side,.36),Y,2.97,.23,'glow_cyan',24,8)
        return
    if n<2:return
    part('潜能 · 棱鳞')
    for j in range(3):
        for k in range(9):
            with moved(4.16+j*.61+1.48*k,0,1.87+.95*j,ry=-18):
                panel([(-.73,.19),(-.03,.73),(.71,.31),(.83,-.31),(.22,-.69),(-.21,-.67)],.82,2.14-.127*j,
                      'trim' if (j+k)%4==0 else 'jadeglass',.092,'accent')
    if n<3:return
    part('特效 · 流萤')
    for i in range(7):
        panels(5.13+i*1.79,3.12,.34,1.74,.22,2.53,'glow_cyan',.089,.16,-29)
    gem(1.83,2.94,2.41,.83,'line','trim',6)
    for side in (-1,1):ring((1.82,side*2.38,2.94),Y,1.28,.17,'glow_cyan',24,8)


def flare(x,z,depth,broad,high,hot,cool,angle=0):
    with moved(x,0,z,sx=broad,sz=high,ry=angle):
        panel([(-1.07,0),(-1.48,1.86),(-.94,1.53),(-1.22,3.32),(-.78,2.88),(-.93,4.01),(-.51,5.16),(-.34,3.89),
               (.72,2.14),(.66,3.71),(1.04,3.07),(1.17,1.47),(1.43,1.78),(.83,-.34)],.46,depth,hot,.083)
        panel([(-.71,.01),(-.84,.98),(-.34,.79),(-.73,2.97),(.31,1.27),(.59,1.71),(.56,-.23)],.18,depth+.28,cool,.056)

def phase_rage():
    n=level_of_finish()
    if not n:return
    part('特效 · 火星')
    for j in range(5):
        with moved(0,0,6.21,rx=j*72):
            slab([(45.76,-.61),(48.72,.36),(55.24,-.43),(52.86,.81),(61.73-j*.96,.19),(54.86,-1.51),(50.24,-.98)],
                 .48,'glow_orange',2.34,.13,'glow_sun')
    if n<2:return
    part('潜能 · 骷髅徽章')
    with moved(3.14,0,5.27):
        cy(0,0,-4.32,4.32,3.78,'black',n=16,be=.21)
        panel([(-2.91,.84),(-2.59,2.19),(-1.53,2.93),(0,3.19),(1.53,2.93),(2.59,2.19),(2.91,.84),(2.4,-1.11),
               (1.73,-1.41),(1.32,-2.46),(.04,-3.31),(-1.32,-2.46),(-1.73,-1.41),(-2.4,-1.11)],.53,4.47,'ivory',.14,'gold')
        for sign in (-1,1):
            with moved(sx=sign):
                panel([(.32,.55),(2.24,1.34),(2.12,-.16),(1.11,-.83),(.41,-.41)],.29,4.81,'black',.078)
                panels(1.32,.23,.87,.31,.21,4.97,'glow_red',.084,.13,23)
                panels(.76,-2.44,.17,1.31,.14,4.83,'metal',.048,.081,-8)
        panel([(0,-.47),(.51,-1.38),(-.51,-1.38)],.31,4.81,'black',.044)
    if n<3:return
    part('特效 · 焰冠')
    for k in range(7):
        with moved(3.14,0,5.27,ry=28*k-84):
            flare(0,3.81,4.07,.97,1.81 if k%3==0 else .81+.19*k,'glow_red','glow_sun',-11)
    for side in (-1,1):
        ring((3.14,side*4.54,5.27),Y,3.86,.29,'glow_orange',36,8)

def phase_sickle():
    n=level_of_finish()
    if not n:return
    part('特效 · 端部符纹')
    for j in range(8):
        with moved(ry=j*45):
            panel([(-.91,3.73),(-.23,5.59),(.77,4.57),(.66,3.47),(.17,4.01)],.63,2.39,'glow_mint',.094)
    mark([(2.59,1.78),(8.43,3.91),(13.42,4.39),(10.81,2.97),(15.41,1.17)],.66,1.68,'glow_mint',.42)
    mark([(-2.64,-.71),(-8.81,1.47),(-13.39,-.87)],.51,1.87,'glow_mint',.27)
    if n<2:return
    part('特效 · 圆心')
    for k in (-1,1):
        ring((0,3.13*k,0),Y,2.94,.33,'glow_mint',28,8)
        cy(0,0,k*2.93,k*3.39,1.93,'glow_mint',n=8,be=.11,sm=False)
        cy(0,0,k*3.33,k*3.64,1.42,'line',n=8,be=.11,r2=.67,sm=False)
    if n<3:return
    part('特效 · 绿焰')
    for k in range(7):
        with moved(ry=35*k-148):
            flare(.0,3.08,2.93,1.13,1.19+.37*(k%3),'glow_mint','line',-16)

def coil_badge():
    """Serpentine ridges and a sculpted abstract animal seal on each baton."""
    n=level_of_finish()
    part('龙纹 · 金' if n else '龙纹 · 银')
    skin='gold' if n else 'edge'
    border='brass' if n else 'steel'
    for i in range(21):
        a=2.18*i/20*tau
        b=2.18*(i+1)/20*tau
        x=-17.21+.58*i
        rod((x,2.01*cos(a),2.01*sin(a)),(x+.62,2.01*cos(b),2.01*sin(b)),.31+.06*cos(a),skin,9,.052)
        if i%2==0:
            with moved(x=x+.08,rx=360*2.18*i/20):
                slab([(-.53,0),(.14,.34),(.31,.86),(.58,.76),(.61,-.53),(-.21,-.64)],.86,border,2.14,.11,skin)
    panel([(-9.86,2.94),(-6.49,1.69),(-7.61,3.17),(-5.58,2.21),(-2.87,1.92),(-2.21,.74),(-1.13,-.29),
           (-1.63,-1.43),(-4.23,-1.16),(-5.36,-1.89),(-8.27,-2.31),(-6.54,-1.04),(-8.37,-.11),(-6.74,.32)],.79,2.46,skin,.16,border)
    panel([(-6.89,1.81),(-3.19,1.22),(-4.43,.37),(-5.81,.52)],.23,2.94,'black',.069)
    mark([(-5.39,1.04),(-4.21,.96)],.37,3.03,'glow_red' if n else 'red',.19)
    mark([(-2.03,-.62),(-4.26,-.41),(-5.49,-.94)],.25,2.99,'black',.16)
    for k in (-1,1):
        with moved(sz=k):
            mark([(-2.46,-1.04),(-5.52,-2.29),(-8.91,-2.56),(-11.07,-1.47)],.34,2.61,skin,.48)
    if n<2:return
    part('特效 · 光带')
    for j in range(6):
        with moved(rx=60*j):
            slab([(-18.9,.06),(-13.36,.91),(-7.72,.37),(-12.71,-.52)],.43,'glow_sun' if j%2 else 'glow_orange',2.37,.19)
    for xx in (-18.66,-17.32,-3.88,-.41):ring((xx,0,0),X,2.49,.23,'glow_sun',20,8)
    if n<3:return
    part('特效 · 第三人称光晕')
    for j in range(4):
        with moved(rx=j*90):
            slab([(-24.33,.12),(-17.73,1.41),(-4.26,.21),(-12.66,-.36),(-18.61,-1.11)],
                 .36,'glow_orange',2.66,.091,'glow_sun')
    for xx in (-24.17,-21.14,-11.63,-8.93,-.53):
        ring((xx,0,0),X,2.93,.19,'glow_sun',24,8)

