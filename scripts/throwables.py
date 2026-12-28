"""Closed, non-functional decorative hand props and festival edition sculptures."""
from blades import *
from itertools import combinations

def top(z=5,s=1,m='metal',latch=True,wide=1):
    """Stylised crown and external loop for identification in the collection."""
    part('上盖与拉环')
    with moved(z=z,s=s):
        cz(0,-.82,.37,2.36,m,n=14,sm=False)
        cz(0,.36,1.11,1.94,'plate',n=14,sm=False)
        cz(0,.96,2.27,1.52,m,n=10,sm=False)
        box(-.03,2.27,3.34,1.84,2.66,'plate',b=.29,cut=.39)
        box(-.02,2.76,4.06,.69,2.73,m,b=.17,cut=.16,angle=2)
        cy(-.91,2.36,-1.78,1.79,.42,'trim',n=14)
        ring((-2.56,-1.64,1.97),Y,1.69,.174,'steel' if m=='metal' else 'trim',32,7)
        cy(-.91,2.36,-2.03,-1.74,.21,'metal')
        if latch:
            with moved(sx=wide):
                slab([(-1.47,2.68),(-1.04,3.61),(3.14,3.49),(6.27,.04),(7.61,-6.11),(6.94,-6.26),(5.47,-.19),(2.76,2.69)],2.34,m,b=.19)
                mark([(3.33,2.71),(5.81,-.06),(6.87,-4.74)],.19,1.18,'plate')
                box(7.28,-5.8,1.03,1.49,2.54,m,b=.19,cut=.23,angle=12)

def tile(section,z1,z2,r1,r2,phi1,phi2,m='body',depth=.51):
    """Curved rectangular bead. Build a connected chamfer on the visible face."""
    n=4
    verts=[];faces=[];mats=[]
    for h,r in ((z1,r1),(z2,r2)):
        for d in (-depth,0):
            for k in range(n):
                a=phi1+(phi2-phi1)*k/(n-1)
                verts.append(((r+d)*cos(a),(r+d)*sin(a),h))
    for j in range(n-1):
        faces.extend([(j,j+1,j+1+n*2,j+n*2),(n+j,n*3+j,n*3+1+j,n+1+j),
                      (j,n+j,n+j+1,j+1),(2*n+j,2*n+j+1,3*n+j+1,3*n+j)])
        mats.extend(['plate',m,m,m])
    faces.extend([(0,2*n,3*n,n),(n-1,2*n-1,4*n-1,3*n-1)])
    mats.extend(['plate','plate'])
    send(verts,[tuple(reversed(f)) for f in faces],mats,False)

def thrown():
    sh=shape()
    if sh=='frag':return frag()
    if sh in ('ball','mutant','flash'):return plain()
    if sh=='football':return football()
    if sh in ('heart','sweet'):return confection()
    if sh=='pumpkin':return gourd()
    if sh in ('soda','cracker'):return can()
    if sh in ('joker','monkey'):return mask()
    if sh in ('frost','meteor'):return shard()
    if sh=='cake':return cake()
    raise KeyError(sh)

def frag():
    f=finish()
    part('格纹外壳')
    stations=[(-6.23,2.87),(-5.74,3.87),(-3.73,4.87),(-1.26,5.26),(1.03,5.26),(3.04,4.87),(4.71,3.74),(5.74,2.09)]
    lathe((0,0,0),Z,stations,'black',28)
    for row,((z1,r1),(z2,r2)) in enumerate(zip(stations,stations[1:])):
        for j in range(12):
            a=(j+.37)*tau/12
            ma='body'
            if row==0:ma='plate'
            if f=='prism':ma=('body','plate','trim','body','accent')[(j+row*2)%5]
            if f=='glory':ma='body' if row in (0,1,3,4) else 'plate'
            tile(j,z1+.114,z2-.114,r1+.29,r2+.29,a+.024,a+tau/12-.024,ma,.68)
    cz(0,-6.31,-5.97,3.25,'plate')
    part('环带与铭记')
    cz(0,-1.04,1.17,5.61,'furn',n=36)
    for z in (-.97,1.03):ring((0,0,z),Z,5.61,.113,'trim')
    for j in range(4):
        with moved(rz=90*j):
            box(0,.04,4.27,1.76,.41,'plate',-5.39,b=.12,cut=.27)
            seal(0,.06,5.62,.69)
            if finish() in ('gold','silver','glory'):
                gem(.34,3.01,4.99,1.36,'accent' if f=='glory' else 'trim','plate',6)
            elif finish()=='olive':
                for k in range(3):
                    box(-.63+.63*k,2.67,.39,.91,.38,'yellow',-5.14,b=.095,cut=.144,angle=-23)
    top(5.53,.97,'metal' if f=='olive' else 'trim',wide=1.02)
    if f=='glory':
        part('荣耀纹章')
        cy(0,-.11,-5.98,5.98,2.34,'body',n=12)
        ring((0,-5.97,-.11),Y,1.96,.16,'trim')
        insignia(0,-.04,5.96,1.57,'star')

def plain():
    sh=shape()
    if sh=='flash':
        part('哑光外筒')
        cz(0,-7.38,7.59,3.21,'well',n=24)
        for a in (-7.56,-5.87,-.74,4.96,6.71):
            cz(0,a,a+1.16,3.79,'plate' if a>5 or a<-7 else 'metal',n=16,sm=False)
            ring((0,0,a+.57),Z,3.74,.144,'trim' if abs(a)>6 else 'steel')
        for k in range(8):
            with moved(rz=k*45):
                for z in (-3.01,2.69):
                    box(0,z,2.56,4.31,.61,'body',3.24,.19,.67)
                    box(0,z,1.53,3.33,.31,'well',3.47,.13,.71)
                    for dz in (-.76,.77):cy(0,z+dz,3.44,3.71,.57,'black',n=12)
        top(7.93,.81,'metal',wide=.78)
        return
    part('球壳')
    orb(0,0,0,5.97,5.97,5.82,'body' if sh=='ball' else 'plate',n=32,k=20)
    if sh=='ball':
        ring((0,0,0),Z,5.94,.17,'plate',36,6)
        for h in (-.39,.38):ring((0,0,h),Z,5.91,.089,'furn',36,6)
        for h in (2.57,2.99):
            ring((0,0,h),Z,5.98*sqrt(1-(h/5.82)**2),.17,'yellow',36,7)
        for k in range(4):
            with moved(rz=k*90):
                cy(0,-1.34,-5.91,-5.43,1.33,'furn',n=20)
                ring((0,-5.94,-1.37),Y,1.21,.11,'trim',18,6)
                for a in (-1,1):box(a*.29,-1.37,.27,1.21,.16,'yellow',-5.98,.054,.08,angle=-19)
        top(5.68,.96,'metal',wide=1.09)
    else:
        part('异变外骨骼')
        for i in range(6):
            with moved(rz=60*i):
                # A rounded vertical shield follows the outside of the sphere.
                slab([(-1.91,3.93),(-2.13,1.26),(-1.73,-2.31),(-.61,-4.34),(.38,-5.03),(1.74,-2.58),(2.46,.36),(1.73,2.26),(.71,3.87)],1.31,'body',-5.08,.31,'trim')
                blade_line((-.51,2.41),(.11,-3.34),.57,.59,'light',-5.74,.14)
                for z in (-2.21,1.67):
                    rod((.91,-5.44,z),(.76,-7.58,z+1.49),.87,'accent',8,.16,r2=.14,sm=False)
        for z in (-4.53,4.26):
            ring((0,0,z),Z,4.06,.36,'light',28,8)
        reactor(0,.17,5.78,2.61)
        top(5.39,1.06,'trim',False)

def football():
    # Truncate an icosahedron to derive 12 pentagons and 20 hexagons.
    part('球面底胎')
    orb(0,0,0,5.89,5.89,5.89,'black',n=40,k=24)
    phi=(1+sqrt(5))/2
    ico=[]
    for x in (-1,1):
        for y in (-phi,phi):
            for v in [(0,x,y),(x,y,0),(y,0,x)]:ico.append(A(v).normalized())
    near=[[j for j,b in enumerate(ico) if 1.04<(a-b).length<1.06] for a in ico]
    def point(i,j):return ((ico[i]*2+ico[j])/3).normalized()*6.5
    def face(verts,m):
        center=sum(verts,A())/len(verts)
        normal=center.normalized()
        u=(verts[0]-center).normalized();v=normal.cross(u)
        verts.sort(key=lambda p:atan2((p-center).dot(v),(p-center).dot(u)))
        n=len(verts)
        ps=[(p-center)*k+center+normal*delta for k,delta in ((.986,-.48),(.976,-.041),(.911,.064)) for p in verts]
        fs=[tuple(reversed(range(n))),tuple(range(2*n,3*n))]
        for layer in (0,1):
            for j in range(n):
                a=layer*n+j;b=layer*n+(j+1)%n
                fs.append((a,b,b+n,a+n))
        send(ps,fs,m)
    part('五边与六边球片')
    for i,nbs in enumerate(near):
        assert len(nbs)==5
        face([point(i,j) for j in nbs],'plate' if i%4 else 'green')
    k=0
    for i,j,l in combinations(range(12),3):
        if j in near[i] and l in near[j] and l in near[i]:
            face([point(a,b) for a,b in ((i,j),(j,i),(j,l),(l,j),(l,i),(i,l))],'white' if k%3 else 'body')
            k+=1
    assert k==20
    part('绿金徽章')
    cy(0,.01,-6.57,6.57,1.89,'green',n=20)
    ring((0,-6.58,0),Y,1.71,.18,'trim')
    cy(0,0,-6.71,6.71,1.29,'blue')
    insignia(0,.04,6.74,.88,'star')
    top(6.11,.91,'trim',False)


def bowknot(x,y,z,s=1):
    with moved(x,y,z,s=s):
        for j in (-1,1):
            with moved(sx=j):
                slab([(0,.19),(2.81,2.21),(4.31,2.03),(4.87,.41),(4.26,-1.46),(2.28,-1.23)],1.61,'plate',b=.37,rim='trim')
                panel([(1.14,.27),(3.79,1.27),(3.79,-.31),(2.97,-.44)],.19,.88,'accent',.079)
                slab([(.31,.24),(1.04,.11),(4.07,-3.81),(2.36,-3.39),(1.11,-4.97)],.67,'plate',.37,.16,'trim')
        orb(.07,-.17,.19,1.55,1.41,1.53,'trim')
        gem(0,.11,1.41,.92,'light','trim',8,False)

def confection():
    if shape()=='sweet':
        part('球形糖心')
        orb(0,0,0,5.68,5.68,5.68,'white',n=32,k=16)
        # Twelve twisting bands on a polar sphere.
        for j in range(12):
            verts=[];faces=[];mats=[]
            for k in range(20):
                a=-pi*.461+k*pi*.922/19
                for nu in (0,.68):
                    theta=(j+nu)*tau/12+1.09*sin(a)
                    for r in (5.51,5.89):
                        verts.append((r*sin(a),r*cos(theta)*cos(a),r*sin(theta)*cos(a)))
            faces.extend([(0,1,3,2),(76,78,79,77)])
            for k in range(19):
                q=k*4
                for r,s in ((0,1),(1,3),(3,2),(2,0)):faces.append((q+r,q+r+4,q+s+4,q+s))
            send(verts,[tuple(reversed(face)) for face in faces],('body','plate','accent','pink')[j%4])
        part('扭结包装')
        for sign in (-1,1):
            with moved(sx=sign):
                cx(4.83,6.43,0,2.11,'trim',n=16)
                cx(5.34,5.91,0,2.36,'plate')
                for k in range(7):
                    with moved(rx=k*360/7):
                        slab([(6.14,.11),(6.11,1.91),(9.76,4.26),(10.49,1.21),(9.06,.37)],1.89,'plate' if k%2 else 'body',b=.31,rim='trim')
        part('丝带')
        bowknot(-2.11,-4.73,3.77,.77)
        top(5.44,.71,'trim',False)
    else:
        part('心形外壳')
        p=[]
        for i in range(48):
            if i in (22,23,25,26):continue
            a=tau*i/48
            p.append((7.31*sin(a)**3, .479*(13*cos(a)-5*cos(2*a)-2*cos(3*a)-cos(4*a))+.54))
        slab(p,6.93,'body',b=1.01,rim='trim')
        panel([(x*.88,z*.88) for x,z in p],1.43,3.39,'plate',.43,'trim')
        panel([(x*.73,z*.73) for x,z in p],.57,4.09,'pink',.19)
        for j in range(2,len(p),2):
            x,z=p[j]
            for sign in (-1,1):orb(.827*x,sign*4.08,.827*z,.226,.23,.227,'ivory',10,7)
        part('中央宝石与绸结')
        cy(0,.16,-4.73,4.73,2.31,'trim',n=20)
        insignia(0,.14,4.78,2.13,'rose')
        bowknot(3.47,-3.46,5.47,.68)
        top(5.71,.72,'trim',False)

def gourd():
    part('分瓣南瓜')
    orb(0,0,-.39,6.33,6.33,5.77,'body',n=24,k=13)
    for j in range(10):
        with moved(rz=36*j):
            orb(4.43,0,-.42,3.16,2.43,5.72,'body' if j%3 else 'orange',n=18,k=13)
    part('表情面具')
    for side in (-1,1):
        with moved(sx=side,rz=side*0):
            with moved(2.64,-6.77,.69,rz=19):
                slab([(-1.97,-.36),(1.87,1.86),(1.47,-.91),(-.08,-1.31)],.74,'well',b=.17,rim='plate')
                slab([(-1.31,-.39),(1.33,1.09),(.99,-.57),(.11,-.86)],.16,'light',-.39,.051)
    slab([(-.99,-1.67),(.01,-.31),(1.01,-1.71)],.66,'well',-7.26,.16)
    slab([(-4.63,-1.89),(-2.53,-2.57),(-2.43,-3.27),(-1.41,-3.33),(-1.34,-2.76),(1.09,-2.71),(1.19,-3.39),(2.24,-3.17),(2.31,-2.63),(4.47,-1.86),(3.16,-3.79),(1.37,-4.36),(.41,-4.61),(.21,-4.07),(-.77,-4.04),(-.84,-4.63),(-2.91,-4.14)],1.33,'well',-6.11,.24)
    for j in (-1,1):box(j*2.09,-3.73,1.54,.34,.19,'light',-6.81,.057,.14,11*j)
    part('茎叶与小帽')
    for i in range(6):
        with moved(z=4.99,rz=i*60):
            slab([(-1.07,0),(1.61,.97),(4.73,.89),(5.41,.23),(2.98,-.44)],1.63,'green',b=.27)
    with moved(.07,0,5.66,ry=-14):
        cz(0,-.21,.52,5.31,'purple',n=20,be=.19)
        cz(0,.38,4.69,3.77,'plate',n=16,r2=1.31)
        cz(0,.69,1.89,3.91,'gold',r2=3.27)
        box(.04,1.43,2.36,1.78,.97,'black',-3.49,.24,.41)
        gem(0,1.47,3.99,.69,'orange')
        top(4.41,.53,'trim',False)

def can():
    if shape()=='soda':
        part('瓶身')
        lathe((0,0,0),Z,[(-9.49,3.21),(-8.94,3.73),(-7.39,3.81),(-6.51,3.54),(-5.61,3.69),(3.97,3.69),(4.91,3.31),(5.39,3.71),(6.41,3.54),(7.94,2.43),(8.39,1.94),(9.11,1.93)],'body',28)
        for j in range(8):
            with moved(rz=45*j):
                orb(2.39,0,-8.91,1.24,1.36,.97,'plate')
        for z in (-6.61,-5.31,3.61,4.77):ring((0,0,z),Z,3.63,.21,'trim')
        part('波纹瓶标')
        cz(0,-4.71,3.31,3.81,'plate',n=28)
        for i in range(6):
            with moved(rz=60*i):
                slab([(-1.71,-4.06),(-.51,-1.36),(-1.67,.27),(1.46,2.81),(.51,.46),(1.73,-1.12)],.41,'accent',-3.63,.11,'trim')
        cy(0,-.67,-4.21,4.21,2.41,'white')
        cy(0,-.67,-4.36,4.36,2.01,'blue')
        insignia(0,-.67,4.41,1.67,'bolt')
        cz(0,8.09,9.91,2.31,'green',n=22,sm=False)
        top(9.79,.63,'trim',False)
    else:
        part('并排红纸筒')
        for s in (-1,1):
            with moved(s*2.99,0,0,ry=s*6):
                cz(0,-7.46,7.43,2.97,'red',n=22)
                for z in (-7.43,-6.21,4.87,6.39):
                    cz(0,z,z+.69,3.01,'gold',n=22)
                for j in range(6):
                    with moved(rz=j*60):
                        box(0,.13,.27,9.89,.17,'body',2.94,.051,.093)
                panel(diamond(0,.06,3.94,2.39),.57,2.68,'gold',.19)
                panel(diamond(0,.06,3.49,2.03),.31,3.01,'red',.09)
                insignia(0,.16,3.24,1.77,'rose' if s==1 else 'star')
                cz(0,7.34,7.73,2.41,'blackwood')
        part('金绳与中国结')
        for z in (-4.39,4.36):
            ring((0,0,z),Z,3.61,.34,'gold',32,8,scale=(1.77,1.02))
        bowknot(.11,-3.36,4.21,.67)
        for k in range(3):
            ring((0,0,-5.51-k*.81),X if k%2 else Y,.67,.16,'gold',14,6)
        orb(0,0,-8.13,.94,.94,1.17,'gold')
        for j in range(6):
            rod((0,0,-8.51),((j-2.51)*.44,.24,-11.56-.37*(j%2)),.21,'red',10,r2=.31)
        top(7.14,.74,'trim',False)


def cake():
    part('月饼花边')
    cy(0,0,-2.91,2.91,6.78,'pastry',n=32,be=.52)
    for j in range(20):
        with moved(ry=18*j):
            cy(0,6.31,-2.73,2.73,1.17,'pastry',n=12,be=.39)
            for s in (-1,1):
                cy(0,6.33,2.46*s,2.84*s,.67,'crust',n=12,be=.16)
    cy(0,0,-3.14,3.14,5.99,'crust',n=40,be=.33)
    for s in (-1,1):
        for r in (4.71,5.47,5.91):
            ring((0,3.14*s,0),Y,r,.19,'pastry',40,7)
    part('花纹与玉兔')
    for i in range(12):
        with moved(ry=i*30):
            panel(diamond(0,5.14,.48,.67),.24,3.29,'pastry',.077)
            panel([(0,4.19),(.29,4.54),(.93,4.26),(.33,4.09)],.29,3.23,'pastry',.083)
    # A dimensional relief on both faces.
    for s in (-1,1):
        with moved(y=s*3.21,sy=-s):
            orb(.22,0,-1.54,2.51,.48,1.66,'pastry',20,10)
            orb(-1.37,0,.19,1.79,.53,1.51,'pastry',18,10)
            orb(2.51,0,-1.19,.79,.61,.81,'pastry',16,10)
            for i in range(2):
                with moved(-.77+i*1.27,0,1.97-i*.53,ry=21+i*26):
                    orb(0,0,0,.57,.39,1.87,'pastry',16,10)
                    orb(0,-.37,.11,.19,.11,1.24,'crust',16,10)
            cy(-1.96,.49,-.61,-.39,.27,'blackwood')
            for x,z in [(-2.43,-2.41),(2.71,1.87),(-2.91,2.41)]:
                cy(x,z,-.31,.23,.39,'pastry')
    top(6.97,.71,'trim',False)

def mask():
    monk=shape()=='monkey'
    part('圆脸与双耳')
    orb(0,0,0,6.16,5.62,5.77,'body' if monk else 'ivory',26,16)
    for j in (-1,1):
        with moved(sx=j):
            orb(5.79,-.03,.11,1.84,1.14,2.08,'gold' if monk else 'pink')
            cy(6.09,.07,-1.21,-.44,1.04,'red' if monk else 'plate')
    part('表情面饰')
    if monk:
        p=[(0,2.06),(-1.49,3.14),(-3.36,3.59),(-5.36,2.67),(-5.34,.41),(-4.26,-1.29),(-3.21,-1.64),(-2.74,-3.23),(-1.09,-4.51),(1.09,-4.51),(2.74,-3.23),(3.21,-1.64),(4.26,-1.29),(5.34,.41),(5.36,2.67),(3.36,3.59),(1.49,3.14)]
        slab(p,2.41,'ivory',-4.23,.41,'trim')
        orb(0,-4.73,-2.54,3.06,1.69,1.89,'ivory')
        for j in (-1,1):
            with moved(sx=j):
                slab([(.41,1.16),(1.84,2.41),(4.91,2.93),(3.87,1.96),(4.24,.73),(2.49,-.84),(1.23,-.81)],.61,'body',-5.46,.21,'gold')
                slab([(.93,.57),(3.97,1.77),(3.24,.11),(2.31,-.24)],.23,'well',-5.86,.083)
                cy(2.44,.77,-6.16,-5.83,.47,'light')
                orb(.71*j,-6.47,-1.38,.38,.26,.26,'plate')
                for a in (0,1,2):
                    with moved(4.61,-1.56,.07-1.71*a,ry=15*a):
                        slab([(0,-.46),(1.13,1.14),(3.61,2.16),(2.97,.21),(3.49,-.87),(.24,-.94)],1.21,'body',b=.27,rim='gold')
        cable([(-1.66,-6.17,-2.63),(-.66,-6.36,-3.01),(.77,-6.32,-2.91),(1.61,-6.17,-2.31)],.17,'plate')
        part('金箍与翎羽')
        ring((0,0,3.63),Z,4.81,.63,'gold',36,9)
        for j in (-1,1):
            with moved(sx=j):
                ring((j*.97,-4.94,3.51),Y,1.04,.31,'gold',22,7)
                path=[(3.11,1.39,3.83),(4.39,1.71,7.11),(7.61,2.41,10.26),(10.36,3.11,10.61),(13.04,4.84,9.81)]
                cable(path,.29,'trim')
                for i in range(5):
                    with moved(5.63+i*1.66,2.49+.34*i,8.53+1.51*sin(.59*i),ry=15*i):
                        slab([(-1.11,-.41),(1.73,2.71),(1.23,.37),(2.04,-1.01),(-.79,-.91)],.74,'red',b=.21,rim='trim')
        top(5.47,.81,'trim',False)
    else:
        for j in (-1,1):
            with moved(sx=j,rz=16):
                slab([(1.17,3.14),(.07,1.31),(2.07,-1.16),(3.71,1.21)],.66,'blue' if j==1 else 'purple',-4.59,.19)
                orb(1.91,-5.26,1.17,1.13,.77,1.37,'white')
                orb(1.77,-5.91,1.21,.48,.33,.74,'black')
                orb(1.59,-6.14,1.48,.21,.17,.27,'white')
                orb(3.79,-4.33,-1.49,.91,.41,.61,'pink')
        orb(0,-5.78,-.23,1.64,1.19,1.51,'red')
        slab([(-3.26,-1.81),(-1.26,-2.27),(1.61,-2.23),(3.19,-1.62),(2.09,-3.63),(.21,-4.19),(-1.73,-3.81)],.74,'red',-4.57,.23)
        part('三色小丑帽')
        cz(0,3.81,4.91,4.86,'plate')
        ring((0,0,3.96),Z,4.81,.37,'trim')
        for i in range(3):
            with moved(rz=120*i+19):
                rod((0,0,4.44),(4.43,0,8.19),3.11,('purple','blue','pink')[i],18,.37,1.76)
                rod((4.31,0,8.16),(8.53,0,5.73),1.84,('purple','blue','pink')[i],18,.27,.19)
                orb(4.37,0,8.19,1.79,1.79,1.84,('purple','blue','pink')[i])
                orb(8.56,0,5.43,1.19,1.19,1.19,'gold')
        top(6.34,.64,'trim',False)

def shard():
    ice=shape()=='frost'
    part('多面棱核')
    lathe((0,0,0),Z,[(-6.41,1.67),(-4.31,4.46),(-2.73,5.19),(1.81,5.49),(4.13,4.91),(5.77,2.31)],'body',10,False)
    for z,r in [(-4.36,4.58),(-2.69,5.47),(2.07,5.47),(4.03,5.14)]:
        ring((0,0,z),Z,r,.23,'trim' if z>3 else 'light',20,7)
    part('晶片与外框')
    for j in range(8):
        with moved(rz=j*45):
            if ice:
                h=2.23 if j%2 else .39
                slab([(-1.87,1.27),(0,4.37),(1.89,1.73),(1.26,-2.19),(.16,-6.51-h),(-1.79,-2.63)],1.56,'plate',-5.01,.31,'trim')
                slab([(-1.21,.99),(.09,3.31),(1.13,1.41),(.21,-5.31-h)],.57,'light',-5.87,.18,'edge')
                with moved(0,-3.31,3.61,rx=24):
                    cz(0,-.33,2.11,1.17,'body',n=5,r2=1.41,sm=False)
                    cz(0,2.09,5.11 if j%2 else 4.03,1.41,'trim',n=5,r2=.11,sm=False)
            else:
                with moved(0,-5.04,.07,rz=-9,ry=19):
                    slab([(-2.03,.71),(-.67,4.91),(1.98,6.27),(1.43,2.41),(2.61,1.33),(.63,-4.79),(-3.24,-6.47),(-1.39,-3.06)],1.37,'plate',b=.29,rim='trim')
                    slab([(-.07,2.83),(.83,1.43),(.07,-2.09),(-.97,-3.01)],.39,'light',-.76,.13)
    reactor(.1,.17,5.64,2.47)
    top(5.67,.93,'trim',not ice,1.08)
    if not ice:
        part('彗尾')
        for j in range(5):
            with moved(rz=72*j,rx=-13):
                cz(0,-8.26,-3.78,1.43,'plate',2.71,n=6,r2=1.67,sm=False)
                cz(0,-14.33+j*.74,-8.17,.14,'light',2.71,n=6,r2=1.42,sm=False)

