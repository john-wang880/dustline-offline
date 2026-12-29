"""Infected cast for the 2016 Ultimate roster. Original wear, faces and costumes.

A hunched runner, chained heavyweight, spitter, two adult human silhouettes,
a barricade carrier, a reaper and its evolved state. Their kit follows the
poses and the blade/launcher switch attaches to a separate forearm socket.
"""
from .tissue import *
from .strain import *
from . import visage
from .weather import pigments,paint
from .tailor import Tailor,pouch
import random

class Brood:
    def __init__(self,r,sk):
        self.r=r;self.role=r;self.k=r.kind;self.sk=sk;self.b=sk.b
        self.c=self.p=Sculpt(r.uid,pigments(r))
        self.slim=self.queen=self.k in ('silk','orchid')
        self.runner=self.k=='wind'
        self.giant=self.k=='choir'
        self.spitter=self.k=='vine'
        self.mother=self.k in ('matron','eclipse')
        self.armoured=self.k in ('iron','eclipse')
        self.bot=False
        self.rng=random.Random(int(r.uid[1:])+134)
    def draw(self):
        self.torso()
        self.pelvis()
        self.neck()
        for s,k in SIDES:
            self.leg(s,k)
            if self.runner and s==1 or self.giant and s<0:self.toes(s,k)
            else:self.boot(s,k)
            self.arm(s,k)
            self.hand(s,k)
            self.shoulder(s,k)
        self.back()
        self.face()
        return self.c
    def boot(self,s,k):
        Tailor.boot(self,s,k)
    def face(self):
        visage.head(self)
    def torso(self):
        b=self.b;p=self.p;k=self.k;w=b.bulk
        # An articulated core with continuous sections at the lumbar and rib joints.
        d=b.hunch/w
        p.section('01 · 躯干','Hips')
        with p.local(T((0,0,b.hip))@S(w,w,b.torso/52)):
            def center(z):return -d*clamp(z/52,0,1.1)**1.67
            def weight(z):
                return blend('Hips','Spine',ease((z-7)/10)) if z<20 else (
                       blend('Spine','Chest',ease((z-20)/12)) if z<34 else
                       blend('Chest','UpperChest',ease((z-34)/12)))
            points=[(-8,7.99,6.56),(-3.5,14.71,10.22),(2.4,15.04,10.81),
              (7.31,14.41,10.17),(13,13.41,9.71),(19.36,13.41,9.81),
              (26.47,14.92,10.37),(32.01,16.41,11.16),(36.04,17.82,12.11),
              (41.81,19.49,12.47),(46.33,19.91,11.45),(49.76,18.91,9.41),(52.43,14.54,8.14),
              (55.4,9.3,7.44),(57.51,6.46,6.19)]
            m='coat' if self.spitter or self.queen else 'coat3' if self.mother else 'cloth' if self.armoured else 'skin'
            rows=[]
            for j in range(len(points)-1):
                for i in range(3):
                    z,a,g=[mix(u,v,i/3) for u,v in zip(points[j],points[j+1])]
                    belly=exp(-((z-18.61)/13.42)**2)
                    ribs=exp(-((z-38.11)/11.91)**2)
                    if self.queen:a*=1-.136*belly;g*=1-.134*belly
                    if self.giant:a*=1+.31*belly;g*=1+.42*belly+.12*ribs
                    if self.runner:a*=1-.087*belly;g*=1-.064*belly
                    if self.mother:g*=1+.21*ribs
                    if self.armoured:a*=1+.1*belly
                    rows.append((z,a,g,0,center(z),.903))
            def morph(v,i,t):
                z=v.z;x=abs(v.x)
                wrinkle(v,i,t,z,.17 if m=='skin' else .66)
                if v.y<center(z):
                    pectoral=exp(-(((x-8.21)/8.2)**2+((z-41.21)/6.23)**2))
                    v.y-=(3.91 if self.queen else 2.46)*pectoral
                    if self.giant:v.y-=2.86*exp(-((z-21.2)/9.3)**2)
                return v
            p.loft(rows,m,46,.91,morph=morph,weights=[weight(v[0]) for v in rows])
            if self.runner or self.giant:self.muscle(center)
            elif self.queen:self.jacket(center)
            elif self.spitter:self.suit(center)
            else:self.harness(center)
    def muscle(self,cy):
        p=self.c
        wide=self.giant
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                with p.local(T((0,cy(41.41),41.41)),'UpperChest'):
                    p.orb((8.41,-10.18,-.06),(9.22,5.21 if not wide else 5.71,6.41),
                        'skin',24,13,power=.78,angles=(-7,-9,5))
                    tendon(p,[(.31,-10.41,6.84),(6.24,-13.41,8.07),(10.04,-11.86,8.16),
                          (17.71,-7.93,11.59)],(.94,1.41),'brow',Z)
                    strip(p,[(.86,-14.12,4.09),(8.34,-15.3,6.61),(13.17,-12.01,4.86),
                         (16.91,-8.31,5.97)],.37,'spot',Z)
                    strip(p,[(3.14,-15.4,1.72),(5.37,-15.97,1.94),(8.10,-15.46,3.71),
                         (11.89,-14.3,4.21)],.19,'vein')
                    if (s==1) != wide:
                        # Torn cloth diagonal across the left shoulder.
                        strap(p,[(15,-1,13.46),(14.74,-8.36,9.87),(13.24,-14.1,6.31),
                            (11.36,-16.73,1.44),(8.14,-16.27,-3.41)],2.36,.49,'belt','wax')
                        handle(p,(12.57,-15.51,3.61),5.19,4.57,'iron',21)
                        for i in range(2):stud(p,11.17-1.24*i,-17.31,1.41-i*2.01,.34,'iron')
                for j in range(5):
                    z=33.41-j*3.95
                    with p.local(T((0,cy(z),z)),'Spine' if j>2 else 'Chest'):
                        mult=1.16 if wide else 1.
                        q=15.84-1.08*j
                        tendon(p,[(2.66,-10.47,-2.06),(8.3*mult,-12.84*mult,-1.84),
                             (q*mult,-9.43*mult,.34),(q*mult+1.91,-.66,4.71)],
                             (1.84,1.42),'skin' if not j%2 else 'brow',Z)
                        if not wide:
                            strip(p,[(4.71,-10.91,-2.91),(12.66-j*.91,-9.97,-2.06),
                                  (q+.01,-6.69,.49),(q+1.01,-1.29,3.13)],.24,'spot',Z)
                        else:
                            strip(p,[(12.81,-12.81,-1.94),(15.74,-11.61,-1.01),
                                   (19.31,-4.73,1.73)],.29,'flesh',Z)
                if not wide:
                    for i in range(3):
                        z=26.16-i*5.34
                        with p.local(T((0,cy(z),z)),'Spine' if i>0 else 'Chest'):
                            p.orb((3.34,-9.21,-.27),(3.91,2.1,3.11),'skin',18,10,power=.87,
                                  angles=(6,6+s*3,0))
                            strip(p,[(.16,-10.21,-2.71),(3.87,-11.41,-2.59),(7.71,-9.21,-2.06)],.21,'brow')
                if s<0:
                    with p.local(T((0,cy(41),41)),'UpperChest'):
                        for j in range(3):
                            scar(p,(3.25+1.17*j,-15.16,1.63-j*1.41),(10.37+j,-15.11,4.71-1.11*j),
                                  .24 if j!=1 else .43,'flesh',j==1)
        if wide:
            # Stretched work overalls leave a broad silhouette and an asymmetric bib.
            with p.local(T((0,cy(20),20)),'Spine'):
                p.orb((0,-8.37,1.71),(15.27,9.16,12.83),'skin',28,16,power=.91)
                strip(p,[(-12.01,-12.71,1.73),(-3.14,-17.8,1.13),(6.16,-17.53,1.11),
                         (13.81,-12.21,-1.54)],.71,'brow')
                p.orb((0,-17.47,.91),(.74,.46,1.06),'flesh',12,7)
                scar(p,(-8.8,-15.86,4.41),(-2.31,-17.26,-2.19),.61,'marrow',True)
                for j in range(5):
                    p.orb((6.14+.87*j,-16.51+.47*j,6.14-j*1.01),(.41+.21*(j%2),.41,.57),'flesh',10,7)
        with p.local(T((0,cy(29),29)),'Chest'):
            # A continuous draped chain, not a painted ornament.
            if wide:
                chain(p,[(-18,-9,13),(-12,-23,-7),(10,-25,-9),(18,-11,10)],1.17,17)
            else:
                strap(p,[(-15,-8,8),(-9,-12.04,6),(0,-13.77,4),
                         (10,-12.03,2),(15,-6.11,.54)],1.43,.36,'wrap2','wrap',Z)
                for j in range(3):fray(p,(-8.31+j*2.21,-12.91,5.51),1.04,3.31+j,'wrap',7-j*12)
                for j in range(3):stud(p,7.76+j*.8,-12.47,2.11-.11*j)
    def jacket(self,cy):
        p=self.p;long=self.k=='orchid'
        # High-collared uniforms. Widened armholes and individually turned lapels.
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                with p.local(T((0,cy(41.7),41.7)),'UpperChest'):
                    v=[(6,-1,13.82),(6.27,-8.6,9.67),(7.63,-13.76,6.83),
                       (5.11,-16.53,1.46),(2.56,-15.55,-5.01),(.14,-13.06,-8.51)]
                    strap(p,v,2.61 if long else 2.37,.41,'coat4' if long else 'coat2','stripe')
                    p.prism([(6.73,10.33),(9.61,6.34),(13.51,5.68),(6.4,-2.13),
                           (7.41,3.18),(4.07,2.91)],-12.08,3.61,'coat3',.41,'coat2')
                    for j in range(2):
                        p.box((11.71,-12.66,6.04-j*1.37),(7.36,.48,.78),'stripe' if long else 'wrap2',
                            .18,(0,14,21))
                    if (s>0)!=long:
                        p.box((9.27,-15.17,.48),(4.91,1.33,3.17),'hide',.41,(0,-13,7),'wax')
                        chevron(p,(9.29,-15.94,.43),1.21,'powder',-13)
                with p.local(T((0,cy(25),25)),'Chest'):
                    for j in range(3):
                        strip(p,[(2,-10.88-j*.18,-.37-j*2.51),(9,-8.41,1.83-j*2),
                               (11.01,-4.71,3.61-j*2.1)],(.61,.44),'coat2',Z)
                    strap(p,[(6.47,-10.19,-1.34),(9.71,-8.67,4.37),(14.77,-6.44,10.63)],
                         2.66,.44,'coat3','coat2')
                    for j in range(3):
                        x=3.71 if long else 2.06
                        stud(p,x,-11.01-.34*j,1.27+2.38*j,.4,'brass')
        for i in range(4):
            z=13.36+i*3.83
            with p.local(T((0,cy(z),z)),'Spine' if i<3 else 'Chest'):
                y=-9.49-.11*i
                p.box((0,y,0),(6.41,.71,1.53),'coat3',.21)
                handle(p,(0,y-.41,0),2.21,1.44,'brass' if long else 'steel')
                for j in (-1,1):stud(p,j*3.43,y-.51,0,.27,'iron')
        with p.local(T((0,cy(43),43)),'UpperChest'):
            p.box((0,-13.4,2.51),(4.36,.71,8.73),'coat3',.46,(-12,0,0))
            for j in range(4):
                p.box((0,-14.83-.24*j,5.76-j*1.66),(4.13,.61,.67),'stripe' if long else 'lace',
                    .11,angles=(0,14*(-1)**j,0))
    def suit(self,cy):
        p=self.p
        with p.local(T((0,cy(40),40)),'UpperChest'):
            for s in (-1,1):
                with p.local(S(s,1,1)):
                    strap(p,[(14,3.7,12.54),(14.13,-7.76,11.41),(10.98,-13.33,5.47),
                       (9.15,-15.21,.64),(10.74,-12.53,-6.73)],2.64,.57,'mask','rubber')
                    handle(p,(10.4,-15.41,3.41),5.11,4.11,'steel',17)
                    for i in range(3):
                        p.box((14.74,-8.65,9.6-i*2.21),(4.21,1.21,1.11),'stripe',.26,(0,-8,28))
            p.box((0,-14.26,-1.24),(10.57,4.56,9.07),'case',.61,(0,0,0),'iron')
            valve(p,(0,-16.91,-1.26),-Y,3.41)
            p.path([(-4.67,-15.83,-1.53),(-8.51,-17.42,-2.51),
              (-13.23,-16.24,1.76),(-14.33,-12.77,7.24),(-11.31,-9.72,13.87)],1.51,'rubber',12,flute=.13)
        for i in range(7):
            z=11.77+i*3.16
            with p.local(T((0,cy(z),z)),'Chest' if i>=4 else 'Spine'):
                y=-10.21-.16*i
                p.box((0,y,.01),(2.64,1,4.36),'case',.27)
                for j in range(3):p.box((0,y-.54,1.1-j*.93),(1.16,.37,.56),'iron',.11)
                for s in (-1,1):
                    strip(p,[(1.22*s,y,z*.01),(6*s,y-.44,1.46*s),(10.77*s,y+2.17,2.07*s)],
                           (.86,.76),'coat2' if i%2 else 'coat3',Z)

    def harness(self,cy):
        p=self.p;iron=self.armoured;big=self.k=='eclipse'
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                with p.local(T((0,cy(41),41)),'UpperChest'):
                    if iron:
                        p.orb((8.41,-11.69,0),(11.23,5.87,7.94),'plate3',18,9,power=.71)
                        with p.local(R('Z',16)):
                            p.prism([(1.74,6.47),(7.3,10.77),(16.76,9.33),(20.94,4.86),
                              (18.37,-4.1),(9.71,-7.36),(3.89,-6.83)],-16.73,6.66,'plate',1.26,'iron')
                            p.prism([(5.11,4.92),(7.61,8.36),(14.61,7.01),(17.84,4.22),
                                 (15.2,-2.91),(7.66,-4.51)],-20.08,2.41,'plate2' if not big else 'case',.67,'plate3')
                            if big:
                                for j in range(4):
                                    p.box((11.26,-21.48,4.14-j*1.94),(8.37-.91*j,1.19,1.09),'ink',.2,(0,-16,0))
                                    p.box((11.26,-22.02,4.16-j*1.94),(6.76-.91*j,.34,.411),
                                        'warm' if j in (0,3) else 'glow',.081,(0,-16,0))
                            else:
                                for j in range(3):
                                    p.box((9.07+j*2.54,-21.37,1.91),(1.23,.34,7.27),
                                          'stripe' if s>0 else 'ink',.082,(0,17,0))
                            studline(p,(6.42,-21.04,4.17),(7.61,-21.04,-1.93),2,.49)
                        strap(p,[(9.71,4.77,9.41),(10.33,-4.76,13.46),
                             (8.43,-13.51,9.67),(3.44,-17.21,5.14)],2.31,.82,'case','iron')
                    else:
                        p.orb((8.87,-10.31,1.21),(11.08,6.61,8.01),'coat',20,11,power=.81)
                        strap(p,[(8.61,1.11,12.43),(10.34,-8.41,11.96),(9.84,-14.09,8.71),
                            (5.66,-17.76,2.71),(1.17,-17.46,-4.16)],3.66,.78,'hide','wax')
                        handle(p,(8.77,-16.93,6.43),5.96,5.64,'iron',23)
                        for j in range(3):stud(p,6.81-j*1.43,-18.51,1.51-1.73*j,.53,'brass')
                        if s>0:
                            chain(p,[(15,-9,6),(14,-21,-3),(9,-24,-6),(2,-17,-3)],.97,10)
                        strip(p,[(4.51,-17.14,-2.46),(11.19,-18,1.86),
                           (17.74,-11.77,2.11)],.54,'coat2')
                with p.local(T((0,cy(28),28)),'Chest'):
                    if iron:
                        p.path([(15.13,-5.91,-4.61),(16.54,-9.61,.36),
                          (17.64,-9.41,2.23),(19.35,-3.37,6.67)],[1.26,1.74,1.76,1.66],'case',12)
                        for i in range(3):
                            with p.local(at((1,-11.46-i*.71,i*3.71-3.11),(0,-7,15))):
                                p.prism([(1,-1.27),(7.91,-2.28),(15.52,.43),(14.47,3.91),
                                   (7.04,3.03),(0,2.93)],-.11,4.94,'plate',.51,'plate3')
                                stud(p,12.03,-2.64,1.08,.41,'iron')
                    else:
                        strap(p,[(.41,-14.04,8.84),(7.33,-12.41,4.31),(13.61,-9.01,.41),
                          (15.19,-.93,-4.33)],2.77,.41,'hide','wax')
                        for i in range(4):
                            p.tube((5.21+i*2.14,-13.68+i*.9,2.43),(8.76+i*2.11,-12.91+i*1.33,5.93),
                               .93,'case',12,end=1.06,be=.41,rim='brass')
                with p.local(T((0,cy(16.54),16.54)),'Spine'):
                    for i in range(4):
                        strip(p,[(0,-11.2,i*2.21-5.31),(10.61,-10.36,i*2.21-4.03),
                          (14.77,-1,i*2.21-2.31)],(1.91,.84),'plate3' if iron else 'coat2',Z,root=.72)
        with p.local(T((0,cy(41),41)),'UpperChest'):
            if iron:
                p.prism([(-3.81,6.61),(3.81,6.61),(5.6,-1.76),(3.31,-8.71),
                     (-3.31,-8.71),(-5.6,-1.76)],-17.67,4.66,'case',.74,'steel')
                for i in range(3):chevron(p,(0,-20.13,1.71-i*2.94),2.51,'ink' if not i else 'stripe')
            else:
                p.box((0,-17.31,-.71),(6.73,3.47,8.31),'belt',.71,rim='iron')
                handle(p,(0,-19.11,-1.08),5.31,6.21,'iron')
                for j in (-1,1):stud(p,1.64*j,-19.57,.76,.36,'brass')
    def pelvis(self):
        p=self.p;b=self.b;s=self.slim;w=b.bulk;g=self.giant
        p.section('02 · 腰封与衣摆','Hips')
        with p.local(T((0,0,b.hip))@S(w,w,w)):
            x=16.8 if not g else 18.86;y=11.42 if not g else 13.49
            p.loft([(-8,10.61,8.01,0,-.44),(-6.14,13.21,9.81),(-2.77,x,11.04),
                  (2.01,x,y),(6.63,x-1.06,y-1.11),(10.01,x-2.41,y-1.63)],
                  'cloth',32,.78,morph=eroded(.74))
            cuff(p,5.01,x+.94,y+.81,4.81,'belt' if not self.armoured else 'case',
                  'wax' if not self.armoured else 'iron',False)
            p.box((0,-y-.74,4.61),(8.67,2.21,5.61),'hide',.51)
            handle(p,(0,-y-2.06,4.78),7.76,4.63,'iron' if not s else 'brass',-4)
            for side in (-1,1):
                with p.local(S(side,1,1)):
                    for i in range(3):
                        with p.local(R('Z',20+19.46*i)@T((0,-y-(1+i*.86),5.1))):
                            p.box((0,0,0),(1.17,1.23,5.61),'wax' if self.mother else 'strap',.22)
                    if self.runner:
                        strap(p,[(8.81,-y-1.62,5.41),(9.4,-y-.84,-.31),(11.31,-y+.83,-7.11)],
                             1.17,.31,'wrap2','strap')
                        if side<0:
                            chain(p,[(11.47,-11,4.67),(18.81,-13.83,-9.41),
                                    (18.37,-7,-8.77),(17.83,1.84,4.91)],.77,12)
                    elif not self.queen:
                        pouch(p,(14.73,-10.83,3.21),(8.01,5.19,8.94),(0,-3,38),
                              'ground' if not self.spitter else 'mask',bool(side>0))
                    else:
                        with p.local(at((14.21,-9.71,4.51),(0,12,37))):
                            for j in range(3):
                                p.tube((j*1.81-1.88,0,-3.1),(j*1.81-1.88,0,3.77),
                                     .83,'iron',12,be=.34,rim='brass')
                                p.box((j*1.81-1.88,-.26,.48),(1.86,1.47,3.74),'belt',.17)
            if g or self.mother or self.queen or self.spitter:
                length=39 if self.k in ('matron','orchid') else 15 if not self.giant else 22
                c='coat' if not g else 'stripe'
                for i in range(12):
                    ang=i*30+2
                    with p.local(R('Z',ang)):
                        if self.queen and i in (0,11):continue
                        l=length*(.51+.6*abs(sin(radians(ang*.5))))+2.14*sin(i*1.99)
                        if not self.queen and i in (1,2,9,10):l*=.68
                        f='Hips' if i in (0,6) else 'UpperLeg'+('.L' if i<6 else '.R')
                        yy=y+1.24+4.61*abs(sin(radians(ang)))
                        with p.local(T((0,-yy,2.46)),bone=blend('Hips',f,.56) if f!='Hips' else 'Hips'):
                            fray(p,(0,0,.71),5.46,l,c,-8+3.72*(i%4))
                            if i%2 and not self.queen:fray(p,(3.74,.07,-.36),2.46,l*.79,'coat3',4)
                            if self.queen:
                                strip(p,[(-4,-.33,.36),(-3.28,-1.06,-l*.47),
                                      (.57,-.97,-l*.96)],.21,'stripe')
            # Short secondary strap, with four animated sections.
        for i in range(4):
            name='Strap'+str(i+1)
            with p.local(self.sk.rest(name)@S(w),name):
                d=self.sk.j[name].size/w
                p.box((0,d*.5,0),(2.97,d+1.1,.72),'wax' if self.mother else 'strap',.16)
                for j in (-1,1):p.box((j*1.26,d*.5,-.38),(.17,d+.54,.16),'belt',.039)
                if i==3:
                    with p.local(R('X',90)):
                        handle(p,(0,-.52,-d+.41),3.51,3.63,'iron')

    def neck(self):
        p=self.p;b=self.b;sk=self.sk;w=b.bulk
        u=sk.pos('UpperChest');v=sk.pos('Neck');end=sk.pos('Head')
        p.section('04 · 颈部结构','Neck')
        pts=[u,v.lerp(u,.54),v,v.lerp(end,.26),v.lerp(end,.7),end,end+Z*4.27*b.skull]
        size=[12.1,11.32,9.76,8.07,6.46,6.18,5.73]
        if self.queen:size=[10,9.47,7.41,5.91,5.26,5.47,5.39]
        p.path(pts,[w*a for a in size],'skin' if not self.mother else 'fold',24,
               weights=['UpperChest','UpperChest',blend('UpperChest','Neck',.43),'Neck',
                   'Neck',blend('Neck','Head',.41),'Head'])
        for s,k in SIDES:
            head=end+V((s*5.61,.67,3.7))*b.skull
            p.path([sk.pos('UpperArm'+k),v+V((s*11.46,2.77,.11))*w,
                  v+V((s*6.74,1.1,1.73))*w,head],
                  [7.71*w,5.71*w,4.44*w,2.11*w],'skin' if self.runner or self.giant else 'coat',16,
                  weights=['Shoulder'+k,'UpperChest',blend('UpperChest','Neck',.86),'Head'])
            p.path([u+V((s*2.11,-10.31,5.4))*w,v+V((s*3.6,-6.41,-1.3))*w,head],
                [1.51*w,1.87*w,.58*w],'brow' if not self.mother else 'rib',12,
                weights=['UpperChest',blend('UpperChest','Neck',.66),'Neck'])
        with p.local(T(v)@S(w)@R('X',24 if not self.queen else 6)):
            if self.giant or self.mother or self.runner:
                h=3.71 if self.runner else 6.7
                cuff(p,1.61,9.43,10.01,h,'belt' if self.runner else 'case','iron')
                p.box((1.44,-10.11,1.21),(5.91,2.07,4.07),'case',.63,rim='iron')
                link(p,(2.31,-11.46,-.44),Y,1.63,'iron')
                if self.giant:
                    for s in (-1,1):
                        chain(p,[(s*2.4,-11.51,1.21),(s*3.61,-14.11,-12.41),
                            (s*16.61,-11.16,-9.11),(s*16.91,-2.16,-4.86)],1.06,9)
            elif self.queen:
                cuff(p,.87,7.21,7.03,5.37,'coat3','stripe',False)
                handle(p,(0,-7.11,1),3.91,3.27,'brass')
            else:cuff(p,.96,10.71,11.21,4.67,'case','iron')
    def leg(self,s,k):
        p=self.p;b=self.b;sk=self.sk;lw=b.legs_width
        u='UpperLeg'+k;l='LowerLeg'+k;f='Foot'+k
        hip,knee,ankle=map(sk.pos,(u,l,f))
        p.section('05 · 下肢'+k,u)
        with p.local(axis(knee,hip)@S(s*lw,lw,sk.j[u].size/43)):
            r=.885 if self.queen else 1.09 if self.giant else 1
            points=[(-2.36,6.03,5.79),(.26,7.21,6.84),(4.71,7.7,7.44),
              (7.04,7.26,7.07),(11,7.86,8.67),(15.4,8.34,9.06),(20.81,8.76,9.92),
              (28,10.3,10.74),(36.86,10.47,10.46),(41.7,10.81,9.61),(45.62,9.11,8.61),(49,6.61,6.72)]
            rows=[];weights=[]
            for j in range(len(points)-1):
                for i in range(3):
                    z,x,y=[mix(a,h,i/3) for a,h in zip(points[j],points[j+1])]
                    rows.append((z,x*r,y*r,0,.44 if z>20 else .21))
                    weights.append(blend(u,l,ease((6-z)/11.4)) if z<8 else blend(u,'Hips',ease((z-31.33)/19.71)))
            p.loft(rows,'cloth' if not self.spitter else 'coat',32,.9,
                morph=eroded(.44 if self.queen else 1.24),weights=weights)
            for j in range(7):
                z=4.7+j*4.29
                h=7.91+.084*z
                strip(p,[(-h*.86,-h*.31,z+2),(0,-h*1.49*r,z-1.73),
                        (h*.34,-h*1.24*r,z+.91),(h*.91,-h*.33,z+3)],
                     (.97,.61),'fold' if not self.spitter else 'coat3',Z)
            # Individual utility equipment, not just recoloured jackets.
            if self.runner and s<0 or self.k=='silk' and s>0:
                cuff(p,24.91,10.11*r,10.77*r,2.9,'hide','wax',False)
                cuff(p,15.34,9.77*r,9.93*r,3.1,'hide','wax',False)
                with p.local(at((9.41*r,-2.31,21.76),(7,1.74,69))):
                    pouch(p,O,(10.17,5.3,10.16),(0,-7.11,0),'pad',False,True)
            elif self.armoured:
                with p.local(R('Z',49)):
                    cuff(p,16.31,9.91,10.31,3.37,'rubber','iron',False)
                    cuff(p,26.91,11.13,11.77,3.44,'rubber','iron',False)
                    p.prism([(-7.21,26.41),(-5.21,31.26),(5.36,31.37),
                        (8.07,26.36),(6.14,10.33),(-4.89,8.53)],-9.77,5.64,'plate',.93,'iron')
                    for j in range(3):
                        p.box((0,-12.49,24.71-j*2.36),(9.56-j,1.38,1.13),'plate3',.31,(0,-9,0))
                    studline(p,(-4.34,-12.61,28.51),(4.26,-12.61,28.41),3)
            elif self.giant or self.runner or self.mother:
                cuff(p,23,10.06*r,10.67*r,4.21,'wrap2' if self.runner else 'case','wax',False)
                for j in range(4):
                    fray(p,(-4.21+j*3.04,-8.71*r+.37*(j-2)**2,19),
                         2.37,3.21+j*1.36,'cloth',6*j-9)
            elif self.spitter:
                cuff(p,22.91,10.56,11.14,4.17,'stripe','mask',False)
                cuff(p,14.04,9.84,10.07,3.29,'rubber','mask',False)
            else:
                for j in range(2):cuff(p,24.17-8.81*j,9.19-j*.54,9.74-j*.51,2.91,'hide','wax',False)
        raw=(self.runner and s>0) or (self.giant and s<0)
        with p.local(axis(ankle,knee)@S(s*lw,lw,sk.j[l].size/40),l):
            points=[(-2.1,3.81,4.26),(1.41,4.44,4.34),(4.27,4.41,4.16),
              (9.01,4.61,4.36),(13.46,5.16,5.42),(19.47,6.08,6.66),(24.81,6.47,7.33),
              (29.44,6.81,7.16),(34.89,6.47,6.34),(37.67,6.67,6.87),
              (41.27,6.8,7.21),(44.61,5.04,5.83)]
            rows=[];weights=[]
            for j in range(len(points)-1):
                for i in range(2):
                    z,x,y=[mix(a,h,i*.5) for a,h in zip(points[j],points[j+1])]
                    g=1.04 if raw or self.queen else 1.14
                    rows.append((z,x*g,y*g,0,1.81*exp(-((z-24)/11)**2)))
                    weights.append(blend(l,f,ease((3.71-z)/9.61)) if z<8 else blend(l,u,ease((z-34.77)/11.11)))
            p.loft(rows,'skin' if raw else 'coat' if self.spitter else 'fold',26,.92,
                   morph=eroded(.24 if raw else .87),weights=weights)
            if raw:
                for j in (-1,1):
                    tendon(p,[(2.31*j,-3.21,4.66),(3.81*j,-4.03,16.03),
                         (4.04*j,-4.26,30.31),(3.36*j,-4.91,35.09)],
                         (1.21,1.92),'brow',X)
                p.orb((.14,-4.41,38.74),(5.11,4.07,5.41),'brow',18,10)
                for i in range(5):
                    with p.local(at((0,0,13.76+i*1.77),(8*sin(i),11*cos(i),0))):
                        p.loft([(-1.41,5.81+i*.27,6.19+i*.37,0,.81),(1.21,5.91+i*.27,6.31+i*.31,0,.81)],
                            'wrap2' if i%2 else 'wrap',20,.83)
                for i in range(6):fray(p,(5.21*cos(i),6.61*sin(i),38.6),2.51,7.91+2.81*sin(i*4.41),'cloth',6*-s)
                scar(p,(2.74,-4.36,7.41),(5.04,-3.14,17.41),.34,'marrow')
            else:
                if self.slim:
                    p.loft([(5,5.16,5.31),(10.34,5.64,5.76),(16.94,6.01,6.91,0,1.31),
                       (23.4,7.36,8.17,0,1.91),(28.09,7.76,8.49,0,1.77),
                       (29.4,7.58,8.01,0,1.37)],'belt',24,.86,bands=['case','leather','hide','wax','iron'])
                    for j in range(5):
                        p.box((5.07+j*.32,-4.51,11.51+j*3.01),(2.91,2.01,1.41),
                              'iron' if j%2 else 'case',.29,(0,0,32))
                else:
                    for j in range(5):
                        z=8.47+4.96*j
                        h=5.14+j*.39
                        strip(p,[(-h,-1.47,z),(0,-h*1.74,z+1.21*s),(h,-3.47,z+1.34)],
                             (1.14,.97),'coat3' if self.spitter else 'cloth',Z)
                cuff(p,30.3,7.54,8.54,3.91,'case' if self.armoured else 'belt','wax',False)
                if self.armoured or self.mother or self.spitter:
                    p.prism([(-6.91,42.17),(0,46.44),(6.91,42.17),(7.21,33.01),
                       (4.04,27.61),(-3.37,28.37),(-6.61,32.17)],-6.51,6.37,'case',.92,'iron')
                    p.prism([(-5.13,40.79),(.16,43.91),(5.63,40.67),(5.41,34.47),
                       (3.11,31.03),(-4.16,32.03)],-9.51,3.16,'plate',.67,'plate2')
                    studline(p,(-3.77,-11.11,38),(3.71,-11.11,38),2,.53)
                    if self.armoured:
                        p.prism([(-6.04,26.51),(.68,29.09),(5.94,26.17),(4.16,5.27),
                            (-4.03,5.43)],-5.71,4.57,'plate',.73,'iron')
                        for j in range(4):
                            p.box((0,-8.07,21.77-j*2.51),(8.16-j*.47,.73,.99),
                              'stripe' if j!=2 else 'plate3',.23,(0,-11,0))
    def toes(self,s,k):
        p=self.c;sk=self.sk;w=self.b.legs
        f='Foot'+k;t='Toes'+k
        p.section('03 · 裸足'+k,f)
        with p.local(T(sk.pos(f))@S(s*w,w,w)@T((0,0,-8.7))):
            p.loft([(.21,4.72,8.96,0,-2.21),(.71,5.46,9.77,0,-3.43),
                   (2.66,6.03,10.53,0,-4.31),(4.41,5.84,10.41,0,-4.09),
                   (6.94,5.29,8.31,0,-2.19),(9.94,4.33,5.61),(12.37,4.63,5.24)],'brow',24,.72,
                   bands=['ground','spot','brow','skin','skin','brow'])
            p.orb((0,-10.92,3.43),(6.13,5.14,3.07),'skin',19,9,power=.86)
            for j in range(5):
                x=-4.41+j*2.31
                with p.local(at((x,-14.04+j*.31,2.01),(0,0,4*j-8)),t):
                    r=1.54-.094*j
                    p.orb((0,-1.84,0),(r,3.4-j*.21,1.58),'skin',14,9,power=.76)
                    p.orb((0,-3.46,.84),(r*.81,1.36,.67),'nail',10,7,power=.74)
                    arc(p,[(0,-3.36,.77),(0,-5,1.26),(0,-6.51,.36),
                          (.17,-7.51+j*.34,-1.44)],r*.65,'claw',9)
                tendon(p,[(x,-14.34,4.06),(x,-9.51,6.74),(x*.73,-4.53,8.11),(x*.41,-2.51,11.41)],
                       (.47,.53),'brow',X)

    def arm(self,s,k):
        p=self.p;b=self.b;w=b.bulk;sk=self.sk
        u='UpperArm'+k;f='LowerArm'+k;h='Hand'+k;sh='Shoulder'+k
        shoulder,elbow,wrist=[sk.pos(n) for n in (u,f,h)]
        raw=self.runner or self.giant or self.spitter or self.mother
        p.section('06 · 手臂'+k,u)
        with p.local(axis(elbow,shoulder)@S(s*w,w,sk.j[u].size/32)):
            g=.78 if self.queen else .891 if self.runner else 1.14 if self.mother else 1
            pts=[(-3.16,3.54,3.33),(-1,5.41,5.13),(2.04,5.66,5.84),
               (4.86,5.31,5.3),(10.21,5.67,6.34),(14.71,6.69,7.21),
               (18.51,6.71,7.54),(22.41,6.77,7.19),(26.34,7.84,7.18),
               (30.74,8.11,8.27),(35.47,7.66,7.96),(38.11,5.34,5.26)]
            main='skin' if raw else 'coat'
            p.loft([(z,x*g,y*g) for z,x,y in pts],main,28,.91,morph=eroded(.37 if raw else .76),
                weights=[blend(u,f,ease((5-z)/10)) if z<8 else blend(u,sh,ease((z-26)/13)) for z,x,y in pts])
            with p.local(S(g,g,1)):
                p.orb((.44,-.38,29.21),(8.03,8.21,9.41),main,20,11,angles=(-1,7,0))
                if raw:
                    tendon(p,[(1.13,-3.91,4.06),(1.68,-6.01,11.16),(2.61,-7.31,18.91),
                        (-1.61,-3.41,28.01)],(4.77,3.67),main,X)
                    tendon(p,[(1.06,3.87,5.77),(2.13,6.11,13.16),(4.14,6.11,20.74),
                       (3.03,2.81,28.33)],(4.51,3.63),main,X)
                    strip(p,[(.31,-6.14,3.71),(2.21,-8.61,9.11),(4.14,-10.91,16.43),
                              (4.51,-9.64,22.61)],.42,'vein')
                    for i in range(3):
                        with p.local(R('Z',58*i-33)):
                            tendon(p,[(4.37,-1.07,7.43),(6.74,-2.27,14.14),
                                (7.33,1.11,22.06),(6.44,-2.23,31.64)],
                                (2.74,1.67),'brow' if i==1 else 'skin',Y)
                    if self.runner and s>0:
                        for i in range(4):
                            with p.local(at((0,0,9+i*2.61),(9*cos(i),14*sin(i),0))):
                                p.loft([(-1.96,8.21,8.96),(.61,8.74,9.47),
                                    (2.17,8.41,9.47)],'wrap2' if i%2 else 'wrap',20,.9)
                        fray(p,(5.07,-6.41,13.91),1.67,11.72,'wrap')
                    elif self.mother or self.giant or self.spitter:
                        cuff(p,16.64,8.67,9.74,4.86,'case' if self.mother else 'hide','iron')
                        if self.giant:handle(p,(.13,-10.08,16.36),5.73,4.41,'iron')
                    else:
                        for i in range(3):
                            scar(p,(-2.74,-8.71,14.71+.91*i),(6.34,-7.67,20.61+i*1.26),
                                  .29,'marrow',i==1)
                else:
                    cuff(p,18.31,7.67,8.01,4.03,'belt','wax')
                    if self.queen:
                        for i in range(5):
                            strip(p,[(-1.41,-6.11,5.64+i*2.66),(4.91,-8.13,6+i*2.33),
                              (9.43,-4.41,5.41+i*2.34)],(.87,.61),'coat2',Z)
                        if self.k=='orchid' and s>0:
                            for j in range(6):
                                with p.local(R('Z',60*j)):
                                    fray(p,(0,-6.61,16.33),3.41,12.77+1.16*j,'coat',j*3-9)
                p.orb((.47,1.11,1.11),(5.01,5.11,5.16),main,16,9)
        zscale=sk.j[f].size/30
        with p.local(axis(wrist,elbow)@S(s*b.hands,b.hands,zscale),f):
            g=.83 if self.queen or self.runner else .9 if self.spitter else 1.13 if self.mother else 1
            pts=[(-2.17,3.1,3.36),(.81,3.77,3.81),(4.44,3.81,4.21),
                 (9.01,4.54,4.76),(14.47,5.23,5.63),(18.94,6.03,5.81),
                 (21.81,6.11,6.14),(25.9,5.27,5.28),(29.4,4.61,4.72),(33,3.01,3.66)]
            basic='skin' if raw or self.queen else 'plate3'
            p.loft([(z,x*g,y*g) for z,x,y in pts],basic,24,.887,morph=eroded(.37),
               weights=[blend(f,h,ease((6-z)/10)) if z<7 else blend(f,u,ease((z-24)/10)) for z,x,y in pts])
            with p.local(S(g,g,1)):
                for i in range(5 if not self.queen else 3):
                    with p.local(R('Z',i*72+8)):
                        tendon(p,[(3.13,-1.31,2.71),(4.27,-.44,9.01),(6.03,1.31,19.3),
                                (3.54,-.31,29.74)],(2.02,1.76),'brow' if raw else basic,Y)
                        if raw:
                            strip(p,[(3.81,-.91,3.91),(4.37,-1.46,10.76),
                                (6.51,-.13,15.14),(6.34,.6,22.61)],.237,'vein')
                if self.armoured:self.bracer(p,s)
                elif self.spitter:
                    p.loft([(3.01,4.04,3.89),(6.71,5.37,4.91),(10,5.78,5.83),
                          (15.81,6.93,7.01),(19.71,7.14,6.87),(29.71,5.81,5.71)],
                         'flesh',22,.94,morph=eroded(1.37))
                    for i in range(5):
                        with p.local(R('Z',i*72)):
                            strip(p,[(4.71,.74,4),(6.36,-4.26,10.73),(7.83,2.41,18.64),
                               (4.79,4.56,27.71)],1.34,'brow',Y)
                            for j in range(4):
                                p.orb((5.64+j*.49,-.21,6.37+3.17*j),(1.31+j*.11,1.46,2.01),
                                     'warm' if (j+i)%5==1 else 'marrow',12,7)
                    cuff(p,25.01,7.1,6.74,4.11,'mask','iron')
                elif self.queen:
                    p.loft([(1.21,3.97,3.71),(2.61,4.27,4.01),(11.4,5.51,5.41,.16,.17),
                        (16.51,6.46,6.41),(19.71,6.81,6.67),(24.33,6.91,6.61)],
                         'coat4' if self.k=='orchid' else 'coat3',18,.91,bands=['iron',None,None,'wax','coat3'])
                    for j in range(3):
                        cuff(p,5.31+5.81*j,5.14+j*.71,5.01+j*.79,2.04,'belt','stripe',False)
                    for j in range(4):
                        p.box((4.21+j*.41,-1.13,6.01+3.74*j),(1.64,4.71,1.36),'iron',.22,(4,0,0))
                elif self.mother:
                    cuff(p,14.21,7.71,7.78,12.09,'hide','iron')
                    cuff(p,2.71,5.43,5.11,5.61,'case','iron')
                    for j in range(3):
                        p.box((7.67,0,10.37+j*4.09),(1.81,9.11,2.44),'case',.41,rim='rust')
                    valve(p,(7.31,-.41,14.44),X,2.94)
                else:
                    cuff(p,5.57,5.11,5.19,6.01,'case' if s<0 else 'wrap2','iron' if s<0 else 'wrap')
                    if s<0:
                        handle(p,(1.47,-5.11,5.51),3.86,4.41)
                        link(p,(3.47,-3.11,3.01),-Y,1.14)
                    elif self.giant:
                        cuff(p,15.74,7.33,7.41,8.73,'belt','wrap2')
                        for j in range(3):stud(p,1.31,-7.64,12.91+2.63*j)
    def bracer(self,p,s):
        iron=self.k=='iron'
        p.loft([(1,4.87,4.71),(2.16,6.04,5.84),(6.33,7.07,7.21),(10.76,7.81,7.66),
              (18.91,9.47,9.23),(24.41,8.93,8.43),(27.7,7.04,6.31)],
            'case',14,.71,False,['steel','plate3','case','plate','plate3','iron'])
        for i in range(3):
            with p.local(R('Z',i*77-3)):
                p.prism([(-4.64,3.11),(4.63,3.11),(6.94,19.73),(4.19,25.41),
                         (-4.43,25.41),(-6.13,19.11)],-7.41,4.91,'plate',.67,'plate2')
                studline(p,(-3.71,-10.06,21.46),(3.71,-10.06,21.46),2,.43)
                for j in range(3):
                    p.box((0,-9.91,9.17+3.21*j),(8.27,.94,1.31),'case' if j%2 else 'stripe',.16,(0,18,0))
        if iron:
            with p.local(R('Z',93)):
                p.box((0,-9.07,15.41),(12.91,5.61,23.83),'case',.92,rim='iron')
                for j in (-1,1):
                    p.tube((5.06*j,-11.07,4.03),(5.06*j,-11.07,27.61),1.27,'steel',12,be=.33)
                    p.tube((5.06*j,-11.07,8.03),(5.06*j,-11.07,23.61),1.48,'warm',12,be=.28)
                for j in range(5):p.box((0,-12.07,10.63+j*2.76),(7.11,.91,1.09),
                                               'glow' if j<3 else 'ink',.31)
        else:
            with p.local(R('Z',98)):
                p.box((0,-8.07,9.41),(10.91,6.77,29.34),'case',.82,rim='iron')
                for j in (-1,1):
                    p.tube((3.11*j,-11.7,-6.11),(3.11*j,-11.7,22.68),1.79,'steel',14,be=.31)
                    p.tube((3.11*j,-11.7,-7.41),(3.11*j,-11.7,2.38),2.13,'case',14,be=.31,rim='iron')
                    p.tube((3.11*j,-11.7,-7.49),(3.11*j,-11.7,-7.38),1.33,'glow',14,be=.021)
                cuff(p,19.61,9.23,10.89,4.16,'iron','case',False)

    def hand(self,s,k):
        p=self.p;sk=self.sk;b=self.b
        h='Hand'+k;w=b.hands
        p.section('07 · 末端'+k,h)
        m='flesh' if self.spitter else 'plate3' if self.armoured else 'brow' if not self.queen else 'skin'
        with p.local(sk.rest(h)@S(w,w,w*s)):
            p.orb((0,4.71,-.13),(5.03,6.13,2.41),m,18,10,power=.76)
            p.orb((2.51,4.11,-.51),(2.66,3.81,2.03),m,14,8)
            for i in range(4):
                x=3.21-2.13*i
                p.orb((x,8.61,.13),(1.43,2.01,1.61),m,12,7)
                tendon(p,[(x*.54,-.2,1.1),(x*.81,4.33,2.46),(x,8.74,1.04)],
                    (.64,.71),'skin' if not self.armoured else 'iron',X)
            if self.mother or self.armoured:
                for j in range(3):
                    p.box((0,2.69+j*2.66,2.11),(8.63+j*.26,2.67,1.37),'case' if j%2 else 'plate',
                       .36,(-8+j*2,0,0),'iron')
                    for i in (-1,1):
                        p.orb((i*3.46,2.69+j*2.66,2.87),(.36,.36,.23),'rust',8,6)
            if self.k=='matron':self.reap(p)
        for i,digit in enumerate(DIGITS):
            d=1.15 if not i else 1.01 if i!=4 else .9
            for j in range(3):
                name=digit+str(j+1)+k;length=sk.j[name].size/w
                with p.local(sk.rest(name)@S(w,w,w*s),name):
                    r=(1.16-.115*j)*d*(1.16 if self.spitter else 1.)
                    p.path([(0,-.52,0),(0,.17,0),(0,length*.54,-.21),(0,length+.41,0)],
                        [r*.79,r*1.04,r*.92,r*.72],m,12,hint=X)
                    p.orb((0,.07,.12),(r*1.09,r*1.24,r*1.05),
                        'steel' if self.armoured else m,12,8)
                    if j<2:
                        p.orb((0,length*.7,r*.58),(r*.91,length*.43,r*.47),
                            'case' if self.armoured else 'skin' if not self.spitter else 'marrow',10,6)
                        continue
                    if self.spitter:
                        if i in (1,3,4):
                            xx=(i-2)*2.06
                            L=(34.37 if i==1 else 28.81 if i==3 else 19.12)*(1 if s<0 else .8)
                            u=[(0,0,0),(xx*.42,L*.23,3.21),(-xx*.56,L*.52,-4.11),
                                (xx,L*.74,-2.31),(xx*1.43,L,-6.43)]
                            path=spline(u,18)
                            p.path(path,[2.21*(1-v/18)**.64+.051 for v in range(19)],'flesh',12,flute=.11)
                            for g in range(3,16,3):
                                y=(path[g+1]-path[g-1]).normalized()
                                ring(p,path[g],2.11*(1-g/18)**.64,y,'skin',wire=.34,n=12)
                        else:arc(p,[(0,0,0),(0,5,1),(1,9,-1.41),(3,12,-3.91)],1.71,'marrow')
                    else:
                        amp={'wind':1.78,'choir':1.04,'iron':.87,'silk':1.13,
                             'orchid':1.41,'matron':.57,'eclipse':2.29}[self.k]
                        li=amp*(5.31+1.46*(i==2))*(.66 if not i else 1)
                        m2='blade' if self.armoured else 'claw' if self.k!='orchid' else 'rose'
                        p.orb((0,length-.47,r*.56),(r*.92,r*1.31,r*.61),'nail',10,7)
                        path=[(0,length-1.01,.52),(.08,length+li*.48,2.27),
                          (0,length+li*.87,.41),((i-2)*.37,length+li,-3.41*amp)]
                        arc(p,path,r*(1.47 if self.armoured else 1.14),m2)
                        strip(p,[V(v)+Z*(1-x/3)*r for x,v in enumerate(path)],.25,
                              'edge' if self.armoured else 'nail',X)
    def reap(self,p):
        # Two asymmetric flat sickle blades with a worn convex edge and curved spine.
        with p.local(at((0,6.31,1.31),(-8,0,0))@S(1,1,1)):
            p.box((.73,3.61,2.23),(7.04,9.31,4.41),'case',.71,rim='iron')
            p.tube((-5.16,5.91,2.61),(5.17,5.91,2.61),3.14,'iron',16,be=.34,rim='rust')
            for j in (-1,1):
                p.tube((4.87*j,5.91,2.61),(5.54*j,5.91,2.61),1.74,'case',10,be=.26)
            # Ruled blade with independently bevelled centre line.
            nodes=[(0,4.1,3.27),(0,16.41,12.17),(0,37.51,11.41),(0,45.01,-9.47),(0,38.47,-23.34)]
            curve=spline(nodes,32);rows=[]
            for i,v in enumerate(curve):
                t=i/32
                g=4.69*(.76+.54*sin(t*pi))*(1-.986*t**2.14)
                tangent=(curve[min(32,i+1)]-curve[max(0,i-1)]).normalized()
                u=X.cross(tangent).normalized()
                b=.86*(1-.94*t**3)
                rows.append([v+X*(x*b)+u*(z*g) for x,z in [
                   (-.11,-1),(.81,-.62),(1,.61),(.66,.96),(-.46,.96),(-1,.64),(-.81,-.62)]])
            p.grid(rows,'iron',False,bands=[['edge','blade','iron','case','iron','blade','edge']]*32)
            for j in range(7,19,3):
                v=curve[j]
                p.tube(v-X*1.14,v+X*1.14,.59,'case',12,be=.16,rim='iron')
    def shoulder(self,s,k):
        p=self.p;b=self.b;m='Mantle'+k;w=b.bulk
        p.section('08 · 肩部'+k,m)
        with p.local(T(self.sk.pos(m))@S(s*w,w,w)):
            if self.armoured:
                pad=1.087 if self.k=='eclipse' else 1
                p.orb((1.21,-1.96,1.03),(10.37*pad,13.04*pad,11.37*pad),'plate3',18,10,power=.69)
                for j in range(3):
                    with p.local(at((4.17+j*2.83,-2.11,6.86-j*4.31),(0,7+j*23,0))):
                        p.loft([(-4.81,8.61,11.31),(-3.31,9.73,13.07),
                             (-.16,10.82,13.64),(2.31,9.47,12.37),(4.31,6.07,8.81)],
                             'plate',12,.61,False,['plate3','iron','plate','plate2'])
                        if not j:
                            for t in (-1,0,1):
                                p.box((2.41+t*2.74,-1,4.23),(1.61,11.74,1.11),'stripe' if t else 'plate3',.28,(0,0,-16))
                        studline(p,(-3.77,-13.06,.27),(5.21,-13.07,.27),3,.51)
                if self.k=='eclipse':
                    p.box((1.44,3.61,9.86),(15.97,16.31,10.47),'case',1.26,(9,9,0),'iron')
                    for j in range(3):
                        p.box((-3.16+4.1*j,1.61,14.54),(2.41,14.43,3.03),'steel',.41,(9,9,0))
                    valve(p,(-.11,-4.39,10.91),(0,-1,.24),4.16,True)
                else:
                    with p.local(at((8.31,-11.36,3.77),(5,16,21))):
                        p.box(O,(6.77,3.51,7.14),'case',.54,rim='iron')
                        chevron(p,(0,-1.97,.87),2.21,'stripe')
                        chevron(p,(0,-1.97,-.93),2.21,'stripe')
            elif self.mother:
                p.orb((1.33,-2.76,1.61),(11.31,11.61,9.47),'hide',18,9,power=.68)
                for j in range(3):
                    with p.local(R('Y',j*28-17)):
                        strap(p,[(-2.14,9.44,4.07),(.03,4.71,9.61),
                           (3.63,-2.43,11.04),(6.61,-9.04,8.51),(8.11,-11.31,3.1)],
                            2.49,.54,'wax' if j==1 else 'case','iron')
                for t in range(3):
                    stud(p,t*4,-11.37,2.21+t*.72,.81,'iron')
                if s<0:chain(p,[(4.87,-11.41,2),(13.74,-12.61,-11.71),(15.57,2.41,-12.64),
                                     (9.31,3.03,1.21)],1.17,11)
            elif self.spitter:
                p.orb((1.61,-3.33,.74),(10,9.81,10.61),'coat',18,12,power=.87)
                for i in range(3):
                    with p.local(R('Y',-22+i*36)):
                        fray(p,(4.31,-11.41,3.51),3.11,10.62+i,'coat',5)
                for i in range(5):
                    p.orb((3.71+1.27*i,-6.03,i*.7), (3.16,4.77,3.36),'brow' if i%2 else 'marrow',14,8)
            elif self.queen:
                p.orb((1.13,-1.74,.27),(7.71,9.11,7.81),'coat',18,11,power=.81)
                strap(p,[(-5.73,-2.4,7.31),(1.61,-3.41,7.49),(5.67,-4.31,5.51),(7.81,-4.41,1.41)],
                     2.46,.41,'coat2','stripe',Y)
                p.box((1.36,-3.36,7.81),(2.74,4.71,1.47),'case',.31)
                p.orb((1.21,-3.31,8.61),(.61,.71,.26),'brass',12,7)
                strip(p,[(-3.14,-9.06,3.47),(0,-12.71,1.44),(5.81,-9.14,.71)],.47,'coat2')
            else:
                w=1.19 if self.giant else .89
                p.orb((.83,-1.26,-.16),(8.81*w,9.34*w,8.18*w),'skin',22,12,angles=(-11,0,0))
                for j in range(4):
                    with p.local(R('Z',j*28)):
                        strip(p,[(1.01,-9.3*w,-3.74),(1.37,-11.07*w,1.81),
                           (3.17,-8.41*w,4.94),(4.71,-3.37*w,7.07)],.33,'flesh' if j==1 else 'brow')
                if self.giant or s<0:
                    strap(p,[(0,7.61,3.09),(2.73,4.01,7.87),(2.61,-2.37,8.71),
                       (1.06,-9.91,3.41),(-2.03,-10.04,-2.67)],2.01,.54,'hide','wax')
                    handle(p,(.74,-10.21,1.46),4.96,3.87)
                if self.giant and s<0:
                    with p.local(at((7.61,1.16,5.07),(0,34,0))):
                        p.box(O,(8.61,17.81,6.11),'case',.91,rim='rust')
                        studline(p,(-2.47,-9.16,-.27),(2.41,-9.16,-.27),2,.63)

    def back(self):
        p=self.p;b=self.b;w=b.bulk;k=self.k
        for s,side in SIDES:
            n='Drape'+side
            p.section('09 · 背部'+side,n)
            with p.local(T(self.sk.pos(n))@S(s*w,w,w)):
                if self.spitter or self.armoured:
                    duration=16.36 if not self.spitter else 19.31
                    with p.local(at((-1.31,5.44,6),(-11,0,0))):
                        p.box((0,1.44,1.41),(14.31,10.43,29.71),'case',1.67,rim='iron')
                        p.tube((0,7.97,-duration),(0,7.97,duration),5.91,
                            'stripe' if self.spitter else 'case',20,be=1.73,rim='iron')
                        for j in range(2):
                            z=-8.41+j*18.63
                            p.tube((0,7.97,z),(0,7.97,z+3.61),6.41,'belt',16,be=.41,rim='iron')
                        p.tube((0,7.97,duration-.21),(0,7.97,duration+3.91),
                              2.67,'steel',14,be=.41,rim='brass')
                        p.path([(0,8.04,duration+3.21),(1.41,7.46,duration+7.11),
                            (6.91,5.01,duration+9.34),(9.04,1.37,duration+8.11),
                            (11.41,-1.64,duration+1.21)],1.46,'tar',14,flute=.11)
                        if self.spitter:valve(p,(.21,13.34,1.76),Y,3.26)
                        else:
                            for j in range(3):
                                p.box((.41,13.91,j*3.14-4.54),(6.47,1.17,1.31),'warm' if j==1 else 'iron',.2)
                elif self.runner or self.giant:
                    for j in range(4):
                        base=3.41+j*3.21
                        strip(p,[(-9.14,1.14,base-3.77),(-5.31,4.71,base-1.16),
                           (3.75,3.21,base),(9.07,-.47,base+.91)],(1.44,1.23),'brow',Z)
                    strap(p,[(5.51,1.13,16.21),(1.21,3.71,9.31),(-1.73,4.36,1.41),
                          (-5.77,2.67,-6.41),(-7.71,1.21,-13.76)],2.36,.43,'hide','wax')
                    for j in range(3):
                        with p.local(at((.31-j*2.07,5.13,1.76-j*3.44),(0,19*j,179))):
                            fray(p,O,2.17,9.76+j*3.74,'cloth' if self.runner else 'stripe')
                else:
                    size=1.17 if self.mother else 1.
                    with p.local(R('Z',180)@S(size)):
                        strap(p,[(-5.11,1.13,18.31),(-2.73,-4.91,8.31),(1.73,-4.94,2.41),
                            (8.57,-2.4,-12.31)],2.27,.57,'hide','wax')
                        for i in range(3):
                            fray(p,(2.71-3.43*i,-3.31,14.91-i*3.21),
                               5.31,(19.31 if self.k=='silk' else 27.91)+i*3.71,'coat2' if i==2 else 'coat',6-i*6)
                    if self.mother:
                        with p.local(T((-3.31,5.71,6.7))):
                            p.box(O,(13.71,6.41,23.44),'hide',.81,rim='wax')
                            for j in (-1,1):
                                p.tube((j*4.53,4.36,-12.14),(j*4.53,4.36,11.11),1.83,'iron',12,be=.34)
                            chain(p,[(4,4,8),(12.17,9,-6),(-2.31,6,-12),(-5.14,4,-8)],1.11,10)
