"""Original full-body field suits. Joint creases use blended deform weights."""
from .rig import *
from .roster import PALETTES

def blend(a,b,w):return {a:1.-w,b:w}
def band(p,a,b,rx,ry,h,m='welt',trim='rubber',k=.84):
    with p.local(upward(V(b)-V(a),X,a)):
        p.loft([(-h/2,rx-.32,ry-.32),(-h/2+.25,rx,ry),
                (h/2-.25,rx,ry),(h/2,rx-.32,ry-.32)],m,20,k,bands=[trim,None,trim])
def seam(p,points,r=.105,m='stitch'):
    p.path(points,r,m,n=6)
def stud(p,x,y,z,r=.4,surface='metal'):
    p.tube((x,y,z),(x,y-.33,z),r,surface,9,be=.061)
    p.tube((x,y-.30,z),(x,y-.39,z),r*.52,'void',6,be=.015)
def badge(p,c,size,mat='accent',single=False):
    with p.local(T(c)@S(size)):
        p.prism([(-1.14,.18),(-.75,.85),(-.15,.85),(-.7,-.02),(-.04,-.91),(-.58,-.91)],0,.08,mat,.02)
        p.prism([(-.27,0),(.29,.85),(1.09,.85),(.27,-.58)],0,.085,mat,.02)
        if not single:p.prism([(.51,-.83),(1.23,.32),(1.37,.05),(1.04,-.83)],0,.088,'glow',.02)
def pouch(p,c,dim,angles=(0,0,0),m='under',stripe=False,zipper=False):
    x,y,z=dim
    with p.local(at(c,angles)):
        p.box((0,0,0),dim,m,.54,cut=.85,rim='rib')
        if zipper:
            p.box((0,-y*.5-.16,.2),(x*.9,.39,z*.81),'cloth',.25)
            p.box((0,-y*.5-.38,z*.2),(x*.79,.23,.41),'rubber',.08)
            p.box((-x*.28,-y*.5-.53,z*.2-.65),(.45,.33,1.8),'metal',.08,angles=(0,13,0))
            if stripe:
                for s in (-1,1):p.box((0,-y*.5-.5,-z*.12),((2.85,.15,.8) if s<0 else (.8,.16,2.85)),'accent',.046)
        else:
            p.box((0,-y*.45,z*.228),(x*.97,y*.3,z*.47),m,.24,rim='welt')
            p.box((0,-y*.60,.5),(x*.4,.41,z*.68),'rubber',.15)
            p.box((0,-y*.64,-z*.13),(x*.42,.69,1.62),'metal' if stripe else 'gunmetal',.2)
            p.box((0,-y*.71,-z*.14),(x*.25,.51,.63),'rubber',.07)
            if stripe:p.box((0,-y*.66,z*.24),(x*.34,.21,.57),'accent',.037)
def boltrow(p,x,y,z,spacing,count,r=.25):
    for k in range(count):stud(p,x+k*spacing,y,z,r)

class Tailor:
    def __init__(self,role,sk):
        self.role=role;self.sk=sk;self.b=b=sk.b
        self.slim=role.frame=='slim';self.bot=role.frame=='robot'
        self.kit=role.kit;self.kind=role.head;self.idx=int(role.uid[1:])
        self.heavy=self.kit in ('fortress','honor','machine','grenadier')
        self.light=self.kit in ('runner','duel','scout','hunter')
        self.warm=self.kit=='winter'
        self.c=Sculpt(role.uid,palette(*PALETTES[role.palette]))
        self.body=T((0,0,b.hip))@S(b.bulk,b.bulk,b.torso/52)
    def draw(self):
        self.core()
        for s,k in SIDES:
            self.leg(s,k);self.boot(s,k);self.arm(s,k);self.hand(s,k)
        self.vest();self.belt();self.pack()
        self.neck()
        from .headgear import helmet
        helmet(self)
        return self.c
    def core(self):
        p=self.c;b=self.b
        bot=self.bot
        p.section('01 · 连体服','Hips')
        with p.local(self.body):
            fat=1.10 if self.slim else 1.
            p.loft([(-8,10*fat,6.2,0,.5),(-6,15.4*fat,9.3,0,1.4),
                 (-2,17.9*fat,11.2,0,1.45),(3,17.92*fat,11.6,0,1.36),
                 (9,16.56*fat,10.24,0,.3),(13,15.55,9.76,0,.3)],
                 'fold' if not bot else 'rubber',28,.85)
            # Staggered seams and vertical pleats break up the cloth envelope.
            def crinkle(v,i,a):
                v.x*=1+.023*sin(a*7+i*.57)+.011*cos(a*13+i*.31)
                v.y*=1+.021*cos(a*10-i)
                return v
            p.loft([(4,16.21,10.55),(10,15.95,10.56,0,.76),
                (13,16.52,10.64,0,-.21),(15,15.35,9.39),
                (17,16.3,10.57,0,.22),(21,15.6,9.91,0,.24),
                (28,17.16,10.75,0,-.1),(33,18.4,11.52,0,-.52),
                (40,20.2,12.46,0,-.68),(47,21.11,11.53),
                (52,19.57,9.87,0,.4),(55,11.32,8.5,0,.9),
                (57,7.61,7.2,0,.6)],'cloth' if not bot else 'rib',32,.85,
                weights=['Hips','Hips',blend('Hips','Spine',.56),blend('Hips','Spine',.77),
                'Spine','Spine',blend('Spine','Chest',.54),'Chest',blend('Chest','UpperChest',.27),
                'UpperChest','UpperChest','UpperChest','UpperChest'],morph=crinkle)
            with p.local(bone='Spine'):
                for i in range(3):
                    y=-10.4-.22*i
                    p.box((0,y,13.4+3.15*i),(20+i*.84,2.19,3.05),'under',.34,cut=1.1)
                    for s in (-1,1):
                        p.box((s*11.18,y+1.66,13.07+3.18*i),(4.64,2.03,2.88),'rib',.29,(0,s*-12,s*25))
                        p.box((s*15.45,.81,14.1+3.29*i),(1.7,10,2.8),'strap',.3,(0,s*6,s*4))
                p.box((0,-11.45,17),(1.63,.58,9.29),'rubber',.2)
                p.box((0,-11.69,17),(.41,.37,9.23),'metal',.13)
            with p.local(bone='UpperChest'):
                for s in (-1,1):
                    p.path([(s*6.2,-6.4,54.2),(s*11.1,-5.8,53.8),(s*16.8,-3,51)],
                           [2.22,2.72,3.23],'under',14)
                    for j in range(3):
                        p.box((s*16.02,-2.3,30+j*4.32),(4.92,12.62,3.34),'rib' if bot else 'fold',.64,angles=(0,s*4,s*16))
                p.tube((0,-.64,47.8),(0,-.67,62.3),6.34,'rubber',24,end=6)
    def leg(self,s,k):
        sk,p,b=self.sk,self.c,self.b
        u='UpperLeg'+k;l='LowerLeg'+k;q='Foot'+k
        a,kn,h=sk.pos(u),sk.pos(l),sk.pos(q)
        A=(kn-a).length;B=(h-kn).length
        p.section('02 · 长裤'+k,u)
        def crease(v,i,t):
            v.x*=1+(.006 if self.bot else .023)*sin(11*t+i*1.47)
            v.y*=1+(.009 if self.bot else .019)*sin(9*t+i*.29)
            v.z+=.49*sin(t+i*1.69)
            return v
        with p.local(axis(kn,a)@S(b.legs_width,b.legs_width,A/43)):
            p.loft([(-3.7,5.98,6.01),(-.7,7,6.48),(3.41,7.25,7.45),
                (5.33,7.65,7.23,0,.3),(6.2,7.12,6.95,0,-.32),
                (7.42,7.78,7.65,0,.55),(9.9,7.5,7.11),
                (18,8.51,8.6),(29,9.47,9.66,0,.27),(36,10.02,10.16,0,.49),
                (43,9.36,9.4,0,.21),(48,7.1,7.6)],
                'cloth' if not self.bot else 'welt',24,.86,
                weights=[blend(u,l,.79),blend(u,l,.59),blend(u,l,.21)]+[u]*6+[blend(u,'Hips',.12),blend(u,'Hips',.48),blend(u,'Hips',.88)],morph=crease)
            with p.local(S(s,1,1)):
                seam(p,[(7.47,.7,9.1),(8.66,.71,18),(9.65,.71,29),(10,.91,36)],.18,'strap')
                seam(p,[(-6.94,.9,9.1),(-8.51,.52,18),(-9.58,.04,29),(-9.68,.3,36)],.164,'fold')
                for i in range(3):
                    p.path([(-4.7,-5.89,9.7+i*2),(0,-7.3-i*.16,8.34+i*2),
                         (4.72,-6.53,9.75+i*2)],[.09,.55,.12],'fold',8)
                if (s<0 and self.kit not in ('honor','winter')) or self.heavy:
                    for z0,r in [(15.4,8.59),(29.2,9.81)]:
                        band(p,(0,0,z0),(0,0,z0+3),r,r+.39,2.84,'rubber')
                        p.box((4.35,-r+.6,z0),(2.41,1.01,2.44),'gunmetal',.24,angles=(0,0,23))
                        p.box((4.32,-r+.19,z0),(.57,.59,1.9),'accent',.13,angles=(0,0,23))
                    with p.local(at((9.25,-1.05,22.07),(0,0,82))):
                        p.box((0,-.28,0),(10.54,3.41,16.55),'under',.52,cut=1.4)
                        p.prism([(-4.9,6.4),(-2.85,9.29),(2.87,8.89),(4.87,6.39),(4.76,-4.96),
                                 (2.92,-8.13),(-2.58,-8.13),(-4.92,-5.19)],-2.45,2.53,'plate',.39,'trim')
                        for i in range(3):
                            p.box((-.71,-3.79,3.3-1.42*i),(5.43,.4,.51),'rib',.15,(0,12,0))
                        p.box((0,-3.75,-4.63),(3.51,.46,.84),'accent',.13)
                else:
                    pouch(p,(9.02,-.68,23.66),(11.8,4.26,13.21),(0,0,84),'strap',True,self.kit in ('medic','scout','runner'))
                if self.heavy or self.bot:
                    p.prism([(-6,27),(-3,31),(4,32),(6.38,28.56),(5.49,17.6),(-.5,13.2),(-4.7,16)],
                         -8.6,3.58,'plate',.65,'trim')
                    p.prism([(-5.63,25.12),(-1,26.36),(5.43,24.35),(5.42,21),(-.93,22.3),(-5.65,21.3)],
                          -10.54,.62,'accent',.12)
                elif self.light:
                    p.box((.84,-8.79,22.12),(1.08,.55,10.82),'accent',.14,(0,7,0))
        with p.local(axis(h,kn)@S(b.legs_width,b.legs_width,B/42),bone=l):
            p.loft([(-1.4,4.94,5.29),(6.7,5.71,5.27),(7.92,6.42,6.25),
                 (10.45,6.16,6.44),(11.8,6.75,6.82),(15.2,6.12,6.52),
                 (23,6.88,7.68,0,.88),(30,7.25,7.91,0,1.04),(36,6.88,7.17,0,.45),
                 (40.83,6.25,6.1),(45.01,6.28,6.03)],'fold' if not self.bot else 'rubber',24,.9,
                 weights=[l]*8+[blend(l,u,.04),blend(l,u,.46),blend(l,u,.78)],morph=crease)
            for z0,r in [(24.7,7.2),(35.5,7.33)]:
                band(p,(0,.55,z0),(0,.55,z0+1),r+.38,r+1.02,2.33,'rubber')
                p.box((s*(r+.39),-.49,z0),(1.28,3.2,2.34),'gunmetal',.25)
            p.prism([(-5.57,32.75),(-3.96,35.96),(3.67,36.36),(5.53,32.8),
                 (4.45,16.75),(0,11.9),(-3.28,14.1)],-6.8,2.82,'under',.38,'plate')
            p.prism([(-4.62,31.1),(-2,34.08),(3.91,32.65),(3.53,17.52),
                 (.51,14.77),(-2.15,16.65)],-8.29,1.54,'plate' if self.heavy else 'rib',.37,'trim')
            p.box((s*2.34,-9.09,27.7),(.69,.44,7.32),'accent' if not self.light else 'trim',.1,angles=(0,5*s,0))
            if self.bot:
                for i in range(4):p.box((s*2.55,-9.25,18+i*1.34),(3,.39,.61),'metal',.06)
            p.orb((0,-4.75,40.92),(7.72,4.31,8.16),'rubber',20,10,power=.8)
            p.prism([(-6.46,44.24),(-3.73,47.94),(3.75,47.94),(6.48,44.24),(5.83,37.16),
                 (2.98,33.63),(-3.19,33.63),(-6,37.46)],-7.81,4.2,'plate',.87,'trim')
            p.prism([(-4.13,43.71),(-2.97,45.03),(2.83,45.03),(4.18,43.71),
                 (3.49,39.07),(0,36.74),(-3.49,39.07)],-9.96,1.25,'under',.35,'gunmetal')
            for j in (-1,1):stud(p,j*4.66,-9.82,44,.46)
            if s==1 or self.heavy:
                badge(p,(0,-10.61,41.29),1.6,'accent')
            else:
                p.box((0,-10.56,41.17),(5.58,.21,1.09),'trim',.08)

    def boot(self,s,k):
        p=self.c;b=self.b
        foot='Foot'+k;toe='Toes'+k
        base=self.sk.pos(foot)
        p.section('03 · 行进靴'+k,foot)
        with p.local(T(base)@S(s*b.legs,b.legs,b.legs)@R('Z',3.5)@T((0,0,-8.7))):
            base_profile=[(-5.1,7.39),(-6.45,4.97),(-6.59,-2.14),(-7.31,-11.57),
                (-7.02,-16.97),(-4.27,-20.08),(.91,-20.66),
                (5.28,-19.08),(7.04,-15.73),(6.39,-9.95),(5.96,.48),(5.54,6.03),(3.17,7.81),(-2.79,7.89)]
            # Low lugs are separated from the moulded midsole.
            for i in range(7):
                y=5.39-i*3.85
                for side in (-1,1):
                    with p.local(bone=toe if y<-12.4 else foot):
                        p.box((side*3,y,.61),(5.65 if i<6 else 4.5,2.82,1.19),'rubber',.18,(0,0,side*9))
            rings=[]
            for z,d in [(1.05,.96),(1.41,1.01),(2.75,1.007),(3.48,.968),(4.27,.973),(4.62,.94)]:
                rings.append([(x*d,(y+6)*d-6,z+max(-y-14,0)*.151) for x,y in base_profile])
            def flex(v):
                w=ease((base.y-v.y-9.45*b.legs)/(7.9*b.legs))
                return blend(foot,toe,w)
            with p.local(bone=flex):
                p.grid(rings,'rubber',False,['void','rubber','welt','gunmetal','rubber'])
                p.loft([(3.86,6.12,12.96,0,-5.82),(5.81,6.34,13.2,0,-5.72),
                     (7.19,6.32,12.01,0,-5.15),(9.4,6.05,9.37,0,-3.21),(13,5.75,7.25,0,-.67),
                     (17.1,6.28,6.65,0,.06),(19.29,6.1,6.4,0,.36)],'welt',24,.69)
                p.loft([(4.82,6.49,5.21,0,-14.09),(5.7,6.64,5.52,0,-14.35),
                     (7.94,6.11,5.05,0,-14.26),(8.85,4.84,3.27,0,-13.43)],'gunmetal' if self.bot else 'rubber',
                       18,.67,bands=['rib',None,'welt'])
                for i in range(3):
                    p.box((4.04-i*.63,-18.11-i*.62,6.23),(.51,.83,1.88),'welt',.1,angles=(-16,0,-18))
            p.orb((0,-8.25,12.35),(4.06,2.82,6.27),'rubber',16,8,angles=(26,0,0),power=.71)
            for i in range(4):
                for j in (-1,1):
                    p.path([(j*4.17,-9.36+i,9.14+i*1.69),(0,-11.19+i*.94,10.21+i*1.69),(-j*3.55,-8.55+i,11.24+i*1.69)],
                           .235,'strap',7)
                p.tube((3.55,-9.48+i,9.52+i*1.65),(4.08,-9.4+i,9.72+i*1.65),.48,'metal',9)
            p.prism([(-5.2,12),(-4.47,16.96),(4.41,17.11),(5.01,13.24),(3.05,10.03),(-3.29,10.06)],
                  6.08,2.46,'gunmetal',.36)
            band(p,(0,0,16),(0,0,17),6.73,7.38,2.74,'rubber')
            band(p,(0,.07,19.03),(0,0,20),6.89,7.24,1.68,'welt')
            p.box((6.28,-2.32,15.91),(1.68,5.57,2.59),'plate',.25,(0,0,-12))
            p.box((7.11,-2.51,16.05),(.54,2.28,1.26),'accent',.15,(0,0,-12))
            p.box((5.94,1.8,8.08),(1.46,7.46,4.68),'rubber',.35,(12,0,4))
    def arm(self,s,k):
        p=self.c;sk=self.sk;b=self.b
        a='UpperArm'+k;f='LowerArm'+k;h='Hand'+k;t='Shoulder'+k
        q,e,w=sk.pos(a),sk.pos(f),sk.pos(h)
        p.section('04 · 袖片'+k,a)
        sleeve='under' if self.bot else 'cloth'
        def wrinkle(v,i,t):
            v.x*=1+.019*cos(t*9+i)
            v.y*=1+.014*sin(t*7+i*.5)
            v.z+=.46*sin(t*2+i*1.7)
            return v
        with p.local(axis(e,q)@S(b.bulk,b.bulk,b.elbow/32.4)):
            p.loft([(-4.54,3.9,4.33),(-1,5.77,5.48),(1.32,5.53,5.78),
                    (2.45,6.07,6.29),(3.74,5.51,5.62,0,-.45),
                    (5.4,6.26,6.22),(12.02,6.86,7.02),(17.5,6.43,7.15),
                    (21.93,6.92,7.4),(27.92,8.01,8.23),(32.9,7.9,7.78),
                    (36.46,6.08,6.32),(38.97,3.78,4.16)],sleeve,22,.94,True,
                    weights=[blend(a,f,.83),blend(a,f,.54),blend(a,f,.34),blend(a,f,.24),a,a,a,a,a,a,
                        blend(a,t,.27),blend(a,t,.51),blend(a,t,.8)],morph=wrinkle)
            with p.local(S(s,1,1)):
                band(p,(0,0,15.93),(0,0,17),6.96,7.55,2.36,'rubber' if not self.warm else 'accent')
                band(p,(0,0,9.43),(0,0,12),6.97,7.09,1.12,'strap' if self.kit!='honor' else 'accent')
                p.box((7.12,-1.65,15.28),(1.53,4.08,5.82),'rib',.46,(0,3,-14))
                p.box((7.82,-2,15.66),(.51,2.12,2.79),'gunmetal',.18,(0,3,-14))
                p.box((8.07,-2.18,16.34),(.39,1.45,.51),'glow',.15,(0,3,-14))
                if self.warm or self.kit=='scout':
                    for j in range(3):
                        band(p,(0,0,29+j*3),(0,0,33+j*3),8.4,8.72,2.7,'strap','fold')
                elif self.light:
                    p.orb((1.37,0,27.93),(7.91,8.23,9.69),'under',18,9,power=.79)
                    p.box((7.18,.06,29.66),(4.67,11.04,12.59),'plate',1.16,(0,-9,0),cut=1.67)
                    p.box((9.45,.15,29.6),(.74,8.61,3.17),'accent',.32,(0,-9,0))
                else:
                    length=1.16 if self.heavy else 1.
                    with p.local(T((.72,0,28.6))@S(length)):
                        p.loft([(-9.21,7.22,7.89,1.54,.31),(-7.7,7.83,9.07,1.43,0),
                             (-4.24,8.93,9.11,1.17,0),(4.48,9.17,9.44),(8.37,7.64,7.95,-.64,0),
                             (10.93,5.34,5.79,-1.3,0),(11.87,2.89,3.61,-1.41,0)],
                            'plate',20,.76,True,bands=['rib','under',None,None,'plate','trim'])
                        with p.local(R('Z',77)):
                            p.prism([(-6.68,-1.71),(-6.07,5.75),(-4.08,8.02),(3.06,8.56),
                                     (6.71,6.27),(7.15,-2.12),(5.13,-5.55),(-3.57,-5.55)],
                                  -8.19,3.16,'under',.59,'trim')
                            p.prism([(-5.72,1.61),(-4.74,5.5),(-.89,7.22),(3.22,5.89),(5.72,1.62),
                                 (4.54,-2.81),(-3.45,-3.11)],-9.72,1.24,'plate',.32)
                            badge(p,(0,-10.41,1.62),2.83,'accent' if s==-1 else 'white')
                            for j in (-1,1):stud(p,4.95*j,-9.8,-2.8,.38)
                            p.box((0,-9.78,-4.59),(6.83,.42,.82),'accent',.18)
                        if self.heavy:
                            for j in range(2):
                                p.box((5.8-j,-1.4,7.7+2.06*j),(5.06,12.46,1.86),'under' if j==0 else 'plate',.5,(0,22,4),cut=1.61)
            p.orb((0,1.92,1.2),(5.66,5.51,5.43),'rubber',16,8,power=.87)
        with p.local(axis(w,e)@S(s*b.hands,b.hands,b.forearm/26.75),bone=f):
            p.loft([(-2.79,3.87,3.38),(0,4.31,3.26),(3.15,4.38,3.66),
                 (7.11,4.59,4.35),(12.78,5.51,5.29),(17.03,6.25,5.84),
                 (21.76,6.04,5.83),(24.78,5.18,4.95),(28.91,4.35,4.55)],'fold' if not self.bot else 'welt',20,.86,
                  weights=[blend(f,h,.72),blend(f,h,.43),f,f,f,f,f,blend(f,a,.19),blend(f,a,.74)])
            band(p,(0,0,3.43),(0,0,5),4.91,4.36,2.83,'rubber')
            band(p,(0,0,18.76),(0,0,20),6.35,6.26,2.09,'welt')
            p.box((3.98,0,12.56),(4.21,8.6,15.51),'rubber',.67,(0,7.9,0),cut=1.51)
            with p.local(at((5.05,0,12.36),(0,0,90))@R('X',8.08)):
                m='plate' if self.kit!='duel' else 'accent'
                p.prism([(-4.27,-5.91),(-4.91,5.27),(-3.6,8.17),(2.73,9.52),(4.41,6.11),
                         (3.75,-6.15),(.26,-8.11)],-.54,2.29,m,.47,'trim')
                if s>0 or self.bot:
                    p.box((-.2,-1.72,.28),(6.39,1.41,9.68),'gunmetal',.32,cut=.83)
                    p.box((-.18,-2.45,.72),(5.49,.39,7.71),'glass',.14)
                    for j in range(4):
                        p.box((-1.97+j*.69,-2.69,.96),(.41,.14,[4.26,5.53,2.27,3.32][j]),'glow' if j in (0,2) else 'visor',.05)
                    p.hoop((1.17,-2.73,2.88),Y,.69,.13,'glow',14,6)
                    for j in range(3):
                        p.box((.74+j*.52,-2.73,-.9),(.22,.11,1.24),'flare',.02)
                    stud(p,0,-2.56,-3.76,.48)
                else:
                    for j in range(4):
                        p.box((0,-1.7,4.76-j*2.53),(5.94,.79,1.93),'under',.22,(0,12,0),cut=.75)
                        p.box((-.27,-2.08,4.74-j*2.52),(3.74,.27,.73),'rib',.08,(0,12,0))
                    p.box((.32,-1.69,-5.22),(4.54,.55,1.29),'accent',.17,(0,15,0))
            p.box((0,4.97,24.26),(10.29,3.42,9.88),'gunmetal',1.12,cut=2.35)
            if not self.bot:
                p.orb((4.09,1.74,26.26),(2.36,4.88,4.35),'rubber',16,8,power=.78)
                p.tube((5.16,1.57,26.52),(6.62,1.57,26.52),3.74,'under',14,end=3.43,be=.27)
                p.tube((6.42,1.57,26.52),(6.95,1.57,26.52),2.81,'gunmetal',12,end=2.69,be=.14)
                p.tube((6.79,1.57,26.52),(7.16,1.57,26.52),1.63,'rib',8,end=1.46,be=.075)
                p.tube((7.12,1.57,26.52),(7.34,1.57,26.52),.83,'accent',8,be=.055)
            if self.bot:
                p.tube((3.93,0,26.32),(6.21,0,26.32),4.6,'metal',14)
                p.tube((6.17,0,26.32),(6.76,0,26.32),3.62,'rubber',14)
                p.hoop((6.8,0,26.32),X,2.24,.37,'glow')

    def hand(self,s,k):
        p=self.c;sk=self.sk;b=self.b
        p.section('05 · 操作手套'+k,'Hand'+k)
        h='Hand'+k
        palm=sk.rest(h)
        with p.local(palm@S(b.hands,b.hands,b.hands*s)):
            # Dorsal surface = local +Z, thumb lies along +X.
            p.orb((0,4.85,0),(4.28,5.76,1.79),'rubber',20,10,power=.71)
            p.orb((1.72,4.68,-.98),(2.62,3.53,1.55),'welt',14,8,power=.87)
            p.orb((-2.11,4.41,-.66),(2.13,4.08,1.32),'welt',14,8,power=.85)
            p.box((-.13,4.65,1.59),(7.34,5.6,1.01),'under',.32,angles=(0,2,7),cut=1.04)
            p.box((0,4.79,2.18),(5.03,2.73,.62),'plate',.22,angles=(0,4,8),cut=.71)
            for i in (-1,1):
                p.box((i*.71-.1,4.72,2.51),(.68,1.68,.24),'accent',.06,(0,4,-24))
            for i in range(4):
                p.orb((3.02-i*2.03,8.13+.53*sin(i*1.78),1.47),(.91,1.18,.74),'gunmetal',10,6,power=.76)
            p.orb((0,.69,0),(4.38,2.01,2.69),'welt',18,8,power=.76)
        for digit in DIGITS:
            thumb=digit=='Thumb'
            radius=(1.28 if thumb else .94 if digit=='Little' else 1.046)*b.hands
            for j in range(3):
                key=digit+str(j+1)+k
                length=sk.j[key].size
                name='metal' if self.bot else 'welt' if j==0 else 'rubber'
                r=radius*(1.09-.094*j)
                with p.local(sk.rest(key),bone=key):
                    p.orb((0,length*.49,0),(r,length*.5+r*.78,r*1.045),name,12,8,power=.735)
                    if j<2:
                        p.orb((0,length-.18,0),(r*.99,r*1.05,r*1.07),'rubber',10,6,power=.81)
                        if thumb:
                            p.box((0,length*.55,s*r*.86),(r*1.27,length*.54,.52),'plate',.13)
                        else:
                            p.box((0,length*.54,s*r*.91),(r*1.5,length*.67,.59),'gunmetal' if j else 'plate',.18,cut=.36)
                            p.box((0,length*.37,s*r*1.19),(r, .26,.14),'under',.045)
                    else:
                        p.orb((0,length*.63,-s*r*.26),(r*.97,length*.53,r*.84),'ink' if self.bot else 'void',10,6)
    def vest(self):
        p=self.c
        p.section('06 · 胸前挂载','Chest')
        with p.local(self.body):
            over='plate' if not self.warm else 'strap'
            for s in (-1,1):
                with p.local(S(s,1,1),'UpperChest'):
                    p.path([(9.12,-12.04,37.55),(10.16,-11.67,45.15),(10.93,-9.49,51.47),
                      (11.67,-6.28,54.63),(12.2,-2.66,55.77),(12.24,3.37,55.86),
                      (11.75,7.57,53.55),(11.05,10.53,48),(10.38,12.6,40.41)],
                      [(3.78,1.23),(3.71,1.34),(3.55,1.31),(3.37,1.33),(3.46,1.26),(3.43,1.25),
                      (3.42,1.28),(3.8,1.31),(3.71,1.4)],'rubber',16)
                    p.box((10.19,-11.61,47.87),(6.42,2.95,7.45),'under',.45,(-16,7,16))
                    p.box((10.14,-13.04,48.07),(4.94,1.18,3.82),'metal',.41,(-16,7,16))
                    p.box((10.18,-13.68,48.13),(3.56,1.02,2.46),'void',.23,(-16,7,16))
                    p.box((10.23,-14.21,48.45),(2.37,.57,.83),'accent',.2,(-16,7,16))
                    for j in range(3):
                        p.box((11.71,-4.83+j*3.83,55.02+j*.35),(6.24,3.47,1.89),'plate',.5,(-6,8,-2),cut=.91)
            # The chest shell is intentionally separate from the abdominal belt.
            with p.local(bone='Chest'):
                p.prism([(-16.37,24.27),(-16.49,39.91),(-10.52,46.6),(10.44,46.6),(16.46,39.91),
                     (16.41,24.27),(10.69,21.34),(-10.69,21.34)],-11.81,5.21,'rubber',1.02,'under')
                p.prism([(-15.88,28.12),(-15.78,39.06),(-9.89,45.11),(-3.51,44.53),
                    (0,43.26),(3.51,44.53),(9.89,45.11),(15.77,39.06),(15.89,28.12),
                    (10.69,24.23),(0,22.14),(-10.61,24.23)],-14.16,3.31,over,.73,'trim')
                if self.heavy or self.kit in ('line','duel','medic','runner'):
                    for s in (-1,1):
                        with p.local(S(s,1,1)):
                            p.prism([(.79,41.76),(8.52,43.6),(14.54,38.59),(14.54,33.95),(6.41,29.27),(.79,31.87)],
                             -16.17,2.25,'under',.57,'trim')
                            p.prism([(1.5,40.73),(8.12,42.43),(13.57,38.23),(13.57,36.84),(7.47,34.47),(1.5,35.79)],
                             -17.38,1.16,over,.33,'plate')
                            p.prism([(1.49,35.75),(7.06,34.21),(13.52,36.72),(13.52,35.16),
                                     (7.04,32.77),(1.51,34.3)],-17.61,.73,'accent',.15)
                            for i in range(2):stud(p,12.1-2.1*i,-18.02,38.18+i*.64,.32)
                    p.box((0,-17.33,37.25),(4.97,2.48,7.72),'rib',.51,cut=1.19)
                    p.box((0,-18.53,37.55),(3.95,.88,4.73),'gunmetal',.36)
                    if self.kit=='medic':
                        for w,h in [(3.25,1.15),(1.15,3.25)]:p.box((0,-19.08,37.67),(w,.29,h),'white',.05)
                    else:badge(p,(0,-19.03,37.67),1.49,'glow',True)
                    if self.heavy:
                        for j in range(3):
                            p.prism([(-12.31,30.6-j*3.52),(-5.56,29.34-j*3.52),(0,27.65-j*3.52),
                                 (5.56,29.34-j*3.52),(12.31,30.6-j*3.52),(11.04,27.13-j*3.52),
                                 (0,23.47-j*3.52),(-11.04,27.13-j*3.52)],
                                 -15.72+j*.46,2.67,'plate' if j!=1 else 'under',.49,'trim')
                            p.box((0,-17.19+j*.46,26.03-j*3.52),(2.1,.65,.91),'glow' if self.bot else 'metal',.13)
                    else:
                        for j in range(3):
                            p.box((0,-16.17+j*.17,29.08-2.08*j),(19.2-j*1.12,1.24,1.41),'strap',.21)
                            for x in [-7,-3.5,0,3.5,7]:p.box((x,-16.79+j*.17,29.08-2.08*j),(.41,.32,1.36),'fold',.12)
                else:
                    for i in range(3):
                        p.box((0,-16.07,37.11-i*3.31),(25,1.59,2.35),'strap' if not self.warm else 'fold',.34)
                        for x in (-10,-6,-2,2,6,10):
                            p.box((x,-16.91,37.11-i*3.31),(.52,.55,2.37),'rubber',.14)
                    p.box((0,-16.43,41.08),(13.28,.96,3.31),'rib',.37)
                    for x in (-4.34,-2.15,.04,2.23,4.4):
                        p.box((x,-16.96,41.05),(1.17,.23,1.82),'accent' if x<1 else 'trim',.05,(0,17,0))
                    if self.kit in ('patrol','winter','comms'):
                        for i in range(3):
                            pouch(p,((i-1)*8.3,-16.39,26.66),(7.74,5.46,12.83),(0,0,0),
                                  'under' if i%2 else 'strap',stripe=i==2)
                    else:
                        pouch(p,(6.09,-16.96,28.33),(11.79,4.31,11.73),(0,0,4),'rubber',False,True)
                        pouch(p,(-5.68,-16.97,29.44),(7.91,5.06,14.07),(0,-7,-7),'under',True)
                    badge(p,(-8.4,-17.22,37.15),1.61,'white')
                if self.kit in ('comms','patrol','ranger','scout'):
                    p.box((13.31,-12.82,41.42),(6.12,5.24,10.91),'gunmetal',.53,(-11,9,18))
                    p.tube((14.34,-11.75,45.03),(15.13,-11.23,54.29),.47,'rubber')
                    p.path([(14,-12,45.93),(16.4,-8.01,49.17),(13.71,2.14,53.7),(9,5,56.03)],
                          .42,'welt',10)
                    for j in range(3):p.box((13.17,-15.38,44.11-j*1.64),(3.43,.81,.61),'glow' if j==0 else 'rubber',.15,(-10,6,18))

    def belt(self):
        p=self.c
        p.section('07 · 勤务带','Hips')
        with p.local(self.body@S(1.085 if self.slim else 1,1,1)):
            p.loft([(2.71,18.13,11),(3.72,18.63,11.84),(8.83,17.88,11.81),
                (10.23,16.97,10.98)],'rubber',28,.8,bands=['rib',None,'gunmetal'])
            p.box((0,-11.66,6.43),(10.6,3.4,6.06),'gunmetal',.76,cut=1.38)
            p.box((0,-13.26,6.5),(8.59,1.35,4.02),'rubber',.43)
            p.box((0,-13.93,6.47),(5.97,1.2,2.05),'metal',.24)
            p.box((.04,-14.53,6.48),(2.31,.37,1.49),'accent',.09)
            for s in (-1,1):
                with p.local(S(s,1,1)):
                    p.box((6.89,-11.71,6.14),(1.84,1.37,6.81),'strap',.36,(0,0,12))
                    for j in range(3):
                        p.box((6.99,-12.34,8.1-j*1.71),(1.48,.47,.43),'fold',.11,(0,0,12))
                    if self.heavy or (s<0 and self.idx%2):
                        for i in range(2):
                            c=V((11.34+3.57*i,-11.44+2.08*i,4.93))
                            p.tube(c-Z*5.08,c+Z*5.21,2.06,'under',16,be=.24)
                            for h in (-3.36,2.77,4.61):
                                p.tube(c+Z*h,c+Z*(h+.83),2.21,'accent' if h>3 else 'rubber',16)
                            p.tube(c+Z*5.23,c+Z*6.36,1.27,'metal',14)
                    else:
                        pouch(p,(12.32,-10.3,4.64),(8.83,4.66,10.3),(0,0,27),'strap',s==1,self.kit=='medic')
                    if not self.light:
                        pouch(p,(17.71,.88,5.18),(9.35,5.24,10.73),(0,0,89),'under',False)
                    p.box((16.74,6.4,6.26),(2.58,2.7,6.37),'gunmetal',.39,(0,0,27))
                    pouch(p,(10.82,10.27,4.44),(10.01,5.28,9.35),(0,0,151),'strap',False,True)
                if self.kit in ('winter','duel','honor','hunter'):
                    with p.local(S(s,1,1)@R('Z',136)):
                        length=17+((self.idx+s*4)%14)
                        p.prism([(-7.4,1.57),(6.91,3.16),(8.17,-length*.85),
                           (5.11,-length-2.7),(-.41,-length+1.55),(-5.34,-length-1.8)],
                            -19.1,2.5,'cloth',.45,'strap')
                        p.prism([(-5,2.76),(-2.33,2.76),(.55,-length+.38),(-3.12,-length+.44)],
                            -20.34,.64,'accent',.17)
    def pack(self):
        p=self.c
        p.section('08 · 背负','Chest')
        with p.local(self.body@R('Z',180)):
            p.box((0,-12.06,35.93),(29.74,6.38,31.34),'rubber',1.66,cut=3.25)
            if self.kit in ('machine','honor','fortress'):
                p.box((0,-16.37,36.14),(24.82,11.66,34.67),'under',1.39,cut=3.62)
                p.prism([(-10,49.33),(-4.71,53.02),(4.71,53.02),(10,49.33),(9.45,24.16),
                          (1.32,20.73),(-8.11,24.99)],-21.1,5.17,'plate',.9,'trim')
                for j in range(5):
                    p.box((0,-23.76,42.71-j*3.37),(14.25-j*.45,1.1,2.55),'rib',.34)
                    p.box((0,-24.21,42.62-j*3.37),(11.29-j*.61,.44,1.02),'void',.08)
                for s in (-1,1):
                    p.box((s*12.2,-16.86,37.17),(5.55,9.42,29.7),'gunmetal',1.17,(0,-s*8,0),cut=1.99)
                    p.box((s*12.2,-21.39,37.27),(2.06,1.47,21.32),'glow',.48,(0,-s*8,0))
                badge(p,(0,-23.76,47.89),3.56,'accent')
            elif self.light:
                p.prism([(-12.36,46),(-6.71,53.36),(8.26,52.23),(12,43.67),(9.26,26.27),(0,19.37),(-10.05,26.88)],
                     -15.36,4.27,'plate',.82,'trim')
                for i in range(3):
                    p.box((0,-17.43,44.91-i*4.98),(5.36-i*.64,2.45,3.43),'gunmetal',.59)
                    p.box((0,-18.74,44.87-i*4.93),(1.76,.46,1.11),'glow',.15)
                if self.kit in ('hunter','duel'):
                    p.box((-8.47,-17.88,34.29),(9.38,8.04,32.33),'rib',1.05,(0,-15,0),cut=2.5)
                    for j in range(3):
                        p.tube((-10.61+j*2.22,-18.01,47.19),(-14.22+j*2.29,-18.07,58.45-1.54*j),.92,'gunmetal',12)
                        p.box((-13.83+j*2.29,-18.07,56.5-1.54*j),(1.97,2.05,2.77),'accent',.31,(0,-17,0))
            else:
                p.box((0,-17.8,35.39),(25.37,13.45,32.92),'fold',2.01,cut=4)
                pouch(p,(0,-23.7,28.73),(21.76,8.72,14.3),m='strap',stripe=self.kit=='medic',zipper=True)
                pouch(p,(0,-23.36,44.91),(20.61,6.73,13.11),m='under',stripe=True)
                for s in (-1,1):
                    p.box((s*8.81,-25.94,44.95),(2.16,2.26,15.48),'rubber',.45)
                    p.box((s*8.85,-27.09,42.15),(2.68,1.56,2.69),'metal',.35)
                    p.tube((s*13.65,-17.02,24.65),(s*13.65,-17.02,40.65),2.91,'plate',16,be=.55)
                    p.tube((s*13.65,-17.02,40.66),(s*13.65,-17.02,43.58),1.91,'rubber',12)
                if self.kit=='comms':
                    for s in (-1,1):
                        p.tube((s*10.5,-15.48,47.36),(s*12.94,-15.48,69+s*4),.54,'gunmetal',9,end=.27)
                        p.tube((s*12.71,-15.48,68+s*4),(s*12.96,-15.48,69+s*4),.48,'warn',9)
                if self.warm:
                    p.tube((-13.96,-18.8,51.64),(13.96,-18.8,51.64),5.26,'strap',18,be=.93)
                    for s in (-1,1):p.tube((s*8.7,-18.8,51.64),(s*11.36,-18.8,51.64),5.53,'rubber',18)
    def neck(self):
        p=self.c
        p.section('09 · 领甲','UpperChest')
        with p.local(self.body):
            for i in range(3):
                band(p,(0,-.46,55.29+1.88*i),(0,-.46,58.45+1.88*i),8.41-.37*i,7.89-.33*i,
                    1.77,'rubber' if not self.bot else 'gunmetal','rib')
            if self.warm or self.kit in ('hunter','scout','duel','honor'):
                for i in range(3):
                    with p.local(at((0,-.32,54.71+i*1.66),(i*3,i*4-4,0))):
                        p.hoop((0,0,0),Z,10.36-i*.68,2.31,'strap' if i!=1 else 'cloth',30,10,.87)
                p.prism([(-9.1,52.9),(7.83,56.77),(10.76,51.92),(6.57,47.81),(-3.13,45.42),(-8.66,49.73)],
                        -10.32,3.92,'strap',.68,'fold')
                p.path([(-6.61,-12.31,52.14),(-.34,-12.08,48.71),(7.51,-12.06,52.88)],.43,'accent')
            if self.heavy:
                for s in (-1,1):
                    with p.local(S(s,1,1)@R('Z',48)):
                        p.prism([(-5.91,58.41),(.85,61.1),(8.62,60.2),(8.21,54.44),(-3.12,52.8)],-10.47,3.78,'plate',.71,'trim')
                        p.box((1.3,-12.33,57.7),(6.13,.58,1.03),'accent',.16,(0,-10,0))
