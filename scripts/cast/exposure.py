"""Sculpted infections, restraints and worn workwear of the first three forms.

Effects are in impact.py. Ornamentation here never takes the place of the
hinged jaw, hand markers or release point of the throwing organ.
"""
from .tissue import *
from . import visage
import random


def colors(c):
    p=c.p
    p.pal.update({'brick':('843930',.022,.68),'drape':('4b3430',.012,.83),
         'webbing':('594737',.057,.62),'rust2':('b06133',.47,.43),
         'burnt':('883a26',.26,.49),'ring':('493528',.57,.53),
         'soot':('292620',.17,.72),'blister':('697843',.043,.31),
         'spore':('c6cd68',.068,.43),'moss':('3d5034',.014,.51),
         'pelt':('52342e',.031,.78),'yellow':('e59f32',.086,.49),
         'tobacco':('653b22',.087,.72),'resin':('91602b',.23,.41),
         'muscle':('964a46',.044,.378),'reed':('a0674b',.082,.5),
         'sensor':('a3251a',.126,.327,.37),'pale':('bdaf91',.098,.51),
         'dry':('cfaa7e',.077,.673),'clot':('642329',.049,.421),
         'tree':('425347',.027,.576),'ember':('d25c1a',.056,.41,.38),
         'darkhair':('2f211e',.02,.7),'lash':('50352c',.048,.52),
         'grid':('283028',.109,.71),'guard':('584d36',.47,.49)})


def lead(p,pts,r=.77,sleeve='soot',core='steel',n=7):
    """Flexible pipe with individual ferrules and a visible wire core."""
    curve=spline(pts,n*2)
    p.path(curve,r,core,11)
    for j in range(n):
        a,b=curve[2*j],curve[2*j+2]
        p.tube(a.lerp(b,.073),a.lerp(b,.926),1.27*r,sleeve,10,be=r*.21,rim=core)


def burden(p,nodes,r,material='skin',raised='brow',hint=X):
    """Striated muscle bundle with skin near both attachments."""
    curve=spline(nodes,13)
    p.path(curve,[(r*(.14+.86*max(0.,sin(pi*t/13))**.64),r*(.11+.72*max(0.,sin(pi*t/13))**.64))
       for t in range(14)],material,16,hint=hint,flute=.057,facets=5)
    for j in [-1,1]:
        stripe=[];size=[]
        for i,a in enumerate(curve):
            t=i/13;scale=.16+.84*sin(t*pi)**.81
            stripe.append(a+(hint*(j*.41)-Y*.674)*r*scale)
            size.append(.031+r*scale*.096)
        p.path(stripe,size,raised,7,hint=hint)


def node(p,position,r=1,bright=False,root='flesh',surface='brow'):
    """Lobed gland with a keratin rim."""
    with p.local(T(position)@S(r)):
        p.orb((0,0,0),(1.04,1.06,.97),root,18,10)
        p.orb((.17,-.41,.11),(.83,.81,.83),surface,14,9)
        ring(p,(.17,-1.04,.17),.49,Y,'vein',.137,16)
        p.orb((.17,-1.13,.17),(.41,.31,.39),'warm' if bright else 'spot',12,7)
        if bright:p.orb((.14,-1.39,.28),(.141,.089,.14),'glow',9,6)


def bad_seam(p,pts,thread='tar',color='marrow',r=.21,width=.56,n=12):
    spine=spline(pts,n)
    p.path(spine,[r*mix(.36,1.,max(0.,sin(pi*i/n))**.65) for i in range(n+1)],color,8)
    for i in range(1,n,2):
        v=(spine[i+1]-spine[i-1]).normalized()
        u=v.cross(Y)
        if u.length<.1:continue
        u.normalize()
        x=spine[i]
        p.path([x-u*width,x-u*width*.39-Y*r*1.37,x+u*width*.4-Y*r*1.47,x+u*width+v*r],
               .076 if r<.3 else .142,thread,7)


def face(c):
    p=c.p;b=c.b
    scale=.927 if c.runner else 1.114 if c.giant else 1.132
    p.section('10 · 面部','Head')
    with p.local(T(c.sk.pos('Head'))@S(b.skull*scale,b.skull,b.skull)):
        visage.cranium(c)
        visage.eyes(c)
        if not c.spitter:
            visage.nose(c)
            visage.snarl(c)
            p.section('10 · 面部','Head')
            if c.runner:
                runner_face(p)
                runner_trim(p)
            else:
                bass_face(p)
                bass_trim(p)
        else:
            visage.spitter(c)
            p.section('10 · 面部','Head')
            carrier_face(p)
            carrier_trim(p)


def runner_face(p):
    # Open neck, split binding above the right cheek, slicked-back hair
    # and a single retained brace bolt. The mandible still opens freely.
    for s,k in SIDES:
        with p.local(S(s,1,1)):
            burden(p,[(4.11,-9.24,4.71),(7.74,-8.27,7.13),(7.91,-6.47,11.97),
                   (7.31,-1.76,14.41)],1.06,'brow' if s<0 else 'muscle','vein',X)
            strip(p,[(1.06,-9.77,13.07),(2.61,-11.43,14.66),(6.11,-9.13,16.03),
                     (7.11,-5.37,17.46)],(.61,.56),'brow',Z,root=.31)
            for j in range(3):
                strip(p,[(3.37,-10.31+.43*j,10.46-.33*j),(6.34,-8.76,9.61-.53*j),
                       (7.64,-6.04,10.61-.56*j)],.096,'marrow' if j==1 else 'flesh',Z,n=7)
            if s<0:
                with p.local(at((7.71,-2.31,12.17),(7,-7,61))):
                    p.tube((0,1.11,0),(0,-1.14,0),1.76,'iron',14,be=.27,rim='rust')
                    ring(p,(0,-1.27,0),1.21,wire=.23,mat='case')
                    p.box((.11,-1.33,.03),(1.21,.61,1.21),'brass',.14,(0,32,0))
            else:
                bad_seam(p,[(2.21,-9.57,14.74),(5.17,-7.84,15.53),(7.93,-5.67,16.03)],
                     'iron','clot',.24,.67,8)
                for i in range(3):node(p,(7.36+.14*i,-3.94+1.21*i,7.37+.71*i),.71+.31*(i%2),not i)
            p.section('11 · 下颌','Jaw')
            strip(p,[(4.07,-10.24,2.71),(5.76,-9.17,1.07),(5.34,-8.93,-1.33),
                    (2.51,-9.17,-2.24)],(.63,.71),'brow',X,root=.57)
            ring(p,(4.03,-9.03,-.74),.61,-Y,'iron',.17,13)
    p.section('12 · 风切发束','Crown')
    rng=random.Random(94714)
    for i in range(31):
        a=2*pi*i/31.;x=sin(a);y=-cos(a)
        z=18.77+2.14*y+.91*sin(a*4)
        shape=(x*6.51,y*7.41+1.41,z)
        if i in (1,13,19,27):continue
        pts=[shape,(x*10.14,y*10.41+2.07,z+2.71),
               (x*8.91,10.61+y*8.11,z+3.71+rng.random()*3.41),
               (x*7.41+2.41,16.13+y*4.71+rng.random()*3.81,17.27+y*1.71+5.3*rng.random())]
        strip(p,pts,(1.17-rng.random()*.47,1.01),'lash' if i%4==0 else 'darkhair',
             V((cos(a),sin(a),.11)),root=.61,tip=.031,n=8,steps=12)
    for j in range(6):
        x=1.-j*1.74
        pts=[(x+.73,-5.67,20.64-j*.36),(x+2.31,-7.94,25.03-j*.23),
               (x+3.07,4.91,26.36+.53*(j%3)),(x+1.44,11.61+j*.711,23.71-j*.43)]
        strip(p,pts,1.07+.27*(j%2),'darkhair',X,tip=.041)
        strip(p,[V(v)+Z*.77 for v in pts],.16,'lash',X,n=6)
    with p.local(at((0,1.71,17.19),(12,-6,0))):
        p.loft([(-1.86,8.87,10.03),(-1.49,9.13,10.61),(.41,9.27,10.74),(1.12,9.17,10.43)],
           'brick',31,.87,bands=['pelt','brick','drape'],morph=eroded(.24))
        strap(p,[(-7.67,-6.46,.61),(-4.36,-10.41,-.03),(.61,-11.11,-.74),
           (5.73,-8.97,-1.08),(8.81,-3.61,.03)],.74,.31,'brick','burnt',Z)
    for j in range(2):
        pts=[(-7.61,4.47,16.01),(-8.16,10.34,18.61),(-10.11,16.31,14.67-j),
             (-9.17-j*5.41,23.17,16.46-j*5.31),(-14.91+j*4.41,25.44+4.91*j,10.67-j*6.76)]
        strap(p,pts,1.63-j*.47,.21,'brick','pelt',Z)


def bass_face(p):
    """The lower pair of throats surrounds, but does not obstruct, the mouth."""
    for s,k in SIDES:
        with p.local(S(s,1,1)):
            p.section('10 · 面部','Head')
            p.orb((7.11,-3.71,6.96),(3.61,4.61,5.61),'muscle',18,12)
            for i in range(4):
                burden(p,[(5.16+i*.61,-9.61,4.61+i*1.14),(8.67+i*.71,-8.91,4.77+i*1.31),
                       (11.63,-3.67,6.91+i*1.04),(9.67,1.74,9.47+i*.61)],.91,'flesh','scar',Z)
            strap(p,[(7.67,-4.23,13.77),(9.74,-2.71,11.41),(10.71,-3.41,5.71),
                 (9.76,-5.11,1.11)],1.06,.41,'hide','wax',Y)
            with p.local(at((8.74,-6.17,6.76),(0,-17,44))):
                ring(p,(0,-1.04,0),2.74,wire=.57,mat='iron')
                ring(p,(0,-1.31,0),1.74,wire=.31,mat='burnt')
                for i in range(3):
                    p.box((0,-1.51,1.11-i*1.11),(4.27,.47,.47),'case',.13)
            p.section('11 · 下颌','Jaw')
            p.path([(1.11,-10.24,-2.21),(4.61,-9.51,-1.86),(7.71,-7.66,.31),
                      (8.41,-4.41,2.63)],[.74,1.11,1.07,.63],'brow',12)
            node(p,(6.61,-8.21,-.34),1.21,True,'clot','muscle')
            for j in range(2):
                strip(p,[(5.36+j*1.81,-9.91,-.34),(7.13+j*1.81,-8.36,-1.73),
                      (8.61+j*.93,-6.47,-3.21)],.31,'muscle',X)
    p.section('10 · 面部','Head')
    for j in range(4):
        strip(p,[(-6.74,-6.81,15.14+j*1.04),(-3.41,-10.46,15.41+j*1.03),
              (.37,-10.31,14.41+j*1.04),(5.17,-9.37,15.34+j*1.06),(7.74,-4.91,14.7+j*.81)],
             .41 if j==0 else .21,'brow' if j%2 else 'skin',Z)
    p.section('12 · 颅环','Crown')
    # An open iron arch follows the crown. One side has broken loose, exposing
    # the swollen mass it was intended to contain.
    for s in (-1,1):
        with p.local(S(s,1,1)):
            with p.local(at((8.41,1.19,13.34),(9,0,74))):
                p.tube((0,1.67,0),(0,-1.43,0),3.81,'case',16,be=.44,rim='rust')
                ring(p,(0,-1.54,0),2.87,wire=.36,mat='copper')
                p.tube((0,-1.54,0),(0,-2.23,0),1.41,'slot',10,be=.16)
            if s<0:
                strap(p,[(8.71,1.21,13.37),(9.63,-.36,18.46),(7.17,-2.16,23.07),
                     (2.41,-1.86,25.01),(-1.46,-1.63,25.64)],2.73,.64,'case','copper',Y)
                for i in range(3):
                    p.box((3.16+i*1.56,-4.21,24.81-i*.89),(1.04,1.04,1.41),'rust',.17,(0,34,0))
                bad_seam(p,[(5.36,-9.11,12.27),(4.84,-8.91,16.74),(3.63,-7.81,20.44)],'iron','clot',.31,.93)
            else:
                for j in range(7):
                    node(p,(3.11+2.63*cos(j*.641),-1.46+2.71*j,21.11-1.21*abs(j-2)),
                        2.04+.61*sin(j*2.31),j in (1,4),'brow','muscle' if j%2 else 'skin')
                strap(p,[(8.41,1.61,13.),(10.03,2.41,18.31),(8.44,4.63,21.74),
                        (7.41,6.91,23.03)],1.91,.61,'case','copper',Y)


def carrier_face(p):
    # All accents are external to the central tongue aperture. The original
    # wire anchor and projectile origin at y=-6.5 remain unchanged.
    with p.local(at((0,-7.37,6.48),(-14,0,0))):
        for i in range(9):
            with p.local(R('Y',40*i+7)):
                base=5.04+.27*sin(i)
                path=[(0,-1.89,base-.74),(.73,-3.61,base+2.01),
                    (.11,-6.97,base+1.17),(-.96,-8.34,base-.37)]
                arc(p,path,.73,'moss',n=10)
                strip(p,[V(v)-Y*.37 for v in path],.173,'spore',X,tip=.031)
                if i%3==0:node(p,(.07,-4.44,6.13),.74,True,'moss','blister')
    p.section('12 · 防护罩','Crown')
    # A cracked, segmented pressure frame surrounds the brow and ears.
    p.orb((0,5.16,18.07),(12.87,14.71,9.27),'coat',30,16,power=.84)
    with p.local(at((0,-4.04,11.71),(-17,0,0))@S(1,1,1.13)):
        for v,y,m,r in [(12.41,.91,'coat2',1.81),(11.87,-.36,'guard',.98),
                        (11.14,-1.37,'rubber',1.01),(11.47,-2.04,'stripe',.47)]:
            ring(p,(0,y,0),v,wire=r,mat=m,n=34)
        for i in range(18):
            with p.local(R('Y',20*i)):
                if i in (2,3,4,9,14):continue
                p.box((0,-1.77,12.21),(3.61,2.17,2.21),'guard',.31,rim='iron')
                stud(p,0,-2.91,12.37,.36,'copper')
        p.prism([(-7.21,10.17),(-3.47,12.74),(3.71,12.71),(7.41,10.04),
          (2.17,8.47),(-2.04,8.47)],-3.04,3.13,'guard',.67,'rust2')
        for j in range(3):
            p.box((0,-4.61,9.71+j*.96),(5.91-j*.61,.68,.51),'slot' if j!=1 else 'warm',.11)
    for s in (-1,1):
        with p.local(S(s,1,1)):
            strap(p,[(7.41,-6.56,20.41),(7.47,1.83,25.86),(6.74,12.69,25.14),
                (6.16,18.03,20.67),(3.13,18.91,14.73)],1.81,.43,'mask','guard',X)
            lead(p,[(10.71,-3.41,6.74),(13.41,-1.14,3.74),(13.71,4.21,2.13),
                  (7.11,12.11,-5.77)],1.18,'guard','soot',10)
            if s<0:
                with p.local(at((10.91,-4.11,9.84),(6,0,53))):
                    valve(p,O,-Y,3.73,color='guard')
                    p.box((0,-2.01,3.61),(5.11,3.71,1.7),'stripe',.27)
            else:
                for i in range(7):
                    node(p,(9.73+.91*cos(2*i),-3.94+.74*i,5.11+2.77*i),1.57+.91*(i%2),
                        i in (3,6),'moss','blister')
                for j in range(4):
                    path=[(8.63,-1.41,17.41+j*1.21),(14.91,-1.86,17.31+j*2.91),
                          (16.64,3.41,14.74+j*4.01),(18.04,6.34,9.11+j*5.47)]
                    arc(p,path,1.08,'blister' if j%2 else 'moss',n=9)
                    node(p,path[1],.67,True,'spot','blister')


def wind_chest(c,cy):
    p=c.p
    # Half of a leather work vest hangs open across the ribs.
    with p.local(T((0,cy(41),41)),'UpperChest'):
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                burden(p,[(1.61,-12.87,4.33),(6.14,-13.91,7.37),
                    (11.04,-10.91,8.71),(17.11,-5.44,11.61)],1.47,'skin','brow',Z)
                strap(p,[(12.67,4.33,11.91),(13.71,-5.31,12.63),
                   (14.06,-11.73,6.14),(12.73,-15.33,.11),(10.67,-15.04,-6.41)],
                   3.06 if s<0 else 1.93,.74,'drape' if s<0 else 'webbing','wax')
                if s<0:
                    p.prism([(10.47,9.71),(17.21,7.67),(18.21,-1.07),(12.03,-6.21),
                           (8.94,.36)],-12.41,4.31,'brick',.74,'pelt')
                    with p.local(at((12.61,-16.06,1.77),(-9.,6.,17.))):
                        handle(p,O,6.16,7.31,'iron')
                        p.box((0,-.73,2.44),(4.61,1.31,1.01),'webbing',.37)
                    for j in range(3):
                        fray(p,(10.61+j*3.41,-14.77+1.21*j,-3.11),2.04,10.48-j*1.91,
                             'brick' if j%2 else 'drape',9-j*17)
                else:
                    for j in range(5):
                        strip(p,[(6.71,-15.41,3.61-j*.94),(10.34,-17.14,5.61-j*.77),
                          (12.31,-14.84,6.47-j*.53)],.231,'muscle' if j%2 else 'clot',Z)
                stud(p,13.41,-16.14,-.84,.57,'rust2')
        # The sternum retains three rows of small staples.
        for i in range(3):
            p.path([(-1.06,-13.61,2.41-i*2.13),(-.41,-14.36,2.57-i*2.13),
                    (1.33,-13.76,2.21-i*2.13)],.171,'iron',8)
        strap(p,[(-1.04,-12.61,10.84),(-2.66,-14.71,6.06),(-3.97,-16.14,2.56),
                 (-5.84,-16.31,-.81)],.21,.19,'soot',None)
        with p.local(at((-6.71,-16.61,-1.41),(11,26,-7))):
            p.box(O,(3.77,.44,6.47),'iron',.24,rim='rust')
            for i in range(3):p.box((-.27,-.24,1.21-i*1.04),(2.11,.09,.34),'slot',.04)
    with p.local(T((0,cy(28),28)),'Chest'):
        for s in (-1,1):
            with p.local(S(s,1,1)):
                for i in range(4):
                    strip(p,[(3.11,-12.34,6.31-i*2.74),(10.74,-13.37,5.71-i*2.41),
                         (17.01,-8.41,8.47-i*3.41),(18.06,-5.14,10.17-i*2.74)],
                         (.73,.91),'brow' if i%2 else 'skin',Z)
        strap(p,[(-14.17,-9.06,6.74),(-6.71,-13.13,3.11),(.97,-14.31,.11),
            (11.31,-10.03,-1.94),(15.11,-4.06,-4.93)],1.46,.54,'webbing','wax',Z)
        handle(p,(-.71,-14.87,.51),5.27,3.37,'iron',17)
    with p.local(T((0,cy(14),14)),'Spine'):
        for j in range(3):
            with p.local(at((0,.11,2.34*j-3.47),(-4+j,4.41-4.17*j,0))):
                p.loft([(-1.31,13.01,10.71),(-.61,13.47,11.31),
                      (.51,13.54,11.17),(1.21,13.16,10.67)],'wrap',24,.89,
                     bands=['wrap2','wrap' if j%2 else 'wrap2','wrap2'],morph=eroded(.39))
        for j in range(3):
            fray(p,(10.76+j*1.01,-8.33+.74*j,.43-j),2.61,14.71-j*1.33,'wrap' if not j else 'wrap2',-19-j*6)


def wind_shoulder(c,s,k):
    p=c.p;w=c.b.bulk;m='Mantle'+k
    p.section('08 · 肩部破口'+k,m)
    with p.local(T(c.sk.pos(m))@S(s*w,w,w)):
        p.orb((1.16,-1.91,1.04),(8.21,9.03,8.61),'skin',22,14,angles=(13,29,-31))
        if s<0:
            p.loft([(-5.11,8.67,9.46,.11,-2.01),(-1.31,9.7,10.54,.41,-2.44),
                  (4.17,9.14,10.44,.74,-2.03),(7.96,6.77,8.97,1.71,-2.21),
                  (9.93,3.46,5.34,1.81,-1.71)],'brick',23,.91,
                  bands=['pelt','brick','drape','brick'],morph=eroded(.71))
            for j in range(4):
                with p.local(R('Z',j*36+3)):
                    fray(p,(2.31,-10.34,-2.96),3.31-j*.21,7.31+2.46*sin(j*2.46),
                         'drape' if j==1 else 'brick',16-j*7)
            strap(p,[(-4.61,8.07,6.37),(-2.74,2.61,10.71),(1.46,-4.11,10.81),
                   (5.41,-10.16,7.91),(6.37,-11.76,2.74)],2.31,.71,'webbing','wax',X)
            studline(p,(.14,-13.04,1.91),(5.91,-11.73,2.61),3,.61)
        else:
            for j in range(6):
                with p.local(R('Z',18*j-11)):
                    burden(p,[(.36,-8.47,-2.71),(3.31,-11.14,-.91),(4.31,-9.34,5.37),
                       (1.73,-6.04,8.43),(.13,-.71,9.71)],1.16+.18*sin(j),
                         'muscle' if j in (1,2,3) else 'brow','flesh',X)
            for j in range(4):
                arc(p,[(1.04+j*1.13,1.06,5.17),(3.61+j*.71,5.41,9.03),
                        (4.74+j*1.34,11.61+j,8.36-j*.86)],1.17+.31*sin(j),'nail',11)


def wind_gear(c,s,k):
    p=c.p;b=c.b;sk=c.sk
    fore='LowerArm'+k
    p.section('06 · 腕部枷锁'+k,fore)
    with p.local(axis(sk.pos('Hand'+k),sk.pos(fore))@S(s*b.hands,b.hands,sk.j[fore].size/30)):
        cuff(p,5.41,5.51,5.64,6.47,'drape' if s>0 else 'iron','rust',False)
        if s<0:
            with p.local(R('Z',61)):
                p.box((0,-5.37,5.31),(5.64,3.64,4.43),'case',.74,rim='rust2')
                link(p,(0,-7.46,5.41),Z,1.37,'iron',1.21)
                chain(p,[(.01,-8.04,5.61),(.41,-11.41,8.34),
                       (-2.73,-13.04,13.61),(.41,-10.94,17.63)],.83,6)
                # An open link visibly terminates the length of broken chain.
                strip(p,[(.37,-10.94,17.11),(2.03,-11.47,18.31),
                    (2.11,-9.44,20.64),(.99,-9.76,20.91)],.46,'iron',X,root=1.,tip=.86)
        else:
            for j in range(3):
                with p.local(at((0,0,8.01+j*1.91),(7,13-j*11,11))):
                    cuff(p,0.,5.41+.39*j,5.31+.39*j,2.91,'wrap2','wrap' if j%2 else 'wrap2',False)
        for j in range(4):
            with p.local(R('Z',14+j*31)):
                strip(p,[(.11,-4.31,8.01),(.66,-6.41,14.21),
                    (1.61,-6.77,17.04),(2.73,-5.49,21.73)],.39,
                    'vein' if j%2 else 'brow',X)
    with p.local(sk.rest('Hand'+k)@S(b.hands,b.hands,s*b.hands),'Hand'+k):
        for j in range(3):
            strap(p,[(-4.11,6.87-j*1.13,.31),(-2.07,6.51-j*1.36,2.91),
                    (3.04,5.74-j*1.03,2.71),(5.11,4.61-j*1.04,-.11)],
                    .87,.31,'wrap2' if j%2 else 'wrap','wax',Y)


def wind_back(c):
    p=c.p;w=c.b.bulk
    for s,k in SIDES:
        n='Drape'+k
        p.section('09 · 背部破带'+k,n)
        with p.local(T(c.sk.pos(n))@S(s*w,w,w)):
            for i in range(5):
                burden(p,[(-9.61,2.16,8.91-4.37*i),(-3.71,4.91,11.66-4.36*i),
                   (5.77,4.71,9.91-4.6*i),(9.17,1.11,6.74-3.91*i)],
                    1.56,'brow' if i%2 else 'skin','spot',Z)
            strap(p,[(4.31,-.74,13.21),(5.74,5.03,5.73),(.17,6.17,.91),
              (-7.31,4.77,-7.41)],2.21,.61,'webbing','wax')
            with p.local(R('Z',180)):
                handle(p,(.11,-6.46,.34),5.31,6.41,'steel',-16)
            for j in range(3 if s<0 else 2):
                origin=V((.66-j*3.14,3.41,6.34-j*5.14))
                strip(p,[origin,origin+V((4.46,15.11,1.7)),origin+V((12.81,18.46,2.47-j*5.61)),
                   origin+V((12.41,31.61,1.41-4.71*j)),origin+V((7.14+j*7.36,36.11+j*5.37,2.1-j*7.74))],
                    (3.31-j*.47,.39),'brick' if not j else 'drape' if j==1 else 'wrap2',X,root=.86,tip=.119)


def runner_trim(p):
    p.section('12 · 风切发束','Crown')
    # Add the front section of the comb-over; it bridges the scalp knot and
    # the loose lengths above the temples. Keep a small receding hairline.
    for j in range(9):
        x=-4.77+j*1.19
        root=[(x,-6.02+.041*x*x,19.11+.39*sin(j)),(x+.41,-9.03+.064*x*x,21.61),
              (x+2.34,-1.44,27.76-abs(x)*.41),(x+2.11,9.67,25.91-abs(x)*.17),
              (x+3.97,14.76+2.47*cos(j),22.03+1.14*sin(1.47*j))]
        strip(p,root,(1.43,.91),'darkhair' if j%3 else 'lash',X,root=.16,tip=.04,steps=15)
        strip(p,[V(v)+Z*.46-Y*.16 for v in root],.137,'lash',X,n=6,steps=15)
    path=[(-8.06,-3.07,18.66),(-7.51,-6.86,17.44),(-4.91,-9.07,17.43),
          (-1.44,-10.04,17.84),(2.81,-9.77,18.41),(6.41,-7.66,18.06),
          (8.51,-3.41,17.87)]
    strap(p,path,1.14,.33,'brick','pelt',Z)
    stitch(p,[V(v)-Y*.36+Z*.49 for v in path],r=.089)
    p.section('10 · 面部','Head')
    # The injured eye is milky and a little dimmer than the other.
    with p.local(at((-3.29,-9.11,11.81),(0,13,-11))):
        p.orb((0,-1.36,0),(.681,.39,.714),'pale',19,10)
        p.orb((.19,-1.69,.11),(.31,.13,.36),'tracer',13,9)
        strip(p,[(-.83,-.86,-.73),(-.11,-1.74,-.41),(.57,-1.44,.03),
              (.84,-1.04,.71)],.071,'flesh',Z,n=6)
    scar(p,(-6.17,-7.34,10.21),(-5.31,-9.14,8.76),.173,'scar')
    p.section('11 · 下颌','Jaw')
    p.orb((0,-9.61,2.76),(2.84,1.64,.74),'marrow',20,11)
    strip(p,[(-1.74,-10.74,2.86),(-.43,-11.31,3.36),(1.91,-10.47,2.91)],
          (.36,.31),'muscle',Z)


def bass_trim(p):
    p.section('10 · 面部','Head')
    # Flatten the bridge and move the alar pads apart to separate this
    # short-faced form from the runner in a front view.
    p.orb((0,-9.36,9.17),(1.61,1.84,2.26),'brow',21,12,power=.87)
    for s in (-1,1):
        with p.local(S(s,1,1)):
            p.orb((1.54,-10.44,9.11),(1.43,1.19,1.04),'skin',18,9)
            p.orb((1.37,-11.61,8.84),(.74,.38,.43),'cavity',16,8,angles=(0,-16,0))
            burden(p,[(.46,-10.17,13.39),(3.41,-11.47,13.81),(6.47,-10.41,15.61),
                        (7.11,-7.11,14.94)],.861,'brow','skin',Z)
            strip(p,[(2.06,-12.13,7.81),(5.21,-12.01,8.01),(7.71,-10.07,6.27),
                   (7.84,-9.41,3.93)],(.78,.79),'muscle',Z)
    # Lower resonating fold follows the jaw rather than spanning the air gap.
    p.section('11 · 下颌','Jaw')
    p.orb((0,-9.47,1.86),(3.71,1.91,1.06),'muscle',22,11)
    p.path([(0,-11.19,2.03),(0,-10.73,2.66),(0,-9.47,2.91)],.131,'clot',8)
    p.section('12 · 颅环','Crown')
    for j in range(4):
        node(p,(2.41+.81*j,-4.37+1.31*j,21.61-.41*j),1.44+.71*sin(j),
                 j==2,'brow','flesh' if j%2 else 'muscle')
    strap(p,[(-1.61,-1.66,25.51),(2.17,-1.67,25.03),(4.37,-.47,24.71),(8.04,3.07,21.47)],
          1.83,.46,'hide','iron',Y)
    with p.local(at((.31,-3.87,25.07),(0,11,0))):
        p.box(O,(4.71,3.06,2.63),'case',.41,rim='copper')
        for j in (-1,1):stud(p,1.13*j,-1.57,.11,.39,'iron')


def carrier_trim(p):
    p.section('12 · 防护罩','Crown')
    # A tall laminated brow: the raised infected forehead pushes out through
    # a split in the wide yellow suit. Broken trim ends are folded outwards.
    p.loft([(17.46,10.84,12.03,0,1.31),(18.41,11.41,13.49,0,1.16),
          (20.66,11.86,13.67,0,1.31),(23.14,11.61,12.86,0,2.13),
          (25.67,9.17,11.47,0,4.31),(27.44,5.77,8.37,0,5.87)],
          'coat',30,.89,bands=['rubber','guard','coat','coat2','coat'],morph=eroded(.29))
    p.path([(-9.61,-7.76,18.44),(-6.31,-11.07,17.86),(-2.01,-12.56,17.43),
        (3.41,-12.34,17.63),(7.81,-9.71,18.61),(10.41,-6.47,19.11)],.71,'guard',11)
    with p.local(at((-.86,-12.43,20.91),(-9.,6.,-4.))):
        p.box(O,(10.31,3.71,4.66),'rubber',.61,rim='iron')
        p.box((0,-1.74,.11),(8.71,.84,3.61),'guard',.39,rim='stripe')
        for i in range(4):p.box((-2.71+1.81*i,-2.23,.16),(1.16,.41,2.07),
                          'warm' if i else 'void',.11,(0,16,0))
    for s in (-1,1):
        with p.local(S(s,1,1)):
            strap(p,[(3.44,-12.74,21.67),(5.13,-7.81,25.14),(6.04,2.41,27.47),
                      (5.63,11.71,25.17)],1.31,.43,'guard','rubber',X)
            with p.local(at((8.74,-8.77,20.41),(0,-11,36))):
                for i in range(3):
                    p.box((0,-1.03,-1.66+i*1.44),(4.47,.71,.69),'mask',.11,(0,13,0))
            strap(p,[(5.61,7.81,26.44),(4.74,13.61,25.47),(4.17,18.34,22.21),
                     (3.61,19.73,17.71),(3.14,18.63,12.73),(2.94,14.71,8.76)],
                   1.11,.31,'guard','stripe',X)
            with p.local(at((4.47,18.97,21.63),(6,4,192))):
                handle(p,O,3.71,4.03,'iron')
            # The face sockets remain open.
            burden(p,[(3.02,-11.84,13.14),(5.17,-11.94,14.13),
                    (7.91,-10.04,14.74),(9.36,-6.71,17.07)],1.17,'moss','blister',Z)
    with p.local(at((-.31,19.84,16.31),(-9,3,178))):
        p.box(O,(11.63,2.61,5.17),'guard',.64,rim='steel')
        for j in range(7):
            p.box((-4.41+j*1.47,-1.31,0),(.97,.61,3.41),'warm' if j>4 else 'slot',.17,(0,13,0))
    p.section('10 · 面部','Head')
    for i in range(5):
        strip(p,[(-4.04,-12.04,14.67+i*.57),(-.46,-13.11,14.41+i*.74),
                (4.71,-11.74,14.94+i*.47)],.26 if i%2 else .13,'brow' if i%2 else 'blister',Z)


def mandible(c):
    """Pairs of flexible vocal membranes with a dark rim and a hot core.

    The upper attachment does not slide along the temple. The ten rings from
    skull to jaw stretch independently as the mandible hinges down.
    """
    p=c.p;b=c.b;w=b.skull
    p.section('10 · 共鸣膜','Head')
    with p.local(T(c.sk.pos('Head'))@S(w*1.114,w,w)):
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                rows=[];skin=[]
                for i in range(13):
                    t=i/12;r=.46+.54*max(.0,sin(pi*t))**.68
                    rows.append((-.91+t*8.41,1.87*r,2.84*r,7.34+1.64*t,-5.33-.64*t))
                    skin.append(blend('Jaw','Head',ease(t)))
                p.loft(rows,'flesh',19,.86,bands=['clot','flesh','sensor','flesh','muscle','clot',
                    'muscle','sensor','clot','flesh','muscle','brow'],weights=skin)
                for j in range(4):
                    pts=[V((x+r*cos(j*.64-.41),y-g*sin(j*.64+.24),z)) for z,r,g,x,y in rows]
                    p.path(pts,[.114+.09*sin(t*pi/12.) for t in range(13)],
                        'marrow' if j%2 else 'vein',8,weights=skin)


def drum(p,r=1.,luminous=False):
    """Skinned acoustic drum inside an iron rim with padding and pegs."""
    with p.local(S(r)):
        p.tube((0,1.8,0),(0,-1.14,0),5.01,'webbing',20,be=.71,rim='case')
        p.tube((0,-.51,0),(0,-1.61,0),4.63,'iron',20,be=.21,rim='copper')
        p.orb((0,-1.17,0),(4.14,1.61,4.14),'muscle',23,13)
        for j in range(12):
            with p.local(R('Y',30*j)):
                if not j%2:stud(p,0,-1.77,4.21,.31,'case')
                strip(p,[(.14,-2.63,1.71),(.33,-2.73,3.14),(.11,-1.71,4.14)],.161,'clot')
        for y,d,h,t in [(-2.03,3.76,'ring',.23),(-2.44,2.47,'burnt',.43),
                        (-2.61,1.66,'sensor' if luminous else 'flesh',.29)]:
            ring(p,(0,y,0),d,wire=t,mat=h,n=25)
        p.orb((0,-2.71,.11),(1.24,.37,1.26),'clot',16,8)
        p.orb((0,-3.04,.11),(.83,.31,.84),'warm' if luminous else 'sensor',13,8)


def bass_chest(c,cy):
    p=c.p
    with p.local(T((0,cy(42),42)),'UpperChest'):
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                for j in range(3):
                    curve=[(.11,-14.41,4.21-2.31*j),(4.44,-19.21,5.91-1.71*j),
                          (10.61,-17.94,7.04-1.93*j),(17.71,-9.31,8.31-j*.86)]
                    burden(p,curve,1.37 if j else 1.04,'brow' if j else 'muscle','vein',Z)
                strap(p,[(13.61,6.37,11.01),(15.03,-4.11,13.07),(16.31,-10.34,9.81),
                          (15.11,-15.16,4.14),(11.67,-17.36,-2.63),(10.73,-16.37,-7.16)],
                      3.47,.86,'webbing','wax')
                with p.local(at((14.11,-16.71,3.21),(-7,-17,9))):
                    handle(p,O,6.33,6.84,'steel')
                    p.box((0,-.66,2.11),(5.04,.76,1.06),'iron',.14)
                    for j in (-1,1):stud(p,j*1.91,-1.06,-2.04,.41,'brass')
                for i in range(4):
                    stud(p,12.43-1.23*i,-17.61,-.86-1.61*i,.51,'iron')
                # Outer vent fills the space between the collar and chest.
                with p.local(at((6.41,-16.57,1.71),(-16,14,21))):
                    drum(p,.87,True)
                lead(p,[(5.71,-16.66,3.21),(6.41,-18.04,5.61),(11.34,-13.61,11.13),
                      (12.31,-6.14,11.63)],.74,'guard','rust2',7)
        strap(p,[(-12.33,-16.44,-3.11),(-6.71,-17.64,-6.41),(0,-16.43,-9.61),
              (7.01,-17.17,-6.64),(13.14,-16.67,-3.76)],2.13,.64,'hide','iron',Z)
        link(p,(0,-18.31,-8.01),Y,2.41,'iron',1.16)
    # A heavily patched overalls bib, widened along the belly and suspended by
    # a second chain. The upper corners unweight as the body crouches.
    with p.local(T((0,cy(19),19)),'Spine'):
        rows=[];weights=[]
        for j in range(15):
            t=j/14
            row=[]
            for i in range(22):
                u=i/21
                x=(2*u-1)*(17.11-t*3.51)
                z=-11.71+t*(23.34-5.77*u+1.07*sin(13.74*u))
                y=-21.14+8.63*(2*u-1)**2+4.31*abs(2*t-1)**2+.44*sin(u*21.74+2.4*t)
                row.append(V((x,y,z)))
            rows.append(row+[v+Y*1.33 for v in reversed(row)])
            weights.append(blend('Spine','Chest',ease((t-.43)/.78)*.81))
        p.grid(rows,'tobacco',True,bands=[['tobacco']*21+['wire']+['drape']*21+['wire']]*14,
               weights=weights)
        for i in [0,21]:
            p.path([r[i] for r in rows],.64,'webbing',8,weights=weights)
        for i in (0,13,14):
            with p.local(bone=weights[i]):p.path(rows[i][:22],.46,'wax',9)
        with p.local(at((-2.46,-21.47,.16),(4.31,-9.,0.))):
            p.box((0,.43,0),(13.17,2.31,9.71),'drape',.71,rim='wax')
            p.box((0,-.61,1.61),(13.74,1.71,6.04),'webbing',.71,rim='wax')
            for j in (-1,1):
                handle(p,(j*3.47,-1.57,-.63),3.31,3.04,'steel',-4)
                stitch(p,[(j*5.61,-1.44,4.41),(j*5.61,-1.46,.41)],'wrap2',.107)
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                strap(p,[(12.61,-12.47,9.37),(13.31,-15.14,7.04),(13.47,-16.16,2.84),
                        (14.91,-12.87,-4.14)],1.63,.63,'hide','iron',X)
                link(p,(13.21,-16.36,4.41),Y,1.23,'iron',1.18)
                chain(p,[(13.17,-16.31,4.43),(11.41,-24.74,-8.74),(6.27,-23.71,-9.74),
                      (-1.13,-19.61,-7.94)],.87,11)


def bass_shoulder(c,s,k):
    p=c.p;b=c.b;bone='Mantle'+k;w=b.bulk
    p.section('08 · 肩胛'+k,bone)
    with p.local(T(c.sk.pos(bone))@S(s*w,w,w)):
        p.orb((.76,-1.31,1.11),(10.43,11.61,10.03),'brow',22,12,power=.81)
        for i in range(7):
            with p.local(R('Z',i*24-31)):
                burden(p,[(-.33,-8.14,-7.41),(.41,-12.41,-4.71),
                   (1.47,-15.14,1.71),(1.17,-11.03,8.77),(-.31,-6.44,11.46),
                   (-3.11,-.81,10.84)],1.83+.63*sin(i*1.41),'muscle' if i%2==0 else 'skin',
                   'clot' if i%2==0 else 'brow',X)
        if s<0:
            for j in [0,1]:
                with p.local(at((2.07+j*5.61,-1.47,7.06-j*4.61),(11,7+j*28,3))):
                    p.loft([(-4.11,9.91,11.84),(-3.,11.04,13.31),(-1.81,10.81,13.37),
                      (1.76,9.41,12.31),(5.61,6.31,8.87),(6.37,5.11,7.14)],
                     'hide',16,.77,bands=['rust2','guard','webbing','wax','drape'])
                    strap(p,[(-4.61,9.07,3.71),(-1.41,3.06,6.71),(2.41,-5.87,6.43),
                          (3.74,-11.03,3.07),(5.11,-13.17,-.46)],2.14,.54,'case','iron',X)
                    studline(p,(-3.04,-13.33,-.67),(3.19,-13.27,-.61),3,.41)
            with p.local(at((4.21,-13.46,2.73),(-11.,6,17))):
                drum(p,1.14,False)
            chain(p,[(-1.14,-12.34,5.11),(-2.41,-17.71,-6.84),(9.31,-16.34,-13.11),
                    (14.11,-12.47,-7.41)],1.26,11)
        else:
            # The left strap has snapped. Concentric growths and exposed
            # ridges form a markedly different silhouette on this side.
            for j in range(9):
                a=j*.537
                pos=(6.31+4.51*cos(a),-1.67+7.73*sin(a),5.16+3.31*sin(a*1.64))
                node(p,pos,2.83+1.31*sin(a*2.87),j in (2,5,7),'clot','skin' if j%2 else 'flesh')
            with p.local(at((2.13,-12.79,3.06),(-15,11,21))):
                drum(p,.74,True)
            bad_seam(p,[(2.71,-12.61,1.41),(7.66,-10.91,5.34),
                (10.14,-7.14,4.39),(12.67,-1.74,2.46)],'iron','marrow',.34,.93)
            strap(p,[(-5.61,-6.46,9.67),(-8.41,-1.04,9.77),(-5.11,6.01,9.01),
                   (-2.13,9.77,4.67)],2.63,.67,'webbing','wax',X)
            for j in range(2):fray(p,(-6.47+2.21*j,-8.41,7.31),2.81,11.67-j*3.31,'webbing',8)


def bass_gear(c,s,k):
    p=c.p;b=c.b;sk=c.sk
    fore='LowerArm'+k;hand='Hand'+k
    p.section('06 · 断开的镣铐'+k,fore)
    with p.local(axis(sk.pos(hand),sk.pos(fore))@S(s*b.hands,b.hands,sk.j[fore].size/30)):
        for i in range(2):
            with p.local(at((0,0,4.81+9.71*i),(0,4.11-i*9.37,0))):
                p.loft([(-3.71,5.61+1.71*i,6.01+1.71*i),(-3.21,6.41+1.71*i,6.71+1.71*i),
                  (-2.06,6.53+1.71*i,6.74+1.71*i),(-1.61,6.26+1.71*i,6.43+1.71*i),
                  (1.87,6.47+1.77*i,6.71+1.73*i),(2.13,6.77+1.84*i,7.11+1.67*i),
                  (3.41,6.87+1.67*i,7.07+1.93*i),(3.94,6.41+1.73*i,6.47+1.77*i)],
                   'webbing',17,.83,False,
                   ['case','copper','iron','webbing' if s<0 else 'case','iron','copper','rust'])
                for j in range(5):
                    with p.local(R('Z',j*39-26)):
                        stud(p,0,-6.86-1.94*i,.11,.54,'iron')
        with p.local(at((6.87,-4.03,9.47),(0,6,64))):
            p.box(O,(10.61,4.91,14.37),'case',1.03,rim='iron')
            for i in (-1,1):
                p.tube((4.01*i,-1.66,-7.44),(4.01*i,-1.66,7.44),.91,'copper',9,be=.36,rim='iron')
            with p.local(T((0,-2.76,1.06))):drum(p,.81,True)
            link(p,(.31,-3.04,6.81),X,1.31,'iron')
            if s<0:
                chain(p,[(.31,-3.46,6.77),(.47,-8.31,7.41),(-4.11,-9.01,15.17),
                         (-5.13,-4.47,18.31)],1.13,7)
        burden(p,[(2.74,-6.37,16.63),(3.01,-8.61,20.61),(2.74,-6.41,23.13),
              (2.87,-4.17,28.73)],1.31,'muscle','flesh',X)
    with p.local(sk.rest(hand)@S(b.hands,b.hands,s*b.hands),hand):
        for j in range(4):
            x=3.24-j*2.17
            p.box((x,7.91,1.16),(2.26,3.81,2.37),'hide',.51,(-11,6,0),'rust')
            p.orb((x,8.67,2.21),(1.01,1.54,.94),'iron',10,7,angles=(-21.,0.,0.))
            p.orb((x,8.46,3.01),(.44,.41,.36),'brass',9,6)
        for j in range(2):
            strap(p,[(-4.63,1.41+j*2.47,.41),(-3.03,2.71+j*2.51,2.64),
                     (1.33,3.47+j*2.61,3.01),(5.11,4.11+j*2.77,.41)],
                 1.21,.31,'hide','wax',Y)


def bass_back(c):
    p=c.p;w=c.b.bulk
    for s,k in SIDES:
        n='Drape'+k
        p.section('09 · 脊背'+k,n)
        with p.local(T(c.sk.pos(n))@S(s*w,w,w)):
            with p.local(at((-2.41,4.16,3.04),(0,-9.,171))):
                for i in range(4):
                    burden(p,[(-8.61,-.41,8.31-i*3.11),(-4.73,-7.31,8.14-i*3.11),
                            (3.31,-5.66,8.47-i*3.74),(10.77,.71,6.31-i*3.74)],
                           2.26,'muscle' if i==1 else 'brow','skin',Z)
                strap(p,[(-6.14,.44,12.34),(-3.77,-5.41,7.04),(2.14,-6.31,3.91),
                     (8.94,-6.61,-.67),(12.07,-5.74,-5.44)],
                       2.67,.77,'webbing','wax',X)
                with p.local(T((2.61,-6.01,1.94))):drum(p,1.36,False)
                chain(p,[(-6.14,-2.31,7.14),(-13.14,-11.61,-4.41),(-.14,-14.71,-13.67),
                         (8.31,-7.11,-5.34)],1.34,12)
            for i in range(4):
                v=7.74-i*6.21
                with p.local(at((-8.23,4.11,v),(7,0,171))):
                    p.prism([(-3.31,1.61),(-.14,4.71),(2.11,2.61),(1.47,-2.41),
                        (-1.43,-3.74)],-2.43,5.11,'clot',.91,'brow')
                    p.box((-.11,-5.04,.16),(2.61,.51,1.31),'brow',.17)


def leg(c,s,k):
    """A torn shin wrap for the runner, weighted shackles for the resonator
    and a sealed yellow gaiter with acid tide marks for the carrier."""
    p=c.p;b=c.b;sk=c.sk;w=b.legs_width
    low='LowerLeg'+k;up='UpperLeg'+k;foot='Foot'+k
    p.section('05 · 小腿'+k,low)
    with p.local(axis(sk.pos(foot),sk.pos(low))@S(s*w,w,sk.j[low].size/40)):
        if c.runner:
            if s>0:
                cuff(p,6.81,5.77,5.91,3.47,'webbing','rust',False)
                for j in range(3):
                    with p.local(R('Z',24*j-11)):
                        burden(p,[(1.31,-4.61,7.36),(.31,-7.71,17.17),
                              (.41,-9.06,25.37),(2.33,-6.41,33.04)],.87,
                              'flesh' if j==1 else 'skin','vein',X)
                bad_seam(p,[(-2.17,-8.67,35.22),(-.31,-9.11,36.43),(3.41,-7.91,39.47)],
                       'soot','flesh',.27,.64)
                for j in range(2):
                    strap(p,[(6.77,-3.07,14.56+j*3.31),(3.33,-7.31,16.41+j*2.71),
                       (-1.07,-8.36,18.67+j*2.31),(-7.11,-3.66,22.14+j*2.43)],1.47,.36,
                         'brick' if not j else 'wrap2','wrap2',Z)
            else:
                cuff(p,19.71,7.74,8.71,8.66,'webbing','rust',False)
                with p.local(R('Z',31)):
                    p.prism([(-4.71,12.47),(-4.26,23.61),(-.03,26.13),(4.46,23.77),
                             (4.37,12.16),(0,10.11)],-7.21,4.83,'hide',.81,'iron')
                    for j in (-1,1):
                        stud(p,j*2.34,-9.77,21.46,.61,'iron')
                        p.box((j*1.13,-9.74,16.77),(1.41,.41,5.17),'brick',.17,(0,-16,0))
        if c.giant:
            cuff(p,12.73,6.67,7.19,6.01,'webbing','iron',False)
            cuff(p,23.63,8.41,9.11,5.91,'hide','rust',False)
            if s<0:
                with p.local(R('Z',43)):
                    handle(p,(0,-8.06,11.77),6.41,4.01,'iron')
                    link(p,(.04,-9.34,14.77),Y,1.31,'iron')
                    chain(p,[(.03,-9.46,15.46),(3.73,-10.37,12.61),
                           (12.71,-5.27,7.47),(12.14,1.41,10.41)],1.31,8)
                bad_seam(p,[(-3.34,-6.94,29.61),(-1.61,-9.07,37.71),(4.61,-7.41,39.74)],
                        'iron','marrow',.31,1.16)
            else:
                p.prism([(-6.43,36.21),(-5.13,41.41),(1.11,44.11),(6.43,42.17),
                   (6.81,35.71),(3.47,29.37),(-4.16,29.14)],-7.07,5.34,'hide',.93,'rust')
                with p.local(T((0,-9.33,36.41))):drum(p,1.04)
                for j in range(2):
                    with p.local(R('Z',15+44*j)):
                        p.box((0,-8.81,17.73),(3.61,2.13,11.11),'case',.61,rim='rust')
        if c.spitter:
            for i in range(2):
                cuff(p,13.41+i*6.61,6.31+i*1.41,7.21+i*1.01,4.94,'guard','stripe',False)
            lead(p,[(7.86,-.47,28.61),(10.67,-4.74,17.76),(8.46,-4.31,11.04),
                   (5.74,-1.04,4.31)],.71,'guard','rubber',9)
            for i in range(3):
                p.box((.14,-7.91,16.46+i*3.03),(6.43,.91,1.31),'guard',.17,(0,23,0))
    if c.spitter:
        with p.local(axis(sk.pos(low),sk.pos(up))@S(s*w,w,sk.j[up].size/43),up):
            with p.local(at((8.91,-4.03,18.94),(6,-4,63))):
                p.box((0,.44,.71),(7.47,4.41,13.27),'guard',1.06,rim='rubber')
                for j in (0,1):
                    p.box((0,-1.71,5.93-j*9.26),(7.01,1.33,1.81),'coat2',.41,rim='stripe')
                for j in (-1,1):
                    x=j*1.67
                    p.tube((x,-1.74,-1.94),(x,-1.74,4.97),1.34,
                           'moss' if j<0 else 'blister',13,be=.41,rim='iron')
                    p.tube((x,-1.74,4.74),(x,-1.74,6.91),.97,'steel',11,be=.23,rim='brass')
            with p.local(R('Z',153)):
                bad_seam(p,[(-5.67,-8.41,27.11),(-1.17,-11.64,31.37),
                       (3.14,-11.34,33.06),(6.47,-8.84,34.11)],'soot','coat2',.53,.83)
                handle(p,(0,-11.41,21.31),4.67,5.31,'guard')
                strap(p,[(.64,-10.34,12.41),(.31,-11.14,17.11),(-.16,-11.37,25.11)],
                      1.71,.51,'rubber','stripe')
    if c.giant or c.runner:
        with p.local(axis(sk.pos(low),sk.pos(up))@S(s*w,w,sk.j[up].size/43),up):
            if c.giant:
                cuff(p,21.66,10.11,10.94,4.71,'hide','wax',False)
                with p.local(R('Z',41)):
                    handle(p,(0,-11.01,21.71),6.36,4.37,'iron')
                    for j in (0,1):
                        fray(p,(-1.71+j*3.41,-10.41,21.94),2.61,
                          13.41-j*2.13,'tobacco' if not j else 'webbing',7-j*16)
            elif s>0:
                for j in (0,1):
                    with p.local(R('Y',-16+j*27)):
                        cuff(p,17.04-j*1.11,9.47,10.43,3.11,'brick' if j else 'webbing','wax',False)
                handle(p,(-1.71,-10.76,16.71),5.04,3.71,'iron',11)

def dial(p,size,value):
    """A pressure gauge with a mechanically separate moving-needle shape."""
    with p.local(S(size)):
        p.tube((0,1.41,0),(0,-.43,0),3.37,'soot',23,be=.34,rim='iron')
        p.tube((0,-.37,0),(0,-.67,0),2.97,'pale',24,be=.11,rim='steel')
        ring(p,(0,-.74,0),3.01,wire=.17,mat='guard',n=29)
        for j in range(15):
            with p.local(R('Y',-126+18*j)):
                p.box((0,-.71,2.13),(.21 if j%3 else .31,.19,.63 if j%3 else .91),
                       'slot' if j<11 else 'sensor',.06)
        with p.local(R('Y',value)):
            p.prism([(-.21,-.66),(-.16,1.41),(0,2.41),(.17,1.41),(.21,-.66)],-.91,.24,'sensor',.03)
        p.tube((0,-.67,0),(0,-1.13,0),.46,'guard',10,be=.11,rim='steel')


def carrier_suit(c,cy):
    p=c.p
    p.section('01 · 防护衫','Spine')
    for i in range(6):
        z=10.77+i*3.81
        with p.local(T((0,cy(z),z)),'Chest' if i>=3 else 'Spine'):
            y=-10.74-.16*i
            p.box((0,y,.03),(2.53,1.71,4.27),'guard',.37)
            for j in range(4):p.box((.24*(-1)**j,y-.84,1.41-j*.93),(1.37,.57,.61),'steel',.11)
    p.section('01 · 气压表和背带','UpperChest')
    with p.local(T((0,cy(41),41))):
        with p.local(at((.31,-16.37,-1.64),(-3.,-6.,0.))):
            p.box((0,.74,0),(13.67,2.64,12.13),'guard',1.14,rim='steel')
            p.box((0,-.61,.06),(12.47,1.01,10.77),'rubber',.44)
            with p.local(T((1.61,-1.21,.46))):dial(p,1.17,77)
            for j in range(6):
                p.box((-3.77,-1.21,-3.44+1.41*j),(2.21,.53,.83),
                      'stripe' if j==4 else 'warm' if j<4 else 'soot',.14)
            for j in (-1,1):
                stud(p,5.04*j,-1.27,-4.41,.42,'brass')
                stud(p,5.04*j,-1.27,4.41,.42,'brass')
        for s in (-1,1):
            with p.local(S(s,1,1)):
                strap(p,[(8.74,9.61,8.61),(11.34,2.71,14.13),(13.91,-6.37,13.61),
                      (12.34,-13.74,8.31),(9.47,-16.41,-.31),(11.63,-12.41,-10.61)],
                      2.43,.67,'soot','stripe')
                with p.local(at((10.71,-16.14,3.46),(-13,15,11))):
                    p.box(O,(5.31,2.81,7.43),'webbing',.46,rim='rust2')
                    handle(p,(0,-1.66,-.11),4.71,6.67,'iron')
                    p.box((0,-1.91,.71),(3.67,1.11,1.61),'stripe',.24)
                    stud(p,0,-1.97,-1.14,.57,'steel')
                lead(p,[(5.86,-17.66,-2.43),(11.34,-20.76,-7.06),(16.11,-17.37,-1.16),
                    (17.47,-12.04,6.81),(15.13,-3.11,14.63),(10.61,5.01,13.81)],
                    1.11,'rubber','guard',13)
    # A crescent of exposed tissue below a split pocket. The torn halves and
    # pressure buckles keep their position as the abdomen expands forward.
    with p.local(T((0,cy(25),25)),'Chest'):
        for s in (-1,1):
            with p.local(S(s,1,1)):
                for j in range(3):
                    strip(p,[(1.67,-11.06,4.61-2.67*j),(7.71,-12.67,5.41-2.47*j),
                            (13.46,-7.67,8.41-j*2.43),(15.41,-4.21,10.64-2.37*j)],
                          (.81,.86),'coat2' if j%2 else 'coat3',Z,root=.4)
                if s<0:
                    with p.local(at((7.43,-10.71,-.74),(1.,-8.,27.))):
                        p.box((0,.31,0),(9.41,3.14,8.23),'coat3',1.11,rim='coat2')
                        p.box((0,-1.27,1.71),(9.61,1.77,4.67),'coat',.74,rim='stripe')
                        for i in (-1,1):
                            stud(p,i*2.71,-2.37,.74,.51,'guard')
                else:
                    burden(p,[(1.81,-10.76,-1.74),(5.33,-12.47,4.13),(13.11,-9.74,.31),
                      (15.11,-5.73,6.41)],2.26,'moss','blister',Z)
                    for j in range(6):
                        node(p,(3.61+1.37*j,-10.87+j*.73,-.13+.67*j),1.41+.57*sin(j*1.74),
                             j in (2,5),'moss','skin')
                    for j in range(3):
                        fray(p,(5.04+3.31*j,-11.67+j*1.31,.61+j*.74),1.44,
                             5.61-j*.77,'coat' if j else 'coat3',8-j*9)
    with p.local(T((0,cy(16),16)),'Spine'):
        p.loft([(-3.11,13.74,10.37),(-2.34,14.01,10.97),(-1.67,14.04,11.03),
                (1.74,14.04,11.03),(2.43,14.01,10.86),(2.86,13.63,10.37)],
                'guard',31,.89,bands=['iron','stripe','soot','stripe','guard'])
        with p.local(at((.41,-11.14,.17),(0,9,0))):
            p.box(O,(7.41,3.47,6.71),'rubber',.67,rim='iron')
            handle(p,(0,-1.96,.04),6.11,4.87,'guard')
            p.box((.34,-2.17,-.21),(4.01,.74,1.13),'stripe',.16)


def carrier_shoulder(c,s,k):
    """Two sides of the same coat at different stages of rupture."""
    p=c.p;w=c.b.bulk;m='Mantle'+k
    p.section('08 · 防化衣破口'+k,m)
    with p.local(T(c.sk.pos(m))@S(s*w,w,w)):
        for j in range(5):
            with p.local(R('Z',j*31-13)):
                burden(p,[(1.33,-5.71,-8.74),(3.04,-12.03,-2.71),(2.37,-11.01,7.63),
                       (-2.14,-6.74,10.67),(-5.67,-3.41,8.03)],2.67,'moss','vein',X)
        if s<0:
            p.loft([(-6.81,8.97,11.47,2.06,-1.76),(-5.41,9.03,11.61,2.06,-2.13),
                    (-3.87,9.47,11.91,1.61,-2.11),(.74,10.01,11.96,1.46,-2.31),
                    (6.21,9.41,9.61,.31,-2.04),(9.11,7.14,7.41,-1.21,-1.47),
                    (10.33,4.67,5.01,-1.71,-1.43)],'coat',24,.79,
                  bands=['guard','stripe','coat','coat','coat2','coat'],morph=eroded(.87))
            for j in range(9):
                with p.local(R('Z',j*22-21)):
                    fray(p,(2.11,-13.01+j*.31,-5.41+.74*cos(j*2.31)),2.14,
                          5.31+3.41*cos(j*1.97),'coat' if j%2 else 'coat2',-9+j*1.43)
            with p.local(at((5.43,-12.76,2.11),(-7,11,35))):
                p.box((0,.44,0),(10.64,3.64,10.47),'soot',1.11,(0,45,0),'stripe')
                p.box((0,-1.34,0),(8.37,.77,8.37),'yellow',.71,(0,45,0),'guard')
                for j in range(3):
                    with p.local(R('Y',120*j+17)):
                        p.prism([(-1.11,1.34),(-1.61,3.41),(1.37,3.41),(.94,1.34)],-1.83,.36,'soot',.07)
                p.orb((0,-1.97,0),(.77,.34,.77),'soot',12,7)
        else:
            # Cloth is built only across the inside of the shoulder, leaving
            # the outside of the replacement joint entirely uncovered.
            with p.local(at((-3.71,-.31,4.61),(16,-27,0))):
                p.loft([(-6.31,6.71,10.14),(-3.74,7.41,11.17),(1.41,7.01,10.91),
                   (4.71,6.87,9.17),(7.11,4.61,5.77)],'coat',21,.83,
                   bands=['coat3','coat2','coat','stripe'],morph=eroded(1.04))
                for j in range(3):
                    fray(p,(-3.41+2.71*j,-10.81+j*.21,-1.11+j),2.11,8.13+j*1.47,
                         'coat2' if j else 'coat',11-j*17)
            for j in range(9):
                a=j*.581
                node(p,(4.26+4.91*cos(a),-2.21+7.36*sin(a),3.41+2.41*sin(2.97*a)),
                     3.71+1.21*cos(j*2.71),j in [2,6],'moss','blister' if j%2 else 'skin')
            for j in range(4):
                h=3.74*j
                pts=[(2.31,2.41-j*2.36,3.06),(9.04+h*.37,7.31-j*3.51,11.41+h*.61),
                     (18.71+h*.41,6.36-j*3.61,9.67+h),(16.41-j*.41,3.04-j*4.01,3.71+h*1.91)]
                arc(p,pts,1.97-j*.18,'moss' if j%2 else 'blister')
                arc(p,[V(a)-Y*(1.36-i*.37) for i,a in enumerate(pts)],.41,'spore',n=7)
                node(p,(6.37+j*1.61,-2.41-j*2.03,8.11+j*1.74),1.14,not j%2,'blister','skin')


def carrier_gear(c,s,k):
    p=c.p;b=c.b;sk=c.sk;w=b.bulk
    upper='UpperArm'+k;fore='LowerArm'+k;hand='Hand'+k
    p.section('06 · 溶解的防护套'+k,upper)
    with p.local(axis(sk.pos(fore),sk.pos(upper))@S(s*w,w,sk.j[upper].size/32)):
        cuff(p,12.61,8.23,9.17,5.06,'guard','stripe',False)
        with p.local(R('Z',37)):
            p.box((0,-9.47,12.34),(7.13,3.01,6.47),'rubber',.71,rim='iron')
            for i in range(3):
                p.box((.14,-10.94,11.01+i*1.46),(4.61,.67,.76),'warm' if i else 'stripe',.11)
        for j in range(4):
            with p.local(R('Z',j*37-9)):
                burden(p,[(1.14,-6.31,4.67),(.71,-9.91,16.81),(3.01,-11.37,21.77),
                     (5.74,-6.61,28.14)],2.26,'skin' if j in (0,3) else 'moss','blister',X)
                if s<0:fray(p,(1.71,-9.73,20.14+j*.61),2.67,7.31-j*1.01,'coat',13-j*8)
                else:node(p,(.91,-9.07,19.44+j*1.34),2.07,j==0,'moss','brow')
        lead(p,[(6.84,-6.53,11.33),(11.61,-9.81,12.17),(12.34,-7.41,19.66),
                (8.74,-3.46,22.11)],.69,'guard','rubber',8)
    p.section('06 · 孢囊与吸盘'+k,fore)
    with p.local(axis(sk.pos(hand),sk.pos(fore))@S(s*b.hands,b.hands,sk.j[fore].size/30)):
        for j in range(5):
            with p.local(R('Z',j*56-31)):
                pts=[(2.41,-4.67,2.06),(-.13,-9.41,11.04),(-2.04,-9.86,16.47),
                     (1.71,-7.46,21.41),(2.11,-5.41,26.47)]
                burden(p,pts,1.37+.64*cos(j*2.47),'moss' if j%3 else 'skin','spore',X)
                if (j%2==0)==(s<0):
                    for i in range(4):
                        node(p,(-.41+.61*sin(i),-7.37-1.37*sin(i*.86),7.73+3.54*i),
                             1.17+.37*i,(i+j)%5==1,'moss','blister')
        cuff(p,22.74,7.76,7.47,3.77,'rubber','guard',False)
        # One sleeve has burst lengthwise. A second hook curves away from
        # the back of the elbow, leaving the fingers and projectile path free.
        with p.local(R('Z',83)):
            if s<0:
                valve(p,(0,-7.71,22.31),-Y,2.36,True,'guard')
            for j in range(2 if s>0 else 1):
                pts=[(.71,-5.81,13.21+j*6.04),(.03,-9.67,11.36+j*3.14),
                   (1.61,-16.36,12.37+j*7.33),(4.73,-15.23,17.61+j*9.04),
                   (6.47,-9.33,17.11+j*8.46)]
                arc(p,pts,1.64-j*.33,'moss')
                arc(p,[V(v)-Y*(.93-.21*i) for i,v in enumerate(pts)],.44,'spore',8)
                for i,a in enumerate(spline(pts,8)[1:5]):
                    node(p,a-Y*1.11,.61,not i%3,'moss','blister')
    with p.local(sk.rest(hand)@S(b.hands,b.hands,s*b.hands),hand):
        for i in range(4):
            x=3.27-i*2.17
            burden(p,[(x*.34,.41,.61),(x*.77,4.31,3.67),(x,7.37,3.04),
                   (x,10.04,.21)],.89,'moss','spore',X)
            node(p,(x,7.61,2.34),.91,i==2,'moss','blister')


def reservoir(p,s):
    """A soft sack behind a dented cylindrical cage. Openings at the sides
    show the contents without any renderer-specific transparency settings."""
    p.box((0,-6.16,.13),(14.47,7.61,34.33),'guard',1.66,rim='case')
    p.loft([(-19.73,3.14,3.14),(-18.61,5.81,5.84),(-15.41,6.51,6.74),
           (12.73,6.51,6.71),(16.61,6.34,6.61),(19.37,4.67,4.71),
           (19.94,3.04,3.04)],'moss',25,.97,
           bands=['soot','coat','moss','coat2','stripe','rust2'])
    for j in range(6):
        with p.local(R('Z',j*60+17)):
            p.box((0,6.66,.26),(1.41,1.66,30.67),'guard',.46,rim='iron')
            for i in range(3):
                stud(p,0,7.54,-9.71+i*9.63,.43,'iron')
            with p.local(R('Z',30)):
                if j in (0,1,2,5):
                    p.box((0,6.11,.04),(4.11,1.17,21.67),'blister',.54,rim='guard')
                    for i in range(7):
                        height=-8.61+2.97*i
                        p.box((0,6.81,height),(2.73,.63,1.87),
                            'spore' if i>3+(1 if s<0 else -1) else 'warm',.26)
    for j,d in enumerate([-16.67,-12.61,11.67,15.14]):
        p.tube((0,0,d-1.64),(0,0,d+1.67),7.41,'guard' if j in (1,2) else 'coat',23,be=.44,rim='steel')
        ring(p,(0,0,d+.21),7.37,Z,'stripe' if j%3 else 'iron',.31,24)
    p.tube((0,0,18.76),(0,0,23.73),2.87,'case',16,be=.44,rim='brass')
    handle(p,(.11,1.14,21.47),8.47,4.16,'iron')
    for j in range(2):
        ring(p,(0,0,20.41+1.66*j),3.14,Z,'rust2',.31)
    lead(p,[(0,0,22.41),(.31,1.63,31.01),(7.71,1.31,32.21),(11.13,-4.73,27.41),
            (13.41,-12.04,20.71),(11.01,-20.06,12.61)],1.54,'rubber','guard',16)
    with p.local(at((.41,7.14,1.04),(0,0,174))):
        p.box(O,(9.44,3.74,13.04),'guard',.77,rim='iron')
        if s<0:
            with p.local(T((0,-2.01,2.67))):dial(p,1.04,41)
        else:valve(p,(0,-1.81,2.76),-Y,2.87,False,'iron')
        for j in range(3):
            p.box((.11,-2.17,-4.81+j*1.56),(6.41,.74,.94),'stripe' if not j else 'soot',.11)
    if s>0:
        # Colonies gather on one side of the assembly, not both.
        for j in range(7):
            node(p,(6.04+1.71*cos(j),3.11+1.71*sin(j*.76),.61+2.04*j),
                 1.47+1.07*sin(j*1.67),j==2,'moss','blister')


def carrier_back(c):
    p=c.p;w=c.b.bulk
    for s,k in SIDES:
        n='Drape'+k
        p.section('09 · 贮藏罐'+k,n)
        with p.local(T(c.sk.pos(n))@S(s*w,w,w)):
            with p.local(at((-.41,12.61,5.31),(-11,4 if s<0 else 8,0))):
                reservoir(p,s)
            strap(p,[(8.31,11.37,-11.34),(9.41,4.37,-13.61),(10.16,-2.74,-11.17),
                     (7.41,-5.41,-5.21)],1.84,.57,'rubber','stripe',Z)
            lead(p,[(1.04,9.46,-9.84),(6.03,15.04,-21.67),(9.71,11.44,-24.71),
                 (13.66,2.71,-17.71),(11.46,-9.06,-12.61)],1.17,'guard','rust2',14)
