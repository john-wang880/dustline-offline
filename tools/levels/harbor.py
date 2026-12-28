"""Redwater dry dock. Coordinates are metres; +Z is the customs entrance.

The quay, deck plates, ship, ramps, gangways and crates all derive their
visual and collision bounds from one measurement. The breakwater and ships
outside the safety rail are a separate, non-playable offshore layer.
"""
from props import *
from citadel import wall, shutter, arch, doors, banner, valance
from works import bridge, column, painted, louvre

SLAB=(13,0xe8dfce)
LIME=(11,0xf8f0dc)
SAND=(2,0xe5c59c)
KEY=(3,0xf8e6c7)
RUSTIC=(9,0xef7357)
GREEN=(9,0x3ba49b)
AZURE=(9,0x68a1d3)
MINT=(9,0x8ed8cf)
INDIGO=(6,0x234462)
IVORY=(6,0xfff7e3)
IRONBLUE=(8,0x465b65)
OXIDE=(6,0xc44f31)
DEEP=(0,0x263847)
PANEL=(0,0x356c79)
COPPER=(8,0xc97849)
PEEL=(0,0xf9ad24)
SHADOW=(0,0x25242a)
SOLAR=(14,0xffab56)
AQUA=(14,0x8ce8ff)
INK.update({'G':['451605011030414222'],'J':['1646413001'],
            'O':INK['0'][:1],'Q':INK['0'][:1]+['2240'],'U':['060110304146'],'Z':['06460040']})

def stripe(s,p,u,span,mat=YELLOW,width=.10):
    s.box(p,(span,.013,width),mat,(u,Y,u.cross(Y)),shade=False,omit='y')

def logo(s,p,n,r,mat=WHITE):
    """A compass rose cut into three strips, painted on steel."""
    u=Y.cross(n)
    for i in (-1,0,1):
        a=p+u*(i*.71*r)
        scale=.61 if i else .92
        left=a-u*(.32*r)
        right=a+u*(.32*r)
        hi=a+Y*(scale*r)
        lo=a-Y*(scale*r)
        s.face([left+Y*(.08*r),hi,right+Y*(.08*r)][::-1],mat,shade=False)
        s.face([left-Y*(.08*r),lo,right-Y*(.08*r)],mat,shade=False)

def safety(s,p,u,len_m,w=.32,colors=(YELLOW,SHADOW)):
    z=u.cross(Y)
    count=ceil(len_m/(w*1.31))
    step=len_m/count
    center=p-u*len_m*.5
    for i in range(count):
        a=center+u*(step*i)
        b=a+u*step
        s.face([a+z*w*.5,b+z*w*.5,b+u*w*.65-z*w*.5,a+u*w*.65-z*w*.5],
               colors[i%2],shade=False)

def container(s,x,z,w,d,h,paint=RUSTIC,code='07',base=0,solid=True):
    s.part('Reefer '+code)
    p=Vector((x,base+h*.5,z))
    if solid: s.hit(p,(w,h,d),'rung')
    s.box(p,(w-.097,h-.078,d-.097),paint,detail=1.7,omit='y' if base==0 else '')
    for n,span,depth in [(Z,w,d),(-Z,w,d),(X,d,w),(-X,d,w)]:
        u=Y.cross(n)
        q=p+n*(depth*.5-.032)
        a=(u,Y,n)
        for sign in (-1,1):
            s.box(q+u*(sign*(span*.5-.071)),(.142,h,.071),tint(paint,.73),a)
            s.box(q+Y*(sign*(h*.5-.071)),(span,.142,.064),tint(paint,.71),a)
        if span>=depth:
            n_ribs=ceil(span/.41)
            for i in range(n_ribs):
                at=q+u*(span*((i+.5)/n_ribs-.5))
                s.box(at,(.132,h-.36,.062),tint(paint,1.015),a,local=True)
            if code and span>3.5 and h>1.5:
                mid=q+n*.05-u*(span*.21)
                s.box(mid,(1.56,1.22,.042),tint(paint,.76),a)
                logo(s,mid+n*.024,n,.54)
                stencil(s,q+n*.044+u*span*.229+Y*(h*.19),n,code,min(.45,h*.23),WHITE)
        else:
            for sign in (-1,1):
                c=q+u*sign*span*.233
                s.box(c,(span*.442,h-.44,.058),tint(paint,.89),a)
                for t in [-.27,.27]:
                    b=c+u*(span*.405*t)+n*.046
                    s.box(b,(.045,h-.319,.042),RIM,a)
                    s.box(b-Y*h*.17,(.179,.041,.056),WHITE,a)
            for side in [-1,1]:
                for level in [-.32,0,.32]:
                    s.box(q+u*(span*.435*side)+Y*h*level+n*.038,(.189,.069,.043),IRON,a)
            if code: plaque(s,q+n*.048+Y*h*.246,n,code,.197,DEEP)
    top=p+Y*h*.5
    s.box(top-Y*.02,(w,.04,d),paint,detail=1.44,omit='y')
    for i in [-1,1]:
        stripe(s,top+Z*(d*.5-.119)*i+Y*.006,X,w-.16,tint(paint,.62))
        stripe(s,top+X*(w*.5-.119)*i+Y*.006,Z,d-.16,tint(paint,.62))

def platform(s,x,z,w,d,h,paint=GREEN,mark='01'):
    """Painted steel cargo platform. Keep the entire space below traversable."""
    s.part('Loading apron '+mark)
    s.block(x,z,w,d,h,IRONBLUE,h-.51,'rung')
    s.box((x,h-.04,z),(w+.024,.083,d+.024),RIM,detail=1.24)
    for n,span,depth in [(Z,w,d),(-Z,w,d),(X,d,w),(-X,d,w)]:
        u=Y.cross(n)
        m=Vector((x,h,z))+n*depth*.5
        s.box(m-Y*.257,(span,.273,.105),paint,(u,Y,n))
        s.box(m-Y*.47,(span+.08,.09,.192),RUST,(u,Y,n))
        stripe(s,m-n*.18+Y*.009,u,span-.34,BRIGHT)
        if n.z>0: plaque(s,m+n*.082-Y*.27,n,mark,.22,DEEP)
    for a in [-1,1]:
        for b in [-1,1]:
            p=Vector((x+a*(w*.5-.56),0,z+b*(d*.5-.56)))
            column(s,p,h-.44,.657)
            for axis in (X*a,Z*b):
                s.beam(p+Y*(h-1.08),p-axis*.94+Y*(h-.47),.118,paint)
    lantern(s,(x-w*.5+.6,2.76,z+d*.5-.269),Z,0xffc060,3.84)

def sheds(s):
    s.region('01 · Old customs')
    s.part('Customs house')
    wall(s,-15,18,12.8,6.4,3.65,LIME)
    for x in [-19.55,-10.51]:
        shutter(s,(x,1.97,21.219),Z,1.39,1.5)
        lantern(s,(x-1.13,2.64,21.21),Z)
    doors(s,(-12.46,0,14.78),-Z,3.47,2.66)
    plaque(s,(-14.,3.05,21.232),Z,'A1',.385,OXIDE)
    plaque(s,(-8.569,2.76,16.08),X,'01',.392,DEEP)
    s.stair(-18,11.55,3.5,6.5,3.65,-Z)
    s.rung(-8.46,18.6,3.65,X)
    crate(s,-14,25.2,2.54,2.46,1.22,style=0,code='A')
    rack(s,-14,22.35,2.55,2.28,2.44,0,2,'A')
    wall(s,-11.65,15.18,4.2,.44,4.32,KEY,0,base=3.65)
    stripe(s,Vector((-20.93,3.659,18.7)),Z,4.36)
    s.region('02 · Pilot gallery')
    platform(s,-29,14.6,9.6,12.3,4.2,GREEN,'A2')
    s.stair(-28.84,24.57,3.4,7.64,4.2,Z,steel=True)
    s.rung(-33.92,15.71,4.2,-X,IRONBLUE)
    crate(s,-32.31,10.17,1.981,1.917,1.28,4.2,1,'A')
    crate(s,-26.572,13.58,2.14,2.41,1.26,style=2,code='03')
    s.region('03 · Western station')
    s.part('Pilot house')
    wall(s,-33,-4.985,7.2,5.21,3.56,SAND)
    s.stair(-33,-10.92,3.36,6.66,3.56,-Z)
    s.rung(-36.732,-4.65,3.56,-X)
    for x in [-35.29,-30.63]:
        shutter(s,(x,1.955,-2.362),Z,1.12,1.39)
    doors(s,(-29.38,0,-4.975),X,2.74,2.411)
    plaque(s,(-33,2.83,-2.34),Z,'B1',.354,DEEP)
    lantern(s,(-29.32,2.714,-3.94),X,0xffc969,4.53)
    crate(s,-33,1.52,1.896,2.18,1.19,style=1,code='B')
    rack(s,-33,-1.24,1.887,2.082,2.41,1,2,'B')
    s.part('Signal bridge')
    bridge(s,(-26.6,0,-4.25),(-10,0,-4.25),4.74,4.92,False)
    for x in (-25.26,-12.08):
        for z in (-5.94,-2.56):
            column(s,Vector((x,0,z)),4.584,.784)
    for n in [Z,-Z]:
        for x in [-25.26,-12.08]:
            lantern(s,(x,3.32,-4.25+n.z*2.14),n,0x78dffa,4.)
    s.rung(-20,-1.72,4.92,Z,IRONBLUE)
    crate(s,-16.6,-4.25,1.8,1.8,1.18,4.92,0,'B')
    # A low air duct, with a second ledge reached via a single box.
    s.part('Ventilation duct')
    wall(s,-13,2.291,5.3,.724,2.43,IVORY)
    wall(s,-13,5.509,5.3,.724,2.43,IVORY)
    wall(s,-13,3.9,5.3,2.558,2.43,IVORY,0,base=1.596)
    for n in [X,-X]:
        mid=Vector((-13,1.99,3.9))+n*2.675
        safety(s,mid+Y*.44,Y.cross(n),2.11,.153)
        plaque(s,mid,n,'>>>',.246,DEEP,YELLOW)
        lantern(s,mid+Y.cross(n)*1.58,n,0xffb742,2.38)
    s.rung(-11.46,6.012,2.43,Z)
    crate(s,-14.47,7.02,1.77,2.03,1.216,style=3)

def tranship(s):
    s.region('04 · Gantry walk')
    platform(s,-4.75,-4.25,4.5,5.34,4.22,AZURE,'B2')
    bridge(s,(-4.75,0,-6.92),(-4.75,0,-16.5),3.85,4.22,True)
    for x in [-6.33,-3.17]:
        column(s,Vector((x,0,-13.38)),3.87,.48)
    s.rung(-4.75,-1.442,4.22,Z,IRONBLUE)
    # There is no collision-free shortcut through the deck. Both ramps
    # have a real approach and there are three breaks in the low rail.
    s.region('05 · Passenger terminal')
    s.part('Ferry stop')
    wall(s,-2.5,-19.7,19,6.4,4.22,LIME,.73)
    for n in [Z,-Z]:
        for x in [-10.4,-8.31,-1.32,.37,4.95]:
            p=Vector((x,2.437,-19.7))+n*3.214
            shutter(s,p,n,1.192,1.758)
        doors(s,Vector((2.61,0,-19.7))+n*3.22,n,2.48,2.89)
        lantern(s,Vector((3.91,2.91,-19.7))+n*3.211,n,0xffbc6e,4.77)
        plaque(s,Vector((-5.21,3.451,-19.7))+n*3.25,n,'PIER  6',.475,DEEP)
    s.stair(-16,-19.98,3.37,8.,4.22,-X)
    s.rung(7.13,-18.52,4.22,X)
    for x in [-9.,1.08]:
        wall(s,x,-22.53,4.46,.49,4.966,KEY,0,base=4.22)
    container(s,-25.94,-17.22,3.57,8.57,2.62,GREEN,'B3')
    container(s,-25.94,-17.22,3.57,8.57,2.62,AZURE,'B4',2.62)
    s.rung(-25.51,-12.79,5.24,Z)
    crate(s,-22.8,-14.17,2.39,2.26,1.27,style=3)
    rack(s,-36.47,-21.54,3.05,2.38,2.46,0,2,'42')
    crate(s,-37.17,-19.27,1.82,1.93,1.23,style=1)
    container(s,-18.92,-27.45,7.63,3.27,2.334,RUSTIC,'04')
    s.rung(-17.45,-25.68,2.334,Z)
    crate(s,-13.792,-28.03,2.37,2.15,1.279,style=0)
    container(s,5.91,-27.64,6.6,3.06,2.46,MINT,'18')
    crate(s,1.51,-28.,2.08,2.16,1.27,style=0)
    s.rung(6.94,-25.97,2.46,Z)

def cabin(s,x,z,w,d,base,h,code='06',solid=True):
    top=base+h
    if solid: s.hit((x,base+h*.5,z),(w,h,d),'rung')
    p=Vector((x,base,z))
    s.box(p+Y*h*.5,(w,h,d),IVORY,detail=1.14)
    s.box(p+Y*(h-.158),(w+.118,.314,d+.121),OXIDE)
    for n,span,depth in [(Z,w,d),(-Z,w,d),(X,d,w),(-X,d,w)]:
        u=Y.cross(n)
        plane=p+n*(depth*.5+.011)
        count=max(3,round(span/1.185))
        for i in range(count):
            q=plane+Y*(h*.63)+u*span*((i+.5)/count-.5)
            s.box(q,(span/count-.13,h*.326,.06),IRONBLUE,(u,Y,n))
            s.box(q+n*.037,(span/count-.245,h*.326-.111,.034),PANEL,(u,Y,n))
            s.box(q+Y*(h*.104)+n*.047,(span/count-.241,h*.054,.032),(0,0x6396a1),(u,Y,n))
        s.box(plane+Y*h*.13,(span,.133,.033),INDIGO,(u,Y,n))
        if n.z:
            stencil(s,plane+Y*h*.31+n*.027,n,code,.453,OXIDE)

def bollard(s,p,n,r=.124):
    p=v(p)
    s.box(p+Y*.033,(r*4.19,.066,r*2.65),IRONBLUE,(Y.cross(n),Y,n))
    for i in [-1,1]:
        q=p+Y.cross(n)*(r*1.23)*i
        s.pipe(q,q+Y*(r*2.62),r,IRON,8)
        s.pipe(q+Y*(r*2.52),q+Y*(r*3.06),r*1.2,PEEL,10)

def keel(s):
    s.region('06 · Dry dock')
    s.part('Tide runner hull')
    # Midbody, transom, three stepped bow plates. The sharp end points to sea.
    for x,z,w,d in [(17.56,2.36,11.6,34.88),(17.56,-16.06,8.36,1.96),(17.56,-17.92,4.56,1.76)]:
        s.block(x,z,w,d,4.85,INDIGO,0,'rung',visual=False)
        s.box((x,.446,z),(w,.892,d),OXIDE,detail=1.04,omit='y')
        s.box((x,2.581,z),(w,3.38,d),INDIGO,detail=1.38,omit='y')
        s.box((x,4.23,z),(w+.043,.123,d+.047),WHITE)
        s.box((x,4.479,z),(w,.387,d),OXIDE,omit='y')
        s.box((x,4.753,z),(w+.064,.194,d+.054),RIM,detail=1.22)
        for side in [-1,1]:
            stripe(s,Vector((x+side*(w*.5-.19),4.862,z)),Z,d-.32,YELLOW)
    for n in [X,-X]:
        for z in [-12.72,-10.34,-8.,-5.6,-3.18,-.79,1.58,3.97,6.36,8.754,11.16,13.51,15.84,18.27]:
            c=Vector((17.56,3.46,z))+n*5.819
            s.pipe(c-n*.01,c+n*.078,.276,RIM,12)
            s.pipe(c+n*.078,c+n*.09,.2,DEEP,12)
            s.pipe(c+n*.089,c+n*.094,.152,PANEL,12)
            if z in [-8.,3.97,15.84]: lantern(s,c+Y*.62,n,0xffbd67,4.7)
        for z in [-10.38,2.74,14.86]:
            c=Vector((17.56,1.948,z))+n*5.827
            stencil(s,c,n,'TIDE 06',.653,WHITE)
            logo(s,c-Y.cross(n)*3.076,n,.485,YELLOW)
    stencil(s,(14.536,3.08,19.832),Z,'06',.924,WHITE)
    stencil(s,(21.203,2.07,19.832),Z,'TIDE',.638,WHITE)
    safety(s,Vector((17.56,4.861,19.557)),X,10.8,.302)
    # Stack C requires a crouch-jump. Both boxes have a broad landing side.
    crate(s,18,24.28,2.84,2.46,1.72,style=3,code='C')
    rack(s,18,21.37,2.88,2.46,3.44,3,2,'C')
    s.rung(11.624,13.32,4.85,-X)
    s.rung(23.496,2.2,4.85,X)
    s.rung(11.624,-11.485,4.85,-X)
    s.stair(7.37,.47,3.54,8.78,4.85,-X,steel=True)
    s.stair(27.665,-10.39,3.24,8.61,4.85,X,steel=True)
    s.part('Bridge cabin')
    cabin(s,17.56,5.84,5.72,5.02,4.85,3.28)
    # Low staircase from the deck leads onto the pilothouse.
    s.stair(17.56,11.49,2.67,6.28,3.28,Z,4.85,True)
    for side in [-1,1]:
        for z in [-6.,10.47]:
            s.block(17.56+side*5.56,z,.48,3.11,5.52,IVORY,4.85,'rung')
    container(s,17.52,-6.32,3.87,6.6,2.38,RUSTIC,'19',4.85)
    crate(s,17.41,-1.74,2.19,2.273,1.24,4.85,2,'R')
    crate(s,17.61,-10.82,2.21,2.185,1.24,4.85,0,'S')
    for x in [14.14,20.981]:
        bollard(s,(x,4.854,-15.72),Z)
    s.part('Dry dock braces')
    for x,side in [(11.76,-1),(23.36,1)]:
        for z in [-14.71,-3.56,6.58,19.35]:
            p=Vector((x,0,z))
            s.box(p+X*(side*.051)+Y*1.18,(.176,2.36,.396),RUST)
            s.box(p+X*(side*.014)+Y*1.92,(.197,.37,.419),IRON)
    s.region('07 · Container lane')
    platform(s,30.21,16.,8.02,8.,4.52,OXIDE,'C2')
    s.rung(34.342,16.3,4.52,X,IRONBLUE)
    s.stair(30.49,24.118,3.32,8.236,4.52,Z,steel=True)
    for color,mark in [(AZURE,'C3'),(RUSTIC,'C4')]:
        base=0 if color==AZURE else 2.11
        container(s,30.21,6.,5.48,6.,2.11,color,mark,base)
    s.rung(33.082,6.26,4.22,X)
    platform(s,30.21,-2.72,6.147,5.86,4.92,AZURE,'C5')
    s.rung(33.421,-3.46,4.92,X,IRONBLUE)
    crate(s,30.64,-2.61,2.04,2.09,1.26,style=1,code='F')
    container(s,36.36,-18.521,3.116,8.771,2.41,RUSTIC,'36')
    crate(s,36.233,-24.16,2.48,2.38,1.25,style=0)
    s.rung(34.671,-18.16,2.41,-X)
    container(s,20.09,-26.66,7.86,3.31,2.53,AZURE,'48')
    s.rung(18.35,-24.89,2.53,Z)
    crate(s,14.912,-26.23,2.23,2.165,1.29,style=3)
    rack(s,26.88,-19.794,2.464,2.517,2.451,2,2,'07')
    crate(s,27.07,-17.347,1.923,2.29,1.223,style=1)

def create():
    s=Site('harbor',89172)
    s.floor(85.5,65.5,SLAB)
    sheds(s)
    tranship(s)
    keel(s)
    edge(s)
    lanes(s)
    sea(s)
    s.cameras=[('Arrival',(0,1.66,25.23),(0,3.34,-7),22),
               ('Lookout',(-5.16,5.888,-15.67),(17.46,3.81,2.8),23),
               ('Bridge',(21.,6.52,14.28),(-15.,3.17,-9.),22),
               ('Entire dock',(42,74,51),(0,0,0),24)]
    return s

def crane(s,x,z,height,bearing,scale=1.,solid=False):
    s.part('Dockyard derrick')
    origin=Vector((x,0,z))
    n=X*cos(bearing)+Z*sin(bearing)
    u=Y.cross(n)
    a=(u,Y,n)
    w=3.16*scale
    if solid: s.block(x,z,w,w,7.2,INDIGO,step='rung')
    else: s.box(origin+Y*3.42,(w,7.58,w),IRONBLUE)
    for y,mat in [(.39,OXIDE),(.93,PEEL),(6.59,RUST)]:
        s.box(origin+Y*y,(w+.18,.26,w+.18),mat)
    for i in [-1,1]:
        for j in [-1,1]:
            p=origin+(X*i+Z*j)*(w*.5-.18)
            s.beam(p+Y*.3,p+Y*6.91,.408,COPPER)
        logo(s,origin+Y*3.47+Z*i*(w*.5+.02),Z*i,.92,YELLOW)
    s.pipe(origin+Y*6.91,origin+Y*height,w*.4,OXIDE,12,w*.272)
    pivot=origin+Y*height
    for level,rad,mat in [(-1.09,.41,IRONBLUE),(-.63,.55,OXIDE),(-.24,.59,IRONBLUE)]:
        s.pipe(pivot+Y*(level-.4),pivot+Y*level,w*rad,mat,12)
    s.box(pivot,(w*1.14,.574,6.2*scale),RUST,a)
    s.box(pivot-n*1.84*scale+Y*1.327,(w*1.11,2.21,3.61*scale),OXIDE,a)
    s.box(pivot-n*2.16*scale+Y*2.351,(w*1.21,.32,3.36*scale),PEEL,a)
    s.box(pivot+n*1.14+Y*1.21,(2.72,1.993,2.22),IVORY,a)
    s.box(pivot+n*1.181+Y*1.496,(2.78,.977,2.254),DEEP,a)
    s.box(pivot+n*1.141+Y*2.225,(3.,.129,2.33),PEEL,a)
    start=pivot+n*2.56+Y*.756
    crown=pivot-n*1.29+Y*(7.66*scale)
    tip=start+(n*17.1+Y*7.146)*scale
    reach=tip-start
    normal=reach.normalized().cross(u)
    for side in [-1,1]:
        root=start+u*side*.91
        head=tip+u*side*.62
        s.beam(root,head,.245,PEEL)
        s.beam(root+normal*1.611,head+normal*.89,.202,OXIDE)
        s.beam(pivot-n*3.41*scale+u*side*1.154+Y*.36,crown+u*side*.42,.262,OXIDE)
        s.beam(root,crown+u*side*.42,.216,PEEL)
        for j in range(12):
            a0=j/12
            a1=(j+1)/12
            lo=root.lerp(head,a0)
            hi=root.lerp(head,a1)
            s.beam(lo+(1.611-.721*a0)*normal*(j%2),hi+(1.611-.721*a1)*normal*((j+1)%2),
                   .128,PEEL if j%3 else OXIDE)
        s.beam(crown+u*side*.42,head+normal*.85,.061,IRONBLUE)
        s.beam(crown+u*side*.42,root.lerp(head,.52)+normal*1.27,.052,IRONBLUE)
        s.beam(head,tip-Y*(4.58*scale)+u*side*.117,.044,IRONBLUE)
    for j in range(7):
        p=start.lerp(tip,j/6)
        s.beam(p-u*(.91-.29*j/6),p+u*(.91-.29*j/6),.165,OXIDE)
    s.pipe(crown-u*.545,crown+u*.545,.416,IRON,10)
    s.pipe(tip-u*.78,tip+u*.78,.47,OXIDE,10)
    s.pipe(crown+Y*.4,crown+Y*.67,.146,SOLAR,8)
    hook=tip-Y*(4.58*scale)
    s.box(hook,(1.01,1.,.729),YELLOW,a)
    s.box(hook,(1.02,.24,.736),IRONBLUE,a)
    for i in range(6):
        def point(j):
            return hook+Y*(.33*cos(j*.785)-.79)+n*(.33*sin(j*.785))
        s.beam(point(i),point(i+1),.134,IRON)
    banner(s,crown+Y*.47-u*.415,X,2.73,1.02,RED)

def lightstation(s):
    s.part('Signal tower')
    p=Vector((-19.,1.3,-49.))
    s.pipe(p-Y*3.7,p+Y*1.43,7.,KEY,28,5.04)
    for level in range(6):
        y=level*3.82+1.43
        radius=3.87-.314*level
        s.pipe(p+Y*y,p+Y*(y+3.82),radius,IVORY if level%2==0 else OXIDE,24,radius-.314)
        n=Z*cos(.21+level*.48)+X*sin(.21+level*.48)
        s.box(p+Y*(y+1.912)+n*(radius-.123),(.611,1.118,.16),DEEP,(Y.cross(n),Y,n))
    rim=p+Y*24.35
    s.pipe(rim-Y*.39,rim+Y*.127,2.17,IRONBLUE,24,3.29)
    s.pipe(rim+Y*.127,rim+Y*.326,3.29,OXIDE,24)
    for i in range(20):
        angle=TAU*i/20
        n=Z*cos(angle)+X*sin(angle)
        near=rim+n*3.176
        s.beam(near+Y*.256,near+Y*1.66,.082,IRONBLUE)
        s.beam(near+Y*1.609-Y.cross(n)*.523,near+Y*1.609+Y.cross(n)*.523,.092,DEEP)
    s.pipe(rim+Y*.3,rim+Y*1.54,1.91,IVORY,16)
    s.pipe(rim+Y*1.543,rim+Y*3.997,1.755,LAMP,16)
    for i in range(12):
        near=rim+(X*cos(TAU*i/12)+Z*sin(TAU*i/12))*1.802
        s.beam(near+Y*1.4,near+Y*4.04,.144,DEEP)
    s.pipe(rim+Y*3.92,rim+Y*4.24,2.22,IRONBLUE,16)
    s.pipe(rim+Y*4.235,rim+Y*5.83,2.14,OXIDE,16,.43)
    s.pipe(rim+Y*5.82,rim+Y*7.62,.104,IRON,8)
    banner(s,rim+Y*7.54,X,3.44,1.476,RED)
    # Named rotor keeps the light fixture's physical centre in the glTF.
    pivot=rim+Y*2.67
    s.rotor('Beacon',pivot)
    for sign in [-1,1]:
        s.pipe(pivot+Z*sign*1.82,pivot+Z*sign*1.98,.612,IRONBLUE,12)
        s.pipe(pivot+Z*sign*1.98,pivot+Z*sign*2.03,.51,(14,0xfffbcc),12)

def freighter(s,x,z,direction=1.):
    s.part('Anchored freighter')
    p=Vector((x,-.14,z))
    s.box(p,(43,4.11,9.66),INDIGO)
    s.box(p+Y*1.684,(43.13,.64,9.7),OXIDE)
    s.box(p+X*(direction*22.77),(3,4.,6.35),INDIGO)
    s.box(p+X*(direction*25.),(1.65,3.92,3.45),INDIGO)
    x0=x-17*direction
    cabin(s,x0,z,6.,8.,1.918,6.68,'03',False)
    for xd in [x0-1.26,x0+1.26]:
        q=Vector((xd,8.37,z))
        s.pipe(q,q+Y*2.36,.63,OXIDE,8)
        s.pipe(q+Y*2.29,q+Y*2.87,.7,IRONBLUE,8)
    for k in range(6):
        for j in range(3):
            top=rng.randint(1,3)
            for layer in range(top):
                q=p+X*((k*5.51-10.89)*direction)+Z*((j-1)*2.942)+Y*(3.22+layer*2.374)
                s.box(q,(5.33,2.281,2.82),rng.choice([GREEN,RUSTIC,RUST,IVORY,AZURE,INDIGO]))
    q=p+X*(direction*20.)
    s.pipe(q+Y*2,q+Y*10.6,.143,IRONBLUE,6)
    s.wire(q+Y*9.71,Vector((x0,10.76,z)),1.2,IRONBLUE,.045)

def sea(s):
    s.region('10 · Outer roadstead')
    s.part('Tidal water')
    # Editable ocean surface. The game replaces this material with a
    # time-driven shader; there is no navigation or collision beyond the rail.
    s.rotor('Ocean',ZERO.copy())
    s.face([(-228.,-1.51,187.),(228.,-1.51,187.),(228.,-1.51,-237.),(-228.,-1.51,-237.)],
           (0,0x278894),shade=False)
    s.part('Reef')
    for x,z,r,h in [(-19.,-49.,7.11,6.4),(-27.32,-49.,6.,4.31),(-12.,-50.,5.7,4.4),
                    (-28.1,-55.,9.01,5.41),(-17.,-45.,5.61,4.2)]:
        scarp(s,(x,-2.8,z),r,h,(7,0xdbc4a9))
    lightstation(s)
    freighter(s,36.,-77.,-1.)
    freighter(s,94.,14.)
    crane(s,47.2,-9.6,14.13,pi-.187,1.13)
    crane(s,48.47,23.64,12.12,pi+.37,.88)
    s.region('Reefs')
    s.part('Volcanic islands')
    for i in range(19):
        t=-.23+i*.121
        r=rng.uniform(119.,173.)
        scarp(s,(sin(t)*r,-4.2,-cos(t)*r),rng.uniform(10.,24.),rng.uniform(8.,24.),(7,0x7892a6),False,13)
    s.region('10 · Outer roadstead')
    s.part('Channel buoys')
    for i in range(10):
        q=Vector((i*10.36-37.,-1.66,-39.-4.36*sin(i*1.599)))
        s.pipe(q,q+Y*.45,.443,OXIDE,8,.279)
        s.pipe(q+Y*.455,q+Y*1.2,.095,WHITE,7)
        s.pipe(q+Y*1.2,q+Y*1.38,.147,SOLAR,7)
    # A low pilot boat lies to the right of the approach channel.
    q=Vector((10.,-1.08,-49.76))
    s.rotor('Pilot',q)
    s.box(q,(10.11,1.43,3.42),OXIDE)
    s.box(q+X*5.75,(1.66,1.42,2.35),OXIDE)
    s.box(q+X*6.88,(.774,1.411,1.34),OXIDE)
    s.box(q+Y*.525,(10.21,.186,3.513),WHITE)
    s.box(q+Y*1.46-X*.74,(4.53,1.66,2.79),IVORY)
    s.box(q+Y*2.07-X*.74,(4.596,.682,2.853),IRONBLUE)
    s.box(q+Y*2.51-X*.74,(4.864,.262,3.059),PEEL)
    for i in range(4):
        for side in [-1,1]:
            s.box(q+Y*2.07-X*(2.38-i*1.13)+Z*side*1.469,(.084,.69,.086),IVORY)
    s.pipe(q+Y*2.4-X*1.3,q+Y*4.26-X*1.3,.086,IRON,8)
    s.pipe(q+Y*4.26-X*1.3,q+Y*4.45-X*1.3,.147,SOLAR,8)
    s.beam(q+Y*3.752-X*2.1,q+Y*3.752-X*.5,.12,IVORY)
    for i in [-3.96,-1.5,1.23,3.98]:
        for side in [-1,1]:
            p=q+X*i+Z*1.72*side
            s.pipe(p,p+Z*.23*side,.414,DEEP,9)
            s.pipe(p+Z*.23*side,p+Z*.25*side,.17,IRONBLUE,9)


def edge(s):
    s.region('08 · Sea wall')
    for inward,range_m,span in ((Z,32,85.29),(-X,42,65.29)):
        along=Y.cross(inward)
        mid=-inward*(range_m+.31)
        w,d=(span,.62) if inward.z else (.62,span)
        s.part('Guard rail')
        s.hit(mid+Y*7.,(w,14.,d))
        s.box(mid,(w,1.36,d),CEMENT,detail=1.35)
        s.box(mid-Y*1.12,(w,1.78,d),INDIGO)
        s.box(mid+Y*.644,(w,.115,d),RIM)
        for y,mat in [(1.07,IRONBLUE),(1.39,BRIGHT)]:
            s.beam(mid+Y*y-along*span*.5,mid+Y*y+along*span*.5,.071,mat)
        count=round(span/3.06)
        for index in range(count):
            c=mid+along*span*((index+.5)/count-.5)
            s.beam(c+Y*.62,c+Y*1.413,.122,IRONBLUE)
            if index%5==0:
                q=c+Y*1.43
                s.pipe(q,q+Y*3.16,.068,IRON,8)
                s.beam(q+Y*3.15,q+Y*3.15+inward*1.11,.085,IRON)
                lamp=q+Y*3.13+inward*.89
                s.box(lamp,(.61,.165,.394),IRONBLUE)
                s.box(lamp-Y*.105,(.53,.068,.35),AQUA)
                s.lights.append((lamp+inward*.46-Y*.19,0x95e1fd,6.23))
            elif index%4==0:
                bollard(s,c+Y*.71+inward*.14,inward)
            if index%2:
                safety(s,c+Y*.717+inward*.166,along,2.26,.16)
        stripe(s,-inward*(range_m-.779)+Y*.008,along,span-1.6,YELLOW,.141)
    s.region('09 · Waterfront terraces')
    for n,length,span in ((-Z,32.,85.5),(X,42.,65.4)):
        u=Y.cross(n)
        center=-n*(length+.398)
        w,d=(span,.796) if n.z else (.796,span)
        wall(s,center.x,center.z,w,d,6.13,SAND,1.02)
        s.hit(center+Y*11.5,(w,11.,d))
        count=round(span/7.93)
        pitch=span/count
        for j in range(count):
            q=-n*length+u*(j-(count-1)*.5)*pitch
            top=rng.uniform(7.23,11.1)
            color=[LIME,IVORY,KEY,SAND][j%4]
            building=q-n*4.125+Y*(top-6.016)*.5+Y*6.016
            s.box(building,(pitch-.08,top-6.016,7.66),color,(u,Y,n),detail=1.419)
            s.box(building+Y*((top-6.016)*.5),(pitch+.23,.23,8.13),KEY,(u,Y,n))
            s.box(q+u*(pitch*.5)+Y*3.092,(.567,6.22,.3),KEY,(u,Y,n),detail=1.31)
            doors(s,q+n*.021,n,3.24,2.72)
            for sign in [-1,1]:
                shutter(s,q+u*sign*2.24+Y*4.431,n,1.216,1.37)
                if top>8.72:
                    shutter(s,q-n*.244+u*sign*1.55+Y*7.644,n,1.25,1.296,False)
            if j%3!=0:
                lantern(s,q+u*2.263+Y*2.85+n*.054,n,0xffc684,4.7)
                valance(s,q+Y*3.44,n,4.041,.91,OXIDE if j%2 else PANEL)
            else: plaque(s,q+Y*3.61+n*.018,n,'PIER '+str(j+1),.396,INDIGO)
            if j%2==0:
                s.box(q-n*3.31+Y*(top+.667),(1.82,1.33,2.243),SAND)
                s.pipe(q-n*3.31+Y*(top+1.),q-n*3.31+Y*(top+4.67),.047,IRON,6)
                s.wire(q+n*.31+u*(pitch*.49)+Y*5.974,q+n*.31-u*(pitch*.49)+Y*5.974,.384,IRONBLUE,.026)
    s.part('Distant peninsula')
    for i in range(16):
        ang=-.17+i*.129
        r=rng.uniform(74.,113.)
        scarp(s,(-cos(ang)*r,-3.,sin(ang)*r),rng.uniform(13.,25.),rng.uniform(13.,37.),(7,0xe7bd97),True,9)
    for x,z,h in [(-39.8,24.36,9.47),(-39.338,-12.05,8.31),(-39.51,-26.85,10.88),
                  (-23.63,29.67,9.31),(9.21,29.54,10.04),(38.59,29.16,11.24)]:
        s.part('Planter')
        s.block(x,z,1.22,1.22,.97,KEY)
        s.hit((x,3.633,z),(.457,5.554,.457))
        palm(s,x,z,h)

def lanes(s):
    s.region('11 · Apron markings')
    s.part('Truck lane')
    for x in [-4.17,4.11]:
        for j in range(10):
            z=(j-4.5)*3.38+13.08
            if (x>0. and z<3.22) or z<1.7: continue
            stripe(s,Vector((x,.009,z)),Z,2.4,IVORY,.119)
    for x,z,w,d in [(-14.21,23.97,4.68,6.32),(18.,23.31,4.91,6.68),
                    (-32.98,.13,3.77,5.414),(28.467,-19.147,6.51,6.78),
                    (-19.,-27.46,9.417,4.82)]:
        for i in [-1,1]:
            stripe(s,Vector((x+i*w*.5,.009,z)),Z,d,YELLOW)
            stripe(s,Vector((x,.009,z+i*d*.5)),X,w,YELLOW)
    for z in [-24.,-11.32,8.6,22.]:
        x=0. if z>0. else 2.24
        q=Vector((x,.014,z))
        stripe(s,q,Z,1.878,WHITE,.42)
        s.face([q-Z*.795-X*1.08,q-Z*.795+X*1.08,q-Z*2.257],WHITE,shade=False)
    s.part('Cable duct')
    for x in [37.89,-37.98]:
        for i in range(13):
            z=4.511*(i-6)
            s.box((x,.005,z),(.223,.021,4.49),IRON,omit='y',shade=False)
            for j in range(9):
                s.box((x,.0187,z+(j-4)*.445),(.152,.009,.066),SHADOW,shade=False,omit='y')
    # Offset cover breaks the long sightlines, without blocking the
    # central north-south sparring lane and the approaches to stairs.
    rack(s,-5.68,16.93,2.782,2.426,2.469,2,2,'R2')
    crate(s,-5.66,19.17,2.12,1.809,1.184,style=0)
    crate(s,4.591,9.49,2.36,2.41,1.265,style=1)
    rack(s,6.862,10.14,2.137,2.64,2.51,0,2,'31')
    rack(s,-6.38,5.13,2.751,2.231,2.346,3,2,'81')
    crate(s,-7.01,7.242,2.185,1.91,1.2,style=2)
    crate(s,6.26,-6.67,2.42,2.33,1.247,style=0)
    rack(s,6.23,-9.116,2.514,2.39,2.416,2,2,'16')
    crate(s,-15.87,-11.17,2.48,2.21,1.22,style=3)
    rack(s,-25.21,1.96,2.33,2.624,2.48,0,2,'04')
    crate(s,-23.08,2.38,1.816,1.97,1.21,style=0)
    crate(s,37.83,10.59,2.7,2.38,1.24,style=3)
    crate(s,38.19,-.73,2.39,2.35,1.23,style=0)
    crate(s,20.62,23.34,2.194,2.32,1.22,style=0)
    rack(s,8.76,22.183,2.44,2.39,2.47,1,2,'18')
    crate(s,-8.59,27.02,2.46,2.68,1.22,style=3)
    crane(s,7.414,16.218,10.21,-.829,.92,True)
