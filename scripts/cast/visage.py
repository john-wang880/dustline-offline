"""Sculpted faces. Separate cornea, lips, teeth, mandible and scalp pieces."""
from .tissue import *
import random

def head(c):
    p=c.c;b=c.b;k=c.k;female=c.queen
    raw=c.k in ('wind','choir','vine')
    p.section('10 · 面部', 'Head')
    broad={'wind':.927,'choir':1.114,'vine':1.132,'iron':1.04,'silk':.95,
        'orchid':.97,'matron':.97,'eclipse':1.062}[k]
    with p.local(T(c.sk.pos('Head'))@S(b.skull*broad,b.skull,b.skull)):
        cranium(c)
        if k not in ('iron','matron'):eyes(c)
        if raw or female or k=='eclipse':
            if k not in ('vine','eclipse'):nose(c)
        if female:mouth(c)
        elif k=='vine':spitter(c)
        elif k in ('matron','iron'):mask(c)
        elif k=='eclipse':gag(c)
        else:snarl(c)
        p.section('12 · 发束与头饰','Crown')
        if female:hair(c)
        elif k=='matron':hood(c)
        elif k in ('iron','eclipse'):hardhat(c)
        elif k=='vine':mask_hood(c)
        else:scalp(c)
def cranium(c):
    p=c.c;female=c.queen;k=c.k
    # Smooth oval profile with locally depressed eye sockets, skull sutures,
    # zygomatic arches, temporal planes and a tapered mandibular line.
    tables=[
      (.12,2.53,2.61,-3.56),(.72,3.63,3.87,-3.12),(1.64,4.68,5.37,-2.68),
      (2.19,5.11,6.03,-2.31),(3.64,5.94,7.18,-1.51),(5.03,6.43,8.21,-.47),
      (6.74,6.91,8.83,.23),(8.19,7.28,9.24,.75),(9.97,7.71,9.52,.94),
      (11.19,7.92,9.83,1.31),(12.02,7.85,9.8,1.3),(13.41,7.96,10.2,1.1),
      (14.22,8.22,10.36,1.15),(15.66,8.47,10.44,1.28),
      (17.67,8.54,10.41,1.61),(19.26,8.31,9.72,1.72),(20.71,7.51,8.59,1.93),
      (22.14,6.12,7.14,2.07),(23.24,4.16,5.81,2.17),(24.03,1.7,2.9,2.37),(24.23,.66,1.01,2.51)]
    rows=[]
    wide=1 if not female else .917
    for i in range(len(tables)-1):
        a,b=tables[i],tables[i+1]
        for j in range(3):
            t=j/3
            z,w,r,y=[mix(v,h,t) for v,h in zip(a,b)]
            if female:
                w*=.82+.18*ease((z-1.7)/6.72)
                y-=.4*ease(1-z/6.42)
            aspect=(1 if z<11 else 1+.31*ease((z-11)/7)) if k=='vine' else 1
            if not female and z<9:
                y+=mix(4.1 if k!='choir' else 5.76,.12,ease((z-4)/5))
                w*=mix(.81,1,ease(z/7))
            rows.append((z,w*wide*aspect,r*aspect,0,y,.82 if z<16 else .98))
    def form(v,i,a):
        z=v.z;x=abs(v.x);forward=max(0,-sin(a))
        def g(x0,z0,xr,zr):
            return exp(-((x-x0)/xr)**2-((z-z0)/zr)**2)
        v.y+=(1.01*g(3.46,11.94,1.91,1.52)
            -.81*g(4.85,9.47,2.07,1.44)
            -.67*g(2.26,13.74,2.8,.9)
            +(1.26 if not female else .57)*g(5.14,6.92,1.85,1.81)
            -1.03*g(.21,7.27,2.1,1.06)
            -1.11*g(0,4.97,3.62,1.57)
            -.91*g(0,2.01,2.81,1.43))*forward
        if k in ('wind','choir','vine'):
            v.y-=(.53*g(1.14,10.12,1.36,2.92)+.71*g(5.3,13.61,3.14,.89))*forward
            wrinkle(v,i,a,z,.14)
        return v
    p.loft(rows,'skin',68,.91,morph=form,
          weights=[blend('Head','Jaw',1-ease((v[0]-3.4)/3.71)) for v in rows])
    for s in (-1,1):
        with p.local(S(s,1,1)):
            # Pinna, concha, helix and earlobe.
            with p.local(at((7.19,.23,9.54),(0,17,34))):
                p.orb((0,0,.14),(1.55,1.04,2.74),'skin',18,11,power=.83)
                p.orb((.28,-.57,.37),(1.11,.73,1.93),'flesh',16,9)
                p.orb((.23,-1.14,.21),(.48,.28,.91),'spot',14,9)
                strip(p,[(.01,-1.11,-1.42),(2.24,-1.37,.61),(1.13,-1.19,2.87),
                          (-.53,-.74,2.16)],.35,'brow')
                p.orb((0,-.36,-1.84),(.93,.8,1.12),'skin',14,8)
                if female and (s<0 or k=='orchid'):
                    ring(p,(.27,-.59,-2.71),.86,mat='brass',wire=.141)
                    if k=='orchid':p.orb((.27,-.6,-4.67),(.43,.4,1.18),'rose',12,8)
            if not female:
                tendon(p,[(5.81,-5.45,7.43),(7.43,-5.84,10.61),(7.46,-1.91,13.3)],
                       (1.53,1.07),'brow',Z)
                tendon(p,[(1.9,-10.43,9.13),(4.72,-8.22,8.46),(8.17,-6.19,9.91)],
                       (1.07,.92),'brow',Z)
                for i in range(3):
                    strip(p,[(3.07,-9.72+i*.29,9.11-i*.54),(5.24,-9.08+i*.32,9.09-i*.64),
                          (7.44,-6.56,10.4-i*.78)],.16 if i>0 else .24,'spot',Z)
    if k=='wind':
        scar(p,(-4.9,-8.47,18.1),(-1.06,-10.31,13.6),.23,'marrow',True)
        scar(p,(2.74,-9.21,16.73),(6.51,-6.37,19.17),.16,'scar')
    if k=='choir':
        for i in range(3):
            scar(p,(-6.37,-7.87,14.71+i*.71),(4.6,-8.33,15.96+i*.73),.18,'marrow')
    if k=='silk':scar(p,(2.43,-8.67,10.01),(5.52,-7.36,5.72),.183,'stain',True)
def eyes(c):
    p=c.c;female=c.queen
    for s in (-1,1):
        with p.local(S(s,1,1)):
            scale=S(.831,.858,.682) if female else S(.969,.942,.91)
            with p.local(at((3.27,-8.19 if female else -8.96,11.94),
                            (-6,-5 if female else -14,11))@scale):
                p.orb((0,.52,.11),(2.53,1.23,1.82),'flesh' if female else 'spot',22,12)
                p.orb((0,-.04,0),(2.16,1.21,1.22),'ink' if female else 'vein',24,12)
                p.orb((0,-.38,.0),(1.86,1.08,.91 if female else 1.04),'eye' if female else 'wrap',24,12)
                p.orb((-.11,-1.27,.05),(.774,.38,.861),'cavity',20,10)
                p.orb((-.11,-1.54,.03),(.582,.23,.69),'glow',18,10)
                p.orb((-.11,-1.72,.07),(.22,.14,.43),'cavity' if female else 'heart',16,8)
                p.orb((-.37,-1.81,.27),(.18,.083,.197),'light',10,7)
                upper=[(-2.26,-.53,-.22),(-1.14,-1.41,1.09),(.31,-1.56,1.18),(1.89,-.92,.47),(2.32,-.26,-.18)]
                lower=[(-2.23,-.49,-.26),(-.99,-1.33,-.96),(.63,-1.44,-1.08),(1.43,-1.06,-.63),(2.14,-.61,-.03)]
                strip(p,upper,.37 if female else .61,'brow',Z,steps=14)
                strip(p,lower,.31 if female else .5,'brow',Z,steps=14)
                if female:
                    strip(p,[(-2.01,-.68,-.3),(-1.61,-1.52,.68),(.91,-1.76,1.09),
                         (2.1,-.91,.21),(2.63,-.57,.39)],.188,'ink',Z,steps=16)
                    strip(p,[(-2.71,-.98,1.56),(-.69,-1.47,2.36),
                         (.84,-1.6,2.96),(2.87,-.39,2.03)],(.26,.16),'hair',Z)
                    strip(p,[(-1.46,-1.07,-.54),(-.53,-1.43,-1.11),
                        (1.51,-1.34,-.67),(2.08,-1.13,.21)],.119,'ink')
                else:
                    tendon(p,[(-3.1,-.21,.88),(-1.73,-1.72,1.24),
                           (1.19,-1.34,2.14),(3.61,1.17,1.49)],(1.02,1.21),'brow',Z)
                    for j in range(2):
                        strip(p,[(-2,-.46,-.61-j*.43),(-.71,-1.27,-1.94-j*.45),
                            (1.31,-.45,-1.27-j*.64),(2.97,1,-.74-j*.74)],.164,'vein')
                    for j in range(3):
                        p.orb((1.61+j*.5,-.37+j*.18,2.14+j*.47),(.26,.23,.41),'spot',9,7)
            if not female and c.k not in ('vine','eclipse'):
                strip(p,[(.61,-10.7,12.03),(.47,-10.87,14.61),(.77,-9.91,16.71)],.44,'brow')
                strip(p,[(1.41,-9.91,16.64),(2.39,-9.51,18.91),(5.23,-6.64,21.77)],.131,'flesh')
def nose(c):
    p=c.c;f=c.queen
    with p.local(S(.84 if f else 1.044,.983 if f else 1.119,1)):
        p.loft([(7.48,.41,.81,0,-9.28),(7.86,1.16,1.39,0,-9.84),
               (8.21,1.21,1.81,0,-10.04),(8.73,1.08,1.79,0,-9.85),(9.37,.93,1.69,0,-9.47),
               (10.61,.76,1.66,0,-8.96),(12.41,.91,1.46,0,-8.68),
               (14.41,1.04,1.61,0,-8.32)],'skin' if f else 'brow',20,.9)
        for s in (-1,1):
            with p.local(S(s,1,1)):
                p.orb((1.19,-9.54,8.14),(.78,1.18,.71),'skin' if f else 'flesh',14,9)
                p.orb((.97,-10.64,7.93),(.49,.3,.26),'spot' if f else 'throat',14,8,angles=(27,-9,0))
                if f:strip(p,[(.56,-9.39,7.51),(.49,-9.24,6.71),(.64,-9.52,5.95)],.13,'skin')
                else:strip(p,[(1.19,-10.54,8.31),(2.37,-10.53,8.03),(3.93,-10.31,6.51)],.42,'brow')
def mouth(c):
    p=c.c
    m='rose' if c.k=='orchid' else 'lip'
    p.orb((0,-9.42,5.41),(2.62,.46,.47),'throat',20,9)
    for s in (-1,1):
        with p.local(S(s,1,1)):
            strip(p,[(0,-9.99,5.72),(.67,-10.19,5.84),(1.27,-9.99,5.69),
                      (2.11,-9.61,5.48),(2.86,-8.91,5.46)],(.28,.34),m,Z,root=.84,steps=12)
            strip(p,[(0,-9.86,5.12),(.93,-10.12,5.11),(2.03,-9.44,5.21),
                      (2.72,-8.99,5.41)],(.29,.36),m,Z,root=.94)
            strip(p,[(0,-9.99,5.431),(1.47,-9.92,5.37),(2.81,-9.08,5.41)],.069,'throat')
    p.section('11 · 下颌','Jaw')
    strip(p,[(-2.14,-8.62,3.86),(0,-9.84,3.2),(2.14,-8.63,3.88)],.134,'brow')
    p.orb((0,-7.67,2.33),(2.27,1.33,1.33),'skin',18,11)

def tooth(p,c,r,l,angles,fang=False):
    with p.local(at(c,angles)@S(r,r,l)):
        p.loft([(-.2,.63,.62),(0,1.,.82),(.22,.94,.71),(.61,.71,.53,.05,-.21),
          (.91,.18 if fang else .66,.29,.1,-.18),(1,.034 if fang else .53,.18,.11,-.09)],
              'ivory' if fang else 'enamel',10,.67,bands=['nail','enamel',None,None,None])
def snarl(c):
    p=c.c;k=c.k
    giant=k=='choir'
    # Resting lip gap increases with the jaw pose. A tapered inner sheet
    # remains attached to the upper and lower jaws during the shout.
    width=6.21 if giant else 4.96
    top=8.16 if giant else 7.04
    lower=.74 if giant else 1.87
    p.orb((0,-6.11,6.61),(width+1.16,4.21,3.36),'brow',26,13,power=.89)
    p.orb((0,-9.06,top-.71),(width,2.73,1.7),'gum',30,11,power=.86)
    rings=[];weights=[]
    for j in range(12):
        u=j/11;z=mix(lower-.47,top-1.1,u)
        w=(width+.29)*(.93+.08*sin(pi*u))
        v=-6.97-1.37*u
        rings.append([(cos(t)*w,v+sq(sin(t),.81)*(3.09-.65*sin(pi*u)),z) for t in (tau*i/32 for i in range(32))])
        weights.append(blend('Jaw','Head',ease(u)))
    # Sides stretch with the mandible.
    p.grid(rings,'cavity',weights=weights)
    for s in (-1,1):
        with p.local(S(s,1,1)):
            crease=[(.23,-11.43,top+.38),(2.86,-11.19,top+.36),
                  (width,-9.96,top-.47),(width+.85,-7.42,top-1.81)]
            strip(p,crease,(.62,.78),'flesh',Z,root=.9)
            strip(p,[(.84,-11.41,top+.93),(2.93,-10.61,top+1.36),
                    (width,-8.84,top+.67),(width+1.73,-5.77,top+2.57)],(.52,1.06),'skin',Z)
            for i in range(6):
                a=(i+.5)*1.44/6
                x=sin(a)*(width-.22);y=-8.63-3*cos(a)
                f=i==2 or (i==4 and giant)
                ln=(2.13 if i==1 else 1.83) if not f else 3.37
                tooth(p,(x,y,top-.24-.96*a),.81 if f else .72-.21*a,ln,
                          (172+i*2.51,-9+6.4*i,s*2+degrees(a)*.36),f)
            for i in range(3):
                p.path([(width+1.48+i*.22,-5.27-i*.56,7.71),
                        (width+1.43,-6.46-i*.86,4.16),(width-.93,-8.33-i*1.06,1.51)],
                     [.51,.31,.34] if i<2 else [.21,.13,.16],'marrow',9,
                     weights=['Head',blend('Head','Jaw',.49),'Jaw'])
    p.section('11 · 下颌','Jaw')
    p.orb((0,-6.66,lower-.78),(width+.43,5.04,2.24),'brow',26,13,power=.71)
    p.orb((0,-8.6,lower+.11),(width,3.09,1.17),'gum',26,12,power=.91)
    p.orb((0,-8.31,lower+.91),(width*.56,2.56,1.14),'marrow',22,10)
    for s in (-1,1):
        with p.local(S(s,1,1)):
            tendon(p,[(7.61,.27,8.62),(6.91,-2.26,1.64),
                   (6.4,-6.74,lower-.49),(2.07,-11.63,lower-1.39)],(1.84,1.63),'skin',Z)
            strip(p,[(0,-11.61,lower-.72),(3.36,-11.7,lower-.84),
                   (width,-9.84,lower+.08),(width+1.31,-6.4,lower+1.36)],(.64,.68),'flesh',Z,root=.9)
            for i in range(6):
                a=(i+.39)*1.43/6
                tooth(p,(sin(a)*(width-.41),-8.39-3.35*cos(a),lower+.21+.21*a),
                   .684-i*.031,2.19 if i==3 else 1.51+sin(i*1.11+s*.6)*.38,
                   (-6-i*.41,-5+2*i,11*i),i==3)
            scar(p,(6.16,-6.14,2.38),(4.83,-9.64,lower-1.41),.18,'flesh')
    if giant:
        for i in (-1,1):
            studline(p,(i*5.61,-10.9,lower+.26),(i*3.21,-11.51,lower-1.49),3,.35)
        for i in range(3):
            strip(p,[(-5,-7,-1.01-i),(0,-12.72,-3.18-i),(5,-7,-1.01-i)],.56,'brow')
def scalp(c):
    p=c.c
    if c.k=='wind':
        # Scalp ridges, healed lesions and a few suture knots.
        for i in range(5):
            x=-4.38+i*1.31
            strip(p,[(x-2.41,-5.31,18.32),(x-1.47,-6.7,22.01),
                   (x,1.43,24.32),(x+.87,7.66,21.89)],.19 if not i%2 else .11,
                    'brow' if i%2 else 'flesh',X,.071,.11,n=7)
        for i in range(4):
            p.orb((-3.67+i*.56,-4.5-.21*i,21.86-.21*i),(.33,.27,.29),'spot',10,7)
    else:
        for i in range(7):
            a=-7.08+1.97*i
            p.orb((4.27,2.93+a,20.03+.66*sin(i)),
                 (1.08+(i%2)*.49,1.92,2.07),'flesh' if i%2 else 'brow',14,8)
        with p.local(at((-5.72,-2.02,18.21),(19,-34,8))):
            p.orb(O,(3.13,5.24,2.64),'case',18,9,power=.71)
            for i in (-1,1):ring(p,(0,i*3,0),2.74,mat='iron',wire=.29)
    if c.k in ('wind','choir'):
        for s in (-1,1):
            with p.local(S(s,1,1)):
                strip(p,[(7.03,-3.34,15.41),(8.46,.67,18.31),
                       (7.46,4.76,19.41),(2.94,10.81,18.31)],.21,'vein')
                scar(p,(6.69,-5.47,15.47),(6.89,-4.68,17.72),.19,'marrow')
def hair(c):
    p=c.c;k=c.k;long=k=='orchid'
    rng=random.Random(119 if long else 17)
    p.orb((0,2.11,16.6),(9.47,10.67,8.97),'hair',36,18)
    p.orb((0,6.93,12.26),(8.43,5.46,9.24),'hair',26,14)
    for j in range(26):
        theta=j/26*tau
        x=cos(theta);y=sin(theta)
        offset=rng.uniform(-1.27,1.27)
        if y<-.48:continue
        tip=2.83+offset if not long else -12.71+offset+5.18*sin(j*.93)
        pts=[(2*x+.87,y+3.67,25.23),(9.27*x,2.43+12.73*y,24.01),
            (11.42*x,2.74+11.48*y,13.27),(10.11*x,1.81+13.51*y,6.22),
            (10.14*x+offset,offset+3.44+11.41*y,tip)]
        if long:
            pts[-1]=(11.74*x+offset,4.31+13.41*y,tip)
            pts.append((15.91*x+offset,6.47+17.71*y,tip-11.36))
        u=V((-y,x,0))
        strip(p,pts,(2.66,1.22),'hair',u,.03,.39,steps=16)
        for i in (-1,1):
            roots=[V(q)+V((x,y,0))*(.61+.58*sin(pi*l/(len(pts)-1)))+u*i*.54 for l,q in enumerate(pts)]
            strip(p,roots,(.27,.09),'silk',u,.01,.33,n=6,steps=13)
    # Waves swept from a side part across the temple.
    for s in (-1,1):
        for i in range(6):
            x=-3.33 if not long else .93
            length=.94*i+2.1*(s<0)
            pts=[(x,1.84+i*.53,24.63-i*.16),(x+s*1.84,-8.54,24.22),
                (s*(5.73+i*.47),-10.61,20.09+i*.27),
                (s*(8.64+.26*i),-8.7+i*.84,13.06+i*.36),
                (s*(7.23+.44*i),-6.87+i*.59,8.51-length)]
            if not long and s==1:
                pts[1]=(x+2.87,-9.39,23.46)
                pts[2]=(2.33+i*.51,-11.81,17.12+i*.52)
                pts[3]=(6.87+i*.55,-9.31,14.08+i*.41)
                pts[4]=(6.23+.65*i,-8.01+i*.51,10.37-length)
            if long:
                pts+=[(s*8.81,-9.67-i*.27,-5-i*1.56),(s*12.72,-10.98+i*.64,-13-i*1.46)]
            strip(p,pts,(2.9-i*.17,1.19),'hair',X,.02,.71,steps=17)
            strip(p,[V(v)-Y*(.61+sin(t*.68)*.45)+X*.34 for t,v in enumerate(pts)],
                  (.29,.17),'silk',X,.02,.51,n=7,steps=16)
    if long:
        with p.local(at((9.95,-2.07,16.26),(3,7,38))):
            for j in range(4):
                with p.local(R('Y',j*53)):
                    p.orb((1.44,-.48,0),(2.51,.73,1.44),'rose',14,8,angles=(0,19,0))
            stud(p,0,-1.41,0,.86,'brass')

def spitter(c):
    p=c.c
    m='skin'
    # Surviving rings of a pressure hood surround a flexible, opening valve.
    with p.local(at((0,-7.37,6.48),(-14,0,0))):
        p.orb((0,-.61,0),(6.67,5.13,4.21),'flesh',24,14)
        for j in range(3):
            ring(p,(0,-3.27-j*.8,.14),4.07-.51*j,mat='brow' if j<2 else 'marrow',wire=.912-.12*j)
        p.orb((0,-5.31,0),(3.27,.88,2.97),'cavity',20,10)
        p.orb((0,-5.91,0),(1.88,.46,1.93),'glow',16,8)
        for j in range(16):
            with p.local(R('Y',j*22.5),'Head' if j<5 or j>11 else 'Jaw'):
                arc(p,[(0,-4.73,3.31),(.17,-6.08,3.03),(.36,-6.72,2.64),
                      (.63,-7.51,2 if j%2 else 1.37)],.61,'enamel',n=9)
        ring(p,(0,-1.92,.14),5.52,mat='iron',wire=.42,n=28)
        for j in range(6):
            with p.local(R('Y',60*j)):
                p.orb((0,-2.1,5.64),(.63,.77,.81),'rust',12,7)
    for s in (-1,1):
        with p.local(S(s,1,1)):
            p.orb((6.03,-4.03,3.46),(3.06,5.74,4.03),'brow',20,11)
            for j in range(3):
                p.orb((7.1-j*.81,-7.66-j*1.01,4.37-j*1.17),(1.34,1.17,1.47),
                       'spot' if j%2 else 'marrow',14,9)
    p.section('11 · 下颌','Jaw')
    p.orb((0,-5.11,1.43),(6.18,5.61,3.33),'brow',24,12,power=.82)
    for j in range(3):
        p.orb((j*2.47-2.54,-9.19,-.54),(1.83,1.53,1.74),'flesh',14,9)
def mask(c):
    p=c.c;iron=c.k=='iron'
    p.orb((0,-4,10.74),(9.31,8.21,10.33),'tar',26,13,power=.81)
    if iron:
        with p.local(at((0,-6.31,10.44),(6,0,0))):
            p.prism([(-9.31,9.79),(9.31,9.79),(10.37,-.29),(7.17,-6.74),
                      (3.21,-9.27),(-3.31,-9.27),(-7.07,-6.74),(-10.33,-.29)],-4.6,5.21,'plate',.83,'iron')
            p.prism([(-10.,10.79),(9.93,10.79),(10.28,6.07),(2.01,4.1),(-8.93,4.61)],-6.41,3.27,'case',.57,'plate2')
            p.box((0,-7.53,2.2),(16.81,2.48,6.04),'case',.62,rim='iron')
            p.box((0,-8.66,2.31),(15.04,1.03,4.12),'void',.31)
            for i in range(4):p.box((0,-9.18,1.08+i*.8),(13.81-.47*(i%2),.19,.41),'glow',.08)
            for i in (-1,1):
                p.box((6.72*i,-9.27,2.36),(.71,.57,4.07),'iron',.11)
                for j in range(3):
                    p.box((i*(3.57-.39*j),-7.35,-1.09-j*1.71),(4.66-.43*j,1.12,.87),
                           'void',.21,(0,-8*i,0))
                studline(p,(i*8.91,-7.91,6.86),(i*5.51,-7.91,7.73),3)
                with p.local(S(i,1,1)):
                    valve(p,(8.21,-5.4,1.44),(.91,-.22,0),2.69)
            chevron(p,(0,-8.18,8.29),2.74,'stripe')
    else:
        with p.local(at((0,-9.71,11.51),(-6,0,0))):
            for s in (-1,1):
                with p.local(S(s,1,1)@at((4.21,-.1,.61),(0,-15.31,18.1))):
                    p.orb((0,.51,0),(4.92,3.73,4.52),'case',20,12)
                    for i,m in enumerate(('iron','belt','iron')):
                        ring(p,(0,-2.16-i*.39,0),3.42-i*.19,mat=m,wire=.38,n=28)
                    p.orb((0,-2.83,0),(2.84,.97,2.84),'visor',24,12)
                    ring(p,(0,-3.48,0),1.92,mat='warm',wire=.142)
                    p.orb((-.45,-3.71,.02),(1.04,.28,.39),'glow',16,10)
                    p.orb((-.57,-3.99,.07),(.31,.11,.24),'heart',12,7)
            p.loft([(-12.04,2.27,2.61,0,-.51),(-9.93,5.51,5.31),
               (-6.41,6.44,5.77),(-3.36,5.46,5.17),(.71,1.83,2.87),
               (2.41,1.26,1.07)],'tar',20,.81,bands=['iron','ink','ink','case','iron'])
            valve(p,(-.26,-4.07,-6.24),(0,-1,-.18),3.11)
            valve(p,(5.34,-1.91,-5.94),(.61,-.8,-.26),3.19,color='rust')
            for j in range(5):stud(p,-6.27+.29*j,-2.19-j*.51,-5.81+j*.47,.31,'iron')
    p.section('11 · 下颌护片','Jaw')
    p.box((0,-10.71,1.26),(8.88,4.41,4.29),'case',.638,(-11,0,0),'iron')
    for s in (-1,1):
        with p.local(S(s,1,1)):
            if iron:valve(p,(6.26,-7.21,2.41),(.69,-.61,-.04),2.69)
def gag(c):
    p=c.c
    p.orb((0,-6.44,5.47),(8.02,5.32,5.16),'marrow',24,13,power=.76)
    p.orb((0,-8.43,5.74),(6.81,5.51,3.04),'cavity',24,12,power=.74)
    for s in (-1,1):
        with p.local(S(s,1,1)):
            for i in range(6):
                a=(i+.44)*1.42/6
                x=sin(a)*6.26;y=-8.31-5.31*cos(a)
                tooth(p,(x,y,8.13),.85 if i<4 else .73,2.02 if i!=3 else 3.51,
                   (172,2.16*i,9*i),i==3)
                with p.local(bone='Jaw'):
                    tooth(p,(x-.23,y+.04,3.04),.81,2.81 if i in (1,4) else 1.69,
                        (5,11-i,14*i),i==1)
            p.prism([(5.23,17.06),(9.71,20.11),(10.74,11.54),(6.76,7.31),(3.13,8.34),(6.9,12.34)],
                    -6.51,6.51,'steel',.52,'iron')
            strap(p,[(9.54,-2.41,17.33),(7.91,-7.21,16.13),(3.62,-11.51,15.01),
                      (0,-11.81,14.76)],1.39,.57,'steel','iron',Z)
            studline(p,(3.64,-12.01,15.04),(7.86,-7.67,16.03))
            arc(p,[(6.37,-6.19,6.11),(8.76,-9.17,7.37),
                   (9.33,-14.36,5.14),(8.2,-16.31,2.53)],1.86,'nail')
    p.section('11 · 复合颚','Jaw')
    p.loft([(-3.61,3.26,5.34,0,-5.76),(-1.71,6.74,7.41,0,-5.87),
           (.71,8.32,7.74,0,-5.33),(2.81,8.36,6.71,0,-6.33),
           (3.54,6.61,5.33,0,-7.41)],'plate',16,.71,False,bands=['iron','case','iron','marrow'])
    for j in (-2,-1,0,1,2):p.box((2.31*j,-13.22+.21*j*j,.21),(1.17,1.23,3.74),
                                              'steel',.177,(-7,0,j*8),'iron')
    for s in (-1,1):
        with p.local(S(s,1,1)):
            p.tube((6.71,-7.41,.41),(9.43,-1.23,11.78),2.41,'case',12,be=.42,rim='iron')
            valve(p,(8.42,-2.11,8.3),(.81,-.37,0),2.17)
            arc(p,[(7.47,-8.12,1.41),(9.74,-11.17,2.4),
                   (10.42,-15.77,5.43),(7.71,-18.34,9.07)],1.7,'enamel')

def hood(c):
    p=c.c
    # Heavy folded canvas. The cutaway stays clear of the circular lenses.
    shells=[]
    for j in range(27):
        t=j/26;z=-4.71+31.33*t
        r=max(.06,min(1,(1.008-t)*4.41))**.49
        margin=1.56-1.42*ease((t-.52)/.39)
        x=12.86*(1.17-.28*t)*r
        y=14.56*(1.08-.11*t)*r
        side=[]
        for i in range(35):
            a=margin+(tau-2*margin)*i/34
            fold=.46*cos(a*8.83+t*3.68)+.32*sin(a*13+3*cos(t*4.21))
            side.append(V((sin(a)*(x+fold),.47-cos(a)*(y+fold),z-.92*abs(sin(a)))))
        shells.append([q for q in side]+[V((q.x*.93,q.y*.95,q.z-.08)) for q in reversed(side)])
    p.grid(shells,'coat',True)
    p.orb((0,-.06,24.48),(4.66,5.67,2.16),'coat',20,10)
    for side in (0,34):
        v=[row[side] for row in shells]
        p.path(v,.61,'coat3',9)
        stitch(p,[a+V((.54*(1 if side else -1),-.46,0)) for a in v],r=.12)
    for s in (-1,1):
        with p.local(S(s,1,1)):
            strap(p,[(13.21,-2,7.83),(11.48,-6.93,10.27),(9.54,-10,14.3),
                  (5.79,-11.22,17.33),(.34,-13.47,17.94)],1.06,.27,'belt','hide',Z)
            stud(p,6.41,-11.89,16.64,.43)
    p.box((0,-13.59,17.54),(4.61,1.91,3.21),'case',.31,(7,0,0),'iron')
    ring(p,(0,-14.47,17.74),.91,mat='rust',wire=.27)
def hardhat(c):
    p=c.c;e=c.k=='eclipse'
    if e:
        # A broken transverse restraint arcs over the skull, leaving the face free.
        p.loft([(12.81,8.27,9.74,0,1.01),(14.77,9.51,10.71,0,1.37),
            (17.61,9.69,10.91,0,1.92),(20.34,8.77,10.42,0,2.06),
            (24.18,5.73,7.41,0,2.96),(25.61,2.18,4.31,0,3.11)],
            'flesh',24,.74,morph=eroded(.83))
        for i in range(4):
            c0=-5.41+i*3.46
            strap(p,[(c0,-9.81,15.8),(c0,-7.01,21.76),(c0*.86,-1.21,25.63),
                (c0*.78,5.71,25.79),(c0*.82,11.34,22.36),(c0,12.41,14.02)],
                   1.09,.61,'case','iron')
            tube_joint(p,(c0,-9.43,18.64),(0,-1,.2),.91,.71)
        for s in (-1,1):
            with p.local(S(s,1,1)):
                tube_joint(p,(9.31,.91,16.47),X,4.36,2.41)
                valve(p,(11.61,-.34,16.37),(.93,-.27,0),2.33,True)
                p.path([(12.66,.84,16.64),(13.24,4.64,16.27),(13.06,9.72,11.76),
                     (9.77,12.69,6.99),(7.31,13.41,-.41)],1.67,'rubber',12,flute=.111,facets=8)
    else:
        p.loft([(10.41,9.23,11.43),(13.72,10.63,12.41),(18.91,10.41,12.76),
           (22.74,8.91,11.06),(25.21,6.26,8.56),(26.09,3.66,5.83)],
           'plate',16,.74,False,['iron','plate3','plate','plate2','iron'])
        for i in (-1,1):
            with p.local(S(i,1,1)):
                p.box((9.16,2.7,15.41),(5.71,8.86,12.81),'case',.87,(0,9,0),'iron')
                valve(p,(10.79,2.21,14.14),X,3.36)
                p.box((7.91,-5.67,20.61),(2.67,5.01,5.78),'plate2',.52,(23,4,-11),'iron')
                p.box((4.21,-1.39,24.27),(1.62,14.46,3.72),'plate3',.41,(5,0,0),'iron')
                for j in range(3):p.box((3.51+j*2.27,-11.6+j*.44,20.11),(.93,1.71,3.35),'stripe',.12,(6,31,14))
def mask_hood(c):
    p=c.c
    p.orb((0,5.74,18.51),(12.33,13.77,9.19),'coat',28,16,power=.82)
    with p.local(at((0,-3.74,12.23),(-18,0,0))@S(1,1,1.14)):
        for i in range(3):ring(p,(0,2.1-i*1.1,0),11.81-i*.28,mat='coat2' if i!=1 else 'stripe',wire=1.71,n=36)
        ring(p,(0,-1.07,0),10.94,mat='tar',wire=.94,n=36)
        for j in range(7):
            with p.local(R('Y',16*j-48)):
                stud(p,0,-2.44,11.57,.36,'iron')
    for s in (-1,1):
        with p.local(S(s,1,1)):
            valve(p,(9.06,-1.61,4.23),(1,-.43,0),2.07)
            p.path([(11.37,-1.1,4.31),(13.81,.31,3.51),(13.61,4.31,2.86),
                 (10.74,8.21,-1.67),(6.41,8.96,-5.17)],1.31,'tar',12,flute=.061)
            strap(p,[(10.84,-7.31,14.41),(11.91,-2.94,17.34),(12.36,4.74,16.72),
                  (10,12.51,14.91),(0,18.13,15.9)],1.61,.31,'mask','pad',Z)
            for j in range(4):
                p.orb((9.33-j*.74,-3.21+j*.91,17.16+j*1.69),
                  (1.94,2.26,2.1),'flesh' if j%2 else 'brow',16,8)
                p.orb((9.74-j*.74,-4.17+j*.91,17.91+j*1.69),(.94,1.09,1.07),'warm' if j%2 else 'spot',14,8)
