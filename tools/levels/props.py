"""Hand-built detail kits shared by the pass and the mine."""
from kiln import *

OLIVE=(5,0xadbe92)
TEAL=(9,0x67b3b5)
BRIGHT=(0,0xf5c564)
BUTTON=(8,0xffdbc3)
CEMENT=(6,0xd5d9d3)
# Single-stroke stencil paths in a 4x6 cell, Y up.
INK={
    'I':['0646','2620','0040'],'7':['064610'],'A':['002640','1333'],'B':['000636453303','33423000'],
    'C':['45160600003041'],'D':['00062644322000'],'E':['46060040','0333'],
    'F':['000646','0333'],'H':['0006','0343','4046'],'L':['060040'],
    'K':['0600','460340'],'M':['0006234640'],'N':['00064046'],
    'P':['00063645443303'],'R':['00063645443303','2340'],'S':['451605043342311000'],
    'T':['0646','2620'],'V':['062046'],'W':['0610233046'],'X':['0640','0046'],
    'Y':['062346','2320'],'-':['1343'],'>':['064300'],'<':['460340'],'/':['0046']
}
INK.update({
    '0':['103041453616050110','1135'],'1':['052620','1030'],'2':['0516364544330040'],
    '3':['063645443323','3342413000'],'4':['46020343','3630'],
    '5':['4606033342413000'],'6':['45160501103041423303'],
    '8':['163645443313040516','133342413010010213'],
    '9':['01304145361605041343']
})
def stencil(s,at,n,text,height,mat=WHITE,weight=.126):
    middle=v(at)
    u=Y.cross(n)
    d=height/6
    origin=middle-u*((len(text)*6-2)*d*.5)-Y*(height*.5)
    for i,symbol in enumerate(text):
        for path in INK.get(symbol,[]):
            last=None
            for j in range(0,len(path),2):
                q=origin+(6*i+int(path[j]))*u*d+Y*int(path[j+1])*d
                if last is not None and (q-last).length>.0001:
                    b=(q-last).normalized()*height*weight*.31
                    s.beam(last-b,q+b,.008,mat,height*weight,ref=n.cross((q-last).normalized()),shade=False)
                last=q

def plaque(s,at,n,text,height,mat=(0,0x34544f),ink=WHITE):
    center=v(at)
    u=Y.cross(n)
    w=(len(text)+.66)*height
    s.box(center,(w,height*1.72,.051),IRON,(u,Y,n))
    s.box(center+n*.034,(w-.065,height*1.72-.058,.025),mat,(u,Y,n))
    stencil(s,center+n*.057,n,text,height,ink,.134)
    for side in [-1,1]:
        b=center+u*(w/2-.081)*side
        for edge in [-1,1]:
            p=b+Y*(height*.86-.072)*edge
            s.pipe(p+n*.042,p+n*.058,.02,RIM,n=6,shade=False)

def crate(s,x,z,w=2.4,d=2.4,h=1.23,base=0,style=0,code='',solid=True):
    """Double straps on the green tins, crossed battens on timber boxes."""
    s.part(('Ammo chest' if style==1 else 'Pine case')+' '+code)
    p=Vector((x,base+h/2,z))
    if solid: s.hit(p,(w,h,d),'rung' if style==1 else 'plank')
    skin=[WOOD,OLIVE,BOARD,(5,0xc5d4da)][style]
    batten=[(4,0xffe9c6),(4,0x879881),(5,0xffdeb1),TEAL][style]
    brace=[(4,0xffe3b2),IRON,(5,0xcfab79),IRON][style]
    s.box(p,(w-.074,h-.04,d-.074),skin,local=True,omit='y' if base==0 else '')
    for sign in [-1,1]:
        for axis,size,other in [(Z,w,d),(X,d,w)]:
            n=axis*sign
            u=Y.cross(n)
            a=(u,Y,n)
            c=p+n*(other*.5-.028)
            for side in [-1,1]:
                s.box(c+Y*(h*.5-.073)*side,(size-.026,.134,.054),batten,a,local=True)
                s.box(c+u*(size*.5-.083)*side,(.14,h-.251,.059),batten,a,local=True)
                for edge in [-1,1]:
                    q=c+u*(size*.5-.133)*side+Y*(h*.5-.085)*edge
                    s.box(q+n*.031,(.197,.128,.016),IRON,a)
                    s.box(q+n*.045,(.045,.043,.013),RIM,a,shade=False)
            if style in (1,3):
                for side in [-1,1]:
                    b=c+u*size*.288*side
                    s.box(b+n*.034,(.089,h-.034,.019),IRON,a)
                    if sign>0: s.box(p+Y*(h*.5-.012)+u*size*.288*side,(.089,.024,other-.012),IRON,a)
                    s.box(b+n*.051-Y*(h*.175),(.155,.103,.026),RUST,a)
                if code:
                    stencil(s,c+n*.004,n,code,min(.29,h*.24),WHITE,.147)
                else:
                    s.box(c+n*.006,(size*.26,.084,.014),BLACK,a)
            else:
                b=c+n*.008
                l=u*(size*.5-.17)
                q=Y*(h*.5-.16)
                s.beam(b-l-q,b+l+q,.052,brace,.131,ref=Y)
                if style!=2:
                    s.beam(b+l-q,b,.045,brace,.131,ref=Y)
                    s.beam(b,b-l+q,.045,brace,.131,ref=Y)
                if code and size>=1.46 and h>=1.04:
                    s.box(b+n*.034,(.57,.293,.021),(0,0xe5d0a8),a)
                    stencil(s,b+n*.055,n,code,.163,BLACK,.12)
    for edge in [-1,1]:
        s.box(p+Y*(h/2-.012)+X*(w/2-.082)*edge,(.129,.026,d-.01),batten,local=True)
        s.box(p+Y*(h/2-.012)+Z*(d/2-.082)*edge,(w-.31,.026,.128),batten,local=True)

def rack(s,x,z,w,d,h,style=0,count=2,code='',base=0):
    unit=(h-base)/count
    for i in range(count):
        crate(s,x,z,w,d,unit,base+unit*i,style,code if i==count-1 else '',False)
    s.hit((x,(h+base)*.5,z),(w,h-base,d),'rung' if style in [1,3] else 'plank')

def lantern(s,p,n,color=0xffcc78,reach=2.9,hood=IRON):
    p=v(p)
    u=Y.cross(n)
    a=(u,Y,n)
    s.box(p,(.235,.38,.063),hood,a)
    s.beam(p,p+n*.41,.063,hood)
    q=p+n*.39
    s.pipe(q-Y*.106,q,.245,hood,10,.089)
    s.pipe(q-Y*.252,q-Y*.103,.112,(14,color),8,.154,shade=False)
    s.pipe(q-Y*.278,q-Y*.25,.132,hood,8)
    s.lights.append((q-Y*.36+n*.09,color,reach))

def barrel(s,p,mat=(9,0xcc7459),r=.397,h=1.21):
    p=v(p)
    s.pipe(p,p+Y*h,r,mat,14)
    for i in [.027,.24,.76,.975]:
        s.pipe(p+Y*(i*h-.026),p+Y*(i*h+.026),r+.027,RIM,14,cap=False)
    s.pipe(p+X*.215+Y*h,p+X*.215+Y*(h+.041),.054,IRON,8)

def tube(s,points,r,mat,collar=RIM):
    prev=None
    for p in map(v,points):
        if prev is not None:
            d=(p-prev).normalized()
            s.pipe(prev-d*r*.57,p+d*r*.57,r,mat,12)
            for k in [.08,.92]:
                q=prev.lerp(p,k)
                s.pipe(q-d*.066,q+d*.066,r+.051,collar,12)
        prev=p


def scarp(s,p,r,h,mat=(7,0xe9c7ae),arid=True,n=11):
    """Stratified outcrops cut by the silhouette of the basin."""
    p=v(p)
    offset=rng.uniform(0,TAU)
    ring=[]
    for i in range(n):
        a=offset+i*TAU/n
        rad=r*rng.uniform(.87,1.15)
        ring.append(Vector((cos(a)*rad,rng.uniform(-.049,.049)*h,sin(a)*rad)))
    prev=[]
    shift=Vector((rng.uniform(-1,1),0,rng.uniform(-1,1)))*.143*r
    profile=[(0,1.22),(.43,.92),(.49,.87),(.57,.69),(.865,.641),(.93,.67),(1.,.59)] if arid else [(0,1.41),(.41,1.),(.713,.61),(.836,.545),(.942,.331),(1.,.102)]
    for j,(t,d) in enumerate(profile):
        row=[p+shift*t+Y*h*t+q*d*rng.uniform(.94,1.056) for q in ring]
        if prev:
            for i in range(n):
                k=(i+1)%n
                color=tint(mat,rng.uniform(.88,1.02)*(.78 if arid and j in (2,5) else 1))
                s.face([prev[i],row[i],row[k],prev[k]],color,shade=False)
        prev=row
    s.face(prev[::-1],mat,shade=False)

def apron(s,x,z,w,d,mat,h=.012):
    """A ground finish inset into the continuous floor, with clipped corners."""
    center=Vector((x,h,z))
    points=[center+X*(w*a)+Z*(d*b) for a,b in [(-.45,.5),(.46,.5),(.5,.46),(.5,-.43),(.43,-.5),(-.44,-.5),(-.5,-.42),(-.5,.45)]]
    for i in range(len(points)):
        s.face([center,points[i],points[(i+1)%len(points)]],mat,shade=False)

def palm(s,x,z,h):
    s.part('Fan palm')
    p=Vector((x,.08,z))
    incline=Vector((rng.uniform(-1,1),0,rng.uniform(-1,1)))*.107*h
    for i in range(13):
        k=(i+1)/13
        q=Vector((x,h*k,z))+incline*k*k
        s.pipe(p,q,(.34-.125*k),tint(BOARD,rng.uniform(.79,.98)),8,.218-.041*k,cap=False,shade=False)
        p=q
    s.pipe(p-Y*.514,p,.349,BOARD,9,.238,shade=False)
    for i in range(16):
        theta=TAU*i*.381966
        u=Vector((cos(theta),0,sin(theta)))
        l=Y.cross(u)
        length=h*rng.uniform(.256,.427)
        arc=rng.uniform(1.5,3.)
        size=rng.uniform(.74,1.2)
        tip=1.9-i*.252
        def stem(t):
            return p+u*length*t+Y*(t*(tip+arc*(1.-t)))
        color=rng.choice([(0,0x748046),(0,0x666f39),(0,0x868843),(0,0x98a051)])
        if i>12: color=tint(color,.72)
        for j in range(7):
            a,b=j/7,(j+1)/7
            e=stem(a)
            f=stem(b)
            width=(.51*sin(pi*(a+.042))+.043)*size
            for sign in [-1,1]:
                k=l*width*sign+u*.24-Y*.264
                vtx=[e,f,f+k*.92,e+k-u*.052]
                s.face(vtx,color,shade=False)
                s.face(vtx[::-1],tint(color,.7),shade=False)
