"""Common sculpted surface details. XZ projections, transverse widths in Y."""
from geometry import *

def grip(x=0,z=.6,s=1,style='rib',m='furn',slope=3.6):
    part('握把')
    with moved(x,0,z,s=s):
        p=[(-2.6,1),(2.65,.75),(2.0,-1),(2.12,-3),(2.35-slope,-11.7),
           (2.1-slope,-12.6),(-2.52-slope,-12.6),(-3.05-slope,-11.85),
           (-2.12,-3.4),(-1.96,-1.74),(-3.45,-.68)]
        slab(p,3.15,m,b=.48)
        box(-slope-.2,-12.24,5.42,.92,3.21,'rubber',b=.2,cut=.33)
        panel([(-1.60,-2.9),(1.38,-2.7),(1.66-slope,-11.2),(-1.89-slope,-11.2)],.18,1.54,'grip' if m!='wood' and finish() not in ('wood','walnut') else m,.07)
        if style in ('rib','cut','check'):
            for i in range(8):
                t=i/7;dx=-.72-t*(slope-.78)
                panels(dx,-4.44-i*.82,2.54,.20,.102,1.676,'rubber',.035,.09,8 if style=='cut' else -4)
                if style=='check':
                    for j in (-.92,0,.92):panels(dx+j,-4.44-i*.82,.18,.31,.12,1.69,'plate',.03,0,-32)
        if style=='board':
            mark([(-.8,-3.8),(-slope+1.1,-9.9),(-slope-1,-9.9)],.22,1.66,'trim',.09)
        screws([(-.36,-3.42),(-slope,-10.72)],1.69,.28)

def guard(x=0,z=0,s=1,wide=1,square=False):
    part('扳机护圈')
    with moved(x,0,z,s=s,sx=wide):
        line=[(1,.36),(1.43,-3.3),(2.10,-3.99),(6.89,-3.99),(7.46,-3.4),(7.46,.53)]
        if not square:line=[(1.48,.35),(1.53,-2.85),(2.27,-3.66),(3.09,-3.95),(5.36,-3.95),(6.69,-3.68),(7.45,-2.31),(7.45,.45)]
        for a,b in zip(line,line[1:]):blade_line(a,b,.48,1.42,'metal',0,.065)
        slab([(3.12,.68),(4.64,.45),(4.15,-.37),(3.68,-1.3),(3.57,-2.02),(3.96,-2.64),(4.70,-2.93),(4.28,-3.14),(3.61,-2.96),(2.98,-2.33),(2.8,-1.7),(3.1,-.67)],.9,'steel',b=.12)

def boxmag(x=12,z=.5,w=6.35,l=15,d=3.05,sweep=2.1,lean=0,m='plate',grooves=3,style='classic'):
    part('弹匣')
    with moved(x,0,z,ry=lean):
        def path(t,u=0):
            return (u*w+sweep*t*t,-l*t+u*sweep*t*.85)
        def strip(t1,t2,lo,hi,num=5):
            # A straight edge only needs its endpoints. Redundant collinear
            # vertices can produce zero-area triangles in glTF tessellation.
            if abs(sweep)<1e-7:num=1
            return [path(t1+(t2-t1)*j/num,lo) for j in range(num+1)]+[path(t1+(t2-t1)*j/num,hi) for j in range(num,-1,-1)]
        slab(strip(-.12,1,-.5,.5),d,m,b=.18)
        for a,b,ma in [(.03,.115,'metal'),(.92,.987,'body'),(.975,1.03,'rubber')]:
            slab(strip(a,b,-.525,.525,1),d+.19,ma,b=.1)
        for j in range(grooves):
            t=(j-(grooves-1)/2)*.72/max(1,grooves-1)
            panel(strip(.18,.87,t-.035,t+.035,5),.105,d*.5,'metal' if m!='metal' else 'black',.031)
        if style=='mod':
            for j in range(4):
                t1=.20+j*.202
                panel(strip(t1,t1+.027,-.45,.45,1),.135,d*.5+.018,'body',.031)
        if style=='tape':
            slab(strip(.54,.71,-.525,.525,2),d+.2,'accent',b=.08)
            mark([path(.60,-.4),path(.60,.4)],.13,d*.5+.115,'trim',.04)
        if flag('fin') or flag('crest') or finish() in ('gold','silver','spirit','trophy','ember','ice','resolve','sun','prism','aqua'):
            panel(strip(.731,.801,-.485,.487,1),.105,d*.5+.048,'trim',.027)
            panel(strip(.677,.706,-.45,.45,1),.091,d*.5+.054,'accent',.02)
        for t in (.22,.42,.65):
            a,b=path(t,.418)
            cy(a,b,-d*.5-.061,-d*.5+.005,.093,'well',8,0)

def drum(x,z,r=6,d=7,m='plate',axis='y'):
    part('弹鼓')
    with moved(x,0,z,rz=90 if axis=='x' else 0):
        cy(0,0,-d/2,d/2,r,m,32,.27)
        for side in (-1,1):
            a=d/2*side
            cy(0,0,a-.24*side,a+.29*side,r*1.015,'metal',32,.12)
            cy(0,0,a+.24*side,a+.46*side,r*.91,m,32,.13)
            ring((0,a+.466*side,0),Y,r*.73,r*.026,'trim',32,6)
            cy(0,0,a+.4*side,a+.74*side,r*.34,'body',20,.18)
            cy(0,0,a+.64*side,a+.81*side,r*.19,'trim',8,.06,sm=False)
            cy(0,0,a+.79*side,a+.83*side,r*.094,'well',8,0,sm=False)
            for i in range(10):
                theta=i*tau/10
                box(r*.53*cos(theta),r*.53*sin(theta),r*.26,r*.105,.13,'furn',a+.5*side,b=.04,cut=.16,angle=i*36)
        screws(regular(0,0,r*.839,6),d/2+.47,min(.2,r*.039))

def butt(x,z,kind='ar',length=30,m='furn',height=1):
    part('枪托')
    with moved(x,0,z,sx=length/30,sz=height):
        if kind in ('solid','classic','hunt','fixed'):
            p=[(-.3,1.95),(-18,2.32),(-28,2.2),(-29.55,1.6),(-29.8,-9),(-28.5,-9.9),
               (-6,-2.7),(-3.1,-2.32),(1.4,-2.2),(1.3,1.7)]
            if kind=='classic':
                p=[(.7,2),(-5.15,1.56),(-9,.04),(-12,1.08),(-27.8,.15),(-29.2,-.48),(-30,-9.6),(-28.2,-10.27),(-8.8,-4.6),(-4.2,-3.3),(.73,-3.1)]
            if kind=='hunt':
                p=[(1.7,2.35),(-4.5,2.26),(-11.16,-.2),(-14.5,.85),(-28,.44),(-29.4,-.41),(-30,-9.82),(-27.7,-10.44),(-11.9,-5.59),(-9.3,-5.54),(-6.35,-7.36),(-2.36,-7.01),(-3.62,-4.56),(-3.1,-3.32),(.8,-2.44)]
            slab(p,4.46,m,b=.49)
            if kind=='fixed':
                panel([(-27.6,.99),(-4.36,.9),(-9,-2.28),(-26.8,-7.7)],.19,2.23,'plate',.07)
            if kind in ('classic','hunt'):
                panel([(-26.6,-.85),(-15.11,-.33),(-12.7,-1.41),(-15.4,-2.7),(-26,-4.2)],.135,2.20,m,.056)
            box(-29.33,-5.03 if kind!='solid' and kind!='fixed' else -3.87,1.43,10.55,4.53,'rubber',b=.29,cut=.39,angle=-4)
            screws([(-26.78,-6.3),(-3.43,-1.06)],2.285,.29)
            box(-1.65,-.32,.83,5.02,4.56,'body',b=.16,cut=.37)
            return
        if kind in ('wire','frame','tri','thin'):
            box(-.98,-.3,2.8,5.6,4.4,'body',b=.32,cut=.46)
            cz(-2,-3.19,2.32,1.22,'metal')
            for side in (-1,1):
                yy=side*(1.12 if kind=='wire' else .83)
                rod((-2,yy,1),(-28.3,yy,1),.57 if kind=='wire' else .91,m)
                rod((-2,yy,-1.27),(-28.6,yy,-6.7 if kind!='thin' else 0),.52 if kind=='wire' else .89,m)
            box(-28.99,-3.49,1.54,10.57,3.79,'rubber',b=.34,cut=.54,angle=-3)
            if kind in ('frame','tri'):
                box(-17,1.49,17,2.09,3.85,m,b=.32,cut=.39)
                box(-25,-1.96,1.4,8.1,2.17,m,b=.18,cut=.34,angle=-34)
                boxes=[(-2.1,-1.2),(-28.95,.46),(-28.98,-7.11)]
                screws(boxes,1.92,.27)
            return
        # Telescoping and precision stocks.
        cx(-27,.7,0,1.57,'metal')
        cx(-3,0,0,1.82,'black')
        for i in range(3):cx(-2.5+.76*i,-2.25+.76*i,0,1.89,'steel' if i==0 else 'metal')
        if kind in ('ar','crane','compact'):
            slab([(-29.44,1.44),(-27.65,2.05),(-9.07,2.05),(-8.02,.91),(-8.84,-1.92),(-13.25,-2.85),(-25.73,-2.85),(-28.51,-3.24)],4.24,m,b=.39)
            slab([(-29,1),(-25.3,-1.37),(-25.35,-7.21),(-27.85,-9.67),(-29,-9.51)],3.43,m,b=.28)
            slab([(-26.45,-8.46),(-11.49,-1.74),(-9.3,-2.51),(-26.39,-10.22)],2.45,m,b=.19)
            slab([(-20,-1.77),(-13.19,-2.12),(-14.81,-4.01),(-20.68,-5.5)],2.92,'grip',b=.28)
            if kind=='crane':
                for s in (-1,1):cx(-28,-11,.46,1.09,'plate',s*2,14,.19)
            panels(-19.42,.23,14.87,1.53,.20,2.13,'grip' if kind!='crane' else 'plate',.07,.27)
            vents(-24.9,.19,7,1.72,.29,1.03,2.26,'well',-24)
            screws([(-27.4,.14),(-10.03,.11)],2.14,.28)
        elif kind=='adjust':
            box(-22,-.8,13.74,5.36,4.42,m,b=.35,cut=.9)
            for z2 in (-4.75,1.24):cx(-28.15,-21.7,z2,.6,'steel')
            for x2 in (-24.7,-14.2):cz(x2,.17,3.1,.54,'steel')
            box(-18.4,3.04,18.35,2.51,4.71,m,b=.44,cut=.83)
            box(-22.6,-5.44,2.79,4.06,3.5,'body',b=.29,cut=.5)
            cz(-22.78,-10,-6,.82,'metal')
            cz(-22.78,-10.17,-9.5,1.35,'rubber')
            screws([(-16.4,.0),(-20.1,-1),(-24.76,-2.59)],2.26,.43)
            box(-27.59,-4.39,2.41,10.31,4.18,m,b=.21,cut=.79)
        else:
            slab([(-29.24,2.15),(-25.24,2.92),(-5,2.73),(-2.22,1.37),(.71,1.65),(.41,-2.13),
                  (-3.6,-2.59),(-8.42,-4),(-16.94,-4.17),(-26.79,-9.32),(-29.1,-9.41)],4.7,m,b=.53)
            box(-18.3,2.62,17.24,2.03,4.93,'plate',b=.27,cut=.69)
            panel([(-26,1.05),(-7.24,.98),(-8.9,-2.4),(-17,-2.34),(-25.17,-6.78)],.16,2.33,'body',.067)
            vents(-15.7,-.48,5,1.33,.47,1.68,2.44,'grip',-26)
            screws([(-26.72,-.8),(-4,-.13)],2.37,.34)
            box(-2.56,-.18,1.42,6.18,5.07,'metal',b=.19,cut=.34)
        box(-29.22,-3.99,1.84,11.97,4.49,'rubber',b=.37,cut=.6,angle=-3)
        for i in range(7):box(-29.97-i*.049,.62-i*1.46,.52,.54,4.21,'grip',b=.093,cut=.11)
        for s in (-1,1):cy(-6,0,1.32*s,1.58*s,.42,'well',10,0)

def rail(a,b,z,d=2.55,step=1.32,h=.61,m='metal',inv=False):
    c=1 if not inv else -1
    count=max(1,round((b-a)/step))
    box((a+b)/2,z,(b-a),h*.77,d*.82,m,b=.065,cut=.13)
    for i in range(count):
        box(a+(i+.5)*(b-a)/count,z+c*h*.59,(b-a)/count*.65,h*.71,d,m,b=.071,cut=.085)

def muzzle(x,z,length=5,r=1.15,kind='slot',m='metal'):
    part('枪口外罩')
    with moved(x,0,z):
        if kind=='can':
            r=max(1.69,r)
            lathe((0,0,0),X,[(-.9,r*.6),(-.29,r*.76),(.1,r*.97),(.25,r),(length-.34,r),(length,r*.88)],m,28)
            for j in (.78,1.45,length-1.4,length-.88):cx(j,j+.19,0,r+.037,'black',n=24,be=.036)
            cx(2.36,3.07,0,r+.05,'trim')
            for i in range(8):
                with moved(rx=45*i):box(length*.57,0,length*.45,.28,.06,'black',r,b=.02,cut=.13)
        elif kind=='brake':
            box(length*.44,0,length*1.09,4.87,6.21,m,b=.32,cut=.4)
            for i in range(3):
                k=length*(.12+.28*i)
                panels(k,0,length*.162,3.26,.17,3.07,'well',.045,.25,-12)
                panels(k-.38,0,.18,3.15,.088,3.16,'steel',.03,.08,-12)
            cx(length-.2,length+.29,0,1.69,'black')
        elif kind=='salvo':
            box(length*.5,-1.2,length,5.34,4.85,m,b=.41,cut=.52)
            panels(length*.5,-1.14,length*.86,3.86,.16,2.43,'grip',.05,.39)
            vents(length*.18,-1.37,6,length*.13,.52,2.51,2.533,'black',-20,.11)
            cx(length-.13,length+.35,0,1.27,'metal')
        else:
            cx(-.4,length,0,r,m,n=20,be=.14)
            cx(-.11,.87,0,1.12*r,'black')
            cx(length-.63,length-.36,0,r+.04,'steel' if flag('fin') else 'plate')
            if length>=2:
                for i in range(6):
                    with moved(rx=i*60):box((length+.65)/2,0,length*.45,.43,.087,'well',r,b=.03,cut=.17)
        # Deliberately capped: recessed-looking paint only.
        cx(length-.05,length+.39 if kind in ('brake','salvo') else length+.09,0,r*.73,'black',n=20,be=.035)
        cx(length+.37 if kind in ('brake','salvo') else length+.08,length+.406 if kind in ('brake','salvo') else length+.106,0,r*.56,'well',n=20,be=.008)

def spike(x,z,kind=0,s=1):
    part('刃饰')
    with moved(x,0,z,s=s):
        box(-3.51,.23,7.6,1.72,1.94,'grip',b=.24,cut=.57)
        for j in range(5):box(-5.89+j,.17,.42,1.87,2.06,'black',b=.11,cut=.12)
        box(-6.36,1.31,1.33,3.4,1.78,'metal',b=.14,cut=.32)
        box(.16,.72,.88,4.67,2.01,'body',b=.15,cut=.3)
        if kind:
            slab([(.42,1.07),(4.21,1.16),(5.26,.56),(12.3,.77),(16.7,1.78),(13.41,-1.28),(9.7,-1.95),(.15,-1.28)],.84,'trim',b=.2)
            panel([(.4,.68),(3.9,.71),(5.01,.14),(13.06,.24),(10.68,-.63),(1.07,-.8)],.096,.43,'body',.031)
            mark([(2,-.46),(9,-.31),(12,.05)],.15,.5,'light')
        else:
            slab([(.44,.77),(9.44,.77),(14.14,.39),(11.26,-.56),(8.15,-1.1),(1.16,-1.13),(.41,-.38)],.59,'steel',b=.065)
            panel([(.77,-.31),(9.3,-.31),(13.8,.34),(10.3,-.75),(7.94,-1.06),(1.2,-1.07)],.05,.299,'edge',.016)
            mark([(1.6,.19),(8.97,.26)],.19,.312,'metal')
        screws([(-6.12,.32),(-.87,.31)],1.03,.21)

def sight(x,z,r=.92,tall=3,m='metal',hood=True):
    part('机械瞄具')
    with moved(x,0,z):
        slab([(-1.44,-.26),(1.05,-.26),(.59,tall-.37),(-.55,tall-.37)],1.94,m,b=.13)
        box(0,tall-.4,1.55,.37,2.21,'black',b=.06,cut=.13)
        cz(0,tall-.46,tall+.53,.14,'steel',n=8,be=.019)
        if hood:ring((0,0,tall+.23),X,r,.237,m,20,8)
        else:
            for s in (-1,1):box(0,tall,.96,2.02,.35,m,s*.94,.084,.24)
        screws([(-.22,.55)],.96,.265)

def scope(x,z,s=1,model='long',m='plate'):
    part('光学瞄具')
    with moved(x,0,z,s=s):
        if model in ('dot','holo'):
            box(0,.42,8.23,1.21,3.47,'black',b=.21,cut=.34)
            box(.07,1.18,6.9,.83,3.73,m,b=.19,cut=.25)
            slab([(-3.25,1.45),(.8,1.44),(2.95,5.57),(1.94,5.93),(-.64,2.59),(-3.09,2.48)],3.38,m,b=.22)
            for side in (-1,1):
                box(.12,3.86,3.5,2.97,.37,m,side*1.91,.12,.37,13)
                cy(-.33,3.45,1.9*side,2.38*side,.79,'black',16,.13)
                cy(-.33,3.45,2.36*side,2.47*side,.48,'trim',16,.03)
                screws([(-2.75,.68),(2.85,.61)],1.80,.25)
            box(1.26,5.38,2.75,.72,4.36,'metal',b=.17,cut=.28,angle=9)
            box(1.43,3.84,.35,2.6,3.52,'lens',b=.08,angle=-21)
            panels(-2,1.43,.91,.33,.09,1.86,'light',.029,.11)
            return
        long=model=='long'
        if not long:
            box(0,.51,10.02,1.11,3.59,'black',b=.12,cut=.21)
            slab([(-4.68,.67),(4.21,.68),(2.36,3.34),(-3.3,3.54)],3.15,'metal',b=.22)
            lathe((0,0,4.25),X,[(-6.8,1.32),(-6.51,1.81),(-3.54,1.81),(-3.19,2.16),(3.61,2.16),(5.17,2.53),(6.16,2.53),(6.49,2.23)],m,24)
            for a in (-6,-3.1,3.56,5.59):cx(a,a+.41,4.25,2.2 if a<5 else 2.59,'black')
            cz(0,5.9,7.21,1.18,'black')
            cy(-.26,4.21,-2.5,2.5,1.18,'body')
            cx(6.43,6.59,4.25,1.98,'lens')
            cx(-6.92,-6.68,4.25,1.19,'lens')
            ring((6.60,0,4.25),X,1.84,.085,'accent')
            screws([(-3.61,.57),(3.61,.57)],1.78,.305)
            return
        for a in (-5.35,4.02):
            box(a,.56,3.28,1.47,4.41,'black',b=.18,cut=.3)
            box(a,1.74,2.68,1.77,2.93,'metal',b=.27,cut=.27)
            cx(a-1.16,a+1.16,4.45,2.24,'metal')
            box(a,4.36,2.44,.66,5.02,'black',b=.09,cut=.21)
            screws([(a,.62)],2.24,.45)
            screws([(a,4.4)],2.51,.25)
        profile=[(-14.66,2.02),(-14.3,2.27),(-13.3,2.27),(-13.1,2.45),(-10.14,2.45),(-8.14,1.69),
                 (6.5,1.69),(12.44,3.04),(16.22,3.04),(16.51,2.85)]
        lathe((0,0,4.45),X,profile,m,28)
        for a,b,r,v in [(-14.47,-13.44,2.43,'rubber'),(-13.1,-12.59,2.54,'trim'),(-10.37,-9.32,2.48,'black'),
                         (-8.85,-8.36,2.1,'body'),(12.42,12.83,3.13,'trim'),(15.08,16.39,3.16,'rubber')]:
            cx(a,b,4.45,r,v,n=28)
        for a,l,r in [(-14.32,.73,2.45),(-10.35,1,2.48),(15.1,1.11,3.16)]:
            for j in range(20):
                with moved(0,0,4.45,rx=j*18):box(a+l/2,0,l,.17,.13,'metal',r,b=.027)
        cx(-14.75,-14.56,4.45,1.92,'black')
        cx(-14.78,-14.74,4.45,1.59,'lens',be=.009)
        cx(16.49,16.6,4.45,2.62,'black')
        cx(16.58,16.67,4.45,2.35,'lens',be=.016)
        ring((16.65,0,4.45),X,2.33,.067,'accent',28,6)
        box(-.47,4.45,4.01,3.77,3.77,'metal',b=.28,cut=.58)
        for axis in (0,90,-90):
            with moved(-.41,0,4.45,rx=axis):
                cz(0,1.43,2.77,1.38,'black')
                cz(0,2.21,2.53,1.51,'trim')
                cz(0,2.61,3.58,1.64,'metal',n=20,sm=False)
                cz(0,3.44,3.69,1.19,'grip')
                for i in range(10):
                    with moved(rz=i*36):box(0,3.12,.16,.37,.11,'steel',1.615,b=.028)
        mark([(8.32,4.6),(11.52,4.6)],.16,1.95,'trim')

def bipod(x,z,s=1,open_leg=False):
    part('折叠支架')
    with moved(x,0,z,s=s):
        box(0,0,3.47,2.2,4.95,'metal',b=.2,cut=.62)
        for side in (-1,1):
            pos=A((0,2.48*side,-.35))
            delta=A((3.85,6.28*side,-14.59)) if open_leg else A((14.74,.34*side,-2.5))
            cy(0,-.35,2.05*side,3.4*side,1.03,'black')
            cy(0,-.35,3.33*side,3.54*side,.54,'steel')
            for a,b,r,mat in [(0,.70,.62,'metal'),(.65,.83,.7,'black'),(.80,1,.49,'steel'),(.94,1.07,.91,'grip')]:
                rod(pos+delta*a,pos+delta*b,r,mat)
            for i in range(4):rod(pos+delta*(.5+.042*i),pos+delta*(.515+.042*i),.68,'steel',12,.03)

