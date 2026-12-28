"""Abstract engraved motifs, custom emblems and sculpted trim."""
from hardware import *
import random

NATURAL={'iron','graphite','charcoal','carbon','wood','walnut','nickel','sand','olive','brass'}
POLISHED={'gold','silver','moon','trophy','glory','lunar','halo'}
def gem(x,z,y,r=1,m='light',setting='trim',sides=6,paired=True):
    for side in ((-1,1) if paired else (-1,)):
        cy(x,z,(y-.065)*side,(y+.12)*side,r,setting,sides,.052,sm=False)
        cy(x,z,(y+.1)*side,(y+.18)*side,r*.8,'black',sides,.046,sm=False)
        cy(x,z,(y+.165)*side,(y+.37)*side,r*.62,m,sides,.02,r2=r*.34,sm=False)

def diamond(x,z,h,w=None):
    w=w or h*.76
    return [(x-w,z),(x,z-h),(x+w,z),(x,z+h)]

def insignia(x,z,y,r=1,kind='wing'):
    m='light' if flag('fin') or flag('core') else 'accent'
    with moved(x,0,z,sx=r,sz=r):
        if kind=='star':
            p=[(cos(i*pi/5+pi/2)*(.92 if i%2==0 else .42),sin(i*pi/5+pi/2)*(.92 if i%2==0 else .42)) for i in range(10)]
            panel(p,.09,y+.12,'trim',.027)
        elif kind=='rose':
            for i in range(6):
                with moved(ry=i*60):
                    panel([(0,.12),(.35,.52),(.25,.77),(-.01,1.07),(-.28,.72),(-.32,.46)],.09,y+.125,'accent',.027)
        elif kind=='bolt':
            panel([(-.61,-.02),(.17,1.12),(.63,1.07),(.13,.24),(.76,.21),(-.41,-1.12),(-.13,-.08)],.13,y+.093,m,.028)
        elif kind=='arc':
            for i in range(3):
                with moved(ry=i*120):
                    panel([(.03,.5),(.54,.48),(.96,.12),(.97,.58),(.65,.94),(.29,.98)],.092,y+.114,'trim',.032)
        else:
            panel(diamond(0,0,1.1,.78),.11,y+.095,'trim',.04)
            panel(diamond(0,0,.79,.48),.095,y+.15,'body',.026)
        if kind in ('wing','star','rose'):
            for side in (1,-1):
                with moved(sx=side):
                    for j in range(3):
                        dz=.34-.41*j
                        panel([(.80,dz+.26),(1.56-j*.13,dz+.3),(2.31-j*.34,dz+.62),(1.54-j*.13,dz+.025),(.81,dz)],.072,y+.084,'trim' if j!=1 else 'accent',.019)
        if kind not in ('bolt','star'):gem(0,0,y+.185,.33,m,sides=6)

def motif(x,z,w,h,y,style=None):
    """A bounded plaque that lies on both broad planes of a housing."""
    f=style or finish()
    with moved(x,0,z,sx=w/10,sz=h/3):
        if f in NATURAL:
            mark([(-4.57,.74),(-3.95,.74),(-3.51,.32),(-1.86,.32)],.119,y,'steel',.044)
            for j in range(5):panels(-4.4+j*.49,-.41,.17,.53,.06,y,'steel',.013,angle=-21)
            return
        if f in ('marine','forest','python','worn','rust','sand'):
            g=random.Random(f+str(x))
            for j in range(18):
                dx=g.uniform(-4.12,4.12);dz=g.uniform(-.99,.99);r=g.uniform(.27,.915)
                points=[(dx-r,dz),(dx-.35*r,dz+r*.43),(dx+r*.25,dz+r*.26),(dx+r*.81,dz+.19*r),
                        (dx+r*.44,dz-.47*r),(dx-.71*r,dz-.29*r)]
                panel(points,.045,y+.012+.005*j,g.choice(['furn','plate','black','trim' if j%7==0 else 'grip']),.008)
            return
        if f in ('gold','silver','moon','trophy','glory','banner','festive','halo','lunar','sun','floral','candy','wonder','lilac'):
            for yy in (-1,1):
                with moved(sz=yy):
                    mark([(-4.82,.49),(-4.22,1.09),(-1.9,1.09),(-1.30,.91)],.109,y+.03,'trim')
                    mark([(1.47,.94),(2.23,1.13),(4.44,1.13),(4.79,.66)],.108,y+.03,'trim')
            for u in (-3.94,3.94):
                panel(diamond(u,0,.46,.71),.07,y+.052,'accent',.024)
                panel(diamond(u,0,.24,.4),.07,y+.086,'trim',.021)
            insignia(0,0,y,.96,'rose' if f in ('floral','candy','lilac','wonder') else 'star' if f in ('banner','trophy','festive') else 'wing')
            return
        if f in ('prism','beam','aqua','tide','gale','resolve','spirit','road','pluto','ice','sirius','star','eclipse','nova','gate','storm','pupil','ocean'):
            mark([(-4.82,-.71),(-2.14,-.71),(-1.05,.48),(.98,.48),(2.57,-.64),(4.49,-.64)],.24,y+.02,'accent')
            mark([(-4.58,.91),(-2.25,.91),(-1.72,.33)],.122,y+.049,'trim')
            for i in range(4):
                panels(2.08+i*.665,.59,.3,.79,.08,y+.035,'light' if i==1 else 'trim',.013,.035,-25)
            gem(.1,-.02,y+.043,.854,'light' if flag('fin') or flag('core') else 'accent',sides=8)
            return
        for i in range(3):
            with moved(-4.6+i*2.8,0,.15*((i%2)-.5)):
                panel([(0,-.84),(1.45,-.63),(1.1,.04),(3.34,1.28),(2.65,.11),(3.15,.15),(1.64,-1.14),(.76,-.92)],.081,y+.03+i*.023,'accent' if i%2==0 else 'trim',.022)
                mark([(1,-.75),(1.98,-.49),(2.49,.11)],.108,y+.1+i*.024,'body')

def fins(x,z,w,h,y,n=3,top=1):
    """Tapered overlapping vanes in our own art direction."""
    with moved(x,0,z,sx=w/16,sz=top*h/5):
        for j in range(n):
            with moved(x=j*10/max(n-1,1),sz=1-.09*j):
                yy=y+.12*(n-j)
                panel([(-2.18,-1.34),(1.52,-1.53),(4.2,.17),(1.92,.33),(-1.15,2.13),(-5,4.97),(-3.66,1.42),(-4.81,1.57)],.32,yy,'plate',.086,'trim')
                panel([(-1.9,-1.02),(1.4,-1.24),(2.41,-.39),(-.92,.36),(-3.9,3.39),(-2.93,1.12)],.082,yy+.18,'body',.031)
                mark([(-3.04,2.15),(-1.04,.04),(1.1,-.67)],.24,yy+.24,'light')
                gem(.42,-.17,yy+.16,.44,'accent',sides=5)

def reactor(x,z,y,r):
    part('辉光饰件')
    for side in (-1,1):
        cy(x,z,(y-.42)*side,(y+.24)*side,r,'metal',16,.13,sm=False)
        cy(x,z,(y+.16)*side,(y+.36)*side,r*.9,'trim',16,.052)
        cy(x,z,(y+.31)*side,(y+.48)*side,r*.778,'well',20,.058)
        ring((x,(y+.51)*side,z),Y,r*.616,.08*r,'light',28,7)
        for j in range(6):
            with moved(x,0,z,ry=j*60):
                box(0,r*.842,r*.218,r*.415,.22,'body',side*(y+.51),.05,.062,angle=19)
    gem(x,z,y+.51,.50*r,'light','plate')

