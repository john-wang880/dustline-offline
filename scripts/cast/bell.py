"""Second, armature-compatible outfit and matched hooks for the first mother.

Distances are in the head, torso and hand frames defined by the rig. Two
different forged back profiles end on a common cutter socket, so the motion
trail, hit marker and the contact point are the same across costumes.
"""
from .tissue import *
from . import visage


def face(c):
    p=c.p
    b=c.b
    p.section('10 · 呼吸面罩','Head')
    with p.local(T(c.sk.pos('Head'))@S(.97*b.skull,b.skull,b.skull)):
        visage.cranium(c)
        p.orb((0,-4.13,11.01),(10.51,8.21,10.61),'slot',28,15,power=.78)
        # Compressed rubber seal under a scalloped brass nose cover.
        with p.local(at((0,-8.62,10.24),(-9,0,0))):
            p.loft([(-11.04,3.41,3.38),(-9.71,5.74,5.51),(-6.31,7.01,6.13),
                     (-3.86,6.78,6.16),(-2.31,5.07,6.47),(1.3,1.6,5.36), (5.14,1.,1.47)],
              'tar',22,.72,bands=['copper','case','slot','case','slot','iron'])
            p.prism([(-1.57,2.44),(0,4.02),(1.57,2.44),(1.78,-1.06),(5.73,-4.11),
                     (4.73,-7.81),(.86,-10.14),(-.86,-10.14),(-4.73,-7.81),(-5.73,-4.11),
                     (-1.78,-1.06)],-5.14,2.76,'verdigris',.34,'brass')
            for s in (-1,1):
                with p.local(S(s,1,1)):
                    for i in range(3):
                        p.box((3.13,-6.59,-3.12-i*1.31),(3.87-i*.47,.38,.6),'slot',.1,(0,27,0))
                    p.tube((1.08,-6.21,.88),(1.33,-6.86,-4.46),.24,'golden',9,be=.11)
                    with p.local(at((6.13,-2.81,-5.96),(11,0,52))):
                        valve(p,(0,0,0),-Y,2.96,False,'verdigris')
                        for j in (-1,1):
                            p.tube((-2.,-4.08,1.44*j),(2.01,-4.08,1.44*j),.22,'copper',8)
                        p.path([(1.98,-.66,-1.33),(4.11,-.31,-2.44),(6.61,1.19,-1.91),
                                (8.31,3.81,.31)],.73,'tar',10,flute=.07)
            valve(p,(0,-6.3,-7.91),(0,-1.,-.14),2.21,True,'copper')
            p.tube((0,-6.23,-.46),(0,-6.39,2.11),.54,'case',9)
            for j in range(3):
                p.box((0,-6.91,.23+j*.66),(.53,.13,.17),'warm',.04)
        # Non-identical optical cups. One has a protective rim, the other
        # has a vernier and a small secondary tracking reticle.
        for s in (-1,1):
            with p.local(S(s,1,1)@at((4.63,-10.41,12.3),(-1,-12,20))@S(1.04 if s<0 else .96)):
                p.orb((.21,.54,.32),(5.33,4.36,4.96),'case',20,11,power=.8)
                p.tube((0,-.31,0),(0,-3.01,0),4.26,'verdigris',16,be=.48,rim='copper')
                p.tube((0,-2.74,0),(0,-3.67,0),3.76,'slot',24,be=.21,rim='iron')
                for i in range(12):
                    with p.local(R('Y',30*i)):
                        p.box((0,-2.81,4.14),(.77,1.31,.51),'brass' if i in (1,4,7,10) else 'case',.11)
                ring(p,(0,-3.73,0),3.33,wire=.26,mat='brass' if s<0 else 'steel',n=30)
                p.orb((0,-3.51,0),(3.2,1.02,3.2),'visor',26,13)
                ring(p,(0,-4.21,0),2.43,wire=.14,mat='warm',n=30)
                ring(p,(0,-4.49,0),1.53,wire=.11,mat='glow',n=28)
                p.orb((-.44,-4.47,.07),(1.31,.31,.51),'glow',18,9)
                p.orb((-.64,-4.81,.18),(.31,.11,.19),'heart',12,7)
                if s>0:
                    for j in (0,90,180,270):
                        with p.local(R('Y',j)):
                            p.box((0,-4.32,2.76),(.34,.56,1.47),'iron',.11)
                else:
                    for j in range(9):
                        with p.local(R('Y',13.46*j-52)):
                            p.box((0,-3.97,3.07),(.124,.17,.38),'stripe',.04)
                    p.tube((4.01,.13,.03),(4.94,-.98,.03),1.07,'copper',12)
        p.section('11 · 下颌搭扣','Jaw')
        p.box((0,-10.43,.67),(9.51,5.17,3.58),'belt',.61,(-15,0,0),'iron')
        for j in (-1,1):stud(p,3.37*j,-13.04,.48,.49,'brass')
        p.section('12 · 防雨罩帽','Crown')
        hood(p)


def hood(p):
    """A continuous double-sided shell with a turned, everted brim."""
    rows=[]
    for j in range(33):
        t=j/32;z=-6.47+33.88*t
        r=max(.036,min(1,(1.002-t)*3.76))**.49
        margin=1.25-1.23*ease((t-.47)/.31)
        x=13.86*(1.19-.26*t)*r
        y=15.46*(1.06-.07*t)*r
        side=[]
        for i in range(39):
            a=margin+(tau-2*margin)*i/38
            crease=.97*cos(a*6.91+t*4.46)+.53*sin(a*13+2.8*cos(t*4.9))
            flare=1+max(0.,cos(a))**8*3.57*max(0.,1-abs(t-.74)*5)
            side.append(V((sin(a)*(x+.52*crease)+.69*(1-t),
                1.51-cos(a)*(y+crease)-flare*1.41+5.13*ease((t-.8)/.23),
                z-1.64*abs(sin(a))-.41*crease+2.07*sin(a)*(1-t))))
        rows.append(side+[V((q.x*.927,q.y*.938,q.z-.15)) for q in reversed(side)])
    p.grid(rows,'coat',True)
    p.orb((0,5.26,24.93),(3.21,4.23,1.97),'coat',20,10)
    for s,i in ((1,0),(-1,38)):
        v=[row[i] for row in rows]
        p.path(v,.661,'belt',11)
        seam=[a+V((.42*s,-.51,.07)) for a in v]
        stitch(p,seam,'stripe',r=.105)
        fold=[row[i+s*3] for row in rows[2:-3]]
        strip(p,fold,.71,'coat2',X)
        with p.local(S(s,1,1)):
            strap(p,[(13.22,-3.61,7.47),(12.11,-8.31,13.04),(9.64,-12.67,16.71),
              (5.71,-15.37,18.61),(.03,-17.13,18.41)],1.61,.36,'belt','wax',Z)
            for j in range(3):stud(p,4.11+2.4*j,-16.93+j*1.41,18.71-.76*j,.38,'copper')
            for j in range(2):
                with p.local(at((13.61+j*1.31,-4.07+3.43*j,9.61),(19.,-14.,28.))):
                    fray(p,O,3.31,17.77+j*4.91,'coat2' if not j else 'coat',7)
    p.prism([(-3.41,19.21),(-.41,21.91),(3.41,19.21),(.41,15.14)],
         -17.37,2.63,'verdigris',.47,'copper')
    ring(p,(0,-18.61,18.61),1.24,wire=.21,mat='brass',n=16)
    p.orb((0,-18.71,18.61),(.51,.41,.51),'glow',14,8)


def reap(p):
    """Convex polished edge, inset fuller, grooved spine and twin peened pins."""
    left=p.bone.endswith('.L')
    with p.local(at((0,6.31,1.31),(-8,0,0))):
        p.box((.36,3.61,2.53),(8.13,10.31,4.81),'case',.84,rim='verdigris')
        p.tube((-5.91,5.91,2.61),(5.91,5.91,2.61),3.74,'verdigris',16,be=.39,rim='brass')
        for j in (-1,1):
            with p.local(T((0,5.91,2.61))@R('Z',90*j)):
                p.tube((0,-5.41,0),(0,-6.07,0),2.93,'iron',14,be=.34)
                p.tube((0,-6.,0),(0,-6.67,0),2.26,'case',12,be=.16,rim='copper')
                ring(p,(0,-6.68,0),1.68,mat='warm',wire=.123)
                p.box((0,-6.73,0),(1.64,.29,1.64),'brass',.17,(0,45,0))
            p.path([(j*3.74,-1.41,.33),(j*5.71,.86,3.11),(j*4.21,4.11,5.91)],
                  .76,'copper',10)
        curve=spline([(0,4.1,3.27),(0,13.41,16.17 if left else 20.31),
                 (0,38.61,15.61 if left else 21.41),(0,48.51 if left else 43.11,-9.47),
                 (0,38.47,-23.34)],40)
        rings=[];spine=[];mass=[]
        for i,v in enumerate(curve):
            t=i/40
            g=(5.16 if left else 6.29)*(.71+.67*sin(t*pi))*(1-.987*t**2.11)
            tang=(curve[min(40,i+1)]-curve[max(i-1,0)]).normalized()
            u=X.cross(tang).normalized()
            b=(1.04 if left else 1.19)*(1-.95*t**3)
            # A pair of double bevels. The teeth are swept back from the
            # spine, leaving an uninterrupted inner cutting edge.
            edge=.92 if left or i not in (8,13,18,23) else 1.27
            rings.append([v+X*(x*b)+u*(z*g) for x,z in
              [(.01,-1),(.72,-.63),(.97,-.21),(.99,.21),(.78,.27),(.81,.44),(1.,.49),
              (.68,edge),(-.68,edge),(-1.,.49),(-.81,.44),(-.78,.27),(-.99,.21),
              (-.97,-.21),(-.72,-.63)]])
            spine.append(v+u*g*.61);mass.append(b)
        p.grid(rings,'case',False,bands=[['edge','blade','steel','brass','verdigris','brass',
            'iron','slot','iron','brass','verdigris','brass','steel','blade','edge']]*40)
        for i in range(6,23,4):
            p.tube(spine[i]-X*mass[i],spine[i]+X*mass[i],.56-i*.009,
                'slot',12,be=.13,rim='brass')
        for j in (1,-1):
            p.path([r[5 if j>0 else -6]+X*j*.12 for r in rings[4:30]],
                 [.12 if i<21 else .12*(26-i)/6 for i in range(26)],'warm',6)
        if not left:
            # A short counterhook is deliberately set back from the hit socket.
            strip(p,[(0,3.41,5.14),(0,9.71,16.71),(0,-4.61,14.31),
                     (0,-5.84,9.04)],(1.01,3.11),'blade',X,root=.86,tip=.04,n=8,sm=False)


def mantle(c,s,k):
    p=c.p;w=c.b.bulk;n='Mantle'+k
    p.section('08 · 固定肩披'+k,n)
    with p.local(T(c.sk.pos(n))@S(s*w,w,w)):
        p.orb((1.31,-1.71,.77),(10.31,11.51,9.77),'coat',22,13,power=.78)
        # Overlapping lames are cut individually, with a separate coloured
        # hem folded below the edge of each. More protection on the raised arm.
        for j in range(3 if s<0 else 2):
            with p.local(at((2.41+5.33*j,-2.57,7.96-4.13*j),(6,-8+26*j,-6))):
                p.loft([(-6.41,7.21,10.01),(-4.87,10.66,13.24),(-4.37,11.41,14.41),
                        (-3.31,11.41,14.61),(-2.81,10.91,14.17),(.64,9.61,12.11),
                        (3.71,6.31,8.61),(5.04,3.01,3.31)],
                       'hide',20,.69,True,['belt','copper','verdigris','copper','hide','wax','hide'])
                for i in range(4):
                    a=(-.74+i*.47)
                    x=8.17*sin(a);y=-14.21*abs(cos(a))**.54
                    stud(p,x,y,-2.19,.46,'brass')
                strap(p,[(-6.31,7.01,3.01),(-.31,3.73,5.17),(6.04,-.36,4.51),
                         (8.41,-7.77,1.07),(6.07,-10.34,-1.04)],1.13,.31,'belt','wax',Y)
        if s<0:
            chain(p,[(-2.1,-11.61,4.71),(4.11,-19.07,-8.21),(15.74,-16.76,-12.61),
                     (17.04,-7.41,-1.47)],1.26,12)
            for i in (0,1):
                with p.local(at((3.71+i*3.41,-1.36+i*3.41,11.81),(0,6+i*14,-11))):
                    link(p,O,X,1.07,'copper')
        else:
            for i in range(4):
                with p.local(R('Z',i*22-7)):
                    fray(p,(6.81,-10.64,2.47),2.73,12.61+3.67*i,'coat2' if i%2 else 'coat',-12)
                    if i==1:
                        with p.local(at((7.11,-12.64,-3.14),(2,19,0))):
                            link(p,O,Y,2.04,'brass',1.11)


def back(c):
    p=c.p;w=c.b.bulk
    for s,k in SIDES:
        n='Drape'+k
        p.section('09 · 斗篷'+k,n)
        with p.local(T(c.sk.pos(n))@S(s*w,w,w)):
            # Full shell with an uneven fan of pleats and real cutouts in the hem.
            # The inner lining stays dark so a flipped edge catches less fill.
            shell=[];outer=[]
            for j in range(14):
                v=j/13
                row=[]
                for i in range(29):
                    u=i/28
                    x=-11.73+(24.07+6.93*v)*u+2.67*v*v
                    u2=u*21.9+.66*cos(4.71*v)+.93*s
                    fold=(sin(u2)+.38*cos(1.74*u2))*(.89+1.24*v)
                    y=2.03+(11.21+2.91*s)*v+.73*fold-8.51*u**3+2.63*sin(v*pi)
                    tear=(3.13*sin(u*32.17)+4.12*sin(16.1*u)+5.36*abs(sin(36.31*u)))
                    z=13.63-2.17*u-v*(46.61+3.13*s-7.07*u**2.31)-tear*v**5
                    row.append(V((x,y,z)))
                shell.append(row+[x+V((.14,-.74,.13)) for x in reversed(row)])
                outer.append(row[-1])
            p.grid(shell,'coat',True,bands=[['coat']*28+['wax']+['coat3']*28+['wax']]*13)
            p.path(outer,.46,'wax',9)
            p.path(shell[-1][:29],.31,'belt',8)
            stitch(p,[v+V((-.74,.24,.5)) for v in outer],r=.132)
            with p.local(R('Z',180)):
                strap(p,[(-8.33,-1.11,14.44),(-5.16,-6.01,7.34),
                       (2.21,-8.77,1.29),(7.77,-10.41,-6.84)],2.74,.64,'belt','wax')
                p.tube((-2.37,-10.11,-2.14),(-2.37,-5.36,11.71),3.26,
                       'verdigris',20,be=.44,rim='copper')
                for z in (-2.61,-.11,7.47,10.13):
                    p.tube((-2.37,-9.31+.32*z,z),(-2.37,-9.16+.32*z,z+.74),
                           3.87,'belt',16,be=.21,rim='iron')
                chain(p,[(-2.37,-10.01,-2.91),(-6.02,-12.71,-8.54),
                         (4.01,-14.74,-12.31),(8.73,-10.07,-8.14)],.97,10)


def harness(c,cy):
    from .hive import Brood
    p=c.p
    Brood.harness(c,cy)
    # Crossed chest slings close around a tarnished, slotted bell. Twelve
    # spokes repeat the lens surround on both hooks.
    with p.local(T((0,cy(41),41)),'UpperChest'):
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                strip(p,[(2.47,-16.61,2.63),(8.34,-21.71,9.11),(12.73,-14.46,13.64),
                      (16.14,-4.71,13.76),(16.7,7.04,9.13)],(4.96,3.19),'coat2',Z,root=.44,tip=.81)
                strap(p,[(.37,-19.64,-2.67),(6.04,-19.31,.46),(16.61,-13.03,7.07),
                         (20.11,-9.04,11.7)],1.74,.69,'belt','wax',Z)
                stud(p,5.86,-19.97,.39,.56,'copper')
        with p.local(at((.31,-20.13,-1.77),(4,0,0))):
            p.tube((0,2.36,0),(0,-.64,0),4.69,'case',12,be=.53,rim='copper')
            ring(p,(0,-.61,0),3.81,mat='brass',wire=.36)
            p.orb((0,-.71,0),(3.66,1.37,3.66),'verdigris',24,10)
            for j in range(12):
                with p.local(R('Y',j*30)):
                    p.box((0,-1.61,2.43),(.54,.47,1.87),'slot',.14,(-19,0,0))
            p.orb((0,-1.97,0),(1.07,.68,1.07),'warm',14,8)
            link(p,(0,-1.39,-4.64),Y,.71,'brass')
            p.path([(0,-1.31,-4.93),(-.61,-1.54,-7.34),(-.33,-1.66,-8.41)],
                  [.41,.67,.33],'copper',8)
    for s,k in SIDES:
        with p.local(T((0,cy(18),18))@S(s,1,1),'Spine'):
            for j in range(3):
                strap(p,[(.03,-12.31,2.46-j*4.06),(7.31,-11.73,3.97-j*4.1),
                        (12.71,-7.31,4.31-j*3.46),(14.61,-1.04,5.71-j*3.63)],
                       1.64,.54,'hide' if j%2 else 'belt','wax',Z)
                stud(p,4.74,-12.43,3.33-j*3.81,.43,'copper')
        with p.local(T((0,cy(20)-13.04,20))@S(s,1,1),'Spine'):
            link(p,(1.04,0,-.41),Y,1.36,'verdigris')
