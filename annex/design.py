"""Original appendices. Draft in centimetre-like art units, X right, Z up.
The parent library supplies mesh drafting primitives, never completed models.
"""
from math import sin, cos, tau, pi, sqrt, copysign, radians
from random import Random
import geometry as g
from geometry import moved, rod, ring, orb, lathe, slab, box, cx, cy, cz, part, X, Y, Z, A

# sRGB, metallic, roughness, emission, opacity, surface
PAINT = {
    'Ink':       ('142235', .19, .45),
    'Carbon':    ('243657', .74, .31),
    'Nickel':    ('bdd5e2', .85, .22),
    'Teal':      ('087683', .62, .23),
    'Petrol':    ('143c57', .55, .32),
    'Copper':    ('eba657', .79, .27),
    'Gilt':      ('ffd48a', .72, .26),
    'Ice':       ('53d6ed', .20, .25, 1.6),
    'Blaze':     ('d4feff', .03, .25, 4.2),
    'SeaGlass':  ('2f9fce', .10, .24, .11, .13),
    'Coral':     ('ef4230', .49, .27),
    'Garnet':    ('803048', .50, .28),
    'Ember':     ('ff5925', .19, .27, 1.6),
    'Marigold':  ('ffb32a', .16, .33, 2.1),
    'Light':     ('ffefaa', .12, .24, 5.2),
    'Plum':      ('423255', .22, .29),
    'Indigo':    ('25203d', .31, .33),
    'Violet':    ('925293', .29, .28),
    'Pearl':     ('a6b5d8', .34, .26),
    'Jade':      ('66ceb0', .25, .33, .12, 1, 'stone'),
    'Chartreuse':('d8ff71', .04, .24, 1.85),
    'Lichen':    ('38af86', .15, .32),
    'Stone':     ('413959', .12, .65, 0, 1, 'stone'),
    'Silk':      ('cce4e3', .24, .35),
    'Pollen':    ('f6acff', .03, .31, 2.3),
    'Wool':      ('e9f3f5', 0, .74, 0, 1, 'cloth'),
    'Nordic':    ('216479', 0, .69, 0, 1, 'cloth'),
    'Spruce':    ('123d55', 0, .72, 0, 1, 'cloth'),
    'Linen':     ('eddba9', 0, .65, 0, 1, 'cloth'),
    'Red':       ('c53445', 0, .63, 0, 1, 'cloth'),
    'Warm':      ('f6654f', 0, .67, 0, 1, 'cloth'),
    'Saddle':    ('a65839', .06, .51, 0, 1, 'leather'),
    'Chocolate': ('573638', .06, .51, 0, 1, 'leather'),
    'Ivory':     ('fff4d5', .02, .38),
    'Fir':       ('135650', .02, .56, 0, 1, 'cloth'),
    'Auburn':    ('833b31', .01, .61, 0, 1, 'cloth'),
    'Ginger':    ('c06e36', .01, .57, 0, 1, 'cloth'),
    'Tea':       ('f8cb91', 0, .64, 0, 1, 'cloth'),
    'Celadon':   ('6fdfbc', .23, .27, .04, 1, 'stone'),
    'Wine':      ('851d32', .01, .52, 0, 1, 'leather'),
    'Silk':      ('c92f36', .05, .47, 0, 1, 'cloth'),
    'Button':    ('222032', .13, .20),
    'Rose':      ('fb9a80', 0, .63),
    'Amber':     ('ff8129', .04, .48),
}

def sweep(points, width, paint, depth=None, hint=Y, steps=8, loop=False):
    """Closed cross-section following a spatial centreline."""
    path = list(map(A, points))
    vertices, faces = [], []
    n = len(path)
    for i, p in enumerate(path):
        t = (path[(i+1)%n if loop else min(i+1,n-1)] -
             path[i-1 if loop else max(0,i-1)]).normalized()
        a = t.cross(A(hint)).normalized()
        if a.length < .01:a = t.cross(A(X)).normalized()
        b = t.cross(a)
        r = width[i] if isinstance(width,list) else width
        for j in range(steps):
            q = tau*j/steps
            vertices.append(p+a*(r*cos(q))+b*((depth or r)*sin(q)))
            if i==n-1 and not loop:continue
            u, v = i*steps, ((i+1)%n)*steps
            k = (j+1)%steps
            faces.append((u+j,u+k,v+k,v+j))
    if not loop:
        faces += [tuple(reversed(range(steps))), tuple(range(len(vertices)-steps,len(vertices)))]
    g.send(vertices,faces,paint,True)

def arc(r, z, angle, wide, line, paint, n=28):
    sweep([(r*cos(angle+wide*i/n),r*sin(angle+wide*i/n),z) for i in range(n+1)],
          line,paint,hint=Z)

def stitches(path, radius, paint='Linen', every=1):
    for a,b in zip(path[::every],path[1::every]):
        rod(A(a).lerp(A(b),.15),A(a).lerp(A(b),.85),radius,paint,6,0)

def rounded_path(cx,cz,width,height,r,y,k=5,straight=0):
    seq=[]
    for j,(x,z) in enumerate([(1,1),(-1,1),(-1,-1),(1,-1)]):
        for i in range(k+1):
            q = (j+i/k)*pi/2
            seq.append((cx+(width*.5-r)*x+r*cos(q),y,cz+(height*.5-r)*z+r*sin(q)))
    if straight:
        path=[]
        for a,b in zip(seq,seq[1:]+seq[:1]):
            path += [tuple(A(a).lerp(A(b),i/straight)) for i in range(straight)] if (A(a)-A(b)).length>2 else [a]
        return path
    return seq

def cushion(center,w,h,d,r,paint):
    x,y,z = center
    levels = [(1,d*.47),(.92,d*.34),(.70,d*.14),(.35,d*.025),(0,0)]
    rings=[]
    for side in [-1,1]:
        for amt,cut in (levels if side<0 else reversed(levels)):
            if side>0 and amt==0:continue
            # Keep the return seam convex even for a deep, narrow pocket.
            cut *= min(1.,(r-.18)/(d*.47))
            line = rounded_path(x,z,w-2*cut,h-2*cut,r-cut,y+side*d*.5*amt)
            rings.append(line)
    n=len(rings[0])
    f=[tuple(range(n)),tuple(reversed(range((len(rings)-1)*n,len(rings)*n)))]
    for a in range(len(rings)-1):
        for i in range(n):
            k=a*n+i
            p=a*n+(i+1)%n
            f.append((k,k+n,p+n,p))
    g.send([pt for line in rings for pt in line],f,paint,[False,False]+[True]*(len(f)-2))

def crystal(center, radius, height, paint):
    lathe(center,Z,[(-height,.07*radius),(0,radius),(height,.07*radius)],paint,6,False)

def snowflake(x,y,z,r,paint):
    with moved(x,y,z,s=r):
        for i in range(6):
            with moved(ry=i*60):
                rod((0,0,0),(0,0,1),.054,paint,6,0)
                for side in [-1,1]:
                    rod((0,0,.54),(.24*side,0,.76),.041,paint,5,0)
        orb(0,0,0,.16,.14,.16,paint,8,5)

def F020():
    part('帆布与侧袋')
    cushion((0,0,0),31,41,14,7.8,'Spruce')
    cushion((0,-3,1.8),30,36,10.5,7.4,'Nordic')
    for side in [-1,1]:
        with moved(sx=side):
            cushion((14.3,-.2,-6),6.3,18,7.2,3.1,'Nordic')
            box(15,-11,5.5,6,7.5,'Chocolate',-.2,.8,1)
            box(15,-.6,5.5,2.65,7.6,'Saddle',-.2,.37,.6)
            cy(15.5,-.7,-4.3,-3.7,.58,'Copper')
            for z in [-3.3,-5.2,-7.1]:
                box(14.38,z,3.6,.62,2.4,'Spruce',-2.75,.18,.1)
    part('滚边与拉链')
    edge=rounded_path(0,.9,29.3,37.4,7.2,-4.8,k=10,straight=15)
    sweep(edge,.36,'Chocolate',loop=True)
    stitches(edge+[edge[0]],.105,'Gilt')
    edge=rounded_path(0,0,30,40,7.7,1.5,k=14,straight=18)
    sweep(edge,.46,'Ink',loop=True)
    stitches(edge+[edge[0]],.21,'Copper')
    for sign in [-1,1]:
        with moved(sx=sign):
            box(15.15,7,1,2.35,1.8,'Gilt',1.45,.21,.22)
            ring((15.8,1,5.4),Y,1,.28,'Copper',16,6)
            box(16.1,3.3,1.5,3.9,1.18,'Saddle',.6,.27,.41,-9)
    part('背带及提手')
    for sign in [-1,1]:
        with moved(sx=sign):
            path=[(6,4,16),(6,8,17),(7,10,16),(7.5,12,11),(8.5,13.2,3),
                  (10,13,-4),(11.5,11,-10),(12,7,-13),(12,4,-15)]
            sweep(path,1.14,'Spruce',2.32,X,12)
            sweep([(x+1.85,y,z) for x,y,z in path],.75,'Saddle',.44,X)
            box(10.4,-5.2,5.4,3.4,2.7,'Chocolate',12.6,.28,.53,11)
            box(10.4,-5.2,4.9,1.03,3.1,'Copper',12.6,.24,.22,11)
            cushion((7,7,1),10.3,29.6,2.6,4.9,'Nordic')
    path=[(-6,0,18.3),(-5.8,.4,21.7),(-4,.5,23.5),(-2,.5,23.9),(2,.5,23.9),
          (4,.5,23.5),(5.8,.4,21.7),(6,0,18.3)]
    sweep(path,1,'Chocolate',1.44,Y,12)
    sweep([(x,y-.7,z+.4) for x,y,z in path],.54,'Saddle')
    part('下袋及皮底')
    cushion((0,-7.5,-4.8),25.2,25,4.9,6.3,'Saddle')
    cushion((0,-8.1,-4.8),24.5,24.4,4.6,6,'Spruce')
    arcpath=rounded_path(0,-4.8,23.3,23,6,-10.05,k=7,straight=10)
    sweep(arcpath,.24,'Linen',loop=True)
    cushion((0,-2.6,-16.3),28.8,8.2,10.5,4,'Chocolate')
    cushion((0,-6.8,-16.2),28.6,7.5,4.2,3.55,'Saddle')
    stitches([(-10+i,-8.94,-17.75) for i in range(21)],.085)
    part('翻盖与搭扣')
    cushion((0,-7.25,11.8),27,13,4.1,5.4,'Nordic')
    border=rounded_path(0,11.8,24.6,11,4.5,-9.12,k=8,straight=11)
    stitches(border+[border[0]],.095)
    for side in [-1,1]:
        with moved(sx=side):
            cushion((10.65,-9.3,7.4),3.15,13.6,1.1,1.24,'Saddle')
            sweep(rounded_path(10.65,6,3.8,4.7,.78,-10.12),.36,'Gilt',loop=True)
            box(10.65,6.3,1.12,4.8,.36,'Copper',-10.52,.12,.34)
            for z in [2,9.6,11.7]:cy(10.65,z,-10.3,-9.6,.38,'Chocolate',10)
            snowflake(8.15,-10.44,-12.1,1.36,'Linen')
    part('雪人绣贴')
    orb(0,-10,-6,8.7,3.6,8.32,'Wool',36,22)
    orb(0,-10.69,5.08,6.46,3.22,5.47,'Wool',36,22)
    for s in [-1,1]:
        orb(s*2.32,-13.64,5.4,.52,.44,.58,'Button')
        orb(s*2.32-.17,-14.04,5.58,.12,.11,.12,'Wool',8,5)
        orb(s*3.61,-13.24,4.17,.84,.28,.53,'Rose')
        orb(s*7.6,-11.3,-3.3,1.86,1.71,2.17,'Wool')
    for i in range(5):
        orb((i-2)*.82,-13.53,3.21+abs(i-2)**2*.118,.18,.21,.18,'Button',10,6)
    rod((0,-13.75,4.43),(.99,-16.78,4.01),.79,'Amber',18,.15,.12)
    for z,y in [(-4.8,-13.61),(-7.68,-13.55),(-10.56,-13)]:
        cy(0,z,y-.22,y+.31,.76,'Chocolate',18,.1)
        cy(0,z,y-.35,y,.43,'Gilt',14,.1)
    part('绒线帽')
    lathe((0,-10.59,8),Z,[(-.33,6.2),(.6,6.34),(1.9,6.05),(3,5.29),(4.2,4.02),(4.9,2),(5,1)],
          'Red',36,True,scale=(1,.54))
    for i in range(32):
        a=tau*i/32
        sweep([(cos(a)*r,-10.59+.54*sin(a)*r,8+z) for z,r in [(1,6.29),(1.86,6.1),(3,5.28),(4.2,4.1),(5,1.4)]],
              .14,'Warm',steps=6)
    for z,r,paint in [(8.14,.7,'Red'),(8.74,.68,'Red'),(9.04,.23,'Linen')]:
        ring((0,-10.59,z),Z,6.36,r,paint,42,10,(1,.52))
    orb(0,-10.46,14,2.33,2.19,2.08,'Wool')
    for i in range(9):
        a=tau*i/9
        orb(1.56*cos(a),-11.18,14+1.43*sin(a),.91,.82,.94,'Wool',12,8)
    part('围巾及刺绣')
    for z,r,p in [(1.65,1.03,'Red'),(.46,.9,'Warm'),(-.2,.73,'Red'),(.76,.19,'Linen')]:
        ring((0,-10.5,z),Z,6.15,r,p,42,10,(1,.55))
    with moved(-4,-13.2,.3,ry=15):
        box(0,-3.62,3.2,8.21,1.29,'Red',0,.5,.59)
        for z in [-5.72,-6.52]:
            box(0,z,3.26,.36,1.35,'Linen',0,.13,.15)
        for j in range(6):cz(-1.25+j*.5,-8.2-.52*(j%2),-7,.18,'Warm',0,7)
    snowflake(3.94,-13.43,-5.35,2.05,'Nordic')


def F020_fx():
    rng=Random(109)
    tracks={}
    for i in range(3):
        label='晶雪 · %d'%(i+1)
        part(label)
        for j in range(5):
            q=tau*(i+j*3)/15
            x=23*cos(q)
            z=25*sin(q)
            y=-5+rng.uniform(-6,5)
            snowflake(x,y,z,rng.uniform(.94,2.25),'Ice' if j%2 else 'Blaze')
            crystal((x+2.5,y-2,z+1.8),.23,.96,'Blaze')
        tracks[label]=((0,0,0),lambda u,i=i:((.8*sin(tau*u),0,2.25*sin(tau*u+i)),
            (0,9*cos(tau*u+i),0),.94+.08*sin(tau*u+i)))
    part('环形冰丝')
    for i in range(3):
        with moved(rx=4,ry=-15,rz=i*120):
            arc(22.4,-10,.08,1.3,.125,'Ice')
            arc(23,-8.7,.28,.89,.07,'Blaze')
    tracks['环形冰丝']=((0,0,0),lambda u:((0,0,-4*sin(tau*u)),(0,0,360*u),1))
    return tracks

# ----- Polar shield --------------------------------------------------------
def roof(a,b,r=31):
    return (r*cos(a)*cos(b),r*sin(a)*cos(b),4+r*sin(b))

def glass_cell(start, stop, bottom, top):
    # Solid slivers with rounded meridian and latitude edges.
    nx=6
    ny=5
    n=nx*ny
    vertices=[]
    for r in (31,30.89):
        for j in range(ny):
            for i in range(nx):
                vertices.append(roof(start+(stop-start)*i/(nx-1),bottom+(top-bottom)*j/(ny-1),r))
    faces=[]
    for i in range(nx-1):
        for j in range(ny-1):
            p=i+j*nx
            quad=(p,p+1,p+1+nx,p+nx)
            faces += [quad,tuple(q+n for q in reversed(quad))]
    rim=[*range(nx),*(nx*j+nx-1 for j in range(1,ny)),
         *range(n-2,n-nx-1,-1),*(nx*j for j in range(ny-2,0,-1))]
    for a,b in zip(rim,rim[1:]+rim[:1]):faces.append((a,a+n,b+n,b))
    g.send(vertices,faces,'SeaGlass',True)


def E049():
    part('浮环底座')
    lathe((0,0,0),Z,[(-2,16),(-1.5,20),(-.8,22),(.9,23),(2,23),(3,21),(3.2,18)],
          'Carbon',36,False,bands=['Gilt','Petrol','Carbon','Ice','Ink','Teal'])
    for i,(r,z,rad,p) in enumerate([(17,3.3,1.2,'Ink'),(21,2,.75,'Nickel'),(23,-.4,.3,'Gilt'),
                                     (24.4,1.4,.55,'Petrol'),(26,1.4,.34,'Ice'),
                                     (28,2,.68,'Copper'),(29.4,2.2,.28,'Teal'),(31,4,.41,'Ice')]):
        ring((0,0,z),Z,r,rad,p,72,9)
    part('扇形装甲')
    for j in range(12):
        with moved(rz=j*30):
            with moved(y=0,z=3,rx=90):
                slab([(16,-2),(19,-3.9),(28,-5.9),(31.8,-3.7),(31.8,3.7),
                      (28,5.9),(19,3.9),(16,2)],3.7,'Petrol',0,.58,'Nickel')
                slab([(19,-1.4),(28.5,-3.4),(30,-2),(30,2),(28.5,3.4),(19,1.4)],
                     .85,'Teal',-1.91,.26,'Copper')
                box(25.7,0,6.4,.83,.43,'Ice',-2.24,.14,.28)
            cz(20.1,4.91,5.67,1.21,'Copper',0,16)
            cz(20.1,5.61,5.84,.7,'Ink',0,6)
            for angle in [11,-11]:
                with moved(rz=angle):
                    box(32,3.7,2.55,5.8,1.85,'Teal',0,.28,.94,-23)
                    box(32.72,6.2,2.03,1.01,2,'Gilt',0,.19,.31,-23)
    part('悬浮光轴')
    lathe((0,0,0),Z,[(3,15.5),(5,15.5),(5.9,13),(6.4,9),(7.4,8.4),(8.8,5.6)],
          'Carbon',24,True,bands=['Teal','Nickel','Ink','Copper','Carbon'])
    for z,r in [(6,12.33),(6.22,11.23),(8.2,6.45)]:
        ring((0,0,z),Z,r,.29,'Ice',48)
    for i in range(6):
        with moved(rz=i*60):
            slab([(6,7.5),(11.1,7.5),(12.4,13.7),(10.61,17.4),(8.41,12.4)],
                 3.78,'Teal',0,.48,'Gilt')
            rod((10.3,0,17),(12.1,0,13.9),.38,'Blaze')
    part('中央晶核')
    crystal((0,0,17.5),5.7,8.14,'Marigold')
    for i in range(6):
        with moved(rz=i*60):
            slab([(6.7,16.7),(6.7,17.7),(1.1,26.94),(.86,26.8)],
                 .8,'Gilt',0,.14)
            slab([(6.7,16.72),(6.32,16.73),(1.2,9.11),(1.89,8.7)],
                 .68,'Copper',0,.15)
    ring((0,0,17.2),Z,6.85,.29,'Blaze',42)
    part('穹顶晶格')
    cuts=[.047,.38,.72,1.025,1.31]
    for j,width in enumerate([12,12,12,6]):
        for i in range(width):
            a=tau*(i+.5*(j%2))/width
            b=a+tau/width
            glass_cell(a+.013,b-.013,cuts[j]+.008,cuts[j+1]-.008)
            sweep([roof(a,cuts[j]+(cuts[j+1]-cuts[j])*k/8,31.13) for k in range(9)],
                  .108,'Ice',hint=(-sin(a),cos(a),0),steps=5)
            if not i%2:
                crystal(roof(a,cuts[j],31.16),.45,.63,'Blaze')
    for a in cuts:
        ring((0,0,4+31*sin(a)),Z,31*cos(a),.122,'Ice',88,6)
    part('顶冠刻度')
    ring((0,0,34.24),Z,7.12,.28,'Ice',48)
    for j in range(6):
        with moved(rz=60*j):
            arc(7.96,34.15,.02,.72,.45,'Gilt',12)
            orb(8,0,34.15,.63,.61,.58,'Blaze',10,7)
            box(6.1,34.4,3.42,.24,.52,'Blaze',0,.08,.08)


def E049_fx():
    # End on a full revolution, with a matched tangent at the loop seam. The
    # crown slows down at the start so the frame 17 hero pose remains fixed.
    at=16/47
    def crown(u):
        angle=-360*u+(180*at)*(1-cos(tau*u))/(1-cos(tau*at))
        return (0,0,.68+.68*sin(tau*u)),(0,0,angle),1
    tracks={
        '中央晶核':((0,0,17.5),lambda u:((0,0,1.32*sin(tau*u)),(0,0,360*u),1)),
        '顶冠刻度':((0,0,34),crown)}
    part('扫描带')
    for i in range(6):
        a=tau*i/6
        arc(32.4,0,a,.78,.26,'Blaze',19)
        arc(32.4,-.78,a+.36,.54,.145,'Ice',15)
        for j in range(3):
            with moved(rz=i*60+j*3):
                box(32.5,1,1.3,.46,.47,'Light',0,.14,.17)
    def scan(u):
        z=5+26*(1-cos(tau*u))*.5
        r=sqrt(1-((z-4)/32.4)**2)
        return (0,0,z),(0,0,u*360),(r,r,1)
    tracks['扫描带']=((0,0,0),scan)
    part('扩散波')
    for i in range(9):
        arc(38,-1,i*tau/9,.43,.23,'Ice',12)
        arc(37.3,-1,i*tau/9+.13,.25,.12,'Blaze',9)
    tracks['扩散波']=((0,0,-1),lambda u:((0,0,-.25),(0,0,360*u),.85-.22*cos(tau*u)))
    part('折射光点')
    rng=Random(191)
    for i in range(47):
        a,b=tau*rng.random(),rng.uniform(.1,1.4)
        crystal(roof(a,b,rng.uniform(32.6,35.4)),.29,.72+rng.random()*.75,
                'Blaze' if i%3 else 'Gilt')
    tracks['折射光点']=((0,0,4),lambda u:((0,0,1.1*sin(tau*2*u)),(0,0,360*u),1))
    return tracks

# ----- A core of light suspended between six free-floating petals ----------
def E050():
    part('熔光核心')
    orb(7,0,0,10,8.63,8.63,'Ember',30,18)
    for i in range(6):
        with moved(rx=i*60):
            def circle(a,r):
                return (7+10.14*cos(a),r,8.8*sin(a))
            path=[circle(.24+j*2.55/23,0) for j in range(24)]
            sweep(path,.36,'Marigold',steps=8)
            for p in [17,19]:
                orb(*path[p],.51,.55,.55,'Light',10,7)
    part('前端晶环')
    for x,r,w,p in [(12,7.4,.91,'Gilt'),(14.3,5.84,.42,'Marigold'),
                    (16.22,3.45,.51,'Gilt'),(16.45,2.8,.22,'Ink')]:
        ring((x,0,0),X,r,w,p,42)
    orb(16.34,0,0,2.2,2.6,2.6,'Light',24,14)
    for i in range(6):
        with moved(rx=i*60+30):
            slab([(10,7.3),(11.28,8.2),(13.3,7.6),(16.92,3.61),
                  (16.35,2.92),(12.06,6.21)],2.83,'Carbon',0,.33,'Copper')
            rod((15.77,0,5.33),(13.84,0,7.21),.21,'Light')
    part('赤铜叶片')
    for i in range(6):
        with moved(rx=i*60):
            slab([(-14,12.55),(-6.7,13.68),(2.5,12.17),(9.24,9.73),
                  (12.9,6.81),(11.43,6.59),(6.33,8.61),(-1.55,8.64),
                  (-8.27,7.31),(-13.1,8.44),(-8.01,10.12)],4.74,'Carbon',0,.46,'Copper')
            slab([(-15.32,13.61),(-6.6,14.7),(3.82,12.65),(8.8,10.25),
                  (2.55,11.22),(-3.82,11.02),(-8.99,12.33)],4.89,'Coral',0,.36,'Gilt')
            slab([(-8.41,9.47),(-2.74,9.71),(2.56,10.17),(-2.48,10.38),(-7.26,10.11)],
                 5.04,'Marigold',0,.14)
            box(-3.44,12.86,7.24,.91,5.03,'Garnet',0,.14,.24,-11)
            for j in range(3):
                box(-2-j*1.55,12.58+j*.29,.61,.93,5.14,'Gilt',0,.17,.2,16)
            # Inlaid relief on the outer faces, visible from axial and side views.
            with moved(x=-1.6,z=13.72,ry=11):
                with moved(rx=90):
                    slab([(-4.67,0),(-2.11,-1.64),(3.12,-1.33),(4.96,0),
                          (3.12,1.33),(-2.11,1.64)],.31,'Garnet',0,.11,'Gilt')
                    for j in range(3):
                        box(-1.81+j*1.27,0,.67,1.84,.45,'Copper',0,.13,.21,-24)
                    cy(2.61,0,-.34,.27,.88,'Ink',8,.084)
                    cy(2.61,0,-.41,.33,.57,'Marigold',8,.074)
            cy(5.28,10.03,-2.73,2.73,.64,'Gilt',12,.12)
            # Inlaid relief on the outer faces, visible from axial and side views.
            with moved(x=-1.6,z=13.72,ry=11):
                with moved(rx=90):
                    slab([(-4.67,0),(-2.11,-1.64),(3.12,-1.33),(4.96,0),
                          (3.12,1.33),(-2.11,1.64)],.31,'Garnet',0,.11,'Gilt')
                    for j in range(3):
                        box(-1.81+j*1.27,0,.67,1.84,.45,'Copper',0,.13,.21,-24)
                    cy(2.61,0,-.34,.27,.88,'Ink',8,.084)
                    cy(2.61,0,-.41,.33,.57,'Marigold',8,.074)
            cy(5.28,10.03,-2.77,2.77,.33,'Ink',6,.05)
            for j in range(3):
                with moved(x=-10.6-j*2.94,z=4.6-j*.6,ry=-21):
                    crystal((0,0,0),.8-j*.13,1.59,'Marigold' if j==0 else 'Ember')
    part('背光轮')
    for x,r,dx,p in [(-6.41,7.82,1.21,'Copper'),(-7.63,7.24,.64,'Gilt'),
                     (-8.11,6.36,.55,'Ink'),(-8.53,5.46,.27,'Light')]:
        ring((x,0,0),X,r,dx,p,36)
    for i in range(6):
        with moved(rx=60*i):
            slab([(-9.5,5.18),(-5.62,7.75),(.1,5.84),(.6,4.33),(-4.61,4.01)],
                 2,'Garnet',0,.32,'Copper')
    with moved(ry=90):
        crystal((0,0,-5.12),4.84,8.12,'Marigold')


def E050_fx():
    tracks={
        '赤铜叶片':((0,0,0),lambda u:((0,0,0),(360*u,0,0),1)),
        '背光轮':((0,0,0),lambda u:((-.78*(1-cos(tau*u)),0,0),(-360*u,0,0),1))}
    for i in range(3):
        label='彗尾 · %d'%(i+1)
        part(label)
        for j in range(3):
            length=37-i*7.4+j*1.5
            path=[]
            widths=[]
            for k in range(42):
                u=k/41
                t=1-u
                angle=tau*(j/3+i*.12)+u*4.71
                r=(6.41+i*2.3)*(1-u**1.57)+u*u*1.52
                path.append((-7-u*length,r*cos(angle),r*sin(angle)))
                widths.append((.25+.97*i)*(.48+sin(pi*u)**.62)*t+.044)
            sweep(path,widths,['Light','Marigold','Ember'][i],hint=Z,steps=9)
        tracks[label]=((-7,0,0),lambda u,i=i:((0,0,0),(360*u*(i+1),0,0),
                          (.82+.24*sin(tau*u+i*.5),1,1)))
    part('流火')
    rng=Random(119)
    for i in range(45):
        with moved(rx=i*137.5,x=rng.uniform(-33,-4),z=0):
            z=rng.uniform(8.2,17.6)
            x=rng.uniform(0,2.7)
            rod((-x,0,z),(1,0,z),rng.uniform(.04,.21),'Light' if i%3 else 'Ember',
                7,0,.055)
    tracks['流火']=((0,0,0),lambda u:((-4*sin(tau*u),0,0),(360*u,0,0),1))
    return tracks

# ----- A single objective, on a bed of mineral petals and spun silk --------
def egg_point(u,theta,inflate=0):
    angle=(u-.5)*pi
    radius=10.65*cos(angle)*(1-.18*sin(angle))*(1+.026*sin(8*theta+3*u))+inflate
    return (radius*cos(theta),radius*sin(theta),17.1+14.75*sin(angle))

def E051():
    rng=Random(9803)
    part('玄武岩床')
    lathe((0,0,0),Z,[(0,9.9),(.1,14.62),(1.5,15.5),(3,12.8),(4.1,10)],
          'Stone',12,False,bands=['Indigo','Indigo','Stone','Plum'])
    for i in range(38):
        with moved(rz=137.51*i,x=0):
            k=rng.uniform(1,2.8)
            orb(rng.uniform(12.5,16),0,k*.68,k*1.12,k*1.43,k*.77,'Stone' if i%3 else 'Indigo',
                7,4,False)
    part('光泽卵壳')
    ns,nv=64,32
    verts=[egg_point(.01+.98*i/nv,tau*j/ns) for i in range(nv+1) for j in range(ns)]
    faces=[tuple(reversed(range(ns))),tuple(range(ns*nv,ns*(nv+1)))]
    mats=['Lichen','Jade']
    for i in range(nv):
        for j in range(ns):
            a=i*ns+j
            b=i*ns+(j+1)%ns
            faces.append((a,b,b+ns,a+ns))
            mats.append('Lichen' if i<8+int(3*sin(tau*j/ns*5)) else 'Jade')
    g.send(verts,faces,mats,True)
    part('冠部矿纹')
    for j in range(8):
        q=j*tau/8
        path=[egg_point(u/100,q+u*.008,.024) for u in range(63,97)]
        sweep(path,[.04+.38*(i/33)**1.4 for i in range(34)],'Lichen',
              hint=(-sin(q+.5),cos(q+.5),0),steps=6)
        for i in range(4):
            p=egg_point(.51+.055*i,q+.45,.018)
            orb(*p,.29+.07*i,.29+.07*i,.51+.11*i,'Chartreuse',10,6)
    part('甲壳萼片')
    for i in range(8):
        with moved(rz=45*i+5,sz=1 if i%2 else .79):
            slab([(7.8,2),(10.3,1.2),(16.7,4.2),(19.8,10.2),(17.1,8.4),
                  (18.7,15.3),(14.52,19.91),(15.58,15.2),(12.22,11.1),(11.13,6.4)],
                 4.63,'Plum',0,.71,'Violet')
            slab([(10.1,2.4),(16.14,5.02),(18.33,8.82),(15.31,7.56),(17.57,14.74),
                  (15.22,17.57),(15.9,14.83),(13.02,10.67),(11.71,5.66)],
                 4.71,'Indigo',0,.31,'Violet')
            sweep([(17.17,0,9),(18.73,0,15.31),(14.52,0,19.91)],
                  [.13,.31,.033],'Pearl')
            for x,z,d in [(14.33,8.58,.98),(14.72,10.63,.72),(15.24,12.32,.48)]:
                for s in [-1,1]:
                    orb(x,2.24*s,z,d,d*.5,d,'Violet',14,8)
                    orb(x,2.61*s,z,.6*d,.31*d,.59*d,'Pollen',12,7)
    part('银色缠丝')
    for j in range(13):
        phase=tau*j/13
        h=.24+.31*(.5+.5*sin(6.1*j+.51))
        pts=[egg_point(h+.17*sin(a+phase*6),a,.24+.14*sin(5*a+phase)) for a in [tau*i/84 for i in range(84)]]
        sweep(pts,.089 if j%3 else .13,'Silk',hint=Z,steps=5,loop=True)
    for i in range(16):
        q=pi*i/8
        a=egg_point(.53+.05*cos(q*5),q-.4)
        b=roof(q+.33,.37,17)
        path=[A(a).lerp(A(b),i/14)+A((0,0,-2*sin(pi*i/14))) for i in range(15)]
        sweep(path,.085,'Silk',hint=Y,steps=5)
    part('碎晶与珠滴')
    for i in range(26):
        with moved(rz=i*137.51):
            radius=rng.uniform(10.9,16.12)
            k=rng.uniform(.38,1.38)
            orb(radius,0,3.22+k,k,k,1.19*k,'Chartreuse' if i%4 else 'Pollen',14,8)
            if i%3:
                with moved(x=radius,ry=rng.uniform(-22,20),z=5):
                    crystal((0,0,0),.94,3.12,'Violet')


def E051_fx():
    tracks={}
    def breathe(u):
        k=1+.023*sin(tau*2*u)
        return (0,0,0),(0,0,0),(k,k,1+.035*sin(tau*2*u))
    for mesh in ['光泽卵壳','冠部矿纹','银色缠丝']:tracks[mesh]=((0,0,14),breathe)
    rng=Random(130)
    for i in range(3):
        label='浮尘 · %d'%i
        part(label)
        for j in range(21):
            with moved(rz=137.51*j+17*i):
                x=rng.uniform(11.1,19.8)
                z=rng.uniform(15,32)
                r=rng.uniform(.09,.44)
                orb(x,0,z,r,r,1.35*r,'Pollen' if i%2 else 'Chartreuse',9,7)
                if j%5==0:
                    crystal((x,0,z),.13,1.41,'Light')
        tracks[label]=((0,0,16),lambda u,i=i:((0,0,2.8*sin(tau*u+i)),
                       (0,0,360*u*(1 if i%2 else -1)),.94+.09*cos(tau*2*u+i)))
    part('裂隙微光')
    for j in range(7):
        q=tau*j/7
        path=[egg_point(.56+.039*i,q+(-1)**i*.071+.03*i,.34) for i in range(10)]
        sweep(path,[.03,.06,.09,.11,.15,.18,.15,.21,.17,.045],'Chartreuse',
              hint=(-sin(q),cos(q),0),steps=6)
    tracks['裂隙微光']=((0,0,14),lambda u:((0,0,0),(0,0,0),.98+.066*sin(tau*2*u-1.11)))
    return tracks

# A stitched monkey-year pack. All dimensions and motifs are original.
def _braid(points,width,first,second,turns=5):
    path=list(map(A,points))
    segments=[]
    for a,b in zip(path,path[1:]):
        segments.extend(a.lerp(b,i/8) for i in range(8))
    segments.append(path[-1])
    for arm,color in enumerate((first,second)):
        spiral=[]
        for i,p in enumerate(segments):
            d=(segments[min(len(segments)-1,i+1)]-segments[max(i-1,0)]).normalized()
            normal=d.cross(A(Y)).normalized()
            t=tau*turns*i/(len(segments)-1)+arm*pi
            spiral.append(p+(A(Y)*sin(t)+normal*cos(t))*width*.45)
        sweep(spiral,width*.64,color,steps=7)

def _peach(x,y,z,r=1.0):
    with moved(x,y,z,s=r):
        for s in [-1,1]:
            with moved(sx=s):
                with moved(.45,0,0,ry=-19):
                    orb(0,0,0,.94,.85,1.25,'Warm',14,9)
                    orb(.18,-.76,.19,.27,.12,.46,'Rose',10,6)
                with moved(.61,0,.94,ry=38):
                    orb(0,0,0,.42,.39,.96,'Celadon',11,7)
        rod((0,0,.64),(.09,.03,1.56),.13,'Chocolate',7,.025)

def F021():
    part('锦缎主袋与双层夹心')
    cushion((0,.1,0),31.2,37.8,14.4,8.4,'Wine')
    cushion((0,-2.75,-.2),30.2,35.3,11.2,8.5,'Silk')
    cushion((0,-5.6,1.1),27.3,31.8,7.4,7.6,'Fir')
    perimeter=rounded_path(0,0,31,37.2,8.5,.02,k=10,straight=17)
    sweep(perimeter,.41,'Chocolate',loop=True)
    stitches(perimeter+[perimeter[0]],.165,'Copper')
    sweep(rounded_path(0,0,31.2,37.6,8.4,1.2,k=10),.25,'Saddle',loop=True)
    part('提环与肩垫')
    for s in (-1,1):
        with moved(sx=s):
            cushion((6.5,7.3,0),10.8,29.7,2.7,4.4,'Fir')
            p=[(6,4.5,16),(6,9.5,16.6),(7.1,12.1,14.7),(8.2,13.3,8.7),
               (9.4,14.3,1),(10.7,13.9,-5),(12.1,10.1,-12),(12.6,6.1,-14),(12.7,4.6,-15.2)]
            sweep(p,1.13,'Chocolate',2.35,X,12)
            sweep([(x+1.85,y,z) for x,y,z in p],.53,'Ginger',.41,X,9)
            box(10.7,-5.1,5.25,2.9,2.71,'Gilt',13.65,.26,.3,13)
            box(10.7,-5.1,4.2,1.53,3,'Wine',13.66,.22,.31,13)
            box(7,16.6,4.85,4.95,7.2,'Chocolate',2.1,.27,.82,-11)
    sweep([(-6,.4,17.4),(-6.6,.5,20.2),(-5,1,22.6),(-2,1,23.2),(2,1,23.2),
           (5,1,22.6),(6.6,.5,20.2),(6,.4,17.4)],1.05,'Wine',1.28,Y,12)
    part('卷云边与扣合')
    edge=rounded_path(0,1.1,25.95,30.5,7.2,-8.13,k=12,straight=14)
    sweep(edge,.42,'Copper',loop=True)
    trim=rounded_path(0,1.1,24.2,29,6.5,-8.96,k=9,straight=13)
    stitches(trim+[trim[0]],.105)
    for s in (-1,1):
        with moved(sx=s):
            cushion((15.4,-.82,-4.1),5.1,17,8.4,2.51,'Fir')
            cushion((15.65,-2.06,-6.06),4.8,12.3,8.6,2.27,'Ginger')
            box(15.8,-1,5.6,2.24,9.6,'Auburn',-2.14,.29,.63)
            box(15.8,-1,3.74,1.21,9.83,'Gilt',-2.18,.28,.46)
            ring((15.4,-1.2,5.1),Y,1.26,.35,'Copper',20,7)
            for k in range(2):
                points=[]
                for j in range(27):
                    t=j/26
                    angle=pi*.7+t*1.84*pi
                    r=2.0-1.52*t
                    points.append((11.5+r*cos(angle),-9.32,-6.2-k*4+r*sin(angle)))
                sweep(points,.148,'Gilt')
    part('猴形帽盖')
    for s in (-1,1):
        with moved(sx=s):
            orb(10.5,-9.7,6.6,4.3,2.32,4.4,'Ginger',26,16)
            orb(10.5,-11,6.6,3.17,1.43,3.27,'Tea',22,13)
            orb(10.5,-11.57,6.64,2.28,1.04,2.39,'Rose',21,12)
            ring((12.76,-11.36,3.69),Y,.98,.23,'Gilt',20,6)
    orb(0,-9.65,6.63,11.16,5.1,9.36,'Auburn',36,20)
    orb(0,-10.5,6.86,10.64,4.92,9.07,'Ginger',36,20)
    for s in (-1,1):
        with moved(sx=s):
            with moved(3.7,-13.4,6.9,ry=-13):
                orb(0,0,0,5.16,2.4,5.64,'Tea',27,15)
            orb(4,-15.65,7,1.01,.49,1.29,'Button',20,12)
            orb(3.68,-16.06,7.52,.26,.13,.28,'Ivory',10,8)
            orb(4.14,-16.1,6.56,.16,.09,.16,'Gilt',10,6)
            orb(6.41,-15.46,4.63,1.11,.31,.57,'Rose',15,7)
            sweep([(2.77,-15.27,9.78),(3.44,-15.25,10.15),(4.12,-15.15,10.2),
                   (5.12,-14.93,9.8)],[.12,.24,.25,.12],'Chocolate')
    orb(0,-13.73,3.76,6.1,2.75,4.05,'Tea',27,15)
    for s in (-1,1):orb(.64*s,-16.49,5.25,.24,.16,.31,'Chocolate',10,7)
    smile=[(x,-16.38+.034*x*x,2.55+.108*x*x) for x in [i*.24 for i in range(-11,12)]]
    sweep(smile,.14,'Chocolate',steps=9)
    sweep([(-2.1,-10,14.1),(-1.4,-10.6,16.2),(.17,-11.1,17.52),
           (2,-11.34,17.29),(3.4,-11.5,17.73),(4.4,-11.67,18.76)],
          [1.98,2.19,1.87,1.28,.68,.06],'Auburn',steps=14)
    sweep([(-2.5,-12.43,14.5),(-1.5,-12.77,16.3),(.21,-12.9,17.28),
           (2.1,-12.5,17.07),(3.16,-12.12,17.64)],[.29,.4,.34,.23,.07],'Gilt')
    part('下袋与桃枝')
    cushion((0,-7.21,-10.73),26,13.7,6.2,5.95,'Wine')
    cushion((0,-8.53,-10.73),24.73,12.13,4.28,5.71,'Silk')
    trim=rounded_path(0,-10.73,22.95,10.56,4.86,-10.46,k=10,straight=17)
    sweep(trim,.19,'Gilt',loop=True)
    for s in (-1,1):
        with moved(sx=s):
            branch=[(1.5,-10.83,-13.9),(4.7,-10.92,-12.93),(6.13,-10.91,-11.46),(8.45,-10.81,-10.6),
                    (9.14,-10.78,-9.21),(9.22,-10.47,-8)]
            sweep(branch,[.32,.26,.22,.16,.12,.04],'Copper')
            _peach(7.03,-11.34,-10.32,1.23)
            for k in range(2):
                with moved(5.21+k*3.7,-10.93,-13.43+k*2.3,ry=60-9*k):
                    orb(0,0,0,.42,.34,1.24,'Celadon',12,7)
    part('编织吉结')
    for s in (-1,1):
        with moved(sx=s):
            _braid([(.3,-12.13,-2.58),(2.3,-12.05,-1.1),(4.08,-12.35,-1.29),
                    (4.79,-12.44,-2.51),(4.07,-12.5,-3.48),(2.46,-12.34,-3.51),(.27,-12.23,-2.7)],
                   .42,'Copper','Silk',6)
            _braid([(.48,-12.46,-2.7),(1.56,-12.3,-4.6),(1.1,-12.42,-5.87)],
                   .31,'Gilt','Silk',3)
    part('玉锁垂穗')
    ring((0,-12.83,-8.1),Y,2.32,.82,'Celadon',32,10)
    ring((0,-12.81,-8.1),Y,3.19,.21,'Gilt',36,8)
    ring((0,-12.87,-8.1),Y,1.47,.145,'Copper',22,7)
    crystal((0,-12.93,-8.09),.82,1.19,'Gilt')
    for j in range(4):orb(0,-12.81,-11.62-.53*j,.42,.47,.42,'Gilt' if j%2 else 'Celadon',11,7)
    cz(0,-14.61,-13.16,.85,'Gilt',-12.82,16,.12)
    for j in range(14):
        a=tau*j/14
        sweep([(.44*cos(a),-12.83+.44*sin(a),-14.2),(.6*cos(a),-12.83+.67*sin(a),-15.62),
               (.94*cos(a),-12.9+.95*sin(a),-17.39),(1.15*cos(a),-12.61+1.13*sin(a),-19.24+.52*cos(a))],
              [.17,.26,.32,.26],'Wine' if j%2 else 'Silk',steps=7)

def F021_fx():
    tracks={'玉锁垂穗':((0,-12.7,-4.9),lambda u:((0,0,0),(5+3*sin(tau*u),12*sin(tau*u),3*cos(tau*u)),1))}
    for j in range(3):
        label='流萤 · %d'%(j+1)
        part(label)
        for k in range(7):
            a=tau*(k/7+j/21)
            x,z=20.6*cos(a),23.5*sin(a)-.74
            y=-5.5+4.4*sin(3*a)
            crystal((x,y,z),.22+.12*cos(7*a),.76+.35*cos(7*a),'Light')
            orb(x+.81,y+.31,z+.76,.21,.19,.21,'Marigold',9,6)
            if k%2==0:
                sweep([(x+.2*m,y,z+.55*m) for m in range(4)],[.135,.092,.072,.025],'Marigold',steps=6)
        tracks[label]=((0,-6,0),lambda u,j=j:((0,0,1.29*sin(tau*u+j)),(0,-18*cos(tau*u+j),0),
            .99+.037*sin(tau*u+j)))
    return tracks
