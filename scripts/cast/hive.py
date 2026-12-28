"""An original family of armoured organisms for the Archive 16 motion studies.

The shell, musculature, quills, masks and dorsal organs are all new lofts.
Skinning uses the same biped vocabulary as the operators plus ten appendage bones.
"""
from .rig import *
from .strain import *
from .tailor import blend

def pigments(role):
    dark,plate,ivory,bright,light=role.colors
    return {**BASE,
      'base':(dark,.06,.53),'veil':(shade(dark,1.55),.08,.47),
      'sinew':(shade(plate,.76),.07,.48),'meat':(shade(plate,.94),.055,.57),
      'horn':(ivory,.22,.34),'root':(shade(ivory,.58),.24,.4),
      'shell':(plate,.36,.275),'enamel':(shade(plate,1.27),.39,.32),
      'shard':(shade(ivory,.83),.39,.31),'glass':(shade(dark,.63),.48,.18),
      'glow':(bright,.08,.24,2.31),'warm':(bright,.035,.34,.64),
      'heart':(light,.025,.29,3.41),'core':(shade(bright,.64),.42,.28,.51),
      'membrane':(shade(plate,.9),.08,.46),'crest':(shade(ivory,1.06),.21,.27)
    }

def horn(p,pts,r,mat='horn',flute=.045,mark=True,ns=12):
    """Bent taper with a counter-colour root and growth rings."""
    v=list(map(V,pts))
    assert len(v)==4
    def cubic(t):
        return v[0]*(1-t)**3+v[1]*3*t*(1-t)**2+v[2]*3*t*t*(1-t)+v[3]*t**3
    knots=[0,.083,.16,.28,.41,.54,.66,.79,.9,.965,1]
    width=[.73,1,.97,.84,.76,.58,.45,.34,.18,.11,.014]
    p.path([cubic(t) for t in knots],[r*k for k in width],mat,ns,sm=mat!='shard',flute=flute,facets=4)
    if mark:
        for t,w,band in [(.061,1.06,'base'),(.144,1.008,'root'),(.21,.94,'glow')]:
            p.tube(cubic(t-.024),cubic(t+.018),r*w,band,14,end=r*(w-.026),be=min(.11,r*.028))
def bud(p,c,r,color='glow',scale=(1,1,1),cap=True):
    with p.local(T(c)@S(*scale)):
        p.orb(O,(1.32*r,.96*r,1.21*r),'glass',14,8,power=.9)
        p.orb((0,-.48*r,0),(r,.74*r,r),color,14,8)
        if cap:p.orb((-.18*r,-1.15*r,.18*r),(.38*r,.21*r,.42*r),'heart',10,7)
def node(p,c,r,steps=8,spin=0):
    with p.local(T(c)@S(r)@R('Y',spin)):
        p.orb(O,(1.29,.73,1.32),'glass',20,10,power=.9)
        p.hoop((0,-.55,0),Y,1.06,.16,'root',32,8)
        p.hoop((0,-.61,0),Y,.91,.087,'glow',28,8)
        for j in range(steps):
            with p.local(R('Y',j*360/steps)):
                p.prism([(-.371,1.11),(-.081,1.63),(.288,1.13),(.166,.81),(-.136,.72)],
                     -.71,.37,'horn' if j%2 else 'shell',.072,'shard')
        p.orb((0,-.68,0),(.77,.54,.79),'core',18,11)
        p.orb((0,-1.12,0),(.535,.37,.536),'glow',16,10)
        p.orb((0,-1.33,0),(.323,.39,.373),'heart',16,9)
def ridge(p,pts,r=1,m='glow'):
    values=[r*(.12+.88*sin(pi*i/(len(pts)-1))**.61) for i in range(len(pts))]
    p.path(pts,values,m,8)
def leaf(p,points,r,material='shell',stripe='enamel',hint=X,wave=0,light=False):
    # Anisotropic shell plates follow a wide ridge and taper to a sharp end.
    m=[V(a) for a in points]
    path=[]
    for j in range(12):
        t=j/11
        v=m[0]*(1-t)**3+m[1]*(3*t*(1-t)**2)+m[2]*(3*t*t*(1-t))+m[3]*t**3
        path.append(v)
    w=[.41,.76,.934,1,.973,.867,.76,.62,.49,.32,.168,.014]
    r0,r1=r if type(r)==tuple else (r,r*.42)
    p.path(path,[(r0*x,r1*x) for x in w],material,14,hint=hint,flute=wave,facets=4)
    if stripe:
        stripe_pts=[]
        for i,v in enumerate(path):
            d=path[min(i+1,11)]-path[max(0,i-1)]
            normal=d.cross(V(hint)).normalized()
            if stripe_pts and normal.dot(stripe_pts[-1][1])<0:normal.negate()
            stripe_pts.append((v,normal))
        for s in (-1,1):
            ps=[v+n*(w[i]*r1*s*.93) for i,(v,n) in enumerate(stripe_pts)]
            p.path(ps,[r0*x*.115 for x in w],stripe,8)
            if light:ridge(p,[ps[j]+stripe_pts[j][1]*s*.38 for j in range(3,9)],.23,'glow')
def flare(p,origin,r,mat='horn',long=1.,angle=0):
    with p.local(at(origin,(0,angle,0))@S(r,r,r*long)):
        p.loft([(0,.72,.73),(.62,1.11,1.01),(1.42,.89,.82,.1,.09),
                (2.87,.58,.54,.42,.47),(4.13,.27,.3,.62,1.02),(5.08,.013,.015,.75,1.79)],
                mat,9,.9,False,['root','shell',mat,'shard',mat])
def wing(p,a,b,c,d,weight=.34,material='membrane',fold=0):
    # A closed pleated membrane (two sheets, bound sides and ridge).
    q0,q1,q2,q3=map(V,(a,b,c,d))
    surf=[]
    for j in range(9):
        t=j/8
        lo=q0.lerp(q1,t)
        hi=q3.lerp(q2,t)
        row=[]
        normal=(hi-lo).cross(q1-q0).normalized()
        for i in range(6):
            u=i/5
            v=lo.lerp(hi,u)
            v.y+=sin(pi*u)*sin(pi*t)*fold
            v.z-=2.03*t*t*sin(pi*u)
            row.append(v)
        # Two shallow surfaces meet along the edges.
        surf.append([v+normal*weight*.5 for v in row]+[v-normal*weight*.5 for v in reversed(row)])
    p.grid(surf,material,True)
    p.path([q0,q1],[.86,.41],'root',9)
    p.path([q1,q1.lerp(q2,.5)-Z*1.94,q2],[.41,.52,.32],'horn',9)
    p.path([q3,q2],[.76,.36],'root',9)
    for i in range(1,5):
        p.path([surf[k][i] for k in range(1,8)],[.26,.34,.4,.35,.31,.21,.07],
             'warm' if i%2 else 'enamel',8)

class Brood:
    def __init__(self,r,sk):
        self.r=r;self.k=r.kind;self.sk=sk;self.b=sk.b
        self.c=Sculpt(r.uid,pigments(r))
        self.crown=self.k in ('eclipse','matron')
        self.slim=self.k in ('wind','vine','silk','orchid')
        self.strong=self.k in ('iron','choir')
        self.iron=self.k =='iron'
        self.queen=self.k in ('silk','orchid')
        self.ancient=self.k in ('matron','eclipse')
    def draw(self):
        self.trunk()
        for s,k in SIDES:
            self.stride(s,k);self.talons(s,k)
            self.claw(s,k);self.grasp(s,k)
            self.cape(s,k)
        self.spine()
        self.skull()
        return self.c
    def trunk(self):
        p=self.c;b=self.b
        w=b.bulk
        p.section('01 · 脊椎外膜','Hips')
        with p.local(T((0,0,b.hip))@S(w,w,b.torso/52)):
            a=b.hunch/w
            def twist(v,i,t):
                v.x*=1+.047*cos(t*6+i*.45)
                v.y+=.42*sin(5*t+.39*i)
                return v
            wide=1.122 if self.strong else .945 if self.queen else 1.
            p.loft([(-8,7.3,6.4,0,1.25),(-5,13.29,9.12,0,1.42),
              (-1.73,16.49,10.2,0,1.07),(4.47,16.52,10.61),
              (9.51,14.17,9.11,0,-a*.041),(14.49,12.51,9.26,0,-a*.136),
              (19.64,12.92,9.32,0,-a*.196),(24.86,15.3*wide,10.21,0,-a*.31),
              (29.16,17.33*wide,11.54,0,-a*.41),(35.1,19.33*wide,12.96,0,-a*.552),
              (41.69,21.74*wide,13.6,0,-a*.695),(47.67,23.12*wide,12.98,0,-a*.81),
              (52.33,19.3*wide,11.52,0,-a*.95),(56.12,13.47,8.76,0,-a*.991),(59.13,7.66,7.4,0,-a)],
              'base',32,.93,morph=twist,weights=['Hips']*5+[blend('Hips','Spine',.64),'Spine',
              blend('Spine','Chest',.54),'Chest','Chest',blend('Chest','UpperChest',.36)]+['UpperChest']*4)
            p.orb((0,-6.43,2.61),(11.73,5.49,10.76),'veil',20,10,power=.78)
            for i in range(4):
                y=-11.13+i*.52
                p.prism([(-8.21+i,7.62-i*3.22),(0,5.38-i*3.22),(8.21-i,7.62-i*3.22),
                         (6.34-i,3.5-i*3.22),(0,1.26-i*3.22),(-6.34+i,3.5-i*3.22)],
                        y,2.26,'shell',.47,'enamel')
            for s in (-1,1):
                with p.local(S(s,1,1)):
                    leaf(p,[(5,-10.63,2),(11.54,-9.79,4.49),(16.85,-7.49,9.14),(18.76,-5.61,17.27)],
                         (4.73,2.51),'shell','enamel',Z,.06,True)
                    p.orb((12.48,-3.09,4.54),(5.51,6.67,6.47),'sinew',16,8)
                    for j in range(2 if self.slim else 3):
                        horn(p,[(13,3.6+1.61*j,7-j*3.2),(18,4.14,7-j),(20.23,7.19+j,6.24-j),
                            (22.76+j,10.96+j,12.44-4.3*j)],2.02-.21*j,'horn',mark=False)
                    for j in range(6):
                        z=13.04+j*3.64;y=-a*(z/52)**1.68
                        bone='Spine' if j<4 else 'Chest'
                        with p.local(T((0,y,z)),bone):
                            p.orb((4.47,-9.14,0),(4.97,2.51,2.43),'sinew',16,8,angles=(0,-12,0),power=.8)
                            leaf(p,[(.5,-11.53,-1.94),(4,-12.47,-.37),(9.99,-8.73,1.1),(13.71+.48*j,-5.6,4.56)],
                              (2.16,1.18),'shell' if j%2 or self.iron else 'veil','enamel',Z)
                            if j%2:bud(p,(1.81,-11.66,-.21),.53,'warm',cap=False)
                            p.path([(10.21,-6.88,-3),(12,-6.61,-1.23),(14.31+.19*j,-2.8,.74),(13.43+.29*j,2.74,2.07)],
                              [1.26,1.81,1.09,.22],'meat',10)
                    for j in range(5):
                        z=30+j*4.27;y=-a*(z/52)**1.65
                        with p.local(T((0,y,z)),'Chest' if j<3 else 'UpperChest'):
                            p.path([(2,-13,-1.2),(7.22,-14,0),(14.56,-9.54,1.57),
                                  (18.48+j*.59,-3.86,2.88),(16.27+j*.59,6.81,4.25)],
                                  [.27,1.77,2.19,1.91,.25],
                                  'root' if j%2 else 'shell',12,flute=.084)
                            ridge(p,[(11.41,-11.49,.05),(16.56,-9.23,1.96),(18.52+j*.43,-5.14,2.7),
                                   (19.1+j*.42,-1.24,3.57)],.5,'warm')
                    with p.local(T((0,-a*.81,44)),'UpperChest'):
                        p.orb((10.62,-9.5,-.61),(11.41,6.4,7.52),'sinew',20,10,angles=(0,-16,9),power=.86)
                        leaf(p,[(1.99,-13.77,-7.67),(9.28,-18.24,-1.08),(15.64,-14.12,3.36),(21.94,-7.74,10.24)],
                             (6.03,3.12),'shell','enamel',Z,0,True)
                        for j in range(3):
                            ridge(p,[(5.97,-17.54,.4-j*2.11),(8.92,-18.52,1.81-j*1.6),
                              (13.06,-16.84,4.47-j*1.97),(16.79,-13.77,5.8-j*1.64)],.52,'glow' if j==1 else 'root')
                        leaf(p,[(3.2,-12.26,5.6),(9.54,-12.15,6.76),(16.32,-10.18,9.74),(19.73,-5.71,12.8)],
                              (3.77,2.47),'root','horn',Z)
                        if self.strong or self.ancient:
                            for j in range(2):
                                flare(p,(14.7+2.76*j,-10.35,5.39),1.64,'horn',1.19+.23*j,16.7+j*9)
            with p.local(T((0,-a*.714,39.53)),'Chest'):
                if self.k in ('matron','eclipse','orchid'):
                    node(p,(0,-14.36,.13),7.45 if self.k=='eclipse' else 5.37,8,22.5)
                elif self.k=='choir':
                    for j in range(4):
                        p.tube((0,-13.95,-6.46+j*4.27),(0,-18.16,-6.46+j*4.27),2.4 if j%2 else 2.12,'root')
                        bud(p,(0,-17.3,-6.46+j*4.27),1.87)
                else:
                    for i in range(4):bud(p,(0,-15.19-.61*i,-7.64+i*4.06),1.19+i*.27,'glow',(.77,1,1.12),i>1)
            with p.local(bone='UpperChest'):
                p.path([(0,-a*.47,40),(0,-a*.9,53),(0,-a-4.86,60),(0,-a-5.26,64)],
                       [11.8,9.12,7.7,6.36],'veil',22)
                for s in (-1,1):
                    p.path([(s*17,-a+2,47),(s*10.9,-a-3.24,55.66),(s*6.55,-a-7,60)],
                           [5.45,4.16,1.14],'sinew',14)

    def stride(self,s,k):
        p=self.c;b=self.b;sk=self.sk
        u='UpperLeg'+k;f='LowerLeg'+k;h='Foot'+k
        hip,knee,ankle=[sk.pos(z) for z in (u,f,h)]
        scale=b.legs_width
        p.section('02 · 后肢'+k,u)
        with p.local(axis(knee,hip)@S(s*scale,scale,sk.j[u].size/44)):
            p.loft([(-2.51,6.66,6.42),(2.27,7.31,7.05),
                (8.11,7.3,7.91),(14.27,8.22,8.16),(24.03,10.02,10.36,0,.76),
                (33.76,10.52,10.73,0,1.01),(40,10.03,10.01),(45,9.46,9.63),
                (48,6.61,7.68)],'base',24,.92,weights=[blend(u,f,.65),blend(u,f,.21),
                u,u,u,u,blend(u,'Hips',.14),blend(u,'Hips',.46),blend(u,'Hips',.76)])
            for i in range(6):
                with p.local(R('Z',i*60+11)):
                    p.path([(3.3,-6.22,4.42),(2,-7.17,11.61),(0,-9.42,25),
                         (-2,-8.77,35.51),(-3.6,-7.41,40.86)],
                       [(1.09,1.02),(3.23,1.74),(4.08,2.26),(3.74,1.98),(2.09,1.26)],
                       'veil' if i%2 else 'sinew',12,flute=.086,facets=3)
            leaf(p,[(4.41,-5.86,11.42),(10.56,-4.82,17.2),(12.08,-5.86,31.43),(8.45,-3.6,42.85)],
                (6.16,2.62),'shell','enamel',Y,.05,True)
            leaf(p,[(-1.11,-6.42,4.62),(2.04,-10.1,16.7),(1.03,-12.23,24.51),(-4.87,-9.31,33.52)],
                 (4.71,2.04),'shell' if self.strong else 'veil','enamel',X,.09)
            ridge(p,[(6.96,-6.73,10.84),(8.57,-8.39,19.45),(8.66,-9.04,27.05),(6.38,-8.11,35.5)],.59,'glow')
            for j in range(3):
                p.orb((10.17+j*.19,-4.53,18.65+j*4.39),(2.44,2.26,3.39),
                     'shell' if j%2 else 'enamel',12,7,angles=(0,16,0))
            if self.strong or self.ancient:
                for j in range(3):
                    leaf(p,[(1.16,-11,19.42+6*j),(6.25,-11.37,21.41+6*j),
                         (8.91,-7.57,24.91+6*j),(13.73,-1.45,29.77+6*j)],(5.19,2.1),
                         'shell','shard',Z,.08)
                    if j==2:flare(p,(11.34,0,22+6.54*j),1.9,'shard',1.1,20)
            p.orb((0,1,1),(7.03,7.17,7.01),'veil',18,10)
        with p.local(axis(ankle,knee)@S(s*scale,scale,sk.j[f].size/42),f):
            p.loft([(-4,3.62,3.84),(-.73,4.88,5.06),(5.82,5.11,5.44,0,.7),
                    (11.39,4.47,5.35,0,1.41),(17.92,4.92,6.21,0,2.31),
                    (28.09,7.19,8.76,0,3.64),(33.83,7.46,7.87,0,2.49),
                    (38.7,6.61,6.12),(42,6.23,6.38),(46.72,4.72,4.77)],
               'base',20,.89,weights=[blend(f,h,.86),blend(f,h,.28)]+[f]*5+
                  [blend(u,f,.89),blend(u,f,.57),blend(u,f,.16)])
            for angle in (27,-24,135,195,247):
                with p.local(R('Z',angle)):
                    p.path([(-1.46,-3.31,-.4),(0,-3.44,9.1),(1.26,-4.57,18.29),
                        (.83,-6.04,30.73),(0,-4.56,40.16)],
                        [1.42,1.64,2.05,3.03,1.72],'sinew',12)
            p.orb((2.47,7.3,27.26),(5.46,5.94,9.89),'veil',18,10,angles=(9,7,7))
            leaf(p,[(.68,-3.64,6.44),(1.96,-5.87,15.6),(2.23,-7.73,32.08),(0,-6.62,39.2)],
                 (6.09 if not self.iron else 7.59,2.48),'shell','enamel',X,.09,True)
            leaf(p,[(-.8,-4.82,8.27),(-1.34,-7.26,17.05),(-.09,-8.98,29.96),(-1.71,-8.23,35.41)],
                (2.57,1.52),'root','horn',X)
            ridge(p,[(4.12,-4.39,9.47),(5.67,-4.71,17.96),(6.04,-5.33,26.85),
                       (4.78,-5.71,33.25)],.51,'glow')
            p.orb((0,-3.38,41.82),(7.46,5.06,7.61),'shell',18,10,power=.81)
            leaf(p,[(0,-7.33,35.62),(-1.64,-9.43,40.72),(1.77,-8.55,45.66),(4.91,-9.62,51.32)],
                 (5.31,2.91),'enamel','shard',X,.061)
            for j in range(2):
                bud(p,(4.89+j*.94,-7.47+j*1.44,41.56-j*2.87),1.05-j*.22,cap=False)
            horn(p,[(0,6.64,9.01),(1.4,9.02,11.57),(3,10.4,12.7),(3.23,13.04,17.31)],1.98,'root',mark=False)
            if self.k in ('wind','silk','orchid'):
                leaf(p,[(2.73,5.33,20.9),(4.42,14.57,27.67),(5.34,14.6,37.06),(8.65,22.84,46.75)],
                    (5.0,1.96),'root','horn',Y,.12,True)
            if self.strong:
                for j in range(3):
                    p.prism([(-5.81,26.97-j*6.14),(-.36,29.31-j*6.14),(5.76,26.53-j*6.14),
                        (5.16,22.15-j*6.14),(1,18.06-j*6.14),(-4.16,20.71-j*6.14)],
                         -6.64+j*.67,3.89,'shell',.82,'shard')
    def talons(self,s,k):
        p=self.c;sk=self.sk
        f='Foot'+k;t='Toes'+k
        p.section('03 · 趾爪'+k,f)
        with p.local(T(sk.pos(f))@S(s*sk.b.legs,sk.b.legs,sk.b.legs)@T((0,0,-8.7))):
            p.loft([(.34,5.23,7.01,0,-.69),(.87,6.87,9.06,0,-2.19),
                 (3.62,7.18,9.37,0,-2.73),(7.27,6.51,8.41,0,-1.66),
                 (10.4,5.76,6.56,0,-.81),(12.67,4.49,4.86)],'veil',20,.78,
                  bands=['rubber','base','base','shell','veil'])
            p.orb((0,-8,5.66),(7.34,6.78,4.62),'sinew',16,9,angles=(12,3,0))
            for i in (-1,0,1):
                with p.local(at((4.21*i,-11,4.18),(0,0,11.21*i)),t):
                    p.orb((0,-1.21,0),(2.87,5.22,3.07),'base',14,9,power=.84)
                    p.orb((0,-4.68,.12),(2.96,4.48,3.14),'shell',14,8)
                    p.orb((0,-4.32,2),(2.55,3.71,2.29),'enamel',14,8,angles=(14,0,0))
                    length=12.67-1.76*abs(i)
                    horn(p,[(0,-6.77,.26),(0,-8.89,2.36),(0,-length,.13),(-i*.89,-length-1.45,-3.87)],
                         2.44,'horn',.11,False)
                    ridge(p,[(0,-1.88,3.29),(0,-4.53,4.26),(0,-7.38,3.13)],.34,'warm')
            horn(p,[(4.06,2.92,3.71),(7.63,5.47,4.46),(7.19,9.71,2.47),(7.13,11.46,.16)],1.92,'shard',.05,False)
            for i in (1,-1):
                leaf(p,[(3.54*i,-7.54,3.2),(5.59*i,-6.76,7.65),(4.86*i,-1.63,10.46),
                    (6.07*i,.74,14.06)],(2.99,1.38),'shell','root',X)
    def claw(self,s,k):
        p=self.c;sk=self.sk;b=self.b
        u='UpperArm'+k;f='LowerArm'+k;h='Hand'+k
        shoulder,elbow,wrist=map(sk.pos,(u,f,h))
        p.section('04 · 前肢'+k,u)
        strong=1.19 if self.k in ('choir','iron') else 1.05 if self.crown else 1.
        with p.local(axis(elbow,shoulder)@S(s*b.bulk,b.bulk,b.elbow/34)):
            p.loft([(-4.11,4.34,4.94),(-1.4,5.83,5.41),(3,5.76,5.69),
                 (8,5.74,5.66),(13,7.46,7.89),(21,7.07,7.16),(29,8.38,8.52),
                 (35,8.11,8.43),(40,5.23,5.15)],'base',22,.93,
                 weights=[blend(f,u,.2),blend(f,u,.46),blend(f,u,.8)]+[u]*4+[blend(u,'Shoulder'+k,.28),blend(u,'Shoulder'+k,.83)])
            for j in range(6):
                a=j*pi/3
                with p.local(R('Z',60*j)):
                    p.path([(2,3.57,1),(1.31,5.87,8.05),(0,6.82,14.43),(-1.83,5.21,20.97),
                            (-2.58,6.14,29.63)],[1.24,2.22,3.21,2.61,1.36],'sinew' if j%2 else 'veil',12)
                    if j%2:
                        ridge(p,[(1,7.58,7.5),(-.1,9.77,14.4),(-1.31,7.73,21.93),(-1.94,7.87,26.31)],.49,'warm')
            p.orb((1.25,.27,30.78),(10.28*strong,10.56*strong,10.57*strong),'sinew',22,12,power=.9)
            for j in (-1,0,1):
                with p.local(R('Z',j*42)):
                    leaf(p,[(1.86,-1.2,38.07),(7.57,-3.1,36.36),(13.46,-1.4,27.67),
                          (11.18,-2.76,16.86)],(6.29*strong,3.22),
                          'shell' if j else 'enamel','shard' if j else 'root',Y,.06,True)
            p.orb((1.13,1.39,1.56),(5.67,6.19,5.41),'sinew',16,8)
            horn(p,[(2.14,4.41,2.99),(2.17,9.61,3.45),(2.98,12.21,9.56),(3.04,12.8,13.47)],
                  2.53,'shard',mark=False)
        with p.local(axis(wrist,elbow)@S(s*b.hands,b.hands,b.forearm/32),f):
            p.loft([(-2.34,3.36,3.18),(1.31,4.03,3.62),(6,4.21,4.1,0,-.26),
                 (14,5.36,5.29),(23,6.34,6.23),(28,5.14,5.26),(31.5,4.23,4.59),(35,3.63,3.84)],
               'base',22,.87,weights=[blend(f,h,.73),blend(f,h,.36),f,f,f,blend(u,f,.93),blend(u,f,.57),blend(u,f,.2)])
            for j in range(5):
                with p.local(R('Z',j*72+8)):
                    p.path([(1.93,-2.62,0),(.33,-3.7,7.91),(-.06,-5.14,15.7),
                      (-1.51,-6.02,22.77),(-2.19,-3.69,30.91)],[.74,1.09,1.56,2.02,.66],'sinew',12)
            for j in (-1,0,1):
                with p.local(R('Z',j*44)):
                    leaf(p,[(2.66,.4,2.22),(6.72,-.4,10.96),(8.37,.72,21.9),(7.43,1.4,33.84-j*3.66)],
                         (5.57 if not j else 3.79,2.87),'shell','enamel' if j else 'root',Y,.08,True)
            if self.k in ('silk','wind','eclipse','matron'):
                length=31 if self.k =='eclipse' else 16.23
                leaf(p,[(5.63,.81,7.33),(15.11,1.3,17.47),(12.83,4,26.52+length*.34),
                        (12,9,26.52+length)],(6.04,2.05),'shard','horn',X,.08,True)
                ridge(p,[(8.52,-1.29,10.51),(12.51,-.93,19.78),(12.31,3.2,32.74),(12,6.1,25.63+length)],.52)
            elif self.iron:
                with p.local(R('Z',74)):
                    p.prism([(-7.85,26.6),(0,33.51),(7.83,27.61),(9.11,10.52),(6.22,-.43),
                      (-5.74,-1.81),(-9.33,9.84)],-6.62,6.37,'root',.96,'shard')
                    p.prism([(-5.93,26.3),(0,30.23),(5.34,26.61),(7.23,12.67),(4.36,1.03),
                      (-4.58,.92),(-7.18,10.32)],-9.68,3.08,'shell',.87,'enamel')
                    node(p,(0,-11.53,17.35),3.91,6)
                    for j in range(3):p.box((0,-11.35,4.1+j*2.46),(5.42+j,.77,1.06),'glow' if not j else 'root',.09,(0,-11,0))
            else:
                for j in range(3):
                    horn(p,[(6.54,1.41,10.7+j*6),(9.21,1.49,14+6*j),(10.14,2.6,16+j*6),(10.4,4.41,20.1+6*j)],
                         2.17+j*.17,'shard',mark=False)
                    bud(p,(5.89,-5.13,10.12+j*5.64),1.04+j*.21,'glow',cap=True)
            p.orb((0,0,.67),(4.75,4.59,3.51),'veil',16,9)

    def grasp(self,s,k):
        p=self.c;sk=self.sk;b=self.b
        h='Hand'+k;w=b.hands
        p.section('05 · 甲爪'+k,h)
        with p.local(sk.rest(h)@S(w,w,s*w)):
            p.orb((0,4.97,-.19),(5.31,6.18,2.94),'sinew',18,10,power=.8)
            p.orb((0,4.66,1.34),(5.14,5.61,2.16),'base',18,10,power=.78)
            for j in range(4):
                x=3.29-j*2.15
                leaf(p,[(x*.53,-.53,1.01),(x*.68,3.51,3.79),(x,6.56,3.86),
                        (x+.33,10.72,1.48)],(1.43,1.21),'root' if j%2 else 'shell','enamel',X,.055,True)
                p.orb((x,8.56,1.1),(1.43,2.04,1.34),'shell',12,7)
                if self.strong or self.ancient:
                    horn(p,[(x,8.86,2.07),(x,8.93,3.33),(x,8.16,4.92),(x,6.29,5.36)],
                         1.09,mark=False,ns=9)
            if self.queen:bud(p,(0,4.02,3.24),1.4,'glow',(1,.93,1))
            for j in (-1,1):
                ridge(p,[(j*2.2,1.6,-2.02),(j*3.08,4.4,-2.72),(j*3.42,6.8,-2.26),
                         (j*2.9,7.92,-1.99)],.39,'warm')
        for i,digit in enumerate(DIGITS):
            d=1.2 if not i else .93 if i==4 else 1.04
            for j in range(3):
                name=digit+str(j+1)+k;ln=sk.j[name].size/w
                with p.local(sk.rest(name)@S(w,w,w*s),name):
                    g=d*(1.25-j*.127)
                    p.path([(0,-.64,0),(0,.11,0),(0,ln*.53,0),(0,ln-.27,0),(0,ln+.33,0)],
                           [g*.73,g,g*.89,g*.98,g*.74],'veil',10,hint=X)
                    p.orb((0,.21,.39),(g*1.08,g*1.28,g*1.04),'shell',12,7)
                    p.orb((0,.56*ln,g*.65),(g*.84,ln*.57,g*.64),
                         'root' if j<2 else 'horn',10,7,angles=(-12,0,0))
                    if j==2:
                        scale=1 if not i else 1.28 if self.ancient else 1.15 if self.queen else .96
                        length=(7.4+1.2*(i==2))*scale
                        horn(p,[(0,ln-.87,.46),(0,ln+1.71,1.71),
                          ((i-2)*.32,ln+length*.9,.67),((i-2)*.57,ln+length,-4.9*scale)],
                          g*1.18,'horn',.086,False,10)
                        ridge(p,[(0,ln-.58,1.43),(0,ln+1.84,2.06),(0,ln+length*.58,1.44)],.38,'glow')
                    elif i:
                        p.tube((0,ln*.57,0),(0,ln*.68,0),g*1.02,'warm' if not j else 'root',10,be=.053)

    def cape(self,s,k):
        """Independent shoulder girdles and dorsal fins, mirrored about the spine."""
        p=self.c;b=self.b;sk=self.sk;kind=self.k
        w=b.bulk
        m='Mantle'+k
        p.section('06 · 肩冠'+k,m)
        with p.local(T(sk.pos(m))@S(s*w,w,w)):
            radius=1.22 if self.strong else .91 if self.slim else 1.1
            p.orb((-.21,.38,1.42),(10.58*radius,10.46*radius,9.21*radius),'veil',20,10,power=.83)
            for j in range(3):
                with p.local(R('Z',27*j-31)):
                    leaf(p,[(-5.78,-6.71,6.72),(4.09,-10,13.27),(10.45,-8.18,7.78),
                        (13.51*radius,-6.61,-5.03-j)],(6.14*radius,3.91),
                        'shell' if j!=1 else 'enamel','shard',Y,.098,True)
            if self.iron:
                for i in range(3):
                    with p.local(at((1.23+i*2.81,0,8.61-i*4.63),(0,-16-16*i,0))):
                        p.loft([(-4,9.74,12.7),(-1.81,13,15.08),(1.18,12.16,14.36),
                              (4.1,8.6,10.46),(5.43,3.74,5.17)],'shell',14,.67,False,
                              ['base','root','shell','enamel'])
                        for j in range(3):
                            p.box((-3+j*3.1,-14.54,-.53),(1.48,.81,1.72),'glow' if j==1 else 'horn',.22)
                for i in (-1,1):flare(p,(4.6,i*6.4,12.28),2.87,'shard',.93,22)
                node(p,(3.23,-12.64,-2.15),4.34,6,30)
            elif kind=='choir':
                with p.local(at((5.14,-6.18,8.26),(-24,-17,18))):
                    for j in range(3):
                        p.tube((0,4-3.9*j,0),(0,.13-3.9*j,0),7.43+.83*j,'shell',24,end=9+.76*j,be=.63)
                        p.hoop((0,.22-3.9*j,0),Y,8.71+.78*j,.73,'root',28,8)
                    p.orb((0,-7.12,0),(9.51,2.11,9.71),'base',24,12)
                    for j in range(3):
                        p.hoop((0,-9.16+j*.51,0),Y,3.11+2.01*j,.77,'warm' if j%2 else 'horn',28,8)
                    bud(p,(0,-8.27,0),2.26)
                horn(p,[(1,3,6),(8,6,22),(21,19,18),(22,14,6.21)],5.57)
            elif kind=='vine':
                for j in range(3):
                    x=2.2+j*2.94;y=-5.1+j*6.15
                    p.orb((x,y,6.24),(6.44-j*.54,6.33,7.37),'shell',16,9)
                    bud(p,(x+2.03,y-3.37,8.7),3.39-j*.63,'glow',(1,1,1.54))
                    for t in range(3):flare(p,(x-2.16+1.85*t,y+.8*t,11.74),.98,'shard',.63+t*.32,16+t*17)
            elif kind=='wind':
                for j in range(3):
                    leaf(p,[(1,-7.02+j*2,5.31-j*3.71),(9,5.2,12-j*4.2),
                         (12+j*5,21.11,14-j*4.11),(13+j*5,26.73,26.06-11.36*j)],
                        (6.16,2.78),'shell' if j!=1 else 'shard','horn',X,.066,True)
                for j in range(3):bud(p,(3.21+j*2.81,-8.73+j*.45,6.01-j*2.57),1.51-j*.24)
            elif self.queen:
                for j in range(4):
                    v=3.2+j*2.87
                    leaf(p,[(.81,-6.7,6),(v,-8,9.01-j*1.33),(v+4,6+j*2,14.52-j*3.61),
                        (v+5.71,13+j*1.81,22.44-j*6.27)],(4.81,2.53),
                        'shell' if j%2 else 'enamel','shard',X,.067,True)
                node(p,(-.71,-9.71,1.64),3.73,5,4)
            else:
                for j in range(4):
                    v=5.12*j
                    x=-3+j*3.71
                    flare(p,(x,2+j*1.83,9.04-1.64*j),3.76-.37*j,'horn',1.25+j*.11,19+18*j)
                    leaf(p,[(0,-9,3.51-j*1.33),(5+v*.41,-11.73,7.04-j*1.81),
                           (12+v*.64,-3+j*2,15.27-j*4.12),(16.5+v*.6,5+j*2,21.11-j*5.92)],
                           (4.77,3.16),'shell' if j%2 else 'enamel','shard',Y,.06,True)
                node(p,(3.45,-10.13,2.34),4.33,7,31)
                if kind=='eclipse':
                    for j in range(3):bud(p,(11.88+j*2.69,-7.27+j*.84,9.33-j*4.09),1.6,'heart')
        f='Fin'+k
        p.section('07 · 背鳍'+k,f)
        with p.local(T(sk.pos(f))@S(s*w,w,w)):
            p.orb((-.23,.42,1.41),(7.2,6.73,7.6),'sinew',16,10)
            if kind=='vine':
                for j in range(3):
                    length=[48,14,-38][j]
                    a=[(0,1,6-4*j),(7.47,9,19-14*j),
                        (8+j*5,22,32-22*j),(21+j*4,28,44-31*j),
                        (42,19+j*5,length+9),(48+j*4,-6+j*9,length),(56+j*5,-16+j*6,length-9)]
                    p.path(a,[4.87,4.2,3.84,3.55,2.79,2.36,1.73],'shell',14,flute=.15,facets=5)
                    ridge(p,[V(v)+Z*2.83 for v in a],.76,'warm')
                    for i in range(1,6):
                        v=V(a[i]);d=(V(a[i+1])-V(a[i-1])).normalized()
                        p.tube(v-d*.82,v+d*.82,4.81-i*.422,'root' if i%2 else 'glow',14,be=.19)
                    with p.local(axis(a[-2],a[-1])@T((0,0,(V(a[-2])-V(a[-1])).length))):
                        p.orb(O,(3.32,3.42,5.11),'core',14,9)
                        for i in range(3):
                            with p.local(R('Z',120*i)):
                                horn(p,[(1.64,0,-3.41),(3.56,0,0),(4.47,0,5.66),(1.37,0,8.89)],1.58,mark=False)
                        p.orb((0,0,3.47),(2.45,2.46,2.86),'glow',14,8)

            elif kind=='silk':
                for j,slope in enumerate((1,-1)):
                    with p.local(T((0,0,-4*j))@S(1-.19*j,1,slope*(1+.2*j))):
                        pairs=[(4,19,22),(22,30,43),(56,38,57),(53,34,32),(41,24,19),(24,19,10)]
                        for i in range(len(pairs)-1):
                            wing(p,(1,1,3),pairs[i],pairs[i+1],(6+i*2,6,.23+i),.41,
                                 'membrane' if i%2 else 'shell',4.03)
                        for i,v in enumerate(pairs):
                            leaf(p,[O,(13,10+i*.36,11),V(v)*.7,V(v)*1.13],
                                (2.43,1.61),'shard','enamel',Z,.04,True)
                        bud(p,(33,23,27),5.41,'warm',(.83,.83,1.44))
                        for i in range(4):bud(p,(23+i*4.23,22,18-.74*i),1.28+.29*i,'glow')
            elif kind=='orchid':
                p.path([O,(3.9,12,12),(9.4,19,26),(13.4,21,31)],[3.41,3.4,2.81,2.35],'shell',14)
                with p.local(at((17,19,26),(12,0,-19))):
                    for q,r in enumerate((17.56,21.6)):
                        p.hoop(O,Y,r,1.03 if q else .47,'horn' if q else 'glow',56,9)
                    for j in range(8):
                        with p.local(R('Y',45*j)):
                            leaf(p,[(0,0,17.36),(5,0,18.78),(8,1.1,23.4),(5,1.2,31+3.4*(j%2))],
                               (3.9,1.73),'shell','shard',X,.05,True)
                            bud(p,(.65,-.59,21.23),1.37)
                for i in range(4):
                    x=(i+1)*5
                    leaf(p,[(0,0,0),(11,17,-2.46),(x+5,23,-25),(x+9,19,-56+7*i)],
                        (4.66,2.28),'shell','enamel' if i%2 else 'horn',X,.07,True)
            elif kind=='wind':
                for i in range(4):
                    v=(24+9*i,57-4.14*i,36-16.61*i)
                    leaf(p,[O,(9,14,17-5*i),(21+9.61*i,42,28-11.2*i),v],
                       (7.09,2.46),'shell' if i%2 else 'enamel','shard',X,.06,True)
                    if i:wing(p,(1,2,0),previous,v,(2,3,-1.64),.29,'membrane',3.7)
                    previous=v
            elif self.ancient:
                for i in range(5):
                    a=(12+i*8.84,24,18.41-i*4.21)
                    tip=(21.43+9.3*i,34,42.57-17.69*i)
                    if kind=='matron':
                        horn(p,[O,(8,15,21-8.41*i),a,tip],5.11-.27*i,'horn',.11)
                    else:
                        leaf(p,[O,(8,14,8.7-i*1.89),a,tip],(6.31,3.41),
                           'shard' if i in (0,4) else 'shell','horn',Z,.08,True)
                    if i:wing(p,(1.01,1+i,-1.24),previous,tip,(1.6,5+i,-2.27),.47,'membrane',6.3)
                    previous=tip
                if kind=='eclipse':self.halo(p)
            else:
                for i in range(4):
                    with p.local(T((0,1.66,13-i*6.72))):
                        leaf(p,[O,(8,8.71,2.13),(10.37+2*i,12,3),(17+4.91*i,20.53,9.47-i*4.02)],
                          (6.32,3.08),'shell','shard',X,.13,True)
                        flare(p,(7.1,8.33,1.56),2.66,'root',1.41 if self.iron else .82,48+i*12)
    def halo(self,p):
        """Each side of this segmented crescent moves on its own fin."""
        with p.local(T((-10,18,23.4))):
            for i in range(9):
                a=radians(4+i*15.3)
                v=[V((sin(a+t)*42.8,0,cos(a+t)*42.8)) for t in (0,.043,.128,.210,.247)]
                p.path(v,[1.7,1.91,1.97,1.91,1.7],'shard',14)
                p.path([q*1.069-Y*.33 for q in v],[.38,.66,.67,.66,.38],'glow',9)
                p.path([q*.88-Y*.69 for q in v],[.39,.52,.53,.52,.39],'heart',9)
                with p.local(R('Y',degrees(a))):
                    p.prism([(-.71,39.02),(-2.01,42.08),(0,51.11+6*(i%2)),(2.57,43.94),(2.1,40.3)],
                       -.15,3.35,'shell',.29,'horn')
                    bud(p,(0,-1.65,43.08),1.12,'heart')
    def spine(self):
        p=self.c;sk=self.sk;b=self.b;w=b.bulk
        p.section('08 · 背脊','Hips')
        with p.local(T((0,0,b.hip))@S(w,w,b.torso/52)):
            for j in range(9):
                z=8.01+5.81*j
                y=8.71+j*.56-b.hunch/w*(z/52)**1.4
                bone=['Hips','Spine','Spine','Chest','Chest','Chest','UpperChest','UpperChest','UpperChest'][j]
                with p.local(at((0,y,z),(-18,0,0)),bone):
                    p.orb(O,(4.61,4.33,4.23),'root',14,8,power=.77)
                    p.orb((0,3.08,0),(3.44,2.63,3.47),'shell',14,9)
                    horn(p,[(0,2,-.54),(0,6,.52),(0,6,1.17),(0,9.5,.54*j)],1.7+.093*j,'horn',mark=False)
                    for s in (-1,1):p.orb((s*2.53,5.02,.71),(.62,.77,1.47),'glow',10,7)
        p.section('09 · 节尾','Tail1')
        for j in range(4):
            bone='Tail'+str(j+1)
            with p.local(sk.rest(bone)@S(w),bone):
                d=sk.j[bone].size/w
                g=6.45-j*1.27
                p.path([(0,-1.72,0),(0,.54,0),(0,d*.41,.19),(0,d*.72,.26),(0,d+1.94,0)],
                     [g*.81,g,g*.93,g*.84,g-.91],'veil',16,flute=.089)
                for i in range(3):
                    with p.local(T((0,d*i*.333,0))):
                        p.tube((0,0,0),(0,d*.28,0),g+.62-i*.37,'shell',14,end=g+.13-i*.37,be=.48)
                        p.hoop(O,Y,g-.18-i*.39,.391,'glow' if i==1 else 'horn',20,7)
                        horn(p,[(0,1,g-1.76),(0,1,g+.83),(0,3,g+2.76),(0,6,g+3.78-i*.57)],
                             1.51,'shard',mark=False,ns=9)
                if j==3:
                    horn(p,[(0,d-3.77,0),(0,d+3.41,-.47),(0,d+10.31,2.22),(0,d+14.51,9.76)],
                       g+.23,'horn',.08)
                    for s in (-1,1):
                        leaf(p,[(0,d-6,.03),(s*3.91,d+.16,0),(s*5.43,d+3.91,1.16),
                               (s*4.93,d+9.16,4.22)],(2.16,1.24),'root','shard',Z,.05,True)

    def skull(self):
        p=self.c;b=self.b;sk=self.sk;kind=self.k
        p.section('10 · 颅面','Head')
        broad=1.13 if self.strong else .93 if self.queen else 1
        with p.local(T(sk.pos('Head'))@S(b.skull*broad,b.skull,b.skull)):
            p.orb((0,-1.26,4.37),(7.57,8.62,8.94),'sinew',22,12)
            p.loft([(3,5.62,6.61,0,-2.24),(7.04,9.54,9.11,0,-.72),
              (11.46,10.37,10.99,0,.23),(15.97,10.09,11.76,0,1.42),
              (19.23,8.47,10.56,0,2.93),(21.93,6.52,8.27,0,3.61),
              (23.68,3.47,5.7,0,3.74),(24.72,1.3,2.46,0,3.92)],
                'base',26,.86,bands=['base','glass','glass','veil','shell','shell','enamel'])
            p.orb((0,-7.94,5.13),(7.13,6.78,4.34),'glass',24,13,power=.8)
            p.orb((0,-11.48,7.91),(6.47,4.52,2.18),'base',20,11,power=.8)
            for side in (-1,1):
                with p.local(S(side,1,1)):
                    p.orb((7.51,-2.61,7.31),(3.91,7.64,5.38),'veil',18,10,angles=(24,7,12))
                    leaf(p,[(1.88,-13.01,9.16),(6.87,-12.24,8.74),(11.19,-7.77,9.14),
                          (12.95,-.37,16.94)],(3.31,2.01),'root','horn',Z,.11)
                    leaf(p,[(1.49,-11.83,11.18),(6.2,-11.31,11.17),(10.94,-7.93,14.67),
                          (11.09,-1.31,17.61)],(2.44,1.19),'glass','void',Z)
                    with p.local(at((4.64,-11.39,12.11),(1,-19,20))):
                        p.orb(O,(3.47,1.37,1.44),'glass',16,9)
                        p.orb((0,-.94,0),(2.82,.84,.96),'glow',18,10)
                        p.orb((-.46,-1.71,0),(.54,.22,1.02),'heart',12,8)
                    if kind in ('vine','matron','eclipse','silk'):
                        for j in range(2):
                            bud(p,(8.14+j*1.34,-8.7+j*2.07,13.31+j*1.24),1.31-.19*j,'heart')
                    leaf(p,[(.1,-12.81,12.33),(5.23,-13.19,14.46),(9.64,-9.62,15.36),
                           (14.34,2.73,24.68)],(3.01,2.06),
                          'shard' if self.crown or self.queen else 'shell','horn',Z,.07,True)
                    leaf(p,[(1.74,-11.97,15.76),(4.4,-9.78,20.84),(6.93,-3.53,23.57),
                          (8.84,5.04,23.34)],(3.68,2.31),'shell','enamel',X,.07,True)
                    for j in range(3):
                        leaf(p,[(6.42,-7.43,9.76-j*1.67),(9.97,-6.17,8.14-j*1.51),
                           (11.27,-2,9.33-j*1.86),(12.04+j*.94,6.74,10.04-j*2.88)],
                           (2.07,1.49),'shell','shard',Z,.08)
                    for j in range(4):
                        x=.89+1.66*j;y=-15.16+.261*j*j
                        length=4.97 if j==2 else 2.47-.24*j
                        horn(p,[(x,y,7.92),(x,y-1.09,7.46),(x+.23,y-1.42,6.09),
                              (x-.3,y-.43,7-length)],1.09 if j==2 else .88,'tooth',.04,False,10)
                    if self.queen:
                        leaf(p,[(7.39,-7.96,11.1),(9.16,-12,5.79),(4.16,-16.21,2.41),
                             (2.55,-18.36,-3.98)],(3.83,2.49),'shell','shard',X,.07,True)
                    if self.iron:
                        for j in range(2):
                            p.box((8.97,-7.71,6.47-j*3.46),(4.59,9.38,4.28),'shard',.86,(20,-14,-11))
            leaf(p,[(0,-14.84,8.96),(0,-13.71,16.93),(0,-11.16,20.41),
                (0,-.16,26.46)],(3.14,2.18),'shell','shard',X,.081)
            if self.crown:
                node(p,(0,-10.41,18.43),3.85 if kind=='eclipse' else 2.82,6,22.5)
            elif self.iron:
                p.prism([(-9,19),(-3.37,22.5),(5,21.6),(10.01,18.91),(2.44,13.18),(-2.27,13.19)],
                     -11.75,6.6,'shell',.84,'shard')
                bud(p,(0,-15.21,17.63),1.96,'glow')
            else:
                for i in range(2 if self.queen else 3):
                    bud(p,(0,-14.27+i*1.26,13.66+i*3.14),1.04+.21*i,'glow',(.94,.75,1.22))
            p.section('11 · 下颌','Jaw')
            p.orb((0,-6.93,2.26),(7.26,8.13,3.09),'base',20,10,angles=(16,0,0))
            p.orb((0,-10.89,2.78),(6.39,4.77,1.71),'core',20,9,power=.89)
            for side in (-1,1):
                with p.local(S(side,1,1)):
                    leaf(p,[(7.82,-2.61,7.46),(8.79,-6.14,.21),(3.18,-14.56,1.42),
                         (.47,-18.01,-1.88)],(3.47,2.21),'shell','enamel',X,.051,True)
                    for i in range(4):
                        x=.84+i*1.43;y=-15.09+.167*i*i
                        horn(p,[(x,y,2.67),(x,y-.81,3.51),(x*.91,y-.63,3.94),
                             (x*.89,y+.53,5.78+.36*(i%2))],.83,'tooth',.04,False,9)
                    if self.strong or self.ancient:
                        horn(p,[(6.51,-8.12,1.16),(10.47,-11.47,.34),
                           (11.16,-16.94,4.36),(8.29,-18.16,9.66)],2.06,'horn',.09,True)
            if kind=='choir':
                with p.local(at((0,-5.61,-1.52),(18,0,0))):
                    p.orb((0,0,-2.47),(8.11,8.01,7.4),'core',18,10)
                    for j in range(4):p.hoop((0,0,-j*2.03),Z,7.39+.67*sin(j),.87,'root',24,7)
            elif self.crown:flare(p,(0,-13.11,-.81),1.76,'horn',-1,0)
            p.section('12 · 头冠','Crest')
            self.headgear(p)

    def headgear(self,p):
        kind=self.k
        for s in (-1,1):
            with p.local(S(s,1,1)):
                if kind=='wind':
                    leaf(p,[(2.64,6.4,20.54),(3.14,-8.27,25.81),
                          (3.84,-18.44,30.76),(1.32,-28.51,26.81)],(3.75,2.4),'shard','horn',X,.07,True)
                    for j in range(3):
                        horn(p,[(7.31,-2.03,17.46-j),(11.04,3.32,22.68-j*2),
                             (12.42,17.41,24.13-j*4.79),(12.05+j*1.68,26.71,31.86-j*7.86)],2.96-.31*j)
                elif kind=='choir':
                    curl=[(8,1,15.1),(13.2,3.57,20.18),(17,-1,24),(20,-9,23),(19,-14,19),
                          (17,-17,14),(15,-16,11.06),(14,-13.3,12.54)]
                    p.path(curl,[5.1,5.29,4.51,3.87,3.06,2.22,1.56,.06],'shard',18,flute=.16)
                    for i in range(1,6):
                        v=V(curl[i]);d=(V(curl[i+1])-V(curl[i-1])).normalized()
                        p.tube(v-d*.59,v+d*.53,6.62-.8*i,'shell' if i%2 else 'root',18,be=.26)
                    for j in range(3):flare(p,(2.24+j*2.04,3,21.26),1.83,'shard',.84,13.23+j*13)
                elif kind=='vine':
                    for j in range(4):
                        with p.local(at((4.24+1.94*j,3.01+j*2.43,20.74-j*3.61),(5+6*j,29+7*j,0))):
                            p.orb(O,(5.44,6.31,6.28),'shell',16,8)
                            for i in range(4):bud(p,(3.91-1.82*i,-4.15,1.86+i%2),1.38+.36*(i%2))
                            horn(p,[(0,0,0),(0,2,7.16),(2.33,1.67,12.14),
                               (-.16,-3.3,16.66)],2.51,'shard',.07)
                elif kind=='silk':
                    for j in range(3):
                        leaf(p,[(4.68,-6.84,14.04),(9.07,-7.18,17.31),
                             (14.91+j,1.85,20.71-j*2.61),(17.61+j*3.41,5.03,39.12-j*10.61)],
                              (5.11-j*.86,2.05),'enamel','horn',X,.07,True)
                    p.path([(2,-7.13,21.09),(3,-4.94,26.38),(8,2,36.27),(10,9,47.54)],
                          [1.46,1.07,.8,.56],'root',10)
                    bud(p,(10,9,47.51),1.96)
                elif kind=='iron':
                    for j in range(3):
                        with p.local(at((6.91+j*1.16,-1.17+j*4.79,18.51-j*1.53),(21,17+10*j,0))):
                            p.loft([(0,5.33,5.46),(4.19,6.41,6.19),(6.53,5.99,5.63),
                                (10.71,3.08,2.94),(12.11,1.61,1.36)],'shell',10,.74,False,
                                ['base','shard','shell','enamel'])
                            p.box((0,-5.74,6.77),(3.94,1.23,1.41),'glow',.23)
                elif kind=='orchid':
                    for i in range(4):
                        with p.local(R('Z',24*i-19)):
                            leaf(p,[(6.03,2.71,17.41),(12.92,3.63,26.51),(8.33,4.16,31.01),
                              (3.71,-1.79,37.89-i*2.42)],(4.92,2.2),'enamel' if i%2 else 'shell','horn',Y,.06,True)
                    p.path([(8,.15,18.9),(11.97,-1.07,14.5),(13.39,-2.79,8),
                            (14.12,-6.22,4.11)],[1.91,1.42,1.16,.85],'root',10)
                    bud(p,(14.12,-6.22,3.71),2.67,'glow',(1,1,1.7))
                else:
                    for j in range(4):
                        with p.local(at((4.43,3.44,18.76),(0,7+24.81*j,0))):
                            if kind=='matron':
                                horn(p,[(0,0,0),(4.24,2.36,8.71),(-4.18,3.83,17.63),
                                       (2.43,-3.41,29.83-1.63*j)],3.97,'horn',.11)
                                leaf(p,[(0,-2,1),(4,-5,5),(6,-4,8),(2.13,-5,16.06)],(3.84,2.79),
                                     'shell','enamel',X,.05,True)
                            else:
                                h=31-2.96*j
                                p.prism([(-3.15,0),(-4.78,13),(-1,h),(3.16,h-7.63),
                                         (3.39,h-13.91),(5.37,12.03),(3.01,5.91)],
                                         2.52,5.26,'horn',.73,'root')
                                p.prism([(-2.97,2),(-3.21,10),(-1.03,h-5.83),(1.07,h-11.39),
                                       (3.46,7.04),(1.48,3.71)],-.4,1.43,'shell',.16,'enamel')
                                bud(p,(0,-1,11.23),1.76,'heart',(.77,1,1.61))
                    horn(p,[(7.61,2.17,15.43),(16.56,3.64,22.11),(13.84,-8.3,29.73),
                        (17.45,-14.76,37.48)],3.39,'horn',.15)
        if kind=='orchid':bud(p,(0,1.87,29.94),4.72,'glow',(.93,.93,1.94))
        if kind=='wind':
            leaf(p,[(0,3.66,22.61),(0,14,26),(0,23,32),(0,34,39.73)],(4.62,2.61),'shell','shard',X,.08,True)
