"""Secondary costumes and articulated hems for V004 and V006."""
from .tissue import *
from .veil import floret


def enamel(p,origin,size=1.,angle=0.,gem='warm',edge='golden'):
    with p.local(T(origin)@R('Y',angle)@S(size)):
        p.prism([(-1.21,0),(0,2.41),(1.21,0),(0,-2.41)],0,.67,'veil',.14,edge)
        p.prism([(-.73,.1),(0,1.56),(.73,.1),(0,-1.56)],-.31,.46,gem,.11,'edge')
        for z in (-1.89,1.89):stud(p,0,-.43,z,.173,edge)


def jacket(c,cy):
    if c.k=='silk':return harness(c,cy)
    p=c.p
    # Edges follow the three spine groups. The loop closures and fabric
    # frogs stay on their respective plackets when the spine folds.
    with p.local(T((0,cy(41.8),41.8)),'UpperChest'):
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                if s>0:overlap=.51
                else:overlap=1.31
                edge=[(4.81,-1.63,13.77),(7.47,-8.96,11.41),(10.11,-13.74,8.11),
                      (7.14,-16.81,2.94),(3.89,-16.57,-2.41),(overlap,-14.66,-8.73)]
                strap(p,edge,3.36,.71,'brocade','golden',X)
                strip(p,[(-2.46,-12.37,8.94),(6.34,-13.76,14.37),
                     (12.91,-8.11,16.04),(15.84,3.03,17.67)],
                     (3.81,2.63),'coat2',Z,root=.41,tip=.11)
                strip(p,[(3.84,-16.91,-.91),(10.84,-17.34,4.74),
                      (15.93,-13.11,8.06),(16.21,-8.14,10.41)],.41,'golden',X)
                for i in range(3):
                    d=i*2.21
                    with p.local(at((8.87+.54*d,-16.87+.53*d,2.51+.76*d),(0,-13.,26))):
                        p.orb((0,0,0),(.37,.31,.37),'golden',10,7)
                # A dark under-lapel on which the blossom brooch rests.
                p.prism([(.06,12.11),(6.73,12.91),(6.04,7.86),(4.11,1.73),
                        (1.03,-5.81),(-1.06,-5.63)],-12.73,3.87,'veil',.54,'brocade')
        floret(p,(.04,-16.67,4.21),(3,-13,-7),1.04)
        enamel(p,(.06,-16.47,-.66),.91)
        for i in range(3):
            p.tube((-.16,-16.04,-1.63),(-.48+i*.59,-15.3,-6.18+i*.17),
                   .096,'golden',6,end=.043,be=.021)
    with p.local(T((0,cy(25),25)),'Chest'):
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                strap(p,[(.46,-14.31,7.17),(4.31,-13.73,3.16),
                    (4.73,-11.77,1.98),(3.71,-10.31,-3.19),(2.41,-10.31,-5.74)],
                    1.43,.61,'brocade','golden')
                for i in range(3):
                    strip(p,[(3.16,-12.51,-3.37+3.14*i),(8.31,-10.41,1.31+i*2.47),
                      (14.96,-5.47,1.73+i*3.21)],.414 if i else .61,'coat2',Z)
    with p.local(T((0,cy(15),15)),'Spine'):
        p.loft([(-6.61,15.64,11.31),(-5.71,15.84,11.77),(-3.64,14.03,10.74),
             (1.37,13.16,10.41),(5.61,13.73,10.96),(6.11,13.96,11.04)],
             'veil',32,.87,bands=['golden','brocade','veil','brocade','golden'])
        for i in range(3):
            z=-2.91+i*3.21
            for s in [-1,1]:
                path=[(.11,-11.44,z),(2.67,-11.91,z-1.91),(4.73,-10.81,z+.41),(.06,-11.61,z+.21)]
                with p.local(S(s,1,1)):
                    p.path(spline(path),.21,'golden',8)
            stud(p,0,-11.73,z,.49,'golden')
        for i in (-1,1):enamel(p,(6.73*i,-9.21,1.57),1.33,i*11,'brocade')


def harness(c,cy):
    p=c.p
    with p.local(T((0,cy(41),41)),'UpperChest'):
        # Collapsible cowl and a slim asymmetric fastening. No opaque part
        # crosses the eyes when the head turns during a sidestep.
        p.loft([(-3.21,6.87,5.41,0,-8.41),(3.34,11.67,7.31,0,-7.31),
                 (9.47,11.81,8.36,0,-5.18),(12.63,12.16,9.41,0,-2.7)],
                 'veil',21,.83,bands=['onyx','coat3','coat2'])
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                strap(p,[(15.34,2.11,11.64),(14.86,-6.17,10.67),(13.41,-13.04,6.43),
                         (9.06,-17.16,1.47),(7.66,-15.96,-3.91),(4.17,-14.26,-7.41)],
                        2.49,.74,'onyx','strap',X)
                with p.local(at((10.61,-16.61,4.66),(4,23,17))):
                    handle(p,O,4.81,5.14,'slate')
                    p.box((0,-.43,.87),(3.73,.54,.74),'pearl',.13)
                for j in range(3):
                    p.box((6.74-j*.69,-16.81+j*.54,-1.84-j*1.47),(3.64,.91,.74),
                          'lacquer' if j else 'pearl',.18,(0,29.,15))
                strip(p,[(1.73,-14.77,6.01),(4.41,-18.04,2.31),
                       (6.71,-16.31,-1.74),(11.76,-12.91,-6.93)],.35,'slate')
        strap(p,[(-3.76,-14.71,9.41),(2.41,-16.93,6.14),(7.77,-16.91,3.74),
                  (14.63,-12.41,2.66)],2.04,.81,'coat3','slate',Z)
        with p.local(at((1.47,-17.26,5.91),(-11,9,-5))):
            p.box(O,(4.37,2.83,5.81),'onyx',.71,rim='steel')
            for i in range(3):p.box((0,-1.49,i*1.11-1.21),(2.41,.41,.46),'warm' if i==1 else 'iron',.1,(0,18,0))
        strap(p,[(-13.73,-11.86,8.67),(-10.54,-16.81,3.47),(-2.13,-16.96,-2.63),
                (4.01,-14.64,-7.21)],1.73,.473,'coat3','pearl',X)
    with p.local(T((0,cy(28),28)),'Chest'):
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                strap(p,[(.04,-13.36,5.91),(6.81,-12.83,3.36),(12.94,-9.61,1.36),
                     (16.16,-.41,-1.77)],1.97,.58,'onyx','slate',Z)
                for j in range(3):
                    p.box((5.31+1.67*j,-13.31+.74*j,3.67-.87*j),
                          (.91,1.04,3.71),'slot',.26,(7,-16,21))
        enamel(p,(0,-13.77,4.81),1.71,-19,'warm','steel')
    with p.local(T((0,cy(15),15)),'Spine'):
        p.loft([(-8.43,15.34,11.71),(-5.61,14.31,10.61),(1.71,12.71,9.81),(6.37,13.21,10.41),
                 (8.07,13.47,11.46)],'coat3',24,.83,bands=['onyx','rib','onyx','slate'])
        for i in range(4):
            with p.local(R('Y',-8 if i%2 else 8)):
                z=-4.41+i*2.91
                strap(p,[(-11.61,-5.84,z),(-6.04,-9.91,z),(1.01,-11.41,z),
                    (8.04,-9.41,z),(11.61,-5.84,z)],.93,.49,'lacquer','slate',Z)
        for i in range(2):
            p.box((3.41,-11.37,2.17-4.44*i),(3.06,1.36,3.41),'onyx',.46,rim='steel')
            p.box((3.41,-12.06,2.17-4.44*i),(2.31,.17,.66),'warm',.072)


def collar(c):
    p=c.p;b=c.b;long=c.k=='orchid'
    p.section('04 · 立领与围巾','Neck')
    with p.local(T(c.sk.pos('Neck'))@S(b.bulk)):
        if not long:
            rows=[]
            for j in range(13):
                v=j/12
                row=[]
                for i in range(59):
                    t=2*pi*i/58
                    r=12.71-4.61*v+.61*cos(v*4*pi+t)
                    x=r*sin(t);y=-r*.87*cos(t)-1.41
                    z=-4.63+v*11.91+(1-v)*3.21*sin(t-.61)+.73*cos(4*t)*v
                    row.append(V((x,y,z)))
                rows.append(row[:-1])
            p.grid(rows,'onyx',True,bands=['slate','coat3','coat2','coat','coat2','coat3',
                                          'onyx','coat','coat3','onyx','coat3','lacquer'])
            # Fastened high on one side, trailing ends behind the shoulder.
            strap(p,[(-11.01,1.41,1.71),(-9.34,-7.71,2.36),(-3.77,-12.41,1.03),
                 (2.93,-12.11,-.91),(10.74,-7.71,-1.64),(11.41,.37,1.46)],2.33,.44,
                 'coat3','slate',Z)
            with p.local(at((-6.14,-10.67,1.91),(-9.,24,-21.))):
                p.box((0,.07,0),(4.37,1.61,4.63),'onyx',.57,rim='steel')
                for j in (0,1):
                    p.box((0,-.73,.56-j*1.34),(2.31,.264,.67),'warm',.14,(0,-16,0))
            return
        # Open-topped high collar and two stitched revers.
        rows=[]
        for j in range(14):
            v=j/13
            row=[]
            for i in range(39):
                t=(.54+.37*v)+(TAU-2*(.54+.37*v))*i/38
                r=11.41-1.26*sin(v*pi)+5.51*v*v
                z=-6.71+v*(18.44+2.81*sin(t*3.0))
                row.append(V((r*sin(t),-r*.87*cos(t),z)))
            rows.append(row+[V((q.x*.91,q.y*.91,q.z-.11)) for q in reversed(row)])
        p.grid(rows,'brocade',True,bands=[['coat']*38+['golden']+['veil']*38+['golden']]*13)
        p.path(rows[-1][:39],.41,'golden',9)
        p.path([v+V((.11,.01,-1.46)) for v in rows[-1][:39]],.13,'stripe',7)
        for i in (0,38):
            p.path([r[i] for r in rows],.37,'golden',8)
        p.tube((0,-7.81,2.31),(0,-8.74,2.21),2.14,'veil',16,be=.33,rim='golden')
        enamel(p,(0,-8.91,2.26),.77,0)


TAU=pi*2


def shoulder(c,s,k):
    p=c.p;w=c.b.bulk;name='Mantle'+k;long=c.k=='orchid'
    p.section('08 · 肩饰'+k,name)
    with p.local(T(c.sk.pos(name))@S(s*w,w,w)):
        p.orb((.87,-1.93,.11),(7.71,9.73,7.34),'brocade' if long else 'coat3',20,10,power=.86)
        if not long:
            for j in range(2 if s<0 else 3):
                with p.local(at((1.46+j*3.47,-2.71,4.77-j*2.83),(2.74,9+17*j,4))):
                    p.loft([(-3.73,6.34,8.13),(-2.16,7.67,9.11),(-1.3,7.97,9.53),
                          (.04,7.31,9.14),(2.61,5.17,6.94),(3.76,1.31,2.47)],
                         'lacquer',12,.66,False,['onyx','slate','lacquer','onyx','slate'])
                    p.prism([(-3.61,.37),(3.71,.97),(5.47,-2.14),(1.01,-3.51),
                             (-3.81,-2.47)],-8.13,2.11,'onyx',.36,'slate')
                    p.box((.16,-9.31,-1.26),(5.47,.51,.74),
                        'warm' if j==0 else 'pearl',.16,(0,-4,0))
            if s<0:
                strap(p,[(-1.41,6.73,5.31),(1.71,-2.44,8.81),(2.91,-8.74,5.77),
                   (3.11,-12.74,.46)],1.91,.44,'onyx','steel',X)
                handle(p,(2.61,-12.41,2.13),3.84,3.73)
        else:
            for j in range(4):
                with p.local(at((1.31+j*1.33,-1.94,5.61-j*1.96),(13,12+j*15,-4))):
                    path=[(-5.61,1.31,-2.71),(-1.67,-.94,3.11),(6.74,-.71,5.11),
                      (10.37+j*1.11,.11,4.71-j*1.61)]
                    strip(p,path,(6.46,2.43),'coat2' if j%2 else 'brocade',Y,root=.77,tip=.04,n=13)
                    strip(p,[(-2.34,-5.14,.61),(1.67,-7.43,1.74),(7.41,-6.04,3.71),
                        path[-1]],.41,'golden',X,root=.81,tip=.21)
            with p.local(at((2.66,-9.93,3.14),(-17,-18,31))):
                floret(p,O,(0,0,0),1.06 if s>0 else .71)
                for i in range(3):
                    strip(p,[(.11,.37,-.31),(3.34,.61,-1.74),
                        (5.07+i,-.04,-5.61-i*2.31)],.24,'golden',X)


def trains(c):
    p=c.p;b=c.b;w=b.bulk;long=c.k=='orchid'
    for s,k in SIDES:
        bone='Drape'+k
        p.section('09 · 后披'+k,bone)
        with p.local(T(c.sk.pos(bone))@S(s*w,w,w)):
            if not long:
                # Compact harness with a deliberate opening between its halves.
                strap(p,[(-7.81,1.41,15.31),(-1.17,6.31,11.71),(2.41,6.41,4.61),
                         (.37,3.71,-3.31),(-5.61,2.81,-11.34)],2.61,.61,'onyx','slate')
                with p.local(R('Z',180)):
                    p.prism([(-6.01,7.91),(.67,13.43),(6.47,8.91),(4.61,-5.43),
                            (-.31,-11.21),(-4.91,-4.41)],-5.54,4.16,'onyx',.87,'slate')
                    for i in range(3):
                        p.box((0,-7.74,4.91-i*3.13),(7.41-.64*i,1.37,1.73),
                             'lacquer',.41,(0,-14,0),'slate')
                        p.box((0,-8.41,4.91-i*3.13),(4.46-.37*i,.16,.47),
                             'warm' if i==1 else 'pearl',.046,(0,-14,0))
                if s<0:
                    for j in range(2):
                        path=[(-6.41,-4.21,16.63),(1.91,1.76,17.91-j*2.77),
                           (13.47,14.31,11.31-j*7.41),(16.91,19.46,-1.14-j*4.74),
                           (19.71-j*7.36,29.31,-7.71-j*6.41)]
                        strap(p,path,3.61-j,.41,'coat2' if j else 'coat3','slate',X)
                continue
            rows=[]
            for j in range(21):
                t=j/20;row=[]
                for i in range(20):
                    u=i/19
                    x=-10.+u*18.61+5.16*t*t+14.03*t*u
                    y=2.17+25.71*t**1.61-5.4*u**3+.91*sin(15*u+2.61*t)
                    z=15.37-1.47*u-t*(68.66+5.34*s+13.41*sin(pi*u)**.57)
                    row.append(V((x,y,z)))
                rows.append(row+[v+V((0,-.81,.19)) for v in reversed(row)])
            p.grid(rows,'brocade',True,bands=[['brocade']*19+['golden']+['veil']*19+['golden']]*20)
            for i in (0,19):p.path([r[i] for r in rows],.41,'golden',8)
            p.path(rows[-1][:20],.31,'golden',8)
            for j in (3,15):
                p.path([r[j]+Y*.043 for r in rows[1:-1]],.21,'coat2',7)
            with p.local(T(rows[14][11])@R('Z',180)):
                floret(p,O,(20,-14,0),1.16)
                for j in (0,1):
                    strip(p,[(.01,0,-.41),(1.7+j*4.14,-1.44,-3.67),
                            (-2.-j*3.17,-3.47,-6.41),(3.17,-5.74,-11.61)],
                            .31,'golden',X)


def boot(c,s,k):
    """Flexible toe box, tread and heels. No dependency on the generic boot."""
    p=c.p;sk=c.sk;b=c.b;long=c.k=='orchid'
    body='Foot'+k;toe='Toes'+k;start=sk.pos(body)
    p.section('03 · 轻靴'+k,body)
    with p.local(T(start)@S(s*b.legs,b.legs,b.legs)@R('Z',3.5)@T((0,0,-8.7))):
        def flex(v):
            return blend(body,toe,ease((start.y-v.y-9.34*b.legs)/(7.7*b.legs)))
        # Tread blocks are flush to the same ground plane as the old boot.
        if long:
            p.loft([(.041,3.98,3.64,0,3.04),(.66,4.19,3.74,0,3.03),
                  (1.38,4.07,3.68,0,3.03),(4.21,4.74,4.11,0,2.91),
                  (6.81,5.08,5.04,0,2.03)],'slot',15,.67,False,['rubber','golden','onyx','brocade'])
            with p.local(bone=toe):
                p.loft([(.03,4.87,5.51,.13,-13.74),(.87,5.37,5.91,.14,-13.91),
                      (1.87,5.41,6.01,.11,-14.21),(2.33,5.41,6.16,.11,-14.31)],
                       'rubber',24,.77,bands=['void','welt','golden'])
        else:
            for j in range(7):
                for i in (-1,1):
                    with p.local(bone=toe if j>4 else body):
                        width=4.99 if 2<j<6 else 4.34
                        p.box((2.54*i,5.44-3.76*j,.68),(width,3.17,1.31),'rubber',.34,(0,0,14*i))
        with p.local(bone=flex):
            profile=[(-4.,7.74),(-5.61,5.31),(-5.81,-2.41),(-6.26,-10.67),
                     (-6.13,-15.11),(-4.71,-18.31),(-2.21,-20.46),
                     (1.16,-21.43),(4.36,-19.38),(6.11,-15.71),
                     (5.47,-9.51),(5.64,2.44),(4.31,6.17),(2.01,7.87)]
            layers=[]
            for z,scale in [(1.17,.937),(1.66,1.),(2.24,.993),(2.63,.964),(3.17,.976),(3.86,.922)]:
                layers.append([(x*scale*(.9 if long else 1.),(y+6.)*scale-6.,
                    z+max(-y-15.,0)*.137+(ease((y+14.1)/14.71)*3.94 if long else 0.)) for x,y in profile])
            p.grid(layers,'rubber',False,['void','welt','golden' if long else 'slate','coat3','rubber'])
            p.loft([(3.12,5.11 if long else 5.46,10.91,0,-8.61),(4.21,5.3 if long else 5.67,12.21,0,-7.34),
                     (5.63,5.61,12.84,0,-6.47),(7.44,5.31,11.36,0,-5.31),
                     (9.3,5.18,8.31,0,-2.77),(12.67,4.79,6.31,0,-.84),(16.17,5.04,5.77)],
                   'veil' if long else 'onyx',23,.79,bands=['rib','coat3',None,None,None,'onyx'])
            if long:
                for j in (-1,1):
                    strip(p,[(j*4.61,-6.41,8.11),(j*6.41,-12.31,7.03),
                        (j*4.37,-18.71,5.61),(0,-20.87,4.21)],.34,'golden',X,root=.64)
                p.orb((.11,-15.71,6.91),(3.67,4.71,1.27),'brocade',18,9,angles=(14,0,0))
                enamel(p,(.14,-17.47,7.14),.91,-3,'garnet')
            else:
                p.loft([(3.46,5.26,5.46,0,-14.34),(4.98,5.96,5.81,0,-14.34),
                    (7.31,5.37,5.07,0,-14.14),(8.41,3.74,3.81,0,-13.41)],
                   'coal',18,.69,bands=['case','lacquer','onyx'])
                for j in range(3):
                    p.box((2.13-j*1.14,-19.87-.17*j,5.66),(.51,.86,1.94),
                          'slate' if j else 'signal',.14,(-16,0,-16))
        p.orb((0,-6.51,11.77),(3.77,2.71,5.11),'veil' if long else 'onyx',16,9,angles=(21,0,0))
        for j in range(3):
            z=9.04+j*2.41
            strap(p,[(-4.17,-4.61,z),(0,-10.01+.71*j,z-.43),
                  (4.74,-4.81,z+.64)],1.16,.31,'brocade' if long else 'coat3','golden' if long else 'slate',Z)
            if not long:stud(p,3.41,-7.01+.34*j,z+.31,.39,'slate')


def leg(c,s,k):
    p=c.p;b=c.b;sk=c.sk;lw=b.legs_width
    up='UpperLeg'+k;low='LowerLeg'+k;foot='Foot'+k
    long=c.k=='orchid'
    p.section('05 · 行装'+k,up)
    with p.local(axis(sk.pos(low),sk.pos(up))@S(s*lw,lw,sk.j[up].size/43)):
        pts=[(-3.66,5.47,5.01),(-.36,6.01,6.14),(1.01,6.34,6.57),(5.31,6.41,6.73),
             (9.17,6.67,7.11),(14.84,7.44,8.04),(21.77,8.19,8.71),(28.36,8.91,9.84),
             (37.31,9.41,10.34),(42.17,9.71,9.91),(46.31,8.97,8.74),(49.31,6.03,6.17)]
        skin=[blend(low,up,ease((z+4.33)/12.41)) if z<9.4 else
              blend(up,'Hips',ease((z-32.13)/18.31)) for z,x,y in pts]
        p.loft(pts,'veil' if long else 'cloth',27,.96,morph=eroded(.16 if long else .21),weights=skin)
        if long:
            cuff(p,12.73,7.51,8.01,4.97,'brocade','golden',False)
            p.path([(5.91,-1.67,6.91),(7.87,-1.74,18.34),(9.46,-1.24,31.76),
                    (10.06,-.31,37.17)],.346,'brocade',9)
            with p.local(R('Z',27)):
                enamel(p,(0,-8.11,13.04),1.41,6,'warm')
        else:
            for z in (12.14,21.06):
                with p.local(R('Y',6.44*s)):
                    cuff(p,z,7.74+.074*(z-12),8.17+.084*(z-12),3.31,'onyx','slate',False)
            cuff(p,27.41,9.44,10.16,2.54,'coat3','onyx',False)
            if s>0:
                with p.local(R('Z',67)):
                    p.box((0,-9.41,18.04),(8.67,4.17,13.73),'onyx',1.34,rim='slate')
                    p.box((0,-11.51,19.63),(7.61,1.47,7.61),'lacquer',.67)
                    handle(p,(.31,-12.11,15.61),3.71,2.41,'steel')
                    for i in (-1,1):stud(p,i*2.47,-12.26,20.21,.31,'pearl')
            else:
                for j in range(3):
                    with p.local(R('Z',33+j*16)):
                        p.box((0,-9.34,17.21),(1.44,2.47,10.61),'onyx',.41,rim='slate')
                        p.box((0,-10.61,19.17),(1.47,.41,1.01),'signal' if j==1 else 'slate',.14)
    p.section('05 · 行装'+k,low)
    with p.local(axis(sk.pos(foot),sk.pos(low))@S(s*lw,lw,sk.j[low].size/40)):
        pts=[(-3.7,4.31,4.03),(1.4,4.41,4.63),(7.31,4.96,5.41),
             (12.11,4.94,5.74,0,.37),(17.54,5.56,6.64,0,1.16),
             (22.73,6.31,7.14,0,1.41),(26.91,6.61,7.41,0,1.06),(32.13,6.31,6.98),
             (36.17,5.97,6.64),(39.94,6.24,6.51),(43.41,5.61,5.91)]
        p.loft(pts,'onyx' if not long else 'veil',24,.914,
            weights=[blend(low,up,ease((row[0]-34.31)/14.61)) for row in pts])
        cuff(p,7.47,5.31,6.01,2.71,'brocade' if long else 'coat3','golden' if long else 'slate',False)
        if long:
            p.loft([(7.63,5.1,5.91),(12.71,5.31,6.01,0,.27),(22.61,6.71,7.63,0,.93),
                 (29.41,7.27,8.04,0,1.11),(32.61,7.11,7.66,0,.23),(33.71,6.81,7.41)],
                 'brocade',21,.91,bands=['brocade','coat3','brocade','coat','golden'])
            for j in (-1,1):
                strip(p,[(1.21*j,-5.91,8.31),(3.54*j,-6.01,15.16),(5.01*j,-5.74,24.11),
                  (3.31*j,-7.46,33.41),(.36*j,-7.61,40.41)],.387,'golden',Z,root=.54)
            p.prism([(-5.03,35.47),(-2.11,38.11),(.11,42.34),(2.64,38.47),(5.01,35.34),
               (3.11,31.66),(.11,27.34),(-2.71,30.31)],-6.87,3.11,'veil',.63,'golden')
            enamel(p,(.11,-8.64,35.04),1.41,6,'garnet')
        else:
            cuff(p,26.04,6.97,8.07,3.74,'onyx','slate',False)
            for i in range(3):
                with p.local(T((0,-5.71-.39*i,12.47+i*5.47))):
                    p.prism([(-3.41,3.91),(.1,2.43),(3.66,3.91),(3.41,-1.41),
                       (0,-3.77),(-3.04,-1.43)],0,2.11,'lacquer',.34,'slate')
            p.prism([(-5.71,42.14),(.13,43.71),(5.34,41.11),(6.31,35.03),(3.01,29.84),
                 (-3.04,29.81),(-6.31,35.31)],-5.94,5.41,'onyx',.87,'slate')
            p.prism([(-4.71,39.33),(2.97,40.31),(4.43,36.81),(1.81,32.71),
                   (-3.31,33.67)],-8.77,1.84,'lacquer',.61,'steel')
            chevron(p,(0,-9.71,36.73),2.34,'warm' if s<0 else 'pearl',11)
            for j in (-1,1):stud(p,j*3.01,-9.73,38.31,.31,'pearl')

def skirt(c):
    """Double-sided fronts, anchored to the pelvis and the moving thigh.

    The upper fold is fastened all the way around the belt. Lower down each
    reversible panel follows one leg only, without crossing the central split.
    """
    p=c.p;b=c.b;w=b.bulk;long=c.k=='orchid'
    p.section('02 · 束腰与分襟','Hips')
    with p.local(T((0,0,b.hip))@S(w)):
        if long:
            p.loft([(-1.61,17.64,12.13),(-1.01,17.91,12.71),(.16,18.03,12.74),
                    (6.46,18.14,12.71),(7.47,17.91,12.77),(8.44,16.61,11.96)],
                    'brocade',36,.74,bands=['coat3','golden','brocade','golden','coat3'])
            p.box((0,-13.06,3.66),(10.74,4.17,8.47),'veil',1.01,rim='golden')
            floret(p,(0,-15.67,4.13),(4,-14,0),1.06)
            for s,k in SIDES:
                with p.local(S(s,1,1)):
                    rows=[];weights=[]
                    for j in range(16):
                        t=j/15
                        row=[]
                        for i in range(24):
                            u=i/23
                            theta=.12+u*2.34+(.73+.27*s)*t**1.36*(1-u)**1.01
                            a=(19.21+13.74*t**1.43)*sin(theta)
                            depth=15.14+6.87*t+1.21*sin(14.77*u+.71*t)
                            y=-depth*cos(theta)+t*t*4.73
                            z=5.37-t*(33.61+5.31*s+17.91*u+6.96*sin(3.71*u))
                            row.append(V((a,y,z)))
                        rows.append(row+[V((v.x*.952,v.y*.951,v.z+.16)) for v in reversed(row)])
                        weights.append(blend('Hips','UpperLeg'+k,ease(t*1.61)*(.841 if s>0 else .77)))
                    p.grid(rows,'brocade',True,bands=[['brocade']*23+['golden']+['coat3']*23+['golden']]*15,
                           weights=weights)
                    for i in [0,23]:
                        p.path([row[i] for row in rows],.51,'golden',9,weights=weights)
                    for i in (2,17):
                        p.path([V((v[i].x*1.003,v[i].y*1.011,v[i].z)) for v in rows],
                          .28,'coat2',8,weights=weights)
                    with p.local(bone=weights[-1]):
                        p.path(rows[-1][:24],.43,'golden',8)
                        with p.local(T(rows[12][6])@R('Z',72)):
                            floret(p,(0,-.37,0),(0,-11,0),.891)
                            for i in (0,1):
                                strip(p,[(0.,-.53,2.31),(.1,-.84,5.41),(-3.61+i*7.41,-1.41,7.84),
                                      (-2.07+i*5.34,-1.23,9.64)],.21,'golden',X,root=.56)
                    strap(p,[(3.71,-14.31,4.31),(11.46,-14.6,6.01),(16.11,-9.03,5.64),
                             (19.71,.43,5.77)],1.51,.54,'brocade','golden',Z)
                    chain(p,[(4.41,-14.14,3.76),(9.61,-16.71,-4.11),(18.34,-13.23,-3.61),
                             (19.03,-3.41,4.31)],.84,10)
        else:
            p.box((.11,-13.97,4.49),(10.16,3.03,6.21),'onyx',.81,rim='slate')
            chevron(p,(.11,-15.47,4.21),2.87,'warm')
            for s,k in SIDES:
                with p.local(S(s,1,1)):
                    strap(p,[(3.81,-13.84,4.83),(10.67,-12.67,4.94),(16.84,-9.16,6.03),
                      (18.14,-1.34,7.71)],2.51,.66,'onyx','slate',Z)
                    stud(p,7.61,-14.11,4.71,.51,'pearl')
                    if s<0:
                        with p.local(at((16.51,-6.11,1.56),(0,-16,57))):
                            p.box(O,(6.71,6.41,10.17),'coat3',.94,rim='slate')
                            p.box((0,-3.16,1.96),(6.61,1.33,5.83),'lacquer',.44)
                            handle(p,(.11,-3.67,-.61),3.47,3.16,'pearl')


def sleeve(c,s,k):
    p=c.p;sk=c.sk;b=c.b;long=c.k=='orchid'
    n='LowerArm'+k
    p.section('06 · 护腕'+k,n)
    with p.local(axis(sk.pos('Hand'+k),sk.pos(n))@S(s*b.hands,b.hands,sk.j[n].size/30)):
        if long:
            cuff(p,8.43,6.01,5.94,4.94,'brocade','golden',False)
            for j in range(3):
                with p.local(R('Z',18+56*j)):
                    p.prism([(-1.74,9.14),(-3.41,15.61),(.14,26.77),
                         (3.41,16.77),(1.41,9.41)],-6.24,2.04,'brocade',.34,'golden')
                    enamel(p,(0,-7.43,15.41),1.14,0,'garnet')
            with p.local(R('Z',68)):
                floret(p,(.14,-7.74,20.71),(3.,14.,0.),.74)
        else:
            for j in (0,1,2):
                with p.local(R('Z',j*49)):
                    p.prism([(-2.41,3.81),(1.31,4.06),(3.71,8.46),(3.36,19.11),
                            (-.76,23.11),(-3.71,14.34)],-6.06,2.47,'lacquer',.41,'slate')
                    p.box((.11,-7.34,14.06),(1.51,.44,10.34),'onyx',.14,(0,7,0))
                    for i in range(3):
                        p.box((.31-i*.16,-7.61,15.31-i*1.61),(.94,.11,.81),
                             'warm' if i==1 else 'slate',.043,(0,-24,0))
            cuff(p,3.13,4.87,4.73,1.94,'onyx','steel',False)
    name='Hand'+k
    with p.local(sk.rest(name)@S(b.hands,b.hands,s*b.hands),name):
        p.orb((.14,4.27,2.09),(4.71,4.51,.97),'brocade' if long else 'onyx',17,8,power=.73)
        with p.local(T((0,4.27,2.97))@R('X',-90)):
            if long:enamel(p,O,1.27,14,'garnet')
            else:
                p.box(O,(5.31,1.04,5.74),'lacquer',.61,rim='slate')
                for i in range(3):
                    p.box((.14,-.61,1.47-1.41*i),(3.84,.24,.61),
                          'warm' if not i else 'steel',.11,(0,11,0))
