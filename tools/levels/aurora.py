"""Aurora Station. A coastal research outpost above the ice shelf.

Single approaches to the radio mast and northern gantry. The gap to the
decontamination platform is deliberately beyond a standing jump. All
traversable dimensions are measured at the exposed deck surface.
"""
from works import *
SEA=(6,0x365475)
STEEL=(8,0xb4cfdb)
MILK=(9,0xffffef)
CIDER=(9,0xff791d)
HULL=(9,0x508da8)
CINDER=(0,0xff671c)
TAR=(0,0x243146)
DECK=(8,0x7098ac)
TINT=(0,0xa5d6ec)
MINT=(14,0x55f7f1)
TOPAZ=(14,0xffac36)
LED=(14,0xff5626)
ICE=(6,0xf5fcff)
FROST=(11,0xe0f3ff)
SLATE=(7,0xa7cfe7)


def bar(s,at,n,length,c=MINT):
    # Small twin tube lamp with an independent tint for floor/wall spill.
    u=Y.cross(n)
    axis=(u,Y,n)
    p=v(at)
    s.box(p,(length+.21,.217,.154),TAR,axis)
    s.box(p+n*.07,(length,.081,.068),c,axis,shade=False)
    for side in [-1,1]:
        s.box(p+u*(length*.5-.033)*side+n*.048,(.063,.152,.111),STEEL,axis)
    s.lights.append((p+n*.38-Y*.085,c[1],min(5.,length*2.55)))


def stripes(s,p,n,w,h=.26,count=12):
    u=Y.cross(n)
    p=v(p)+n*.011
    for i in range(count):
        q=p+u*(w*((i+.5)/count-.5))
        a=u*(w/count*.5)
        b=(Y+u*.61)*h*.5
        s.face([q-a-b,q+a-b,q+a+b,q-a+b],YELLOW if i%2==0 else TAR,shade=False)


def module(s,x,z,w,d,h,colour=HULL,mark='',base=0,gate=True):
    """Insulated walls. Inset the frame so the top rim is also the collider."""
    s.region('Pod '+mark)
    s.part('Sandwich wall')
    s.block(x,z,w,d,h,SEA,base,'rung',visual=False)
    tall=h-base
    s.box((x,base+.267,z),(w,.534,d),SEA,detail=1.33)
    s.box((x,h-.171,z),(w,.342,d),STEEL,detail=.97)
    s.box((x,h-.021,z),(w-.37,.07,d-.37),DECK,detail=1.27)
    s.box((x,h-.031,z),(w-.63,.094,d-.63),STEEL,detail=1.2)
    for n,l,b in [(Z,w,d),(-Z,w,d),(X,d,w),(-X,d,w)]:
        s.part('Recessed facade')
        u=Y.cross(n)
        a=(u,Y,n)
        c=Vector((x,base,z))+n*(b*.5-.069)
        mid=c+Y*(.5*tall+.093)
        s.box(mid,(l-.038,tall-.85,.113),colour,a,detail=1.22)
        s.box(c+Y*.545,(l-.029,.227,.14),TAR,a)
        s.box(c+Y*(tall-.418),(l-.023,.129,.147),TAR,a)
        s.box(c+Y*(tall+.013)-n*.204,(l-.437,.021,.076),YELLOW,a)
        spans=ceil(l/3.03)
        for i in range(spans+1):
            q=c+u*((i/spans-.5)*(l-.208))
            s.box(q+Y*(.5*tall),(.129,tall-.47,.153),STEEL,a)
            for at in [.76,tall-.58]:
                s.box(q+Y*at+n*.084,(.149,.29,.057),TAR,a)
        if gate and n==-Z and l>4.6:
            shutter(s,c+n*.096,n,min(4.72,l*.65),min(tall-.73,3.19))
            bar(s,c+n*.145+Y*(min(tall-.73,3.19)+.284),n,1.61,TOPAZ)
        elif n==Z:
            # A large field code can be read even from the opposite roof.
            m=min(.996,tall*.221)
            p=mid-u*(l*.30)+n*.084
            s.box(p,(2.19*m,1.64*m,.04),TAR,a)
            stencil(s,p+n*.032,n,mark,m*.83,WHITE)
            stripes(s,p-Y*(m*.982)+n*.04,n,2.12*m,.148,10)
            bar(s,mid+Y*(tall*.5-.762)+n*.081+u*(l*.28),n,1.71)
        elif n==X or n==-X:
            if mark in ('B2','A1','D4','C3'):
                p=c+n*.117+Y*(tall-.947)
                s.box(p,(l-.625,.783,.079),TAR,a)
                for i in range(spans):
                    center=p+u*(l-.74)*((i+.5)/spans-.5)+n*.053
                    s.box(center,((l-.74)/spans-.127,.531,.054),TINT if i%3 else MINT,a)
                    s.box(center+Y*.107+n*.032,((l-.74)/spans-.118,.047,.029),TAR,a)
                stripes(s,c+n*.087+Y*.946,n,l-.86,.211,24)
            else:
                s.box(mid+n*.082,(l-.297,.396,.043),CINDER,a)
                bar(s,mid+n*.105+Y*.381,n,l*.393)
        for sign in (-1,1):
            p=mid+u*(l*.5-.141)*sign
            s.box(p,(.236,tall-.29,.225),SEA,a)
            s.box(p+n*.117-Y*(.5*tall-.896),(.186,.756,.045),CINDER,a)


def specimens(s):
    # Three exposed climbs face north. No cable conduit or cover within
    # jumping distance of the back of the smaller roofs.
    module(s,-17.,15.6,9.,7.,3.66,CIDER,'A1')
    crate(s,-17.,23.25,2.44,2.41,1.22,style=3,code='A')
    rack(s,-17.,20.4,2.57,2.5,2.44,3,2,'A')
    module(s,-29.,-15.45,7.,7.,3.6,HULL,'B2')
    crate(s,-29.,-7.89,1.921,2.27,1.2,style=1,code='B')
    rack(s,-29.,-10.65,2.1,2.46,2.4,1,2,'B')
    module(s,17.5,13.8,9.,8.,4.86,MILK,'C3')
    crate(s,17.5,22.1,2.51,2.41,1.72,style=2,code='C')
    rack(s,17.5,19.15,2.62,2.56,3.44,2,2,'C')
    module(s,29.,-19.9,6.7,7.,6.5,CIDER,'D4')
    s.rung(29.,-16.298,6.5,Z)
    # Open underside of a decontamination bay. Its only way up is the
    # gap jump from the taller lab.
    s.region('Airlock')
    s.part('Open platform')
    s.block(29.3,13.8,6.1,7.86,4.26,STEEL,3.876,'rung')
    s.box((29.3,4.245,13.8),(5.8,.062,7.62),DECK,detail=1.14)
    for sign in (-1,1):
        x=29.3+sign*2.781
        for z in (10.137,17.463):
            column(s,(x,0,z),3.91,.389)
            for direction in [X*-sign,Z*(1 if z<13.8 else -1)]:
                p=Vector((x,3.86,z))
                s.beam(p-Y*1.07,p+direction*1.22,.123,STEEL,.198)
        p=Vector((x,3.63,13.8))
        s.box(p,(.288,.494,7.781),SEA)
        s.box(p+Y*.639,(.117,.021,7.781),YELLOW)
        bar(s,p+X*(sign*.178),X*sign,3.)
        stripes(s,(29.3,4.06,13.8+sign*3.939),Z*sign,5.83,.25,26)


def turbine(s):
    # A sealed plenum sits behind the rotating eight-blade extractor.
    # Only the rotor moves. The housing owns all collision.
    module(s,0.,-27.7,14.9,8.6,14.4,HULL,'F8',gate=False)
    s.region('Exhaust')
    s.part('Cowl')
    p=Vector((0.,9.72,-23.11))
    s.pipe(p-Z*.178,p+Z*.156,4.354,SEA,48)
    s.pipe(p+Z*.15,p+Z*.341,4.111,TAR,48)
    for j in range(48):
        a=TAU*j/48
        n=(X*cos(a)+Y*sin(a))
        u=Z.cross(n)
        s.box(p+Z*.282+n*4.183,(.276,.532,.346),STEEL,(n,u,Z))
        s.box(p+Z*.47+n*4.179,(.122,.548,.033),MINT if j%12<10 else BLACK,(n,u,Z))
        if j%6==0:
            s.box(p+n*4.304+Z*.24,(.403,.265,.274),CINDER,(n,u,Z))
    s.part('Intake')
    shutter(s,(0.,0.,-23.245),Z,6.32,3.95)
    stripes(s,(0.,4.35,-23.112),Z,6.35,.202,30)
    bar(s,(0.,4.59,-23.094),Z,5.04,TOPAZ)
    s.rotor('Fan',p)
    for j in range(8):
        a=TAU*j/8
        n=X*cos(a)+Y*sin(a)
        u=Z.cross(n)
        a=p+n*2.292+Z*.412
        s.box(a,(3.17,.853,.102),DECK,(n,u,Z))
        s.beam(a-n*1.44+u*.359,a+n*1.55+u*.602,.125,STEEL,h=.371,ref=u)
        s.box(a+n*1.354+Z*.065,(.198,.86,.037),YELLOW,(n,u,Z))
    s.pipe(p+Z*.403,p+Z*.77,1.075,STEEL,18,.706)
    s.pipe(p+Z*.77,p+Z*.82,.57,CINDER,18)
    s.pipe(p+Z*.822,p+Z*.84,.199,TAR,12)


def north(s):
    h=4.87
    module(s,-11.,-17.,5.8,5.,h,MILK,'E5',gate=False)
    module(s,11.,-17.,5.8,5.,h,MILK,'E6',gate=False)
    s.stair(-11.,-10.328,3.32,8.35,h,Z,steel=True)
    bridge(s,(-8.11,0.,-17.),(8.11,0.,-17.),3.118,h,timber=False)
    for side in [-1,1]:
        s.part('Truss')
        origin=Vector((0.,h-.726,-17.+side*1.393))
        s.beam(origin-X*8.105,origin+X*8.105,.171,SEA)
        for j in range(14):
            a=origin+X*(16.2*(j/14-.5))+Y*(.296*(j%2))
            b=origin+X*(16.2*((j+1)/14-.5))+Y*(.296*((j+1)%2))
            s.beam(a,b,.081,CINDER)
        bar(s,origin+Z*(side*.14),Z*side,4.162)
    turbine(s)

def dish(s,at,axis,scale):
    """Off-map Cassegrain aerial. The shadow stays outside the play area."""
    s.part('Deep field receiver')
    c=v(at)
    n=v(axis).normalized()
    u=Y.cross(n).normalized()
    side=n.cross(u)
    scale=float(scale)
    bottom=Vector((c.x,0,c.z))
    s.pipe(bottom,c,.318*scale,SEA,12,.175*scale)
    s.pipe(c-Y*.222*scale,c+Y*.034*scale,.396*scale,CINDER,12)
    def pt(a,b):
        return c+scale*((u*cos(a)+side*sin(a))*b+n*(b*b*.454+.084))
    prev=None
    for i in range(6):
        r=i/5
        ring=[pt(TAU*j/32,r) for j in range(32)]
        if prev:
            for j in range(32):
                k=(j+1)%32
                mat=SEA if i==5 and j%8==0 else (ICE if j%2 else TINT)
                q=[prev[j],ring[j],ring[k],prev[k]] if i>1 else [prev[j],ring[j],ring[k]]
                s.face(q,mat)
                if i==5:
                    s.beam(ring[j],ring[k],.048*scale,STEEL)
                if j%4==0:
                    s.beam(prev[j]-n*.051*scale,ring[j]-n*.051*scale,.041*scale,TAR)
        prev=ring
    for j in range(4):
        s.beam(pt(TAU*j/4,.812),c+n*1.201*scale,.026*scale,SEA)
    s.pipe(c+n*1.102*scale,c+n*1.31*scale,.141*scale,CINDER)
    s.pipe(c+n*1.313*scale,c+n*1.383*scale,.079*scale,LED)


def pressure(s,x,z,cols=2):
    s.part('Pressure flash recovery')
    width=cols*1.94+.36
    height=3.49
    c=Vector((x,0,z))
    s.hit(c+Y*(height*.5),(width,height,2.279),'rung')
    s.box(c+Y*.233,(width,.466,2.279),SEA,detail=1.16)
    s.box(c+Y*(height-.136),(width,.272,2.279),STEEL,detail=1.32)
    for i in range(cols):
        p=c+1.94*X*(i-(cols-1)*.5)
        s.pipe(p+Y*.47,p+Y*3.01,.858,MILK,14)
        s.pipe(p+Y*3.01,p+Y*3.22,.858,CIDER,14,.538)
        for h in (.61,2.729):
            s.pipe(p+Y*h,p+Y*(h+.159),.89,TAR,14)
            s.pipe(p+Y*(h+.08),p+Y*(h+.136),.9,MINT,14)
        for n in [Z,-Z]:
            s.box(p+Y*1.695+n*.878,(.746,.924,.052),TAR,(Y.cross(n),Y,n))
            stencil(s,p+Y*1.693+n*.918,n,str(i+1),.542,TOPAZ)
    for sign in (-1,1):
        for direction in (-1,1):
            p=c+X*(sign*(width*.5-.112))+Z*direction
            s.box(p+Y*1.69,(.207,3.38,.199),STEEL)
        bar(s,c+X*sign*(width*.5-.082)+Y*2.886,X*sign,1.82)
        stripes(s,c+Y*.294+Z*1.151*sign,Z*sign,width-.134,.239,18)


def apron_markings(s):
    # Flat markings stay below the sole and never affect collision.
    s.region('Helipad')
    s.part('Painted apron')
    p=Vector((0.,.015,18.))
    for j in range(72):
        a=TAU*j/72
        b=TAU*(j+1)/72
        n=X*sin(a)+Z*cos(a)
        u=X*sin(b)+Z*cos(b)
        for r,t,c in [(6.429,.258,WHITE),(6.188,.099,TAR),(7.53,.121,YELLOW if j%4<2 else TAR)]:
            s.face([p+n*r,p+n*(r+t),p+u*(r+t),p+u*r],c,shade=False)
        if j%6==0:
            q=p+n*7.276
            s.box(q,(.299,.027,.159),TOPAZ,(Y.cross(n),Y,n),shade=False)
    for x in [-1.85,1.85]:
        s.box(p+X*x,(.82,.024,5.88),WHITE)
    s.box(p,(2.88,.024,.82),WHITE)
    for side in [-1,1]:
        for w in range(2):
            x=side*(7.08+.273*w)
            s.box((x,.009,-.512),(.089,.016,28.-w*.478),YELLOW if w else WHITE,detail=1.6)
        for j in range(-6,6):
            if abs(j)>1:
                q=Vector((j*4.808,.018,-4.182))
                s.box(q,(1.74,.024,.186),WHITE)
    # Ladder lane and takeoff stripe at each crate entry.
    for x,z,c in [(-17.,23.25,CINDER),(-29.,-7.89,MINT),(17.5,22.1,YELLOW),(29.,-16.3,YELLOW)]:
        s.part('Lane')
        for side in (-1,1):
            for j in range(3):
                p=Vector((x+side*.143,.017,z+1.99+j*.684))
                s.beam(p,p+Z*.47+X*(side*.37),.092,c,.025)


def apron_cover(s):
    s.region('Service alley')
    pressure(s,-4.568,2.04)
    pressure(s,6.13,-1.13)
    pressure(s,26.7,-2.675,3)
    # The tall condenser and relay keep even a late-game speed boost
    # from building an alternate staircase out of the protective cover.
    module(s,-16.74,-23.26,4.24,2.27,8.4,MILK,'R9',gate=False)
    s.part('Condenser towers')
    for side in (-1,1):
        p=Vector((-16.74+side*1.04,8.396,-23.26))
        s.pipe(p,p+Y*1.441,.932,SEA,16,.752)
        s.pipe(p+Y*1.438,p+Y*1.727,.82,CINDER,16)
        s.pipe(p+Y*1.727,p+Y*1.85,.721,TAR,16)
        for j in range(5):
            s.pipe(p+Y*(.112+j*.243),p+Y*(.209+j*.243),.943,STEEL,16)
    # North and east roof lines stay separate. Tall compressors break
    # the two longest diagonals through the open landing apron.
    for x,z,w,d,h,code in [
            (-27.39,8.,5.068,2.732,7.45,'R7'),
            (-16.62,-1.52,4.331,3.78,3.898,'P1'),
            (17.62,-2.34,3.28,3.12,3.77,'P2')]:
        module(s,x,z,w,d,h,HULL,code,gate=False)
    for x,z,w,d,height,sty in [(6.07,5.7,2.81,2.27,1.281,3),(-31.9,22.2,2.724,2.31,1.32,1),
                                (-2.8,-8.1,2.26,2.45,1.352,1),(3.6,28.56,2.34,2.48,1.23,3),
                                (-16.4,-28.67,2.74,2.55,1.36,1),(20.1,-27.5,2.63,2.44,1.291,3)]:
        crate(s,x,z,w,d,height,style=sty)
    apron_markings(s)

def icewall(s):
    # A single readable boundary. Light columns frame the big gates,
    # without introducing collision seams or ledges along the base.
    s.region('Breakwater')
    for n,thick,extent,count,identifier in [
            (-X,38.,32.,8,'E'),(X,38.,32.,8,'W'),
            (-Z,32.,38.,10,'S'),(Z,32.,38.,10,'N')]:
        side=Y.cross(n)
        ax=(side,Y,n)
        p=-n*thick
        s.part('Spill wall '+identifier)
        h=5.1
        center=p-n*.42
        size=tuple(abs(side[j])*(2*extent+.45)+abs(n[j])*.84+abs(Y[j])*10.04 for j in range(3))
        s.hit(center+Y*5.02,size,'rung')
        s.box(center+Y*(h*.5),(2*extent+.71,h,.826),SEA,ax,detail=1.56,omit='y')
        s.box(center+Y*(h+.062),(2*extent+.69,.124,.978),ICE,ax,detail=1.52)
        s.box(p+Y*.296,(2*extent,.592,.118),STEEL,ax,detail=2.19)
        segment=extent*2/count
        # A raised opaque ice ledge seals off the two reachable roof edges.
        for i in range(count):
            q=p+side*(segment*((i+.5)-count/2))
            slope=(abs(q.x)>22.5 and (q.z<-7. or q.z>9.))
            if slope:
                s.box(q+Y*7.50-n*.421,(segment,5.0,.823),ICE,ax,detail=2.39)
                s.box(q+Y*7.25+n*.011,(segment-.37,3.5,.084),HULL,ax,detail=2.03)
                bar(s,q+Y*6.321+n*.114,n,segment*.37)
            s.box(q+Y*2.724,(segment-.282,3.616,.03),MILK if i%3==1 else HULL,ax,detail=1.76)
            s.box(q+Y*1.393+n*.031,(segment-.14,.376,.032),CINDER,ax)
            s.box(q+Y*4.615,(segment-.14,.23,.091),TAR,ax)
            top=10.258 if slope else 5.56
            a=q-side*(segment*.5-.091)
            s.box(a+Y*(top/2),(.298,top,.299),STEEL,ax,detail=1.33)
            if i==count//2 and n!=Z:
                shutter(s,q+n*.122,n,5.841,4.13)
                stripes(s,q+Y*4.438+n*.157,n,5.83,.276,22)
                bar(s,q+Y*4.731+n*.208,n,3.626,TOPAZ)
            elif i%3==2:
                plaque(s,q+n*.088+Y*2.934,n,identifier+str(i+1),.979,TAR,WHITE)
                bar(s,q+n*.146+Y*1.893,n,2.418,TOPAZ)
            else:
                bar(s,q+Y*4.08+n*.107,n,segment*.543,MINT if i%3 else TOPAZ)
                if i%3==0:
                    for j in range(5):
                        s.box(q+n*.076+Y*(2.371+j*.247),(segment*.59,.138,.076),SEA,ax)
            s.box(a+n*.164+Y*1.5,(.252,1.785,.063),YELLOW,ax)
            if i%2==0:
                s.box(a+Y*(top+.1),(.157,.406,.157),LED)
        for i in range(-2,3):
            pos=p+side*(extent*(i/2.69))-n*rng.uniform(7.9,12.83)-Y*2.
            scarp(s,pos,rng.uniform(3.,4.61),rng.uniform(7.1,14.4),ICE,False,8)


def peak(s,p,r,h):
    # Broken granite spurs. Vary the snow line separately on each face.
    n=16
    a=rng.uniform(.0,TAU)
    dirs=[X*cos(a+TAU*i/n)+Z*sin(a+TAU*i/n) for i in range(n)]
    last=None
    for band,(radius,y) in enumerate([(1.2,0.),(.93,.29),(.65,.486),(.348,.69),(.25,.798),(.084,.951),(.001,1.)]):
        row=[p+d*(r*radius*rng.uniform(.82,1.146))+Y*h*(y+rng.uniform(-1.,1.)*(.12 if band==3 else .033)) for d in dirs]
        if last:
            for i in range(n):
                k=(i+1)%n
                m=ICE if band>=5 else SLATE
                s.face([last[i],row[i],row[k]],tint(m,rng.uniform(.8,1.05)),shade=False)
                s.face([last[i],row[k],last[k]],SLATE if band==4 and i%3 else m,shade=False)
        last=row


def mountains(s):
    s.region('Western ridge')
    s.part('Snow caps')
    for i in range(26):
        a=TAU*i/26
        pos=(X*cos(a)+Z*sin(a))*rng.uniform(71.,87.)
        peak(s,pos-Y*7.,rng.uniform(16.647,22.2),rng.uniform(15.,33.721))
    dish(s,(-22.,11.49,-35.916),(.67,.503,.71),6.729)
    dish(s,(-43.,13.615,16.374),(.412,.615,-.71),4.89)
    dish(s,(41.86,12.59,-6.5),(-.852,.487,-.267),6.17)
    s.part('Radio masts')
    for x,z,h in [(-4.,38.,16.),(-11.,38.,14.989),(36.8,-33.8,20.72),(30.6,-33.8,18.)]:
        p=Vector((x,0.,z))
        for j in range(10):
            a=p+Y*(j*h/10)
            b=a+Y*(h/10)
            s.pipe(a,b,.35-.024*j,CINDER if j%2 else WHITE,8,.326-.024*j)
        for j in range(3):
            a=p+Y*(h-.99-j*1.16)
            s.beam(a-X*.516,a+X*.516,.082,STEEL)
            s.pipe(a-X*.516-Y*.374,a-X*.516+Y*.374,.107,ICE)
        s.pipe(p+Y*h,p+Y*(h+.26),.143,LED)
    s.wire((-4.,16.,38.),(-11.,14.989,38.),1.437,r=.031)
    s.wire((36.8,20.72,-33.8),(30.6,18.,-33.8),.736,r=.031)



def generator_room(s):
    # Pipework is confined to the sealed facade. The clear side of the
    # upper deck and the stair opening match the navigation footprint.
    s.region('Pump house')
    for sign in [-1,1]:
        s.part('Heat exchanger')
        x=5.733*sign
        z=-23.153
        p=Vector((x,8.93,z))
        s.box(p,(1.926,8.64,.373),SEA)
        for i in range(16):
            q=p+Y*((i-7.5)*.505)
            s.box(q+Z*.209,(1.637,.213,.133),STEEL)
            s.box(q+Z*.221-Y*.159,(1.567,.087,.062),TOPAZ if i%4==0 else TAR)
        for i in range(2):
            y=13.69+.469*i
            s.pipe((sign*7.478,y,-24.37),(0.,y,-24.37),.181,CIDER,12)
        # Cap and red marker at the roof line.
        p=Vector((x,14.4,-26.26))
        s.pipe(p,p+Y*2.16,1.104,SEA,20,.806)
        s.pipe(p+Y*2.16,p+Y*2.488,1.019,CINDER,20)
        s.pipe(p+Y*2.488,p+Y*2.616,.852,STEEL,20)
        for j in range(4):
            q=p+Y*(.571+.38*j)
            s.pipe(q,q+Y*.152,1.071,STEEL,20)
        q=Vector((x,14.35,-24.))
        s.pipe(q,q+Y*1.469,.083,TAR)
        s.pipe(q+Y*1.47,q+Y*1.84,.158,LED)
        s.part('Steam pipe')
        p=Vector((6.86*sign,.18,-23.295))
        s.pipe(p,p+Y*13.967,.185,CINDER,10)
        for j in range(9):
            q=p+Y*(.849+j*1.61)
            s.pipe(q,q+Y*.123,.238,TAR)
    s.part('Field code')
    p=Vector((0.,14.014,-23.108))
    # Sign is carried above the extractor instead of crossing its blades.
    s.box(p+Y*1.12,(8.811,1.863,.493),TAR)
    stencil(s,p+Z*.273+Y*1.19,Z,'SECT-08',.931,WHITE,.149)
    for sign in (-1,1):
        s.box(p+Y*1.12+Z*.252+X*(3.928*sign),(.142,1.37,.081),TOPAZ)
        s.box(p+Y*.052+X*(3.723*sign),(.187,.441,.189),STEEL)


def beacons(s):
    s.region('Operations')
    s.part('Snow blinkers')
    for x,z,h,normal in [(-17.,12.03,3.66,-Z),(17.5,9.73,4.86,-Z),
                         (29.,-16.314,6.5,Z),(-29.,-19.043,3.6,-Z)]:
        center=Vector((x,h,z))
        for sign in [-1,1]:
            p=center+X*sign*2.664
            s.box(p-Y*.148,(.283,.308,.167),TAR)
            s.box(p-Y*.148+normal*.097,(.186,.184,.048),TOPAZ if sign>0 else MINT)
            if normal.z>0: continue
            # Short tapered icicles overhang the sealed rear, away from
            # the jumping lanes and ladders on the south wall.
            for i in range(6):
                q=p+Vector((rng.uniform(-.609,.418),-.307,-.017))
                s.pipe(q-Y*rng.uniform(.27,.67),q,.009,TINT,6,rng.uniform(.044,.089))
    s.part('Apron stake lights')
    for x,z in [(-12.5,31.781),(-20.8,31.781),(12.11,31.781),(20.513,31.781),
                (34.,-31.781),(24.83,-31.781),(-34.,-31.781),(-25.,-31.781)]:
        p=Vector((x,.071,z))
        s.beam(p,p+Y*7.7,.15,TAR)
        s.box(p+Y*7.685,(1.482,.574,.221),SEA)
        for dx in [-.316,.316]:
            q=p+X*dx+Y*7.681-Z*(.131 if z>0 else -.131)
            s.box(q,(.488,.381,.072),LAMP)
        s.lights.append((p+Y*5.91-Z*(1.198 if z>0 else -1.198),0xffdf84,8.381))
    s.part('Landing sequence')
    for j in range(16):
        angle=TAU*(j+.5)/16
        p=Vector((7.724*cos(angle),.042,18.+7.724*sin(angle)))
        s.pipe(p-Y*.042,p,.167,TAR,10)
        s.pipe(p,p+Y*.019,.116,MINT if j%4 else TOPAZ,10)
        s.lights.append((p+Y*.441,0x87f6fe if j%4 else 0xffca65,1.444))


def create():
    s=Site('aurora',15399)
    s.floor(77.6,65.6,FROST)
    specimens(s)
    north(s)
    apron_cover(s)
    icewall(s)
    mountains(s)
    generator_room(s)
    beacons(s)
    s.cameras=[('Helipad',(-5.21,2.18,24.),(2.,5.6,-14.),24),
               ('Observation',(-11.61,6.644,-14.91),(16.,3.,18.),21),
               ('Airlock',(30.8,5.93,15.37),(2.,5.05,-18.),24)]
    return s
