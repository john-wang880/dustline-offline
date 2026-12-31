"""Windcut Orrery, a desert observatory built around a brass sky clock.

The three southern/western cargo runs and the north stairs have different
profiles. The south deck, western tower and eastern lighthouse deliberately
have a single approach each. Keep the centre and the long outer walks open.
"""
from citadel import *

JADE=(0,0x166765)
GLAZE=(0,0x249993)
LAPIS=(0,0x193c50)
COPPER=(0,0xb56e36)
BRASS=(0,0xefba56)
SUNLIT=(0,0xffdc83)
TERRACOTTA=(2,0xe0a07b)
DUNE=(12,0xf4d7a8)
OAT=(2,0xffebcd)
ALABASTER=(10,0xfff9e6)
PAVE=(13,0xffe7cb)


def circle(s,p,a,b,r,thickness,depth,mat,count=48):
    """Faceted metal rim with separate reveals on all four surfaces."""
    normal=a.cross(b).normalized()
    def point(angle,k,l):
        u=a*cos(angle)+b*sin(angle)
        return p+u*(r+k*thickness*.5)+normal*(l*depth*.5)
    for i in range(count):
        t=TAU*i/count
        q=TAU*(i+1)/count
        for side in [-1,1]:
            face=[point(t,1,side),point(q,1,side),point(q,-1,side),point(t,-1,side)]
            edge=[point(t,side,-1),point(q,side,-1),point(q,side,1),point(t,side,1)]
            s.face(face if side>0 else face[::-1],mat,shade=False)
            s.face(edge if side>0 else edge[::-1],tint(mat,.8),shade=False)


def globe(s,p,r,mat):
    for j in range(10):
        a=pi*(j/10-.5)
        b=pi*((j+1)/10-.5)
        s.pipe(p+Y*r*sin(a),p+Y*r*sin(b),r*max(.003,cos(a)),mat,24,
               r*max(.003,cos(b)),cap=False,shade=False)


def orrery(s):
    s.region('01 · Meridian court')
    s.part('Clock foundation')
    # No broad invisible cylinder around the moving rings. Only the stone
    # base is solid. Even the highest jump leaves the rings out of reach.
    wall(s,0,0,5.9,5.9,.48,DUNE,0)
    wall(s,0,0,4.98,4.98,4.62,OAT,.63,base=.48)
    for n in [X,Z,-X,-Z]:
        u=Y.cross(n)
        p=n*2.51
        relief(s,p+Y*4.02,n,4.88,JADE)
        for edge in [-1,1]:
            q=p+u*(edge*2.17)
            s.box(q+Y*2.452,(.31,3.71,.13),ALABASTER,(u,Y,n))
            s.box(q+Y*2.452+n*.068,(.094,3.275,.03),LAPIS,(u,Y,n))
        c=p+Y*2.47+n*.063
        s.pipe(c-n*.071,c,.978,LAPIS,24,shade=False)
        circle(s,c+n*.01,u,Y,.94,.088,.047,BRASS,32)
        for i in range(16):
            a=TAU*i/16
            k=u*cos(a)+Y*sin(a)
            j=Y*cos(a)-u*sin(a)
            r=.835 if not i%4 else .686 if not i%2 else .466
            hot=c+n*.044
            s.face([hot+k*.21-j*.122,hot+k*r,hot+k*.21+j*.122],SUNLIT if i%2==0 else GLAZE,shade=False)
        s.pipe(c,c+n*.083,.268,COPPER,16,shade=False)
        s.pipe(c+n*.083,c+n*.114,.187,SUNLIT,16,shade=False)
    s.part('North spindle')
    for y,h,r,mat in [(4.61,.3,2.01,CHIP),(4.91,.16,1.76,LAPIS),
                      (5.07,.1,1.72,BRASS),(5.17,.38,1.35,JADE),(5.55,.19,1.03,BRASS)]:
        s.pipe(Y*y,Y*(y+h),r,mat,24)
    s.pipe(Y*5.73,Y*12.63,.132,COPPER,12)
    globe(s,Y*12.87,.265,SUNLIT)
    c=Y*9.04
    circle(s,c,X,Y,3.36,.226,.247,BRASS,72)
    circle(s,c,X,Y,3.497,.057,.26,COPPER,72)
    for i in range(48):
        a=TAU*i/48
        axis=X*cos(a)+Y*sin(a)
        k=.37 if i%6==0 else .195 if i%2==0 else .12
        s.box(c+axis*(3.36+k*.5),(.067,k,.234),BRASS,(X*sin(a)-Y*cos(a),axis,Z),shade=False)
    circle(s,c,X,Z,3.14,.123,.12,JADE,60)
    s.rotor('Orrery',c)
    a=(X*.64+Y*.768).normalized()
    b=(X*.768-Y*.64).normalized()
    for direction,r,col in [(a,2.79,BRASS),(b,2.14,GLAZE)]:
        circle(s,c,direction,Z,r,.149,.121,col,48)
        s.pipe(c-direction*r,c+direction*r,.047,COPPER,8,shade=False)
    globe(s,c,.866,BRASS)
    circle(s,c,X,Z,.868,.066,.136,TERRACOTTA,32)
    globe(s,c+a*2.79,.245,SUNLIT)
    globe(s,c-b*2.14,.312,LAPIS)
    s.part('Meridian inlay')
    p=Y*.016
    for r,d,mat in [(4.52,.22,(0,0x8d6442)),(4.73,.08,JADE),(6.7,.095,(0,0xac8061))]:
        circle(s,p,X,-Z,r,d,.004,mat,64)
    for i in range(32):
        a=TAU*i/32
        n=Z*cos(a)+X*sin(a)
        u=Y.cross(n)
        w=.228 if i%4==0 else .143
        length=1.65 if i%4==0 else .87
        q=p+n*4.94
        s.face([q-u*w,q+n*length,q+u*w],(0,0xb2875c) if i%4 else (0,0x4f8279),shade=False)


def lookout(s,x,z,w,d,h,mat,tile,mark):
    wall(s,x,z,w,d,h,mat,.68)
    s.part('Inlaid frieze '+mark)
    for n,size,depth in [(Z,w,d),(-Z,w,d),(X,d,w),(-X,d,w)]:
        u=Y.cross(n)
        p=Vector((x,0,z))+n*(depth*.5+.023)
        relief(s,p+Y*(h-.61),n,size-.26,tile)
        if n==Z:
            plaque(s,p+Y*2.25-u*(size*.5-1.33),n,mark,.43,tile)
        if n==X or n==-X:
            for off in (-.266,.266):
                shutter(s,p+u*(off*size)+Y*1.748,n,1.04,1.215,False)
        elif n==-Z:
            doors(s,p,n,min(w*.46,3.4),min(h-1.47,2.66))
    s.part('Rooftop lip')
    # The low stonework covers a crouched defender without adding another
    # full-storey barrier to the roof. Leave an open rail at the jump.
    for sign in [-1,1]:
        wall(s,x+sign*(w*.5-1.19),z-d*.5+.21,2.24,.355,h+.89,DUNE,0,base=h)


def approaches(s):
    s.region('02 · Southern observation deck')
    lookout(s,-15.6,21.35,8.,7.5,3.66,OAT,CLARET,'A1')
    crate(s,-15.6,29.25,2.44,2.41,1.22,style=0)
    rack(s,-15.6,26.4,2.57,2.5,2.44,0,2,'A')
    s.region('03 · Western survey point')
    lookout(s,-32.,-12.,7.4,7.2,3.6,DUNE,JADE,'B1')
    crate(s,-32.,-4.34,1.921,2.27,1.2,style=1,code='B')
    rack(s,-32.,-7.1,2.1,2.46,2.4,1,2,'B')
    s.region('04 · Houses of the archivists')
    lookout(s,19.,19.22,9.6,7.76,4.86,ALABASTER,LAPIS,'C1')
    crate(s,19.,27.4,2.51,2.41,1.72,style=2,code='C')
    rack(s,19.,24.45,2.62,2.56,3.44,2,2,'C')
    # Elevated canopy with a clear walk below and a jump over the alley.
    s.region('05 · Weaver canopy')
    cx=30.55
    s.block(cx,15.5,6.2,13.,4.26,BOARD,3.94,'plank')
    for sign in [-1,1]:
        x=cx+sign*2.833
        for z in [9.42,15.5,21.58]:
            s.part('Split timber post')
            s.block(x,z,.398,.398,3.94,BOARD,step='plank')
            s.box((x,.32,z),(.546,.64,.546),CHIP,omit='y')
            for side in [-1,1]:
                s.beam((x,3.09,z),(x,3.92,z+side*.798),.158,BOARD)
            s.box((x,3.49,z),(.43,.12,.43),RUST)
        s.box((x,3.856,15.5),(.508,.193,13.22),BOARD)
        for j in range(21):
            p=Vector((cx+sign*3.102,4.042,9.31+j*(13/21)))
            s.box(p,(.056,.408,13/21),[JADE,JADE,WHITE,LAPIS][j%4])
    for j in range(12):
        s.box((cx,3.85,9.45+j*1.094),(6.38,.177,.158),WOOD)
    s.rung(cx,8.895,4.26,-Z,BOARD)
    s.part('Awning gate')
    plaque(s,(cx,3.43,22.02),Z,'C2',.38,LAPIS)
    s.region('06 · Solitary beacon')
    # The ladder on the north is the only route up. The south parapet
    # breaks the sightline from the plaza when the defender crouches.
    wall(s,35.,-15.,6.6,7.6,6.32,TERRACOTTA,.95)
    wall(s,35.,-11.52,4.8,.443,7.22,ALABASTER,0,base=6.32)
    wall(s,38.,-14.3,.38,3.7,7.23,ALABASTER,0,base=6.32)
    s.rung(35.,-18.91,6.32,-Z)
    doors(s,(35.,0,-11.185),Z,3.13,3.09)
    for n in [X,-X,Z]:
        p=Vector((35.,0,-15.))+n*(3.83 if n==Z else 3.33)
        relief(s,p+Y*5.63,n,6.54 if n==Z else 7.56,JADE)
        if n!=Z:
            for pos in [-2.,0.,2.]:
                shutter(s,p+Z*pos+Y*3.48,n,1.24,1.84)
    plaque(s,(35.,4.62,-11.14),Z,'N3',.486,JADE)
    post=Vector((37.96,6.32,-18.35))
    s.pipe(post,post+Y*4.57,.069,IRON)
    globe(s,post+Y*4.623,.109,BRASS)
    banner(s,post+Y*4.492,-X,3.2,1.13,JADE)


def arcade(s):
    s.region('07 · North aqueduct')
    # Two broad archways, one continuous walk and a deep court behind.
    top=5.24
    for start,end in [(-18.8,-13.1),(-2.4,2.4),(13.1,18.8)]:
        x=(start+end)*.5
        wall(s,x,-16.5,end-start,6.,top,OAT,1.9)
        for n in (Z,-Z):
            p=Vector((x,0,-16.5))+n*3.02
            for dx in (start+.473,end-.473):
                base=Vector((dx,0,p.z))
                s.box(base+Y*1.11,(.79,2.22,.123),DUNE,omit='y')
                s.box(base+Y*2.15,(.93,.246,.246),ALABASTER)
            if x==0 or (x<0 and n==Z) or (x>0 and n==-Z):
                lantern(s,p+Y*2.69,n)
                plaque(s,p+Y*3.66,n,'N1' if x<0 else 'N2' if x>0 else 'N',.495,LAPIS)
    for sign in (-1,1):
        s.part('Arch of the water clock')
        arch(s,(7.75*sign,2.15,-16.5),Z,5.35,2.131,6.,top-2.15,.349,fill=OAT)
        relief(s,Vector((0,4.84,-16.5+3.009*sign)),Z*sign,37.513,JADE)
    s.part('Reading walk')
    s.box((0,5.183,-16.5),(37.62,.114,6.07),ALABASTER,detail=1.17)
    # One stair and a ladder on the opposite side. The central rail is
    # low enough to look over without jumping or exposing the entire body.
    s.stair(-15.85,-24.5,3.54,10.,top,-Z)
    s.rung(15.85,-13.39,top,Z)
    for x,z,width in [(-15.3,-13.76,5.94),(-5.7,-13.76,4.05),(5.7,-13.76,4.05),
                      (0.,-19.24,6.65),(15.3,-19.24,5.94)]:
        wall(s,x,z,width,.459,top+.895,DUNE,0,base=top)
    for x,col in [(-18.41,CLARET),(18.41,JADE)]:
        post=Vector((x,top,-16.5))
        s.pipe(post,post+Y*4.44,.097,BOARD)
        globe(s,post+Y*4.47,.145,BRASS)
        banner(s,post+Y*4.34,-X,3.11,1.26,col)


def villages(s):
    # A few deep recesses along the perimeter make useful routes while
    # leaving an uninterrupted strip between the facades and the towers.
    s.region('08 · Nomad market')
    for sign in [-1,1]:
        side=X*sign
        wall(s,44.63*sign,0,1.26,73.,9.7,OAT,1.01)
        wall(s,0,36.66*sign,88.,1.32,9.4,LIME,.96)
        for x in [-37.,-25.5,-12.3,0.,13.,25.5,37.]:
            width=rng.uniform(7.2,10.8)
            h=rng.uniform(9.64,14.74)
            mat=rng.choice([OAT,TERRACOTTA,ALABASTER,LIME,DUNE])
            wall(s,x,sign*40.0,width,7.9,h,mat,0.,solid=False)
            q=Vector((x,0,36.*sign))
            s.part('Market alcove')
            for dx in [-2.73,0.,2.73]:
                shutter(s,q+X*dx+Y*6.34,-Z*sign,1.126,1.7,False)
            if abs(x)>35. or x==0:
                doors(s,q,-Z*sign,4.216,3.389)
                for dx in [-3.177,3.177]:
                    lantern(s,q+X*dx+Y*2.88,-Z*sign)
            elif sign<0:
                valance(s,q+Y*4.387,-Z*sign,width*.83,2.42,CLARET if x>0 else JADE)
                for offset in [-1.,1.]:
                    shutter(s,q+X*offset*2+Y*1.763,-Z*sign,2.124,1.9,False)
            else:
                s.box(q+Y*2.85,(width*.94,.22,.291),SILL)
                for dx in [-2.2,2.2]:
                    shutter(s,q+X*dx+Y*1.34,-Z*sign,1.16,1.42,False)
        for z in [-29.,-16.,0.,15.,28.]:
            m=rng.choice([OAT,TERRACOTTA,DUNE])
            wall(s,48.*sign,z,7.96,9.8,rng.uniform(9.3,13.55),m,0.,solid=False)
            q=Vector((44.*sign,0,z))
            if z==0:
                doors(s,q,-side,4.213,3.26)
            else:
                for dx in [-2.15,2.15]:
                    shutter(s,q+Z*dx+Y*2.28,-side,1.752,1.92,False)
                valance(s,q+Y*4.31,-side,7.87,1.74,JADE if z<0 else CLARET)
            for dx in [-3.,0.,3.]:
                shutter(s,q+Z*dx+Y*6.607,-side,1.42,1.615,False)
        for z in [-35.4,-22.32,-7.,7.,22.,35.4]:
            wall(s,43.676*sign,z,.7,1.34,10.5,ALABASTER,.83)
        for x in [-43.,-31.,-19.,-6.3,6.8,19.6,31.,43.]:
            wall(s,x,35.78*sign,1.057,.472,10.172,DUNE,1.06)
    s.region('09 · Mountains beyond the caravan road')
    for x,z,h,r,spire in [(-40.,-41.,20.9,3.55,True),(30.,-41.,19.6,3.36,False),
                           (49.,9.,21.6,3.5,True),(-50.,10.,17.2,3.6,False),
                           (22.,41.2,18.2,3.2,True),(-25.,42.,20.7,3.57,False)]:
        turret(s,x,z,h,r,spire)
    for x,z in [(-34.,38.),(12.,38.),(46.,0.),(46.,-30.),(-46.,-21.),
                (-46.,22.),(-18.,-38.),(15.6,-38.),(39.,-38.)]:
        s.part('Wind bent palm')
        palm(s,x,z,rng.uniform(12.6,16.6))
    for i in range(24):
        a=TAU*i/24
        r=rng.uniform(13.,22.)
        p=Vector((cos(a)*(56.+r*1.2),-3.,sin(a)*(47.+r*1.19)))
        s.part('Sunlit butte')
        scarp(s,p,r,rng.uniform(17.,35.),(7,0xe3bc9c))


def market(s):
    s.region('10 · South plaza')
    rosette(s,Vector((.8,.014,27.7)),4.3)
    # A pair of flank screens. Leave an unobstructed view through the
    # approach to the clock, and keep the path to the boxes visible.
    wall(s,-6.92,12.41,5.2,1.02,1.214,DUNE,.47)
    wall(s,7.71,16.37,6.42,1.02,1.342,DUNE,.47)
    wall(s,-11.85,-2.22,2.27,6.843,2.995,PLASTER,.579)
    plaque(s,(-11.85,1.92,1.24),Z,'< B',.416,JADE)
    # Wood and bronze at the well, independent of the high case tower.
    wall(s,16.16,-1.,8.25,2.39,2.896,TERRACOTTA,.79)
    plaque(s,(16.16,1.91,.228),Z,'N >',.514,LAPIS)
    wall(s,26.55,-7.12,1.,6.174,1.3,OAT,.73)
    wall(s,31.,-26.,6.93,1.32,1.742,DUNE,.69)
    wall(s,-26.,-26.25,3.6,2.45,2.16,TERRACOTTA,.628)
    crate(s,-4.82,-25.15,2.38,2.225,1.3,style=1)
    rack(s,6.2,-27.,2.616,2.572,2.81,0,2,'N')
    s.region('11 · Moon terrace')
    wall(s,-31.6,11.58,10.22,3.39,2.73,DUNE,.43)
    wall(s,-36.237,15.95,.946,5.35,1.09,DUNE,.43)
    crate(s,-28.88,14.51,2.41,2.394,1.278,style=3)
    for x in [-36.,-31.7,-27.46]:
        shutter(s,(x,1.48,9.86),-Z,1.56,1.34,False)
    wall(s,-24.,.13,1.17,7.82,1.92,TERRACOTTA,.869)
    plaque(s,(-23.381,1.28,.132),X,'B >',.369,JADE)


def finials(s):
    """Small-scale orientation cues on long, otherwise blank elevations."""
    s.region('12 · Glazed ceramic and timber')
    for sign in (-1,1):
        # The outer ridge varies in setback. Narrow painted bands and
        # overhanging timber ends are deliberately well above head height.
        for n, half, length in [(X*sign,44.,36.),(Z*sign,36.,44.)]:
            u=Y.cross(n)
            p=n*(half-.08)
            s.part('Carved eave')
            s.box(p+Y*8.,(length*2,.187,.316),MASON,(u,Y,n),detail=1.4)
            s.box(p+Y*8.195,(length*2,.217,.168),JADE,(u,Y,n),detail=1.8)
            for j in range(-int(length-1),int(length-1),2):
                q=p+u*j
                s.box(q+Y*7.776,(.17,.166,.679),BOARD,(u,Y,n))
                s.box(q+Y*7.689-n*.033,(.164,.173,.409),WOOD,(u,Y,n))
            for j in range(-int(length-4),int(length-4),8):
                q=p+u*j
                for j2 in [-2.,-1.,0.,1.]:
                    s.box(q+Y*9.61+u*j2+n*.341,(.574,.611,.42),DUNE,(u,Y,n))
    # Keep the alleys readable. Limit the moving silk to the four corners.
    for x,z,h,c in [(-42.5,-33.,13.,CLARET), (43.,34.9,14.,JADE),
                    (-29.,35.61,13.44,CLARET),(40.,-35.62,14.8,JADE)]:
        s.part('Mast')
        p=Vector((x,h,z))
        s.pipe(p-Y*5.81,p,.113,BOARD,8)
        banner(s,p,X*-.956+Z*.293,4.217,1.58,c)
    s.part('Cobalt tiles')
    # Paired inlaid bands continue from the solar court to each arch.
    for sign in (-1,1):
        for i in range(26):
            origin=Vector((sign*7.76,.011,-10.85-i*.536))
            for edge in (-1,1):
                p=origin+X*(edge*2.252)
                s.face([p-X*.107,p-Z*.52-X*.107,p-Z*.52+X*.107,p+X*.107][::-1],
                       (0,0xb09a75) if i%3 else JADE,shade=False)
        for j in range(9):
            p=Vector((sign*4.16,.01,8.8+j*1.51))
            s.face([p-X*.114,p+X*.114,p+X*.114-Z*1.485,p-X*.114-Z*1.485],(0,0xaa8257),shade=False)
            if j%2==0:
                p+=-Z*.748+Y*.007
                s.face([p-X*.36,p+Z*.36,p+X*.36,p-Z*.36],JADE,shade=False)
                p+=Y*.004
                s.face([p-X*.154,p+Z*.154,p+X*.154,p-Z*.154],(0,0xd1b994),shade=False)


def create():
    s=Site('astrolabe',431099)
    # Ground is one continuous solid. Stage3D refines it at baked shadow
    # boundaries, independently of Blender's editable surface subdivisions.
    s.floor(89.6,73.6,PAVE)
    approaches(s)
    arcade(s)
    orrery(s)
    market(s)
    villages(s)
    finials(s)
    s.cameras=[('South entry',(-8.,2.29,25.3),(0.,4.4,0.),22),
               ('Survey roof',(-14.,5.35,18.2),(3.,4.,-7.),22),
               ('Instrument',(13.,6.84,9.15),(0.,6.,0.),26)]
    return s
