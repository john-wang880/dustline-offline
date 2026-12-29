"""Second edition of the eight original characters.

The rig and clips are shared with the first edition. Each silhouette has its
own distribution of hard and soft shapes. All plates, seams, cable sockets,
lenses and surface details are built in rest space and follow the skin.
"""
from dataclasses import replace
from .hive import Brood
from .tissue import *
from . import bell, veil, atelier, exposure
from .weather import paint

# Dermis, reddened tissue, base cloth, shell, binding, signal, light.
CHANGES={
 'eclipse':('885a4b 632832 1b232e 303e50 ac603b ff4417 ffce6f',
     '弓步与偏重护臂，左肩外露筋束，右臂双孔射线，背部层叠冷却鳍。'),
 'iron':('827c72 653d32 2a3135 596361 eabc55 ff7122 ffe4b2',
     '镶接的灰钢护具、警戒黄条、方肩和窄缝面罩。腕部投射正面屏障。'),
 'matron':('886863 563833 25272b 44352e b99564 66edc7 dafff2',
     '罩帽、氧化黄铜呼吸器、非对称双镰和重叠垂布。'),
 'orchid':('cdaea6 8e404b 311f32 892945 e7ae66 fd79b8 ffe7d1',
     '绯红高领、金边分叉长衣和飘带，长发低束，掌心朝向传送目标。'),
 'silk':('bbb7b2 835768 212132 30334c 929db5 e62b47 ffc6b9',
     '裁短的冷色束带衣、短发和细长手甲，红眼在隐身时留下微光。'),
 'wind':('978970 6b403b 343537 705144 cdb786 eb4223 ffd986',
     '肩窄背弓、腕上带着破开的扣具，趾尖蹬地，手臂交替前送。'),
 'choir':('98766e 702d34 403d3d 714532 bc8559 ec5226 ffcb80',
     '低重心、粗颈和外置共鸣腔，铁臂收紧后爆发环形咆哮。'),
 'vine':('899668 505d36 444a43 9e6b22 efbd60 a3e451 f5fdc1',
     '旧防化罩、膨大的喉部和外露触手，后背一对独立贮藏罐。'),
}
def revised(base):
    palette,text=CHANGES[base.kind]
    return replace(base,colors=tuple(palette.split()),motifs=text)

def treat(models,role):
    """Optical treatment to complement the existing vertex-painted surface."""
    if role.kind in ('silk','orchid'):veil.pigment(models,role)
    for mat in {m for ob in models for m in ob.data.materials if m}:
        token=mat.name.partition(' ')[2]
        if not mat.use_nodes:continue
        body=mat.node_tree.nodes.get('Principled BSDF')
        if not body:continue
        def setval(name,val):
            if name in body.inputs:body.inputs[name].default_value=val
        if token in ('eye','wet','visor','lens','glass','amber'):
            setval('Coat Weight',.63);setval('Coat Roughness',.073)
        if token in ('skin','brow','scar','marrow','lip','flesh','gum','ear'):
            setval('Subsurface Weight',.11 if token not in ('gum','lip') else .175)
            setval('Subsurface Radius',(1.,.41,.26))
            setval('Subsurface Scale',.0022)
        if token in ('plate','plate2','enamel','scale','ceramic','coating'):
            setval('Coat Weight',.21);setval('Coat Roughness',.264)
        if token in ('cloth','silk','coat','coat2','coat3','brocade'):
            setval('Sheen Weight',.16);setval('Sheen Roughness',.52)
        if token in ('brass','copper','edge','blade','iron'):
            setval('Anisotropic IOR Level',.29)

def rivet(p,x,y,z,r=.42,m='iron',socket='tar'):
    p.tube((x,y+.13,z),(x,y-.18,z),r*1.35,socket,16,be=.061)
    p.tube((x,y-.07,z),(x,y-.38,z),r,m,8,be=.071,rim='edge',sm=False)
    p.box((x,y-.386,z),(r*1.09,.028,r*.28),'ink',.012,(0,31,0))

def shutter(p,x,y,z,r=1.,signal='glow'):
    """Concentric glass iris with a separate shade over each aperture."""
    with p.local(T((x,y,z))@S(r)):
        p.tube((0,.56,0),(0,-.3,0),1.03,'tar',24,be=.13,rim='iron')
        p.tube((0,-.29,0),(0,-.54,0),.96,'copper',24,be=.069,rim='steel')
        p.tube((0,-.52,0),(0,-.63,0),.84,'ink',24,be=.022)
        for i in range(9):
            with p.local(R('Y',i*40)):
                p.box((0,-.626,.617),(.38,.061,.31),'plate2',.02,(0,25,0))
                p.box((0,-.553,.92),(.126,.13,.21),'case',.021)
        ring(p,(0,-.661,0),.6,mat='copper',wire=.051,n=26)
        ring(p,(0,-.687,0),.5,mat=signal,wire=.031,n=28)
        p.orb((0,-.633,0),(.44,.24,.44),'amber',20,11)
        p.orb((-.056,-.866,.014),(.25,.047,.173),signal,18,8)
        p.orb((-.111,-.913,.031),(.076,.026,.084),'heart',10,6)

def vane(p,x,y,z,w,h,d=1.,main='plate',tip='copper',inset='rib'):
    """Raked copper heat sink with an open edge and a dark inner channel."""
    with p.local(T((x,y,z))):
        p.prism([(-w*.53,-h*.25),(-w*.6,h*.39),(-w*.37,h*.88),
            (w*.33,h),(w*.54,h*.74),(w*.47,-h*.29)],0,d,main,min(.44,d*.22),'steel')
        p.prism([(-w*.39,.01),(-w*.42,h*.49),(-w*.25,h*.79),
                 (w*.21,h*.887),(w*.33,h*.7),(w*.24,-.08*h)],-d*.48,.31,inset,.09,'iron')
        p.prism([(-w*.52,h*.61),(-w*.37,h*.87),(w*.32,h*.983),
                (w*.46,h*.79),(w*.31,h*.76),(-w*.24,h*.68)],-d*.5,.47,tip,.11,'copper')
        for i in range(3):
            p.box((-.018*w,-.22-d*.55,h*(.22+i*.137)),(w*(.61-.048*i),.24,.42),
                  'plate2',.06,(0,-13,0))

class Fitting(Brood):
    def __init__(self,r,sk):
        super().__init__(r,sk)
        self.c.pal.update({
            'coating':('b78b43',.24,.49),'copper':('aa5d33',.82,.31),'verdigris':('4a8274',.59,.51),
            'golden':('dfab56',.81,.29),'lode':('712f25',.58,.44),
            'amber':('ab3e12',.39,.19,.16),'carapace':('522e30',.38,.32),
            'crust':('35242a',.15,.54),'slot':('11151c',.18,.61),
            'wire':('664538',.56,.41),'riveted':('87929a',.83,.32),
            'scale':('3d3643',.48,.26),'paper':('c6b89a',.09,.61),
            'tracer':('cfdda6',.07,.43,.58),'burn':('ae3b1c',.1,.39,.61),
            'brocade':('702337',.14,.46),'veil':('231c2b',.08,.62),
            'onyx':('171b2b',.41,.39),'muscle':('874637',.04,.42),
            'lacquer':('3b445a',.62,.21),'half':('99472c',.21,.53),
            'pearl':('94abb6',.64,.29),'stainless':('98a6b0',.8,.29),
            'signal':('b9260d',.17,.34,.52),'coal':('1d2224',.48,.42)
        })

    def draw(self):
        if self.runner or self.giant or self.spitter:exposure.colors(self)
        result=super().draw()
        self.headpiece()
        if self.giant:exposure.mandible(self)
        return result

    def face(self):
        if self.runner or self.giant or self.spitter:return exposure.face(self)
        if self.queen:return veil.face(self)
        if self.k=='matron':return bell.face(self)
        return super().face()

    def muscle(self,cy):
        super().muscle(cy)
        if self.runner:exposure.wind_chest(self,cy)
        if self.giant:exposure.bass_chest(self,cy)

    def suit(self,cy):
        exposure.carrier_suit(self,cy)

    def jacket(self,cy):
        return atelier.jacket(self,cy)
    def neck(self):
        super().neck()
        if self.queen:atelier.collar(self)
    def reap(self,p):
        return bell.reap(p)

    def shoulder(self,s,k):
        if self.runner:return exposure.wind_shoulder(self,s,k)
        if self.giant:return exposure.bass_shoulder(self,s,k)
        if self.spitter:return exposure.carrier_shoulder(self,s,k)
        if self.queen:return atelier.shoulder(self,s,k)
        if self.k=='matron':return bell.mantle(self,s,k)
        if self.k=='eclipse':return self.citadel(s,k)
        if self.k=='iron':return self.shieldcap(s,k)
        return super().shoulder(s,k)

    def citadel(self,s,k):
        """Right firing-side armoured collar and exposed, vented left shoulder."""
        p=self.p
        m='Mantle'+k
        p.section('08 · 复合肩部'+k,m)
        w=self.b.bulk
        with p.local(T(self.sk.pos(m))@S(s*w,w,w)):
            p.orb((1.16,-1.81,1.4),(11.73,13.26,11.21),'crust',26,12,power=.79)
            p.orb((4.24,-2.71,2.71),(9.17 if s>0 else 7.36,11.81 if s>0 else 10.4,11.41 if s>0 else 9.13),'muscle',24,11,power=.87)
            # Tightly packed strands run over the deltoid. Unequal lengths retain
            # a living asymmetry beside the mechanical sleeve.
            for i in range(10):
                u=i/9;a=-1.09+u*(1.84 if s>0 else 1.38)+.035*cos(3.11*i)
                with p.local(R('Z',degrees(a))@S(.93 if s<0 else 1,1,.9 if s<0 else 1)):
                    nodes=[(-6.14,1.24,5.41),(-2.31,-8.81,16.34),(8,-16.71,12.8),
                           (10.51,-15.63,-5.46),(9.61,-5.11,-9.07-u*2.1)]
                    tendon(p,nodes,(1.61+.41*cos(i*5.),1.24+.46*sin(i*4.1)),
                           ('muscle','marrow','flesh','crust','muscle')[i%5],X)
                    if i%2==0:
                        strip(p,[(-5.1,1.36,4.61),(-1.76,-11.,18.4),
                          (7.1,-19,13.7),(11.77,-16.4,-5.16),(6.9,-5.,-9.11)],
                          .163,'burn' if i==6 else 'vein',X)
                    if i in (1,3,6,7):
                        strip(p,[(-4.1,1.3,6.3),(-2.3,-9.2,18.7),(9.4,-18.11,11.83),
                            (10.61,-17.21,-6.21),(9.81,-5.17,-10.4)],.45,'claw',X)
            # Three massed lamellae fan backwards. No shared shoulder armour
            # with the shield carrier, even in the back view.
            if s<0:
                with p.local(at((-.4,.63,3.9),(0,-9,0))):
                    for i in range(3):
                        with p.local(at((i*4.33,2.54-i*1.41,4.74-i*2),(8,9+25*i,-8+3*i))):
                            p.loft([(-10.74,8.44,12.07),(-4.11,9.51,14.33),
                                   (2.94,8.67,13.21),(5.37,6.31,11.41),
                                   (6.14,5.71,8.16)],'plate',16,.61,False,
                                   ['slot','plate','case','riveted'])
                            p.box((3.41,-.51,6.51),(3.83,14.41,2.61),'plate2',.48,(7,2,-4),'steel')
                            for j in (-1,1):
                                p.box((3.41+1.14*j,-1.9,7.76),(1.12,8.41,.59),'copper',.13,(7,2,-4))
                            p.box((0,-13.74,-.13),(8.17,2.41,3.11),'coal',.38,(4,1,0),'iron')
                            for j in (-1,1):rivet(p,j*2.97,-14.98,.11,.57,'riveted')
                            for j in range(3):
                                p.box(((j-1)*1.47,-15.02,-.01),(.76,.24,1.58),'warm',.073,(0,15,0))
                with p.local(at((.3,-10.87,14.01),(-8,-13,11))):
                    shutter(p,.3,-.1,-.2,4.28)
                for j in range(3):
                    with p.local(at((-4.1+j*5.16,3+j*2.1,14-2.33*j),(-26,9+j*9,-9))):
                        vane(p,0,0,.11,5.37,7.96+j*1.7,3.08,'plate','copper')
            else:
                # Bone armour and cut, darkened tip surfaces.
                for j in range(5):
                    with p.local(at((-1.14+j*3.14,2.27,9.81-1.18*j),(-14-5*j,9+12*j,0))):
                        tip=13.11+6.97*sin(j*.91)
                        nodes=[(0,-5.,-3.14),(.21,-6.,3.),(5.46,3.21,tip*.67),(4.71,6.34,tip)]
                        curve=spline(nodes,13)
                        radius=[5.04*(1-i/13)**.78+.14 for i in range(14)]
                        p.path(curve,[(v*.79,v*1.41) for v in radius],'carapace',14,hint=X,flute=.131,facets=5)
                        strip(p,[(1.36,-10.1,-2.2),(2.13,-12.2,4.1),
                           (5.66,-.24,tip*.74),(4.73,6.39,tip)],(1.16,.51),'copper')
                        ring(p,(.61,-4.96,1.34),3.43,Z,'burn',.31,20)
                with p.local(at((9.21,-9.41,2.33),(8,0,27))):
                    p.prism([(-7,-7),(-8,2),(-5,8),(4,9),(7,5),(8,-4),(5,-9)],0,5.36,'case',.89,'iron')
                    shutter(p,0,-2.14,-.31,4.03,'warm')
                    for j in (-1,1):rivet(p,4.37*j,-2.76,5.91,.62,'copper')
                p.path([(16.04,1.92,-6.91),(20.07,.11,-2.91),(17.73,-5.17,1.16),
                   (11.76,-7.86,2.14)],1.26,'slot',12,flute=.091)
                for j in range(3):
                    with p.local(T((7.73+j*1.87,-1.01,-1.61))@R('Y',23+j*11)):
                        strap(p,[(6.89,-7.73,-6.71),(7.17,-11,1.63),(3.81,-13.87,7.61)],
                            .89,.61,'wire','copper',X)
    def headpiece(self):
        if self.k=='iron':return self.respirator()
        if self.k!='eclipse':return
        p=self.p;b=self.b
        p.section('12 · 面部甲壳','Crown')
        with p.local(T(self.sk.pos('Head'))@S(b.skull*1.062,b.skull,b.skull)):
            for s,k in SIDES:
                with p.local(S(s,1,1)):
                    arc(p,[(7.7,3.12,16.91),(12.34,3.16,23.46),(8.74,11.47,29.01),
                          (5.41,17.87,29.81)],2.73,'carapace',16)
                    strip(p,[(10.34,.74,18.1),(12.21,1.44,23.61),(9.97,9.94,27.94),
                          (5.41,17.91,29.81)],.48,'copper')
                    p.path([(7.96,-9.28,12.71),(10.43,-6.47,9.74),(11.37,-6.96,4.1),
                         (11.41,-2.76,-.46),(9.44,7.59,1.43)],1.37,'slot',13,flute=.118)
                    for j in range(3):
                        p.box((2.22+j*1.66,-11.71+j*.61,17.97+.28*j),(.87,1.48,1.74),
                            'copper',.09,(11,-13,17))
            p.prism([(-.96,20.96),(0,24.11),(.96,20.96),(0,16.46)],-10.37,4.11,
                'case',.28,'riveted')
            p.orb((.06,-12.43,19.78),(.39,.49,1.03),'warm',12,8,power=.74)

    def bracer(self,p,s):
        if self.k!='eclipse':
            super().bracer(p,s)
            if self.k=='iron':self.emitter(p,s)
            return
        if s>0:
            # Counterweight arm is deliberately organic. There is only one
            # launcher and its two lit apertures are on the opposite arm.
            p.loft([(1,4.34,4.51),(5.02,5.63,5.46),(14.34,7.66,7.14),
                    (22.87,8.01,6.88),(27.04,6.43,6.81),(31.,5.61,5.04)],
                    'muscle',26,.86,morph=eroded(.61))
            for j in range(12):
                with p.local(R('Z',j*30+6)):
                    tendon(p,[(2.24,-3.31,1.06),(.67,-6.72,13.46),
                             (1.16,-9.91,18.34),(-1.09,-5.13,29.81)],
                             (1.72,1.46),'marrow' if j%3==0 else 'flesh',X)
                    if j in (0,2,4,7,9):strip(p,[(2.41,-4.21,5.04),(.1,-8.31,16),
                             (-.78,-9.96,23.24),(-.2,-5.74,28.48)],.26,'warm')
            for i in range(4):
                with p.local(T((0,-5-(1.91 if i else 0),4.37+5.67*i))@R('Z',-21+i*12)):
                    p.prism([(-4.26,1.01),(-5.71,5.71),(-2.16,9.51),(2.73,9.04),
                        (4.61,5.81),(3.91,2.81),(.14,-1.26)],-1.01,4.13,
                        'carapace',.64,'lode')
                    arc(p,[(1.2,-1.07,2.84),(1.37,-4.43,6.14),(.85,-7.25,8.88),
                        (.91,-8.86,11.98+2*i)],2.36,'crust')
                    strip(p,[(1.18,-2.94,2.84),(.79,-7.34,7.19),(.14,-8.74,9.76),
                           (.91,-8.85,11.99+2*i)],.48,'nail',X)
            cuff(p,1.87,5.33,5.31,2.91,'iron','copper',True)
            cuff(p,25.76,8.47,8.39,3.27,'case','copper',True)
            return
        # Three nested sleeves over a soft elbow joint. The two ring centres
        # match Field.socket and the right hand remains free for claw attacks.
        p.loft([(1.44,4.81,4.86),(3.11,6.14,6.37),(14.91,8.74,8.86),
                (23.33,9.46,9.59),(24.76,8.17,8.14),(28.03,7.01,6.74)],
               'slot',24,.79,False,['steel','case','plate','iron','coal'])
        for z,x,h,m in [(4.77,6.79,2.73,'copper'),(18.9,9.84,4.4,'case'),(25.9,8.41,2.87,'plate2')]:
            cuff(p,z,x,x+.14,h,m,'iron',False)
        for j in (-1,0,1):
            with p.local(R('Z',-38-j*53)):
                p.prism([(-4.26,24.09),(-4.9,17.66),(-3.14,3.75),(0,1.78),
                         (4.11,3.91),(5.34,21.03),(3.63,24.17)],-7.61,4.08,'plate',.61,'iron')
                p.prism([(-2.74,21.71),(-2.43,6.01),(.14,4.66),(2.64,6.33),
                         (2.97,21.61)],-9.84,1.41,'case',.38,'steel')
                for k in range(5):
                    p.box((.09,-10.57,8.41+2.31*k),(4.34,.62,.96),'slot',.21,(0,-16,0))
                    p.box((.03,-10.9,8.41+2.31*k),(3.18,.12,.48),
                          'warm' if k<2 else 'copper',.053,(0,-16,0))
                for x in (-3.26,3.26):rivet(p,x,-9.76,22.04,.44)
        with p.local(R('Z',98)):
            p.box((0,-7.63,9.87),(12.16,8.41,31.62),'slot',1.14,rim='steel')
            p.box((0,-10.14,13.84),(14.31,4.97,20.26),'case',.96,rim='copper')
            p.box((0,-11.96,23.31),(12.89,6.36,5.14),'plate',.71,rim='iron')
            for i in (-1,1):
                x=i*3.11
                p.tube((x,-11.7,-6.99),(x,-11.7,22.71),2.61,'riveted',20,be=.16)
                for z,d,r,m in [(-7.33,2.51,2.79,'coal'),(-5.14,.7,2.95,'copper'),
                                (-4.44,3.41,2.88,'slot'),(-.91,1.34,2.82,'steel'),
                                (1.17,2.81,2.84,'plate'),(6.24,4.31,2.93,'copper')]:
                    p.tube((x,-11.7,z),(x,-11.7,z+d),r,m,20,be=.13,rim='iron')
                for j in range(4):
                    z=11.83+2.36*j
                    p.tube((x,-11.7,z),(x,-11.7,z+1.41),3.09,'case',16,be=.21,rim='steel')
                    p.tube((x,-11.7,z+1.47),(x,-11.7,z+2.28),2.99,'warm',16,be=.14)
                p.tube((x,-11.7,-7.61),(x,-11.7,-7.31),2.41,'ink',24,be=.07)
                ring(p,(x,-11.7,-7.59),2.23,Z,'copper',.16,24)
                ring(p,(x,-11.7,-7.59),1.64,Z,'warm',.093,24)
                p.tube((x,-11.7,-7.69),(x,-11.7,-7.62),1.31,'glow',20,be=.021)
                p.orb((x,-11.7,-7.72),(.81,.81,.13),'heart',14,7)
                p.path([(i*4.71,-9.21,20.11),(i*6.87,-9.77,25.83),
                    (i*7.4,-4.63,28.66),(i*4.21,-2.34,24.09)],.95,'wire',12,flute=.076)
            for j in range(3):
                p.box((0,-13.71,22.16+j*1.1),(9.49,.54,.41),'plate2',.09)

    def back(self):
        if self.runner:return exposure.wind_back(self)
        if self.giant:return exposure.bass_back(self)
        if self.spitter:return exposure.carrier_back(self)
        if self.queen:return atelier.trains(self)
        if self.k=='matron':return bell.back(self)
        if self.k=='iron':return self.cistern()
        if self.k!='eclipse':
            super().back()
            return
        p=self.p;b=self.b
        for s,k in SIDES:
            bone='Drape'+k
            p.section('09 · 散热器'+k,bone)
            with p.local(T(self.sk.pos(bone))@S(s*b.bulk,b.bulk,b.bulk)):
                with p.local(at((.11,8.73,5.91),(-12,6,5))):
                    p.box((0,2.34,1.74),(15.21,11.06,37.56),'slot',2.03,rim='iron')
                    p.prism([(-7.61,16.91),(-4.71,21.91),(5.61,19.47),(9.11,13.61),
                          (6.33,-17.43),(-2.76,-18.33),(-7.41,-11.51)],6.71,6.77,'plate',.94,'plate2')
                    for j in (-1,1):
                        p.tube((j*6.4,6.21,-13.41),(j*6.4,6.21,14.31),1.47,'copper',12,be=.46)
                    with p.local(R('Z',180)):
                        shutter(p,.03,-9.66,-9.34,4.56,'warm')
                    for j in range(6):
                        z=-.16+j*3.06
                        p.box((0,10.61,z),(10.37,4.04,2.17),'case',.36,(14,6,0),'iron')
                        p.box((0,12.54,z+.06),(8.36,.54,.64),'warm' if j<3 else 'lode',.11,(0,6,0))
                    for j in range(3):
                        with p.local(at((1.31+j*4.11,4.84-j*2.24,16.44-j),(-19-8*j,3+10*j,0))):
                            vane(p,0,0,0,5.44,15.17-j*2.41,3.96,'plate2','copper')
                    for j in (-1,1):
                        p.path([(3.4*j,3.1,-16),(2.71*j,5.7,-22.1),(1.14*j,5.11,-24.04),
                               (-3.37,1.19,-24.32),(-6.84,-2.6,-12.21)],1.11,'tar',12,flute=.091)
                    strap(p,[(7.21,1.31,-11.61),(6.89,-2.47,-8.23),(4.44,-5.71,4.01),
                         (2.31,-8.44,14.11)],2.31,.63,'belt','wax',X)


    def harness(self,cy):
        if self.k=='matron':return bell.harness(self,cy)
        if self.k!='eclipse':
            super().harness(cy)
            return
        p=self.p
        # A split sternum and chevron ribs sit over the undersuit. Separate
        # weights at each level allow the abdomen to compress during a lunge.
        with p.local(T((0,cy(41),41)),'UpperChest'):
            for s,k in SIDES:
                with p.local(S(s,1,1)):
                    p.orb((9.81,-11.04,0),(10.87,6.31,8.39),'crust',23,12,power=.76)
                    strap(p,[(13.17,5.41,8.91),(11.87,-2.43,12.51),
                          (10.81,-10.06,10.86),(7.34,-14.38,7.12),(6.26,-17.39,3.66)],
                           3.34,.91,'slot','iron',X)
                    with p.local(R('Z',19)):
                        p.prism([(1.16,8.14),(8.84,10.53),(16.77,9.16),
                             (20.84,6.04),(17.71,-5.86),(11.41,-8.14),(1.64,-4.61)],
                             -16.71,7.06,'plate3',.98,'iron')
                        for j in range(3):
                            height=5.91-4.33*j
                            with p.local(T((1.84+j*.51,-19.41,height))):
                                # copper underside emerges from each intercostal vent
                                p.prism([(1.41,-2.04),(3.23,1.71),(14.57,3.46),(17.61,2.54),
                                    (14.84,-.8),(4.11,-3.34)],-.51,2.96,
                                    'plate' if j!=1 else 'plate2',.61,'steel')
                                p.box((8.21,-1.51,-1.83),(10.91,.97,.94),'slot',.22,(0,-10.3,0))
                                p.box((8.46,-1.96,-1.87),(8.26,.34,.47),
                                    'warm' if j!=1 else 'glow',.064,(0,-10.3,0))
                                rivet(p,14.21,-1.94,1.34,.44,'copper')
                    for i in range(3):
                        p.path([(13.93,-12.43,4.71-i*1.74),(19.14,-9.33,1.14-i*1.26),
                             (20.47,-4.28,-2.14-i*1.91),(17.17,5.44,-8.07-i*1.17)],
                             1.27-i*.11,'wire' if i==1 else 'coal',11,flute=.113,facets=7)
            p.prism([(-3.11,7.21),(3.11,7.21),(6.94,3.11),(6.04,-4.41),
                 (0,-11.13),(-6.04,-4.41),(-6.94,3.11)],-19.74,5.36,
                 'plate',.77,'riveted')
            shutter(p,0,-21.03,-.43,5.11,'glow')
            for x in (-4.16,4.16):rivet(p,x,-22.43,4.81,.43,'copper')
        for s,k in SIDES:
            with p.local(S(s,1,1)):
                with p.local(T((0,cy(27),27)),'Chest'):
                    for j in range(4):
                        with p.local(at((1.43,-11.23-j*.37,-7.61+3.86*j),(-3,1,17))):
                            p.prism([(-.46,.51),(1.09,2.16),(15.21,4.91),
                               (13.44,1.01),(3.16,-1.1)],0,5.41,
                               'plate3' if j in (0,3) else 'plate',.51,'steel')
                            p.box((8.21,-2.64,1.46),(8.34,.82,.39),'copper',.09,(0,-11,0))
                            rivet(p,2.74,-2.77,.73,.36,'iron')
                    p.tube((12.31,-7.63,-6.71),(17.46,-6.34,10.51),1.31,'riveted',14,be=.23)
                    p.tube((12.71,-7.46,-4.77),(15.31,-6.83,3.14),1.93,'case',14,be=.34,rim='copper')
                with p.local(T((0,cy(15),15)),'Spine'):
                    for j in range(3):
                        with p.local(at((1,-10.6-j*.3,-5.19+j*3.61),(4,-6,13))):
                            p.box((5.31,0,0),(10.31,4.47,3.61),'slot',.73,rim='case')
                            p.box((4.21,-2.11,0),(4.47,.64,.94),'iron',.17)
                    p.path([(12.41,2.73,-3.71),(15.14,-5.31,-.34),(15.43,-6.41,6.07),
                        (18.04,-4.41,9.34)],1.36,'wire',12,flute=.14)

    def arm(self,s,k):
        super().arm(s,k)
        if self.queen:atelier.sleeve(self,s,k)
        if self.runner:exposure.wind_gear(self,s,k)
        if self.giant:exposure.bass_gear(self,s,k)
        if self.spitter:exposure.carrier_gear(self,s,k)

    def pelvis(self):
        super().pelvis()
        if self.queen:atelier.skirt(self)

    def boot(self,s,k):
        if self.queen:return atelier.boot(self,s,k)
        return super().boot(s,k)

    def leg(self,s,k):
        if self.queen:return atelier.leg(self,s,k)
        super().leg(s,k)
        if self.runner or self.giant or self.spitter:return exposure.leg(self,s,k)
        if self.k!='eclipse':return
        p=self.p;sk=self.sk;w=self.b.legs_width
        up='UpperLeg'+k;low='LowerLeg'+k;ankle='Foot'+k
        knee=sk.pos(low)
        p.section('05 · 下肢'+k,low)
        with p.local(axis(sk.pos(ankle),knee)@S(s*w,w,sk.j[low].size/40)):
            # The stator stays on the shin. The upper ring belongs to the
            # thigh, keeping the kneecap out of the bend through all attacks.
            p.tube((6.11,-2.83,10.74),(8.21,-1.67,36.41),1.91,'steel',18,be=.4,rim='copper')
            p.tube((6.41,-2.63,12.31),(7.43,-2.11,26.16),2.61,'slot',18,be=.43,rim='copper')
            with p.local(R('Z',93)):
                shutter(p,.61,-7.81,36.33,3.86,'warm')
            with p.local(R('Z',-3)):
                p.prism([(-6.86,41.03),(.58,46.34),(6.31,41.14),(5.21,34.71),
                       (-.31,30.44),(-5.91,34.13)],-10.13,4.46,'plate2',.87,'iron')
                p.prism([(-3.66,39.71),(.5,42.81),(3.91,39.31),(3.11,37.61),
                        (.34,34.34),(-2.81,37.07)],-12.23,1.76,'case',.41,'copper')
                for z in (37.7,39.72):p.box((0,-13.07,z),(3.56,.37,.81),'warm',.09)
                for i in range(3):
                    with p.local(T((-.11,-6.3-.66*i,8.17+6.27*i))):
                        p.prism([(-4.84,6.16),(-.41,8.41),(5.43,6.61),
                             (4.21,.74),(.34,-2.03),(-4.31,.73)],-1.24,4.11,'plate',.63,'iron')
                        p.box((.06,-3.31,2.67),(1.31,.86,6.24),'steel',.19)
                        for j in (-1,1):rivet(p,3.17*j,-3.34,4.33,.36,'copper')
        with p.local(axis(knee,sk.pos(up))@S(s*w,w,sk.j[up].size/43),up):
            cuff(p,8.17,9.31,9.63,3.86,'coal','steel',False)
            for i in range(3):
                with p.local(R('Z',i*23.3+28)):
                    p.box((0,-10.81,9.13),(3.36,2.33,5.86),'case',.42,rim='iron')
                    p.box((0,-12.03,10.11),(2.04,.41,.61),'copper',.11)


    def shieldcap(self,s,k):
        """Cast steel box shoulders — the right one has the broad shield face."""
        p=self.p;w=self.b.bulk;m='Mantle'+k
        p.section('08 · 防撞护肩'+k,m)
        with p.local(T(self.sk.pos(m))@S(s*w,w,w)):
            p.orb((1.04,-1.37,.63),(10.66,11.47,10.13),'rubber',22,11,power=.63)
            p.loft([(-6.36,7.71,10.44,4.67,-2.41),
                (-1.94,11.51,14.07,3.73,-1.91),(7.04,11.41,13.71,3.41,-1.41),
                (12.33,8.74,11.38,2.61,-1.03),(13.01,7.17,10.34,2.33,-.76)],
                'plate',16,.51,False,['case','plate','plate2','steel'])
            with p.local(at((4.13,-14.,2.33),(4,6,0))):
                p.prism([(-9.41,4.17),(-5.71,8.54),(6.37,8.54),
                        (10.76,4.17),(10.76,-8.47),(5.47,-13.87),
                        (-5.44,-12.71),(-9.41,-7.37)],-1.47,5.56,'plate3',.91,'riveted')
                p.prism([(-8.7,3.71),(-5.07,7.21),(5.71,7.21),
                         (9.48,3.37),(9.48,-6.71),(5.04,-11.76),(-4.71,-10.63),(-8.7,-5.41)],
                       -4.31,1.43,'coating' if s<0 else 'plate',.48,'iron')
                p.box((.34,-5.21,.24),(14.81,.93,9.41),'slot',.43,rim='steel')
                for i in (-1,0,1):
                    p.box((.34+3.57*i,-5.74,.19),(2.16,.46,7.41),
                         'stripe' if s<0 else 'plate2',.091,(0,24,0))
                for x,z in [(-5.04,5.76),(5.74,5.76),(-3.61,-8.07),(4.21,-8.71)]:
                    rivet(p,x,-5.07,z,.57,'steel')
                p.box((.3,-5.09,-6.61),(7.84,.46,1.47),'coal',.16,rim='steel')
                for j in range(4):
                    p.box((-2.11+1.57*j,-5.39,-6.71),(1.03,.18,.61),
                          'warm' if j<3 else 'slot',.044)
            with p.local(at((14.03,-1.34,1.17),(0,-4,90))):
                p.prism([(-10.37,5.27),(-6.24,9.76),(8.17,9.76),
                    (12.44,5.1),(10.37,-9.31),(5.67,-11.67),(-7.86,-11.67),(-10.37,-7.71)],
                    -.38,5.03,'plate',.87,'steel')
                for j in range(3):
                    p.box((.81,-3.03,4.67-4.27*j),(18.21,2.76,3.47),'coating' if j==1 and s>0 else 'case',.47,(0,1,0),'iron')
                    for x in (-6.47,8.21):rivet(p,x,-4.41,4.67-4.27*j,.49)
            with p.local(at((4.63,-2.76,13.01),(0,4,0))):
                p.box((0,1.01,-.16),(11.93,16.31,2.31),'case',.76,rim='steel')
                for j in (-1,1):
                    p.box((3.94*j,.67,1.23),(1.87,14.41,1.56),'coating',.37,rim='iron')
                p.box((0,1.06,1.09),(4.91,9.27,1.43),'slot',.21)
                for j in range(5):
                    p.box((0,-2.41+j*1.63,1.91),(4.31,.78,.74),'iron',.11)
            p.path([(3.46,9.41,1.4),(11.71,13.16,-.36),(15.73,13.04,-4.41),
                    (10.47,8.86,-9.26)],1.36,'rubber',14,flute=.21)

    def respirator(self):
        p=self.p;b=self.b
        p.section('12 · 面罩护檐','Crown')
        with p.local(T(self.sk.pos('Head'))@S(b.skull*1.04,b.skull,b.skull)):
            with p.local(at((0,-6.31,10.44),(6,0,0))):
                p.prism([(-11.04,6.63),(-8.91,9.67),(8.91,9.67),(11.04,6.63),
                    (9.81,5.27),(-9.81,5.27)],-6.97,5.36,'case',.47,'iron')
                p.box((.03,-9.64,7.61),(14.31,.73,1.46),'coating',.24,rim='iron')
                for j in (-1,1):
                    rivet(p,8.21*j,-9.68,7.31,.44)
                    for h in range(3):
                        p.box((j*(9.47-h*.79),-7.74,-1.06-h*1.91),
                              (2.66,2.01,.76),'iron',.16,(0,-18*j,0))
                p.box((0,-8.24,2.34),(20.67,1.07,5.47),'coal',.48,rim='steel')
                p.box((0,-8.76,2.34),(14.31,.21,3.86),'amber',.11)
                for j in (-1,1):
                    p.box((8.91*j,-8.71,2.31),(2.46,1.33,5.34),'coating',.36,rim='iron')
                    rivet(p,8.91*j,-9.43,2.29,.57)
            p.box((0,-.51,25.12),(8.21,10.61,3.76),'plate2',.71,rim='iron')
            for j in range(3):
                p.box((0,1.11+j*1.01,26.96),(4.81,.53,.37),'coal',.09)
            for j in (-1,1):
                p.path([(8.41*j,-5.16,6.64),(11.04*j,-7.04,1.04),(12.66*j,-2.36,-2.04),
                        (12.17*j,3.01,-2.03),(9.01*j,6.84,6.14)],1.37,'slot',14,flute=.106,facets=6)
                p.tube((11.51*j,2.36,14.47),(13.33*j,2.36,14.47),4.41,
                        'coating',16,be=.37,rim='plate2')
                valve(p,(13.33*j,2.36,14.47),(j,0,.26),2.91,color='case')
            with p.local(bone='Jaw'):
                p.box((0,-11.23,1.7),(9.03,5.21,3.13),'slot',.47,rim='steel')
                for j in (-2,-1,0,1,2):
                    p.box((j*1.41,-13.91,1.71),(.69,.76,2.49),'iron',.16,(0,10,0))

    def emitter(self,p,s):
        with p.local(R('Z',93)):
            for i in (-1,1):
                p.box((i*6.76,-10.1,15.71),(2.68,5.71,22.86),'coating',.59,rim='steel')
                for j in (7,23):rivet(p,i*6.64,-13.,j,.58,'iron')
                p.tube((i*5.23,-12.84,5.81),(i*5.23,-12.84,23.34),.81,'copper',10)
            for i in (-1,1):
                with p.local(at((8.51*i,-6.94,14.67),(0,6*i,14*i))):
                    p.prism([(-1.88,9.71),(.64,14.51),(2.01,10.17),
                             (2.01,-9.64),(.23,-13.44),(-2.01,-10.21)],-.11,6.17,
                             'case',.47,'plate2')
                    for j in range(4):
                        p.box((.17,-3.41,4.81-2.57*j),(2.14,.71,1.04),
                             'stripe',.18,(0,24,0))
            if s<0:
                p.box((0,-11.33,5.33),(9.06,5.23,8.17),'plate3',.84,rim='iron')
                shutter(p,0,-13.61,5.11,3.14,'glow')

    def cistern(self):
        p=self.p;b=self.b
        for s,k in SIDES:
            m='Drape'+k;p.section('09 · 背负供能架'+k,m)
            with p.local(T(self.sk.pos(m))@S(s*b.bulk,b.bulk,b.bulk)):
                with p.local(at((-2.16,4.33,1.71),(-11,0,0))):
                    p.box((1.47,.61,5.37),(16.34,11.77,36.41),'plate3',1.87,rim='iron')
                    p.tube((1.74,6.86,-12.21),(1.74,6.86,24.01),6.34,'coating',20,be=1.44,rim='iron')
                    for j in (-1,1):
                        z=6.4+j*12.27
                        p.tube((1.74,6.86,z-2.37),(1.74,6.86,z+2.37),7.01,'case',16,be=.48,rim='steel')
                        for a in range(5):
                            p.box((-3.46+a*2.64,13.01,z),(1.11,.74,3.81),'stripe',.16,(0,22,0))
                    p.box((1.78,12.71,5.91),(9.44,3.41,13.67),'plate',.71,rim='iron')
                    for j in range(5):
                        p.box((1.64,14.47,2.13+j*1.93),(5.19,.43,.93),
                              'warm' if j<2 else 'slot',.14)
                    p.tube((1.74,6.86,23.33),(1.74,6.86,27.41),3.03,'steel',14,be=.37,rim='copper')
                    p.path([(1.71,7.04,26.44),(4.24,7.14,29.61),(7.81,2.66,31.41),
                            (12.41,-3.61,29.61),(13.01,-7.81,21.14)],1.36,'slot',13,flute=.081)
