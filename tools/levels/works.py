"""Mist Ridge. A damaged ore transfer line in a secluded mountain basin."""
from props import *
BLUE=(9,0x84c9ff)
PANEL=(6,0x657c92)
NAVY=(6,0x324658)
BEAM=(8,0xe4b58b)
ORANGE=(0,0xd47134)
ORE=(6,0xa18773)
STONE=(10,0x827b74)
COAL=(7,0x9abbdf)
GREEN=(0,0x466a5a)
STAIN=(8,0x987e67)
WALL=(6,0xb0b1b1)
PINE=(4,0xffedce)
CLEAR=(14,0xffdc91)
ALARM=(14,0xfa4c32)

def painted(s,p,n,w,h,mat=BLUE):
    """Welded sheet cladding and a tensioned frame."""
    p=v(p)
    u=Y.cross(n)
    a=(u,Y,n)
    s.box(p,(w,h,.064),mat,a,detail=1.75)
    count=ceil(w/3.23)
    for j in range(count+1):
        c=p+u*((j/count-.5)*w)+n*.044
        s.box(c,(.086,h+.019,.073),BEAM,a)
        for side in [1,-1]:
            s.box(c+n*.054+Y*(h*.5-.128)*side,(.053,.062,.043),RIM,a,shade=False)
    for side in [-1,1]:
        s.box(p+n*.048+Y*(h/2-.061)*side,(w+.07,.103,.087),BEAM,a)
    if h>2.61: s.box(p+n*.044,(w,.069,.066),RUST,a)

def shutter(s,p,n,w,h):
    u=Y.cross(n)
    a=(u,Y,n)
    c=v(p)+Y*h*.5
    s.box(c,(w+.22,h,.097),IRON,a)
    s.box(c+n*.058,(w,h,.055),PANEL,a)
    for i in range(ceil(h/.165)):
        s.box(c+n*.087+Y*(i*.165-h*.5), (w,.034,.034),RIM,a,shade=False)
    s.box(c+Y*h*.5+n*.05,(w+.283,.262,.235),RIM,a)
    for side in [-1,1]:
        q=c+u*(w*.5+.088)*side+n*.081
        s.box(q,(.151,h,.146),IRON,a)
        s.box(q+Y*(.49-h/2)+n*.076,(.164,.916,.057),YELLOW,a)

def depot(s,x,z,w,d,h,mat=BLUE,mark=''):
    s.part('Plant '+mark)
    s.block(x,z,w,d,h,STONE,0,'rung',visual=False)
    s.box((x,.36,z),(w,.72,d),WALL,detail=1.4,omit='yY')
    s.box((x,h-.13,z),(w+.067,.26,d+.067),RIM,detail=1.)
    for n,a,b in [(Z,w,d),(X,d,w),(-Z,w,d),(-X,d,w)]:
        p=Vector((x,(h+.48)*.5,z))+n*(b*.5-.032)
        painted(s,p,n,a-.08,h-.96,mat)
        if mark=='04' and n==Z:
            plaque(s,Vector((8.87,2.988,-3.624)),n,mark,.443,NAVY)
        elif mark=='02' and n==Z:
            plaque(s,Vector((12.853,3.438,13.095)),n,mark,.368,NAVY)
        elif mark and a>3.9 and n==Z:
            plaque(s,p+n*.142,n,mark,min(.66,h*.17),NAVY)
        if a>5.69:
            u=Y.cross(n)
            s.box(p+n*.102+u*(a*.3),(a*.119,h-.89,.066),ORANGE,(u,Y,n))
    # Painted rim is exactly flush with the measured landing edge.
    for face in [-1,1]:
        s.box((x,h+.005,z+face*(d*.5-.143)),(w-.168,.02,.101),YELLOW)
        s.box((x+face*(w*.5-.143),h+.005,z),(.101,.02,d-.168),YELLOW)

def bridge(s,a,b,w,h,timber=True,uprights=False):
    s.part('Oak trestle' if timber else 'Transfer conveyor')
    a,b=v(a),v(b)
    delta=b-a
    length=delta.length
    direction=delta/length
    side=Y.cross(direction)
    axes=(side,Y,direction)
    mid=(a+b)*.5+Y*h
    s.hit(mid-Y*.228,tuple(abs(side[j])*w+abs(direction[j])*length+abs(Y[j])*.456 for j in range(3)),'plank' if timber else 'rung')
    s.box(mid-Y*.267,(w-.11,.377,length),IRON,axes)
    count=ceil(length/.372)
    for i in range(count):
        c=mid+direction*length*((i+.5)/count-.5)
        s.box(c-Y*.052,(w,.104,length/count-.012),tint(PINE,rng.uniform(.83,1.)) if timber else RIM,axes,local=True)
        if i in [0,1,count-1,count-2]:
            for j in range(6):
                p=c+side*w*((j+.5)/6-.5)
                s.box(p+Y*.009,(w/6,.017,length/count-.014),BLACK if (i+j)%2 else YELLOW,axes,shade=False)
        else:
            for sign in [-1,1]:
                p=c+side*(w*.5-.16)*sign
                s.box(p+Y*.006,(.109,.012,length/count-.049),BRIGHT if i%4!=2 else IRON,axes,shade=False)
    for sign in [-1,1]:
        p=mid+side*(w*.5-.114)*sign-Y*.272
        s.box(p,(.226,.316,length),BEAM,axes)
        s.box(p-Y*.147,(.299,.068,length),IRON,axes)
        for j in range(1,count,5):
            s.box(p+direction*(length*((j+.5)/count-.5)),(.257,.315,.162),STAIN,axes)
    if uprights:
        for sign in [-1,1]:
            p=mid+side*(w*.5-.26)*sign
            column(s,p-Y*h,h-.39)
            for k in [-1,1]:
                s.beam(p-Y*1.357,p+direction*k*1.36-Y*.417,.18,BEAM)

def column(s,p,h,w=.351,solid=True):
    p=v(p)
    s.box(p+Y*.271,(w+.19,.542,w+.19),WALL)
    s.box(p+Y*h*.5,(w,h,w),STAIN)
    if solid: s.hit(p+Y*h*.5,(w,h,w),'rung')
    for level in [.61,h-.19]:
        q=p+Y*level
        s.box(q,(w+.053,.261,w+.046),ORANGE)
        s.box(q+Y*.116,(w+.096,.047,w+.096),RIM)

def ramp(s,x,z,width,length,h,n):
    s.part('Sleeper incline')
    s.ramps.append((x,z,width,length,h,atan2(n.x,n.z),0,"plank"))
    p=Vector((x,0,z))
    u=Y.cross(n)
    run=-n*length+Y*h
    down=-run.normalized()
    normal=down.cross(u)
    sloped=(u,normal,down)
    s.box(p+Y*h*.5-normal*.162,(width,.179,run.length),BOARD,sloped)
    count=ceil(run.length/.359)
    s.box(p+Y*(h*.5-.116)-n*(length*.5-.123),(width-.114,h,.196),BOARD,(u,Y,n))
    for i in range(count):
        q=p+n*(length*.5)+run*((i+.5)/count)
        s.box(q-normal*.042,(width,.084,run.length/count-.01),tint(WOOD,rng.uniform(.76,1)),sloped,local=True)
        if i%5==1:
            s.box(q+normal*.018,(width-.27,.046,.116),BOARD,sloped)
        for sign in [-1,1]:
            s.box(q+u*(width*.5-.139)*sign+normal*.005,(.089,.015,.289),YELLOW if i%6<2 else BOARD,sloped)
    for sign in [-1,1]:
        edge=p+u*(width*.5-.089)*sign
        s.box(edge+Y*h*.5-normal*.21,(.159,.326,run.length),BEAM,sloped)
        for i in range(1,6):
            q=edge+n*(length*.5)+run*(i/6.)
            s.box(q-Y*(q.y*.5+.098),(.184,q.y,.193),IRON,(u,Y,n))
        a=edge-u*.018*sign
        profile=[a+n*length*.5-Y*.049,a+run+n*length*.5-Y*.141,a-n*length*.5-Y*.156]
        s.face(profile if sign==-1 else profile[::-1],tint(BLUE,.74))


def works(s):
    s.region('01 · Mill and broken span')
    depot(s,-15.,11.15,10,7.94,3.65,BLUE,'01')
    ramp(s,-16.51,3.65,3.26,7.06,3.65,-Z)
    s.rung(-20.146,10.46,3.65,-X)
    s.rung(-12.34,7.034,3.65,-Z)
    shutter(s,(-20.093,0,13.073),-X,2.563,2.756)
    lantern(s,(-17.858,2.89,15.22),Z,0xffc479,4.794)
    lantern(s,(-18.62,2.93,7.061),-Z,0xffd898,4.465)
    bridge(s,(-10,0,9.6),(-1.42,0,9.6),3.36,3.65,True,True)
    bridge(s,(1.32,0,9.6),(9.4,0,9.6),3.36,4.11,True,True)
    for x,h in [(-5.71,3.65),(5.36,4.11)]:
        for edge in [-1,1]:
            n=Z*edge
            lantern(s,Vector((x,2.519,9.6))+n*1.625,n,0xffc775,3.49)
        for side in [-1,1]:
            for i in range(4):
                p=Vector((x+side*(2.6+.354*i),h-.42,9.6+rng.uniform(-1.37,1.37)))
                s.beam(p,p+X*side*.375-Y*rng.uniform(.09,.54),.107,BOARD)
    depot(s,12.85,9.72,6.9,6.46,4.11,(9,0xd48261),'02')
    s.stair(20.21,9.645,3.47,7.82,4.11,X,steel=True)
    s.rung(12.57,6.344,4.11,-Z)
    lantern(s,(15.58,3.18,13.08),Z,0xffc876,4.1)
    shutter(s,(12.844,0,13.105),Z,3.441,2.433)
    crate(s,14.85,7.743,1.812,1.682,1.181,4.11,3,'R')
    # Slatted crate faces and three different chains of landing heights.
    crate(s,-15.7,19.86,2.66,2.671,1.22,style=2,code='1')
    rack(s,-15.7,17.01,2.723,2.783,2.44,2,2,'1')
    crate(s,-18.121,17.751,1.95,2.51,1.211,style=2)
    rack(s,-9.28,19.46,2.819,2.576,2.575,3,2,'X')
    crate(s,-6.682,19.346,2.183,2.246,1.296,style=0)
    rack(s,-3.784,13.322,2.237,2.774,2.44,0,2,'7')
    crate(s,-3.784,16.322,2.249,2.662,1.22,style=0,code='7')
    rack(s,7.918,18.126,2.748,2.712,2.643,1,2,'K')
    crate(s,10.363,18.395,2.064,2.42,1.31,style=0)
    depot(s,18.581,19.462,6.62,4.624,2.59,BLUE,'T')
    crate(s,14.033,19.548,2.402,2.371,1.25,style=1)
    crate(s,18.497,15.792,2.987,2.567,1.297,style=0)
    crate(s,20.94,18.621,1.236,2.477,1.117,base=2.59,style=1)
    for x in [-5.71,5.36]:
        h=2.08 if x<0 else 2.54
        for z in [7.19,11.987]:
            s.lights.append((Vector((x,h,z)),0xffb461,5.67))
    s.region('02 · Hanging pallet')
    # Build through to the boundary. A 70 cm slit behind this roof was
    # wide enough to fall into but too narrow to navigate after a shove.
    depot(s,24.,-5.855,8.,7.25,4.85,BLUE,'03')
    s.rung(19.854,-5.88,4.85,-X)
    s.rung(25.185,-9.625,4.85,-Z)
    crate(s,24.4,2.21,2.928,2.782,1.72,style=0,code='3')
    rack(s,24.4,-.7,2.817,2.923,3.44,0,2,'3')
    lantern(s,(21.064,3.68,-2.112),Z,0xace6ff,4.484)
    lantern(s,(19.869,3.464,-8.25),-X,0xffdcac,4.42)
    bridge(s,(12.87,0,-5.96),(17.37,0,-5.96),3.96,4.29)
    s.rung(15.127,-8.077,4.29,-Z,BOARD)
    # Suspended pallet underneath a jib on the far side of the crushing line.
    p=Vector((23.635,10.731,-5.969))
    q=Vector((12.817,10.731,-5.969))
    for side in [-1,1]:
        b=p+Z*side
        a=q+Z*side
        s.beam(b,a,.161,BEAM,.244)
        s.beam(b+Y*1.087,a+Y*1.087,.125,BEAM)
        for j in range(9):
            v0=b.lerp(a,j/9)+Y*(1.087*(j%2))
            v1=b.lerp(a,(j+1)/9)+Y*(1.087*((j+1)%2))
            s.beam(v0,v1,.094,ORANGE)
            s.beam(v0-Z, v0+Z,.079,IRON)
        for edge in [-1,1]:
            at=Vector((15.12+edge*2.057,4.142,-5.96+side*1.783))
            top=Vector((15.12+edge*1.299,10.722,-5.96+side))
            s.pipe(at,top,.044,IRON,6)
            s.pipe(at,at.lerp(top,.18),.092,ORANGE,8)
        foot=p-Y*(p.y-4.85)+Z*side
        for i in [0,-1]:
            a=foot+X*i*1.34
            s.beam(a,b+X*i*1.34,.159,RUST)
            s.beam(a,b+X*(-1-i)*1.34,.094,BEAM)
    s.beam(q+Y*1.087-Z*1.075,q+Y*1.087+Z*1.075,.178,BEAM)
    s.pipe(q+Y*1.18,q+Y*1.285,.209,IRON,8)
    s.pipe(q+Y*1.276,q+Y*1.566,.139,ALARM,8)
    s.region('03 · Primary crusher')
    depot(s,6.355,-5.785,7.73,4.03,4.72,PANEL,'04')
    s.rung(7.793,-3.624,4.72,Z)
    shutter(s,(4.735,0,-3.61),Z,2.911,3.056)
    lantern(s,(4.711,3.505,-3.53),Z,0xffd39f,4.66)
    tube(s,[(10.268,.29,-7.148),(10.268,3.364,-7.148),(10.268,3.364,-4.49),(10.268,.19,-4.49)],.163,RUST)
    bridge(s,(6.335,0,-7.8),(6.335,0,-14.28),2.943,4.72,False,False)
    # Headframe deck, with a sheltered cut across the base of the tower.
    bridge(s,(-7.51,0,-16.925),(10.23,0,-16.925),5.29,4.72,False,False)
    depot(s,6.487,-16.924,7.182,5.18,4.264,BLUE,'05')
    for x in [-6.813,.977]:
        for z in [-18.769,-15.002]:
            column(s,(x,0,z),4.36,.582)
            for sign in [-1,1]:
                s.beam((x,2.671,z),(x+sign*1.322,4.26,z),.176,BEAM)
    s.rung(-5.34,-19.71,4.72,-Z,BOARD)
    s.stair(14.955,-17.223,3.733,9.45,4.72,X,steel=True)
    for x in [-3.233,6.631]:
        plaque(s,(x,4.384,-14.172),Z,'05',.268,NAVY,BRIGHT)
    crate(s,2.17,-17.924,2.15,2.03,1.239,base=4.72,style=0)
    for x in [-6.811,.976]:
        lantern(s,(x,2.94,-14.647),Z,0xffc171,4.2)
    rack(s,22.95,-19.462,2.87,2.52,2.368,0,2,'H')
    crate(s,23.35,-17.,2.41,2.219,1.11,style=2)
    rack(s,13.634,-11.314,2.211,2.074,2.491,2,2,'3')
    crate(s,15.854,-11.429,2.147,2.082,1.248,style=0)
    crate(s,-1.429,-10.421,2.38,2.123,1.218,style=3,code='C')

    s.lights.append((Vector((-2.44,3.399,-16.34)),0xffd485,6.114))
    s.lights.append((Vector((6.41,3.718,-10.154)),0x98caff,5.682))
    s.region('04 · West drainage cut')
    depot(s,-12.835,-17.05,5.53,6.5,3.56,(9,0xbf916d),'06')
    s.rung(-15.746,-16.22,3.56,-X)
    s.rung(-12.681,-20.449,3.56,-Z)
    lantern(s,(-15.736,2.437,-18.718),-X,0xffd284,3.845)
    crate(s,-13.41,-8.88,1.751,2.254,1.19,style=3,code='2')
    rack(s,-13.41,-11.931,1.708,3.02,2.41,3,2,'2')
    crate(s,-7.932,-7.931,2.799,2.246,1.238,style=0,code='R')
    rack(s,-7.739,-5.562,2.76,2.259,2.496,0,2,'R')
    s.part('Storm drain')
    for x in [-6.92,-3.68]:
        s.block(x,1.844,.606,5.594,2.226,WALL)
    s.block(-5.30,1.844,2.634,5.594,2.226,WALL,base=1.577)
    for z,n in [(4.678,Z),(-.985,-Z)]:
        plaque(s,(-5.3,1.876,z),n,'M',.281,NAVY)
        for x in [-6.92,-3.68]:
            lantern(s,(x,1.902,z),n,0x96ecff,2.72)
    crate(s,-8.438,2.365,2.246,2.524,1.164,style=1,code='V')
    s.part('Loading bay')
    # Low shipping platforms off the main crossing.
    depot(s,-22.015,-8.427,5.71,4.594,2.593,BLUE,'07')
    crate(s,-21.715,-5.015,2.638,2.172,1.316,style=2)
    crate(s,-18.02,-8.279,2.169,2.338,1.253,style=3)
    crate(s,-21.686,-9.213,2.136,2.167,1.314,base=2.593,style=0)
    rack(s,-22.441,-18.787,2.84,2.641,2.424,1,2,'M')
    crate(s,-22.441,-16.269,2.525,2.353,1.163,style=0)
    crate(s,-22.878,.056,2.489,3.077,1.219,style=2)
    rack(s,-23.92,17.94,3.04,3.32,2.514,0,2,'7')
    crate(s,-23.941,20.948,2.77,2.534,1.156,style=0)
    rack(s,16.386,1.775,3.264,2.63,2.61,3,2,'K')
    crate(s,13.512,1.619,2.304,2.586,1.34,style=0)
    s.block(7.308,2.419,4.836,.779,1.247,WALL)
    s.hit((22.965,7.713,-5.969),(1.455,5.72,2.136),'rung')

def sheave(s,center,r,n):
    p=v(center)
    u=Y.cross(n)
    s.pipe(p-n*.31,p+n*.31,.32,IRON,12)
    for i in range(24):
        a=TAU*i/24
        b=TAU*(i+1)/24
        left=p+(u*sin(a)+Y*cos(a))*r
        right=p+(u*sin(b)+Y*cos(b))*r
        s.beam(left,right,.179,ORANGE)
        for side in [-1,1]:
            s.beam(left+n*.105*side,right+n*.105*side,.079,BEAM)
        if i%2==0: s.beam(p,left,.087,RUST)
    s.pipe(p+n*.284,p+n*.381,.199,ORANGE,10)

def headframe(s):
    s.region('05 · Pithead hoist')
    s.part('Gantry legs')
    for side in [-1,1]:
        for x in [-6.932,.841]:
            p=Vector((x,4.72,-16.91+side*2.07))
            top=Vector((-3.+(x+3)*.753,15.24,-16.91+side*1.51))
            s.beam(p,top,.346,BEAM)
            s.hit(p+Y*1.661+X*(.116 if x<0 else -.116),( .593,3.322,.401),'rung')
            s.box(p+Y*.236,(.493,.472,.468),RIM)
            for j in range(4):
                q=p.lerp(top,(j+.22)*.232)
                s.box(q,(.412,.413,.408),ORANGE)
            q=top-Y*.5
            s.beam(q,q-Z*3.014*side,.16,RUST)
            s.beam(q-Y*3.,q-Z*3.014*side-Y*3.,.217,STAIN)
            s.beam(q-Y*3.,q-Z*3.014*side,.156,BEAM)
        for y in [8.991,11.456,14.712]:
            z=-16.91+side*(1.51+(14.712-y)*.05)
            s.beam((-6.471,y,z),(.428,y,z),.259,BEAM)
            if y>9:
                for k in [-1,1]:
                    s.beam((-3.053,y,z),(-3.053+k*3.136,y-2.827,z+side*.132),.159,ORANGE)
    s.box((-3.031,14.921,-16.918),(7.713,.318,4.514),IRON)
    for x in [-6.588,.551]:
        q=Vector((x,15.08,-14.961))
        s.pipe(q,q+Y*.826,.079,BEAM,7)
        s.pipe(q+Y*.824,q+Y*1.163,.156,ALARM,8)
    for x in [-4.821,-1.229]:
        p=Vector((x,16.438,-16.976))
        s.rotor('Hoist_L' if x < -3. else 'Hoist_R',p)
        sheave(s,p,1.581,Z)
        for i in range(10):
            t=i*TAU/10
            q=p+X*(.261*sin(t))+Y*(.261*cos(t))
            s.pipe(q+Z*.304,q+Z*.389,.038,RIM,6,shade=False)
        s.part('Hoist bearings')
        for side in [-1,1]:
            s.pipe(p+Z*.317*side,p+Z*.575*side,.134,RUST)
            s.box(p+Z*.482*side,(.481,.415,.134),IRON)
            s.beam(p+Z*.482*side,p+Z*.482*side-Y*1.428,.175,BEAM)
        # Guide pulleys turn the rope ninety degrees towards the yard.
        for side in [-1,1]:
            q=p+X*side*1.53
            end=Vector((x+side*2.883,8.183,28.478))
            s.pipe(q-X*.094,q+X*.094,.171,RUST,10)
            s.beam(q-Y*1.38,q-Y*.173,.084,IRON)
            s.wire(q,end,1.46,IRON,.067,22)
            s.beam(p+Z*.18,p+X*side*.79-Y*1.391+Z*.18,.182,BEAM)
            s.beam(p-Z*.18,p+X*side*.79-Y*1.391-Z*.18,.182,BEAM)
    s.part('Gantry handrails')
    for z in [-14.78,-19.05]:
        for h in [15.58,16.024]:
            s.beam((-6.739,h,z),(.679,h,z),.06,RUST)
        for j in range(7):
            x=-6.739+j*1.237
            s.pipe((x,15.026,z),(x,16.05,z),.044,YELLOW,6)
    for x in [-6.679,.676]:
        for h in [15.58,16.024]:
            s.beam((x,h,-19.074),(x,h,-14.74),.058,RUST)
    s.box((-3.054,9.437,-14.814),(6.204,1.49,.146),RUST)
    plaque(s,(-3.054,9.437,-14.697),Z,'PIT 05',.799,NAVY,WHITE)
    for x in [-5.11,-.927]:
        lantern(s,(x,10.238,-14.36),Z,0xffb361,4.035)
        lantern(s,(x,8.886,-14.832),Z,0xffbb64,6.636)


def conifer(s,p,height):
    # Broken whorls rather than solid cones. Branches lean out and sag,
    # each spray has a lit top fold and a shaded underside.
    s.part('Mountain pine')
    p=v(p)
    tree=Random(round(p.x*1309.+p.z*15.984))
    axis=(Y+X*tree.uniform(-.079,.082)+Z*tree.uniform(-.067,.067)).normalized()
    s.pipe(p,p+axis*height,.219,BOARD,7,.025,False,False)
    tint0=tree.choice([0x36564f,0x244b4d,0x36534d,0x255158,0x365c55])
    spread=tree.uniform(.144,.234)
    for j in range(10):
        near=j/10
        radius=height*(spread*(1-near**1.31))
        h=p+axis*height*(.225+.075*j)
        count=7 if j<7 else 5
        for k in range(count):
            if j<6 and tree.random()<.129: continue
            t=TAU*k/count+j*2.399+tree.uniform(-.18,.18)
            u=X*cos(t)+Z*sin(t)
            v1=Y.cross(u)
            r=radius*tree.uniform(.763,1.17)
            w=r*tree.uniform(.237,.55)
            start=h+axis*height*(.092+.031*tree.random())
            tip=h+u*r-axis*r*tree.uniform(.09,.35)
            spine=h+u*r*.577+axis*height*.027
            shade=tint((0,tint0),tree.uniform(.89,1.27)*(.73+.35*near))
            for side in [1,-1]:
                curl=h+u*r*tree.uniform(.44,.92)+v1*w*side-axis*r*tree.uniform(.136,.29)
                a,b=(start,tip) if side==1 else (tip,start)
                s.face([a,spine,curl],shade,shade=False)
                s.face([spine,b,curl],tint(shade,.893),shade=False)
                s.face([curl,b,a],tint(shade,.69),shade=False)

def chimney(s,p,h):
    s.part('Flue')
    p=v(p)
    for i in range(8):
        k=i/8
        q=p+Y*h*k
        r=h*(.062-.032*k)
        s.pipe(q,q+Y*h*.125,r,RUST if i%2 else WALL,16,r-h*.004,cap=False,shade=False)
        s.pipe(q,q+Y*.137,r+.059,IRON,16,cap=False,shade=False)
    s.pipe(p+Y*h,p+Y*(h+.228),h*.034,IRON,16)
    s.pipe(p+Y*(h+.229),p+Y*(h+.47),.149,ALARM,8)

def highlands(s):
    s.region('07 · Timber line')
    for i in range(33):
        a=i*TAU/33.
        d=rng.uniform(51.,64.)
        s.part('Dark granite')
        scarp(s,(cos(a)*d,-6.,sin(a)*d),rng.uniform(8.9,16.12),rng.uniform(22.4,40.3),COAL,False)
    for j in range(35):
        a=j*TAU/35
        d=rng.uniform(43.15,48.)
        s.part('Talus')
        scarp(s,(cos(a)*d,-3.,sin(a)*d),rng.uniform(4.3,8.26),rng.uniform(12.21,24.47),tint(COAL,rng.uniform(.83,1.18)),False,7)
    for i in range(65):
        a=TAU*(i+rng.random())/65.
        d=rng.uniform(36.3,46.9)
        conifer(s,(d*cos(a),-1.,d*sin(a)),rng.uniform(11.84,22.14))
    for x,z,h in [(25.63,-32.71,19.26),(19.88,-32.82,23.47),(-21.03,32.226,22.2)]:
        chimney(s,(x,0,z),h)
    s.region('06 · Siding walls')
    for n,size,r in [(Z,56.,25.8),(-Z,56.,25.8),(-X,53.,28.),(X,53.,28.)]:
        u=Y.cross(n)
        basis=(u,Y,n)
        p=-n*(r+.36)
        a,b=(size,.72) if n.z else (.72,size)
        s.hit(p+Y*7.2,(a,14.4,b))
        s.part('Perimeter')
        s.box(p+Y*2.084,(a,4.168,b),STONE,detail=1.44,omit='y')
        s.box(p+Y*4.21,(a+.135,.214,b+.126),RIM)
        # Switch between rockfall fences and the side of a processing building.
        for i in range(8):
            w=size/8
            q=p+u*(w*(i-3.5))
            if i in [2,3,6] or i==1 and n.z:
                h=8.714 if i in [2,3] else 7.047
                painted(s,q+Y*((h+4.294)*.5)+n*.338,n,w-.019,h-4.294)
                s.box(q+Y*h*.5-n*3.03,(w,h,6.017),PANEL,basis)
                s.box(q+Y*h+n*.273,(w+.24,.284,.863),STAIN,basis)
                for k in range(4):
                    center=q+Y*(h-1.342)+n*.455+u*((k-1.5)*1.276)
                    s.box(center,(1.154,1.095,.136),IRON,basis)
                    s.box(center+n*.078,(1.039,.963,.042),CLEAR if (k+i*2)%7<2 else NAVY,basis)
                    s.box(center+n*.117,(.073,.971,.033),BEAM,basis)
                    s.box(center+n*.121,(1.046,.068,.043),BEAM,basis)
            else:
                for y in [4.6,5.048,5.412]:
                    k=q+Y*y
                    s.beam(k-u*(w*.5),k+u*(w*.5),.044,IRON,shade=False)
                for side in [-1,1]:
                    k=q+u*(w*.497*side)
                    s.beam(k+Y*4.213,k+Y*5.434,.132,RIM)
            for side in [-1,1]:
                s.box(q+Y*2.137+u*w*.5*side+n*.36,(.217,4.274,.273),WALL,basis)
            if i in [1,3,6]:
                shutter(s,q+n*.403,n,4.725,3.164)
                lantern(s,q+Y*3.626+n*.44,n,0xffc47c,5.168)
            elif i in [2,5]:
                plaque(s,q+Y*2.46+n*.393,n,'PIT 05' if i==2 else 'EXIT >',.462,ORANGE if i==2 else NAVY)
        s.part('Yard lights')
        for j in [-1,1]:
            base=p+u*(j*size*.315)+n*.183
            tip=base+Y*10.764
            s.pipe(base+Y*4.,tip,.193,RIM,8,.097)
            s.box(tip,(2.634,1.367,.275),IRON,basis)
            for i in range(3):
                c=tip+n*.16+u*((i-1)*.81)
                for k in [-1,1]:
                    s.box(c+Y*k*.305,(.726,.535,.154),CLEAR,basis,shade=False)
            s.wire(tip,tip-u*j*size*.315-Y*1.6,1.34,r=.042,n=12)
            s.lights.append((tip+n*1.446-Y*3.8,0xffe7b6,10.7))

def yard(s):
    s.region('08 · Haulage')
    # Sleepers and flush rails go under the gantry.
    s.part('Old rail alignment')
    for i in range(52):
        z=(i-25.5)*.981
        s.box((.074,.012,z),(1.898,.025,.218),tint(BOARD,.9),omit='y',shade=False)
    for side in [-1,1]:
        s.box((.074+side*.661,.032,0),(.078,.043,51.57),RIM,omit='y',shade=False)
    for i in range(21):
        z=(i-10.)*2.414
        for x in [-20.672,2.17,18.474]:
            s.box((x,.014,z),(.073,.021,.912),YELLOW,omit='y',shade=False)
    for x,z in [(-25.442,5.524),(-10.391,12.63),(-2.86,23.451),(26.63,-14.663),(3.762,-20.61),(-19.828,-21.542)]:
        s.part('Drain grate')
        s.box((x,.009,z),(.932,.021,1.182),IRON,shade=False)
        for i in range(8):
            s.box((x,.026,z+(i-3.5)*.132),(.806,.019,.047),RIM,shade=False)

def create():
    s=Site('quarry',6423)
    s.floor(57.68,52.929,(13,0xb6b2a7))
    works(s)
    headframe(s)
    highlands(s)
    yard(s)
    cladding(s)
    s.cameras=[('Damaged trestle',(1.243,1.662,21.423),(-1.979,4.361,-7.23),21),
               ('Mine lift',(1.4,1.694,4.875),(-2.61,6.36,-14.579),20),
               ('East platform',(23.191,6.47,-6.148),(-6.67,5.263,-14.981),22),
               ('Site plan',(9,63,16),(0,0,0),25)]
    return s

def louvre(s,base,n,width,h,colour=BEAM):
    s.part('Cooling louvre')
    p=v(base)
    u=Y.cross(n)
    frame=(u,Y,n)
    s.box(p,(width+.116,h+.12,.093),colour,frame)
    s.box(p+n*.046,(width,h,.033),BLACK,frame)
    count=max(4,round(h/.122))
    for i in range(count):
        q=p+n*.093+Y*h*((i+.5)/count-.5)
        # The tilted blades cast a real shadow behind their lower lips.
        f=(u,Y*cos(.48)-n*sin(.48),n*cos(.48)+Y*sin(.48))
        s.box(q,(width-.016,h*.759/count,.03),RIM,f,shade=False)
    for side in [-1,1]:
        s.box(p+n*.078+side*u*(width*.5+.017),(.051,h+.083,.096),colour,frame)
    s.box(p+n*.097+Y*(h/2+.055),(width+.154,.055,.193),IRON,frame)

def cladding(s):
    s.region('09 · Service plant')
    for p,n,w,h in [
            ((-10.93,2.221,15.236),Z,1.171,.794),((-9.88,2.269,12.823),X,2.022,.839),
            ((-9.88,2.269,8.97),X,2.018,.833),((9.279,2.684,11.292),-X,2.164,1.068),
            ((9.279,2.684,8.04),-X,2.153,1.068),((10.021,2.568,6.362),-Z,.82,1.187),
            ((26.414,3.018,-2.095),Z,1.507,.872),((22.457,3.173,-9.614),-Z,2.79,1.047),
            ((2.363,2.623,-5.37),-X,1.755,1.086),((-11.344,2.37,-13.689),Z,1.625,.919),
            ((-11.559,2.27,-20.428),-Z,1.319,.719),((-19.024,1.496,-9.952),X,1.122,.721),
            ((15.132,1.512,18.408),-X,1.307,.739),((19.783,1.482,17.009),-Z,1.178,.704)]:
        louvre(s,p,n,w,h)
    for p,n,label in [
            ((-9.829,1.271,11.047),X,'< 01'),((9.246,1.573,9.716),-X,'02 >'),
            ((-11.03,1.414,15.279),Z,'01'),((16.746,1.566,16.989),-Z,'EAST'),
            ((-9.867,2.312,-15.473),X,'06'),((2.331,1.384,-5.427),-X,'04'),
            ((7.976,2.459,-19.681),-Z,'05')]:
        s.part('Plant number '+label)
        plaque(s,p,n,label,.331,NAVY,BRIGHT)
    s.part('Service trench')
    a=Vector((7.308,1.247,2.419))
    s.box(a,(4.862,.028,.786),STAIN,omit='y')
    for z in [-.405,.405]:
        q=a+Z*z-Y*.219
        s.box(q,(4.881,.308,.056),IRON)
        for j in range(16):
            b=q+X*(j-7.5)*.296
            s.box(b,(.148,.284,.063),YELLOW if j%2 else RIM,shade=False)
    s.part('Bridge load plates')
    for x,top in [(-5.71,3.65),(5.36,4.11)]:
        for n in [Z,-Z]:
            p=Vector((x,top-.234,9.6))+n*1.708
            for k in [-1,1]:
                q=p+X*k*2.233
                s.box(q,(.663,.413,.066),STAIN)
                for side in [-1,1]:
                    for j in [-1,1]:
                        b=q+Y*side*.138+X*j*.234
                        s.pipe(b,b+n*.086,.036,RIM,6,shade=False)
                for j in range(3):
                    b=q+X*(j-1)*.127+n*.044
                    s.beam(b-X*.059-Y*.149,b+X*.059+Y*.149,.02,YELLOW,.076,ref=X,shade=False)
    # A small service ladder and the inspection platform are above play.
    s.part('Headframe maintenance')
    for x in [-6.341,-5.734]:
        s.beam((x,9.06,-18.464),(x,15.744,-18.464),.07,RUST)
    for i in range(20):
        h=9.24+.322*i
        s.pipe((-6.33,h,-18.464),(-5.731,h,-18.464),.032,BEAM,6)
    for x in [-5.47,-.708]:
        s.beam((x,8.771,-14.788),(x,8.771,-13.713),.077,BEAM)
        s.beam((x,9.076,-14.788),(x,8.771,-13.713),.067,IRON)
    s.box((-3.084,8.823,-14.313),(5.978,.113,1.022),RIM)
    for x in [-5.987,-.193]:
        q=Vector((x,8.85,-13.904))
        s.pipe(q,q+Y*.963,.032,RUST,6)
        for h in [9.267,9.815]:
            s.beam((x,h,-13.904),(x,h,-14.712),.039,YELLOW)
