"""White Pass, a customs yard flanking an old stone viaduct."""
from props import *

LIME=(2,0xfff6e9)
PLASTER=(11,0xf8edd9)
SILL=(10,0xf3e7cf)
MASON=(3,0xf5ead7)
GOLD=(3,0xddb98c)
FLOOR=(1,0xdde2eb)
OCHRE=(2,0xe8b386)
CLARET=(0,0x903829)
SEA=(0,0x335553)
SHADE=(0,0x352d29)

def prism(s,c,u,n,path,depth,mat):
    p=[v(c)+u*x+Y*y for x,y in path]
    a=[q+n*depth*.5 for q in p]
    b=[q-n*depth*.5 for q in p]
    s.face(a,mat)
    s.face(b[::-1],mat)
    for j in range(len(path)):
        k=(j+1)%len(path)
        s.face([b[j],b[k],a[k],a[j]],mat)

def arch(s,p,n,half,rise,depth,ceiling,stone=.31,main=True,fill=SILL):
    u=Y.cross(n)
    p=v(p)
    count=17 if main else 9
    for i in range(count):
        angle=pi*i/count
        end=pi*(i+1)/count
        a=half*cos(angle)
        b=half*cos(end)
        h=rise*sin(angle)
        j=rise*sin(end)
        if main:
            prism(s,p,u,n,[(a,h),(a,ceiling),(b,ceiling),(b,j)],depth,fill)
            # The collision follows the intrados closely and never leaves a
            # phantom flat lintel through the middle of the opening.
            top=p.y+ceiling
            low=p.y+max(h,j)
            s.hit(p+u*(a+b)*.5+Y*((top+low)*.5-p.y),Vector(tuple(map(abs,u)))*(a-b)+Y*(top-low)+Vector(tuple(map(abs,n)))*depth)
        thickness=stone*(1.29 if i==count//2 else 1.)
        outer=[((half+thickness)*cos(k),(rise+thickness)*sin(k)) for k in [angle+.001,end-.001]]
        spr=(a*.9975,h*.9975)
        left=(b*.9975,j*.9975)
        color=tint(SILL,rng.uniform(.83,.997))
        for side in ([1,-1] if main else [1]):
            q=p+n*(depth*.5+.013)*side
            prism(s,q,u,n,[spr,*outer,left],.149 if i==count//2 else .093,color)

def wall(s,x,z,w,d,top,skin=LIME,kerb=.72,base=0,cap=True,solid=True):
    s.part('Parapet' if top-base<1.45 else 'Coursed limestone')
    if solid: s.hit((x,(top+base)*.5,z),(w,top-base,d))
    if kerb:
        m=min(top,base+kerb)
        s.box((x,(m+base)*.5,z),(w+.013,m-base,d+.013),MASON,detail=1.02,omit='y' if base<=0 else '')
    if base+kerb<top:
        s.box((x,(top+base+kerb)*.5,z),(w,top-base-kerb,d),skin,detail=1.36,omit='y' if kerb or base<=0 else '')
    if cap:
        s.box((x,top-.091,z),(w+.083,.18,d+.078),SILL,detail=1.28)
        if top-base>2.44:
            s.box((x,top-.312,z),(w+.035,.102,d+.036),tint(MASON,.84),detail=1.38,omit='yY')

def shutter(s,p,n,width=1.06,height=1.33,open_top=True):
    p=v(p)
    u=Y.cross(n)
    a=(u,Y,n)
    s.box(p,(width+.18,height+.185,.095),SILL,a)
    s.box(p+n*.05,(width,height,.018),SHADE,a)
    if open_top:
        top=p+Y*height*.5+n*.03
        path=[(width*.5*cos(pi*i/10),width*.45*sin(pi*i/10)) for i in range(11)]
        prism(s,top+n*.021,u,n,path,.026,SHADE)
        arch(s,top,n,width*.5,width*.45,.026,.8,.097,False)
    for sign in [-1,1]:
        q=p+u*(width*.226)*sign+n*.073
        s.box(q,(width*.439,height-.092,.035),BOARD,a,local=True)
        for side in [-1,1]:
            s.box(q+Y*(height*.34)*side+n*.022,(width*.45,.081,.041),IRON,a)
    s.box(p-Y*(height*.5+.065)+n*.077,(width+.38,.14,.255),SILL,a)

def doors(s,p,n,wide=3.32,high=2.49):
    s.part('Oak gate')
    u=Y.cross(n)
    p=v(p)
    axes=(u,Y,n)
    s.box(p+Y*(high*.5),(wide+.186,high,.141),SHADE,axes)
    for j in range(14):
        x=wide*((j+.5)/14-.5)
        up=high-.018+.43*(1.-(x/(wide*.52))**2)**.5
        s.box(p+u*x+Y*up*.5+n*.098,(wide/14-.012,up,.086),tint(WOOD,.67+rng.random()*.22),axes)
    for sign in [-1,1]:
        s.box(p+u*(wide*.5+.162)*sign+Y*(high*.5)+n*.074,(.316,high,.249),MASON,axes)
        for level in [.095,.38,.84]:
            q=p+u*(wide*.25)*sign+n*.162+Y*(high*level)
            s.box(q,(wide*.485,.12,.075),IRON,axes)
            for dx in [-.19,-.11,.11,.19]:
                s.box(q+u*(wide*dx)+n*.045,(.034,.048,.029),RIM,axes,shade=False)
        stem=p+u*.19*sign+n*.21+Y*1.31
        s.box(stem,(.184,.256,.081),IRON,axes)
        s.pipe(stem,stem+n*.096,.04,BUTTON,8)
        for j in range(9):
            t=TAU*j/9
            a=TAU*(j+1)/9
            c=stem+n*.096-Y*.106
            s.beam(c+(u*sin(t)+Y*cos(t))*.105,c+(u*sin(a)+Y*cos(a))*.105,.028,RUST)
    arch(s,p+Y*high+n*.134,n,wide*.5,.43,.192,.91,stone=.38,main=False)

def span(s):
    s.region('03 · Caravan viaduct')
    z=-9.90
    d=4.4
    crown=4.92
    for a,b in [(-16.48,-13.2),(-6.4,-2.4),(4.4,11.32)]:
        wall(s,(a+b)/2,z,b-a,d,crown,LIME,1.71)
        for face in [Z,-Z]:
            for x in [a+.23,b-.23]:
                p=Vector((x,0,z))+face*2.225
                s.box(p+Y*.87,(.496,1.74,.156),MASON)
                s.box(p+Y*1.717,(.657,.207,.303),SILL)
            lantern(s,Vector(((a+b)/2,2.41,z))+face*2.25,face)
    for x in [-9.8,1.]:
        s.part('Cut voussoirs')
        arch(s,(x,1.77,z),Z,3.4,2.25,d,3.15,.42,fill=LIME)
    for face in (-1,1):
        s.box((-2.58,4.747,z+face*2.219),(27.8,.21,.126),SILL,detail=1.33)
        s.box((-2.58,4.495,z+face*2.213),(27.8,.121,.083),MASON)
    s.box((-2.58,4.88,z),(27.82,.095,4.44),SILL,detail=.81)
    plaque(s,(-4.39,3.24,-7.669),Z,'A',.765,CLARET)
    plaque(s,(7.93,3.24,-7.669),Z,'< 01',.44,SEA)
    s.stair(7.77,-16.73,3.48,9.26,4.92,-Z)
    s.rung(-14.97,-7.56,crown,Z)
    s.rung(-4.32,-12.24,crown,-Z)
    # Waist-high parapets break crossfire without blocking the gap runs.
    for x,face,w in [(-7.32,1,4.24),(1.89,-1,4.47),(6.96,1,2.38)]:
        wall(s,x,z+face*1.924,w,.51,5.725,MASON,.4,base=crown)
    crate(s,-3.72,-9.35,1.72,1.67,1.18,crown,2,'K')


def town(s):
    s.region('02 · West customs')
    wall(s,-11.9,9.91,9.4,6.,3.65)
    doors(s,(-7.186,0,9.84),X,2.93,2.07)
    s.stair(-13.36,3.51,3.18,6.8,3.65,-Z)
    s.rung(-7.06,11.83,3.65,X)
    shutter(s,(-14.76,2.19,12.914),Z,1.14,1.12)
    lantern(s,(-12.746,2.64,12.94),Z)
    plaque(s,(-7.12,3.02,7.68),X,'01',.367,CLARET)
    wall(s,-10.6,7.22,4.11,.52,4.41,base=3.65)
    # Open-sided inspection gallery across the lane.
    wall(s,-22.025,7.48,5.55,11.04,4.2,MASON,0,base=3.68)
    for z in [2.71,7.44,12.31]:
        for x in [-24.18,-19.94]:
            wall(s,x,z,.954,.972,3.68,kerb=.81)
            s.box((x,3.42,z),(1.17,.43,1.17),SILL)
    s.rung(-22.11,13.14,4.2,Z,BOARD)
    crate(s,-23.06,4.27,1.743,1.68,1.28,4.2,1,'A')
    lantern(s,(-19.435,2.46,7.43),X)
    wall(s,-21.934,-9.62,5.868,5.88,3.56,PLASTER,.63)
    s.stair(-22.114,-15.97,2.89,6.82,3.56,-Z)
    s.rung(-18.86,-10.89,3.56,X)
    shutter(s,(-18.99,1.93,-8.33),X)
    plaque(s,(-21.94,2.496,-6.655),Z,'02',.538,SEA)
    # Small crouch shortcut. A solid side partition keeps it from being
    # an automatic through-route for full-height bot navigation.
    wall(s,-7.453,-2.474,5.3,.724,2.43,MASON)
    wall(s,-7.453,.744,5.3,.724,2.43,MASON)
    wall(s,-7.453,-.865,5.3,2.558,2.43,PLASTER,0,base=1.596)
    crate(s,-8.582,2.27,1.829,2.05,1.218,style=1)
    for side in [X,-X]:
        b=Vector((-7.453,1.927,-.865))+side*2.687
        plaque(s,b,side,'<',.315,SEA)
        lantern(s,b+Z*1.62,side)
    # Corner of a raised street and the northern loading yard.
    wall(s,-14.71,-17.468,3.96,5.3,2.67,PLASTER,.52)
    crate(s,-14.396,-13.64,1.786,2.29,1.28,style=2)
    crate(s,-16.98,-16.73,2.12,2.24,1.38,style=1)
    rack(s,-6.73,-18.57,2.492,2.257,2.39,0,2,'R')
    crate(s,-4.55,-18.27,1.817,1.923,1.16,style=1)
    wall(s,1.85,-18.56,1.016,5.05,1.139)
    s.region('04 · The salt arcade')
    wall(s,14.6,9.115,8.44,5.83,4.85,LIME,1.082)
    s.rung(18.96,9.91,4.85,X)
    s.rung(10.24,7.69,4.85,-X)
    doors(s,(10.364,0,10.143),-X,2.688,2.639)
    for x in [11.78,17.42]:
        shutter(s,(x,2.917,12.034),Z,1.263,1.543)
    plaque(s,(14.65,3.27,12.062),Z,'03',.646,CLARET)
    for z in [7.88,11.31]:
        shutter(s,(18.824,2.689,z),X,.886,1.365)
    wall(s,11.643,6.548,2.01,.548,5.717,base=4.85)
    wall(s,17.,-9.5,6.04,7.,4.22,OCHRE,1.134)
    s.stair(16.751,-16.82,3.064,7.64,4.22,-Z)
    s.rung(20.16,-8.194,4.22,X)
    lantern(s,(16.86,2.63,-5.98),Z)
    doors(s,(13.964,0,-9.95),-X,3.057,2.285)
    for x in [15.21,18.66]: shutter(s,(x,2.291,-5.992),Z)
    wall(s,18.72,-12.61,2.134,.471,5.,base=4.22)
    # Slatted roof transfer suspended between the salt sheds.
    s.part('Timber roof')
    cx=15.634
    s.block(cx,.125,4.03,6.71,4.52,BOARD,4.255,'plank')
    for dx in [-1.617,1.617]:
        for dz in [-2.899,2.899]:
            q=Vector((cx+dx,0,.125+dz))
            s.box(q+Y*2.133,(.33,4.266,.34),BOARD)
            s.hit(q+Y*2.133,(.33,4.266,.34),'plank')
            s.box(q+Y*.248,(.51,.496,.51),GOLD)
            for edge in [-1,1]:
                s.beam(q+Y*3.34,q+Y*4.144+Z*edge*.707,.17,BOARD)
        s.box((cx+dx,4.178,.125),(.248,.243,6.873),BOARD)
    for z in [-3.154,-1.647,0,1.647,3.366]:
        s.box((cx,4.16,z),(4.254,.198,.189),BOARD)
    for side in [-1,1]:
        for i in range(13):
            z=-3.223+(i+.5)*6.71/13
            s.box((cx+1.996*side,4.257,z),(.065,.45,.513),CLARET if i%3 else WHITE)
    s.rung(cx-2.155,0.,4.52,-X,BOARD)
    # The square has a straight duelling lane, with a pair of low rush lanes
    # and enough space behind each to strafe or set up an amber-box jump.
    wall(s,6.065,-2.28,.69,5.673,1.134)
    crate(s,7.8,-3.856,2.7,2.3,1.244,style=1,code='D')
    rack(s,6.67,5.35,2.15,2.31,2.48,0,2,'7')
    crate(s,4.643,5.458,1.792,1.923,1.245,style=0)
    wall(s,3.229,12.214,3.73,.65,.926)
    crate(s,5.968,12.018,1.662,1.833,1.212,style=2)
    wall(s,22.446,3.621,2.767,8.474,2.845,PLASTER,.64)
    crate(s,22.421,8.992,2.26,2.21,1.414,style=1,code='B')
    crate(s,20.007,4.678,1.91,2.546,1.375,style=1)
    rack(s,22.643,-16.381,2.519,3.33,2.584,2,2,'H')
    crate(s,22.911,-13.697,2.136,1.947,1.274,style=1)
    rack(s,21.672,16.126,2.915,2.953,2.52,0,2,'A')
    crate(s,19.06,16.229,2.18,2.43,1.218,style=2)
    s.region('01 · Freight lanes')
    crate(s,-10.4,17.65,2.889,2.672,1.22,code='K')
    rack(s,-10.4,14.80,2.894,2.823,2.44,0,2,'A')
    crate(s,-12.712,15.476,1.69,1.973,1.185,style=1)
    crate(s,-22.12,-2.48,1.697,2.264,1.19,style=1,code='2')
    rack(s,-22.12,-5.24,1.699,2.427,2.41,1,2,'2')
    crate(s,14.6,16.47,2.729,2.75,1.72,style=2,code='3')
    rack(s,14.6,13.56,2.821,2.913,3.44,2,2,'B')
    rack(s,-18.146,18.58,2.72,2.656,2.51,1,2,'H')
    crate(s,-20.624,18.416,2.093,2.25,1.215,style=1)
    crate(s,-5.068,16.85,2.242,2.464,1.234,style=0,code='R')
    rack(s,8.441,18.32,2.764,2.584,2.524,0,2,'07')
    crate(s,6.176,18.437,1.66,1.822,1.197,style=0)


def borders(s):
    s.region('05 · Ramparts')
    for n,r,size in [(Z,23.65,52),(-Z,23.65,52),(X,26,48.9),(-X,26,48.9)]:
        u=Y.cross(n)
        p=-n*(r+.382)
        w,d=(size,.764) if n.z else (.764,size)
        height=6.93 if n.z else 7.64
        wall(s,p.x,p.z,w,d,height,PLASTER,1.03)
        # Keep the skyline separate from the playable walls.
        s.hit(p+Y*12,(w,12.,d))
        for j in range(9):
            q=-n*r+u*((j-4)*5.81)
            if j in [0,3,6,8]:
                s.box(q+Y*height*.5,(.747,height+.18,.36),MASON,(u,Y,n),detail=1.7)
                s.box(q+Y*(height-.174),(.943,.347,.53),SILL,(u,Y,n))
                if j in (3,6): lantern(s,q+Y*3.01+n*.18,n)
            elif j!=4:
                shutter(s,q+Y*4.813,n,1.19,1.616)
                if j%2: shutter(s,q+Y*4.813-u*1.948,n,.86,1.35)
        doors(s,-n*(r-.024),n,4.74,3.08)
        for i in range(14):
            q=-n*r+u*((i-6.5)*3.624)
            s.box(q+Y*5.945,(.17,.17,.61),BOARD,(u,Y,n))
        for i in range(7):
            a=-n*(r-.38)+u*(7.16*(i-3.5))+Y*5.963
            s.wire(a,a+u*7.16,.42,IRON,.024,7)

def create():
    s=Site('pass',2683)
    s.floor(53.,48.48,FLOOR)
    span(s)
    town(s)
    borders(s)
    skyline(s)
    streets(s)
    s.cameras=[('Customs court',(.12,1.67,12.721),(.61,2.24,-8),22),
               ('Gatehouse',(-11.38,5.2,9.445),(.76,3.13,-8.21),22),
               ('Viaduct',(5.91,6.57,-10.934),(-6.123,2.61,8.52),21),
               ('Entire site',(21,51,34),(0,0,0),24)]
    return s


def turret(s,x,z,h,r,roof=False):
    s.part('Boundary watch')
    b=Vector((x,0,z))
    s.box(b+Y*(h*.5),(r*2,h,r*2),PLASTER)
    for level,d,extra,mat in [(h-2.87,.39,.18,MASON),(h-2.59,.13,.28,GOLD),(h-.351,.281,.213,SILL),(h,.398,.335,SILL)]:
        s.box(b+Y*level,(r*2+extra,d,r*2+extra),mat)
    for n in [Z,X,-Z,-X]:
        u=Y.cross(n)
        p=b+n*(r+.034)+Y*(h-1.67)
        for j in [-.514,0,.514]:
            q=p+u*j*r
            s.box(q,(r*.32,1.324,.137),MASON,(u,Y,n))
            s.box(q+n*.093,(r*.226,1.186,.069),SHADE,(u,Y,n))
            for f in [-.135,.135]:
                s.box(q+n*.145+u*f*r,(.056,1.25,.067),BOARD,(u,Y,n))
        for j in [-.91,-.523,-.13,.27,.67]:
            q=b+n*(r+.037)+u*j*r
            s.box(q+Y*(h-3.295),(.16,.174,.686),BOARD,(u,Y,n))
            if not roof: s.box(q+Y*(h+.444),(r*.217,.668,.365),CHIP,(u,Y,n))
    if roof:
        top=b+Y*(h+.113)
        s.pipe(top,top+Y*.474,r*.94,SILL,20)
        for j in range(7):
            a,beta=(j/7)*pi*.5,((j+1)/7)*pi*.5
            lo=r*.9*sin(a)+.474
            hi=r*.9*sin(beta)+.474
            s.pipe(top+Y*lo,top+Y*hi,r*.879*cos(a),tint((9,0x95c9b9),.92+j*.014),20,max(.041,r*.879*cos(beta)),False)
        end=top+Y*(r*.9+.43)
        s.pipe(end,end+Y*1.245,.096,RUST,8,.024)
        s.pipe(end+Y*.228,end+Y*.458,.172,BRIGHT,9,.134)
    else:
        tip=b+Y*(h+3.6)
        s.pipe(tip-Y*3.81,tip,.072,BOARD,8,.04)
        banner(s,tip-Y*.09,X,2.66,1.113,CLARET)

def banner(s,p,u,length,height,color):
    s.part('Pennants')
    lateral=Y.cross(u)
    def cloth(a,b):
        return (p+u*(length*a)+lateral*(.18*sin(a*7+b*.61)*a)
            -Y*(a*.16+.079*sin(4*a)*sin(a*9)+height*b))
    for j in range(10):
        a,b=j/10,(j+1)/10
        for lo,hi in [(0,.16),(.16,.222),(.222,.77),(.77,.832),(.832,1.)]:
            row=[cloth(a,lo),cloth(b,lo),cloth(b,hi),cloth(a,hi)]
            mat=color if lo not in [.16,.77] else WHITE
            coords=[(a,lo),(b,lo),(b,hi),(a,hi)]
            s.face(row,mat,coords,shade=False)
            s.face(row[::-1],mat,coords[::-1],shade=False)

def skyline(s):
    s.region('06 · Towers and mountains')
    # Distant silhouettes are colour separation for the four compass points.
    for i in range(26):
        angle=i*TAU/26
        dist=rng.uniform(57,78)
        s.part('Mesa')
        scarp(s,(dist*cos(angle),-4,dist*sin(angle)),rng.uniform(13,25),rng.uniform(13,32),(7,0xf3c3ac))
    for n,r in [(Z,25.),(-Z,25.),(X,27.),(-X,27.)]:
        u=Y.cross(n)
        for i in range(9):
            s.part('Terrace')
            q=-n*(r+rng.uniform(3.4,8.))+u*((i-4.)*6.56+rng.uniform(-2.,2.))
            h=rng.uniform(7.655,11.13)
            w=rng.uniform(4.82,8.2)
            s.box(q+Y*h*.5,(w,h,5.19),rng.choice([PLASTER,LIME,LIME,OCHRE]),(u,Y,n),shade=False)
            for t,mat,ext in [(h-.1,SILL,.24),(h-.51,MASON,.11)]:
                s.box(q+Y*t,(w+ext,.201,5.19+ext),mat,(u,Y,n),shade=False)
            if h>8.89:
                for j in [-1,0,1]:
                    a=q+u*w*j*.248+Y*(h-1.91)+n*2.627
                    s.box(a,(.814,1.121,.071),MASON,(u,Y,n),shade=False)
                    s.box(a+n*.047,(.63,.979,.043),SHADE,(u,Y,n),shade=False)
                    for side in [-1,1]:
                        s.box(a+n*.08+u*.451*side,(.228,1.041,.113),BOARD,(u,Y,n),shade=False)
            for j in range(5):
                s.box(q+u*((j-2)*w*.179)+Y*(h-.83)+n*2.579,(.154,.168,.812),BOARD,(u,Y,n),shade=False)
    for x,z,h,r,dome in [(-7.7,-28.53,14.64,2.631,True),(15.82,-30.69,12.2,2.21,False),
                         (-30.54,6.741,13.74,2.14,False),(29.654,-14.12,12.4,2.4,True),
                         (11.59,29.56,13.13,2.91,False)]:
        turret(s,x,z,h,r,dome)
    for x,z,h in [(-14.93,-24.99,10.84),(-21.42,-26.07,12.3),(1.84,-24.76,9.72),
                  (18.64,-24.73,10.86),(26.98,4.85,11.264),(28.09,9.76,10.02),
                  (-27.34,-5.724,9.638),(-28.146,3.729,11.263),(-8.12,25.39,11.774)]:
        palm(s,x,z,h)
    s.region('07 · Utility lines')
    s.part('Pulleys')
    for x,z,h in [(-16.22,12.24,7.52),(-15.78,-12.05,8.127),(19.535,-12.32,7.996),(17.93,11.73,7.392)]:
        start=Vector((x,h,z))
        base=Vector((x,3.47,z))
        s.beam(base,start,.108,BOARD)
        s.beam(start-X*.734-Y*.239,start+X*.734-Y*.239,.102,BOARD)
        for side in [-1,1]:
            q=start+X*.53*side
            s.pipe(q-Y*.23,q,.068,IRON,8)
    for a,b in [((-16.22,7.52,12.24),(-15.78,8.127,-12.05)),((19.535,7.996,-12.32),(17.93,7.392,11.73)),
                ((19.535,7.996,-12.32),(26.04,6.25,-19.07)),((-16.22,7.52,12.24),(-25.91,6.45,16.55))]:
        for side in [-1,1]:
            s.wire(v(a)+X*.53*side,v(b)+X*.53*side,1.+.245*side,r=.027,n=18)
    for n in [Z,-Z]:
        p=n*(-23.61)+Y*5.71
        s.part('Canvas pennant')
        for side in [-1,1]:
            q=p+X*3.952*side
            s.box(q-Y*1.136,(1.024,2.271,.076),CLARET)
            s.box(q-Y*1.961,(1.036,.106,.089),WHITE)
            s.box(q-Y*1.754,(1.036,.067,.089),WHITE)
            s.beam(q-X*.642,q+X*.642,.098,BOARD)
            stencil(s,q-Y*.948+n*.058,n,'A' if n.z>0 else 'B',.743,WHITE)


def valance(s,p,n,w,d,colour):
    """A curved canvas sunshade on a slim timber cantilever."""
    s.part('Street awning')
    u=Y.cross(n)
    for side in [-1,1]:
        base=p+u*(w*.474*side)
        tip=base+n*d-Y*.436
        s.beam(tip,base-Y*1.213,.085,BOARD)
        s.beam(tip,base-Y*.203,.093,BOARD)
        s.box(base-Y*.694,(.137,1.342,.119),BOARD,(u,Y,n))
    end=p+n*d-Y*.469
    s.beam(end-u*(w*.518),end+u*(w*.518),.087,WOOD)
    count=ceil(w/.41)
    for i in range(count):
        mat=colour if i%4 in (1,2) else (0,0xe5cba3)
        left=p+u*w*(i/count-.5)
        def curve(t,a):
            return left+u*(w/count*a)+n*d*t-Y*(.457*t+.189*sin(t*pi)+.033*sin(a*pi))
        for j in range(5):
            a,b=j/5,(j+1)/5
            for start,finish in [(0,.5),(.5,1)]:
                row=[curve(a,start),curve(b,start),curve(b,finish),curve(a,finish)]
                s.face(row,mat,shade=False)
                s.face(row[::-1],tint(mat,.846),shade=False)
        origin=curve(1,0)+n*.032
        strip=[origin-Y*.046+u*(w/count*j/6)-Y*(.195+.097*sin(pi*j/6)) for j in range(7)]
        hem=[origin]+strip+[curve(1,1)+n*.032]
        s.face(hem,mat,shade=False)
        s.face(hem[::-1],mat,shade=False)

def relief(s,p,n,width,colour):
    """Diamond border set into the lintel rim."""
    u=Y.cross(n)
    s.box(p,(width,.244,.042),colour,(u,Y,n),shade=False)
    for side in [-1,1]:
        s.box(p+Y*.132*side,(width,.041,.078),GOLD,(u,Y,n),shade=False)
    count=round(width/.33)
    for j in range(count):
        c=p+n*.024+u*((j+.5)/count-.5)*width
        for r,col in [(.097,WHITE),(.059,colour)]:
            s.face([c-u*r,c-Y*r,c+u*r,c+Y*r],col,shade=False)
            c+=n*.008

def rosette(s,p,r):
    """Sun compass inlaid into the open plaza. No step in the collider."""
    s.part('Inlaid sun')
    colour=(0,0xab9c87)
    def corner(i,rad):
        return p+r*rad*(X*sin(i*pi/8)+Z*cos(i*pi/8))
    for i in range(16):
        for a,b,col in [(1.02,1.046,MASON),(.914,1.,SEA if i%2 else colour),(.751,.789,colour),(.155,.192,SEA)]:
            s.face([corner(i,a),corner(i,b),corner(i+1,b),corner(i+1,a)],col,shade=False)
    for i in range(8):
        k=i*2
        tip=corner(k,.735 if i%2 else .93)
        c=corner(k,.216)
        for side in [1,-1]:
            wing=corner(k+side*.77,.361)
            tri=[c,tip,wing]
            s.face(tri if side==1 else tri[::-1],(0,0xbcb09a) if side==1 else (0,0x7b887c),shade=False)

def streets(s):
    s.region('08 · Market detail')
    valance(s,Vector((-25.91,5.064,-.18)),X,6.297,1.245,SEA)
    valance(s,Vector((25.91,4.967,.13)),-X,6.358,1.342,CLARET)
    valance(s,Vector((.01,4.732,23.535)),-Z,5.89,1.192,(0,0x975535))
    for n in [Z,-Z]:
        s.part('Gate trim')
        relief(s,-n*23.571+Y*4.109,n,5.298,SEA if n==Z else CLARET)
        for x in [-3.04,3.04]:
            lantern(s,-n*23.617+Y*2.86+X*x,n,0xffcf86,3.88)
    for n in [Z,-Z]:
        s.part('Arch ornament')
        for x in [-9.8,1.]:
            base=Vector((x,4.247,-9.90))+n*2.33
            # The short center stone carries a two-tone terracotta seal.
            s.pipe(base,base+n*.041,.171,tint(GOLD,.782),8,shade=False)
            s.pipe(base+n*.039,base+n*.063,.126,SEA,8,shade=False)
            s.box(base+n*.074,(.107,.107,.028),GOLD,(Y.cross(n),Y,n),shade=False)
        for x,w in [(-12.644,1.937),(3.781,1.846),(8.384,4.96)]:
            relief(s,Vector((x,4.151,-9.90))+n*2.239,n,w,CLARET)
    s.part('Baked tiles')
    relief(s,Vector((-14.128,3.181,12.966)),Z,4.16,SEA)
    relief(s,Vector((14.61,4.197,12.079)),Z,7.289,CLARET)
    relief(s,Vector((16.907,3.646,-5.951)),Z,5.667,(0,0x98674d))
    rosette(s,Vector((.89,.014,-4.134)),2.197)
    for x,z,n in [(-21.023,14.032,X),(-4.83,3.461,X),(12.661,3.41,Z),(17.731,-4.576,Z),(2.574,-16.664,Z)]:
        s.part('Rain channel')
        u=Y.cross(n)
        start=Vector((x,.011,z))
        s.box(start,(.372,.024,2.497),tint(MASON,.639),(u,Y,n),shade=False,omit='y')
        for j in range(12):
            s.box(start+n*((j-5.5)*.206)+Y*.017,(.253,.014,.056),SHADE,(u,Y,n),shade=False,omit='y')
