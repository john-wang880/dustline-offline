"""Abstract engraved motifs, custom emblems and sculpted trim."""
from hardware import *
import random

NATURAL={'iron','graphite','charcoal','carbon','wood','walnut','nickel','sand','olive','brass'}
POLISHED={'gold','silver','moon','trophy','glory','lunar','halo'}
def gem(x,z,y,r=1,m='light',setting='trim',sides=6,paired=True):
    for side in ((-1,1) if paired else (-1,)):
        cy(x,z,(y-min(.41,r*.44))*side,(y+.12)*side,r,setting,sides,.052,sm=False)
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
                panels(-.18,-.47,2.39,1.41,1.34,yy-.71,'plate',.23,.39)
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

def seal(x,z,y,r=.85):
    """Inset miniature serial for the library, drawn as actual shallow relief."""
    import geometry as geom
    text=geom.state.row['id']
    segments={'0':'abcdef','1':'bc','2':'abged','3':'abcdg','4':'fgbc','5':'afgcd','6':'afedcg','7':'abc',
              '8':'abcdefg','9':'abfgdc','A':'abcefg','B':'cdefg','C':'adef','D':'bcdeg','E':'adefg','F':'aefg','G':'acdef','H':'bcefg'}
    lines={'a':((0,1),(.58,1)),'b':((.6,.98),(.6,.52)),'c':((.6,.49),(.6,0)),'d':((0,0),(.58,0)),'e':((0,.48),(0,.02)),'f':((0,.98),(0,.51)),'g':((0,.5),(.58,.5))}
    with moved(x,-y,z,sx=r,sz=r):
        box(0,0,4.85,1.69,.32,'black',.1215,.024,.18)
        for j,c in enumerate(text[:4]):
            with moved(-1.77+.97*j,-.049,-.53):
                for sign in segments[c]:
                    a,b=lines[sign]
                    blade_line(a,b,.095,.027,'trim',edge=.007)
        for xx in (-2.15,2.15):cy(xx,0,-.072,.001,.089,'steel',8,.01)

def sun_charm(x,z,y):
    part('流苏坠饰')
    with moved(x,-y,z):
        cy(0,0,-.42,.63,.52,'trim',12,.065)
        for i in range(4):
            ring((.22*i,-.51,-.56-.67*i),Y if i%2==0 else X,.429,.108,'trim',14,6)
        with moved(.81,-.43,-3.91):
            cy(0,0,-.28,.28,1.34,'trim',18,.13)
            cy(0,0,-.36,.36,1.055,'body',16,.06)
            gem(0,0,.36,.84,'light','trim',8)
            for i in range(8):
                with moved(ry=i*45):slab([(-.22,1.21),(.22,1.21),(0,1.97 if i%2 else 1.74)],.31,'trim',b=.07)
            cz(0,-2.45,-1.64,.44,'trim')
            for j in range(5):
                rod(((j-2)*.13,0,-2.38),(.39*(j-2)+.46,.04,-4.92+.31*(j%2)),.13,'red',10,.05,r2=.19)

def armory_trim(row):
    """Extra identities for limited editions. Never inferred as historical attachments."""
    family=row['shape']
    f=row['finish']
    part('铭牌')
    if family in ('ak','type56','rpk','an94','q03','galil','ak12'):
        seal(12.31,2.55,2.22,.863)
        if f in ('spirit','trophy','glory','drake','ember','silver','gold','floral','resolve','worn'):
            part('护木嵌饰')
            for i in range(3):
                panels(22.67+4.04*i,3.62,2.89,.29,.08,2.433,'trim',.028,.12)
            panel([(-33.58,3.64),(-30.51,3.47),(-31.13,-4.32),(-34.16,-5.01)],.26,2.216,'body',.083)
            mark([(-32.76,3.27),(-33.44,-4.36)],.21,2.367,'trim')
            if f=='worn':
                for i in range(4):panels(-23.4+1.59*i,.85,1.48,6.26,.25,2.34,'cloth',.07,.15,-11+i*3)
        if f=='floral':
            part('花簇')
            for i in range(5):insignia(-28.3+3.05*i,1.39-1.25*cos(i*1.5),2.27,.59+.35*(i%2),'rose')
        if f=='drake':
            part('尾部叠甲')
            fins(-25.11,4.86,16.88,4.28,2.39,3)
            for k in range(3):
                with moved(13.01+k*.51,0,-3.92-k*2.22,ry=-9):
                    panel([(-4.56,.72),(-2.75,1.38),(2.89,1.26),(4.4,3.13),(3.76,-.35),(-3.3,-.91)],.27,1.9,'body',.079,'trim')
                    mark([(-2.1,-.48),(3.0,-.02),(3.9,1.04)],.21,2.08,'light')
            part('前端叠甲')
            panel([(38.12,3.39),(41.08,7.63),(45.84,7.65),(48.13,9.3),(47.57,5.27),(49.29,3.97),(46.67,3.19)],.97,1.38,'plate',.17,'trim')
            mark([(39.3,4.1),(42,6.13),(45.3,6.19),(47.4,7.63)],.29,1.91,'light')
        if f=='sun':sun_charm(-4,3.15,2.66)
    elif family in ('m4','ar15','m4a4','hk416','ad16','energy'):
        seal(1.06,5.65,2.75 if flag('fin') else 2.15,.79)
        if f in ('ice','halo'):
            part('前端护罩')
            for side in (-1,1):
                with moved(0,side*1.21,0):
                    slab([(43.11,3.07),(45.29,8.21),(47.19,9.43),(47.51,7.41),(50.37,8.37),(49.95,6.17),(52.18,3.92),(49.31,3.19)],.72,'body',b=.11,rim='trim')
            mark([(44.31,3.79),(46.38,6.37),(48.56,5.48),(50.31,4.53)],.29,1.599,'light')
            if f=='ice':
                with moved(56.03,0,5.49):
                    for j in range(6):
                        with moved(rx=j*60):
                            slab([(-2.22,-.4),(4.19,-.51),(7.42,.47),(1.46,.62)],.34,'body',1.83,.09,'trim')
                            box(1.34,.04,5.61,.13,.13,'light',2.03,.027)
            if f=='halo':
                part('尾部护板')
                panel([(-33.11,7.28),(-19.53,7.28),(-13.4,5.09),(-22.56,3.85),(-31.37,-2.71)],.38,2.71,'body',.10,'trim')
                mark([(-32.46,1.51),(-27.62,5.41),(-18.44,5.45)],.26,2.97,'trim')
                gem(-28.57,4.17,3.18,1.44,'light',sides=8)
    elif family in ('scar','m14','sg551','fal','xm8'):
        if family=='m14':
            seal(.73,5.44,2.31,.83)
            if f=='sun':sun_charm(1.69,3.44,2.76)
        elif family=='scar':seal(.18,4.71,2.48,.7)
        else:seal(3.59,3.56,2.41 if family=='sg551' or family=='fal' else 2.55,.68)
    elif family in ('q95','q97','q88','aug','auga3','famas','tavor','fn2k','ots','caseless','g11'):
        deep=2.72 if family in ('fn2k','caseless','tavor') else 2.42
        if family!='g11':seal(-19.69,2.27,deep+.04,.77)
        if f in ('gold','silver','flame','banner','tyrant','trophy','marine','candy'):
            part('侧板嵌饰')
            if family not in ('ots','fn2k'):
                panel([(-31.18,-2.36),(-28.24,-2.14),(-25.91,7.55),(-29.37,7.71)],.16,deep+.25,'plate',.051)
                mark([(-30.38,-1.82),(-27.89,7.09)],.21,deep+.369,'trim',.157)
                gem(-28.97,2.19,deep+.441,1.33,'accent','trim',6)
            if f=='candy':
                for j in range(5):
                    cx(21.6+j*2.67,22.69+j*2.67,5.32,2.443,'pink' if j%2 else 'white')


def league_medal(x,z,y,r=1):
    """Paired enamel disks with a raised coronet and split laurel sprigs."""
    part('联赛桂冠')
    with moved(x,0,z,sx=r,sz=r):
        for side in (-1,1):
            cy(0,0,(y-.62)*side,(y+.23)*side,1.91,'trim',16,.074,sm=False)
            cy(0,0,(y+.21)*side,(y+.32)*side,1.77,'plate',28,.046)
            cy(0,0,(y+.3)*side,(y+.37)*side,1.58,'body',26,.034)
            ring((0,(y+.33)*side,0),Y,1.69,.054,'accent',32,6)
        face=y+.424
        crest=[(-.97,.64),(-.41,.24),(0,1.14),(.41,.24),(.97,.64),
               (.69,-.38),(.21,-.57),(-.21,-.57),(-.69,-.38)]
        panel(crest,.122,face,'trim',.036,'accent')
        panels(0,-.73,1.29,.16,.1,face,'accent',.033,.075)
        gem(0,-.04,face+.081,.269,'light','metal',6)
        for side in (-1,1):
            with moved(sx=side):
                mark([(.09,-1.39),(1.05,-.93),(1.37,-.29),(1.41,.36)],.068,face,'trim')
                for i in range(5):
                    theta=(-62+i*22)*pi/180
                    with moved(x=1.36*cos(theta),z=1.36*sin(theta),ry=-theta*180/pi):
                        panel([(-.02,-.16),(-.12,.006),(-.089,.24),(.063,.071),(.082,-.08)],.084,face+.029,'accent' if i%2 else 'trim',.016)

