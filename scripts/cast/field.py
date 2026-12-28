"""Original skill staging. All particle strokes are ordinary animated meshes.

Times here compress the gesture onto a 24 fps editor strip. A game controller
can hold an envelope at its peak for the duration specified in the data table.
"""
from .bake import *

COLORS={'whirl':('30bee2','ddffff'),'howl':('ff7426','ffe7bb'),
        'snare':('95ed25','eaff95'),'gate':('953cf1','ebbdff'),
        'block':('ef1a20','ff855e'),'fade':('ba2638','ff9273'),
        'ward':('ff5714','ffdf75'),'evolve':('ff2a0a','ffcc54')}

def arcstroke(p,r,a,b,mat,width,z=0,n=24):
    angles=[radians(mix(a,b,i/n)) for i in range(n+1)]
    p.path([(r*cos(t),r*sin(t),z) for t in angles],
           [width*(.047+.953*max(0.,sin(pi*i/n))**.53) for i in range(n+1)],mat,6,hint=Z)

def mark(p,x,y,z,d,mat='remedy'):
    p.box((x,y,z),(d,d*.15,d*.308),mat,.08)
    p.box((x,y,z),(d*.308,d*.15,d),mat,.08)

def blink(models):
    # Attribute is animated only on the native material. Keep the two irises.
    for mat in {mat for ob in models for mat in ob.data.materials}:
        if mat.name.split(' ')[-1] in ('glow','light','heart'):continue
        mat['blink']=True
        mat.node_tree.animation_data_create()
        act=bpy.data.actions.new(mat.name+' · 隐身')
        mat.node_tree.animation_data.action=act
        yield act.fcurves.new('nodes["Principled BSDF"].inputs["Alpha"].default_value')

class Field:
    def __init__(self,book,samples):
        self.book=book;self.sk=book.sk;self.b=book.b;self.frames=samples
        self.h=book.h; self.count=len(samples)
        col,core=COLORS[book.role.moves[0]]
        self.art=Sculpt(book.uid+' FX',{**BASE,'heat':(col,.05,.24,2.74),'core':(core,.01,.15,4.81),
            'film':(col,.02,.27,1.39),'faint':(col,.05,.27,1.94),
            'jade':('39ed98',.016,.37,2.69),'leaf':('3beba6',.02,.44,1.03),
            'remedy':('89ffd0',.02,.38,3.21),'pure':('e5ffff',.01,.31,5.68),
            'ray':('04f55d',.03,.25,3.64),'halo':('1cf364',.02,.22,2.67),
            'trace':('ffba7f',.08,.28,3.11),'pale':('90c3ff',.02,.3,1.28)})
        self.moves={}
    def body(self,name,modes,fn):
        # One node per emitter. Every curve carries a closed time window.
        tag='%02d · %s'%(len(self.moves)+1,name)
        self.art.section(tag)
        self.moves[tag]=(set(modes.split(' ')),fn)
        return self.art
    def build(self,group):
        obs=self.art.finish(None,group)
        assert len(obs)==len(self.moves)
        for k,alpha in [('film',.091),('faint',.413),('leaf',.057),('pale',.133),('halo',.277)]:
            if k not in self.art.mats:continue
            mat=self.art.mats[k]
            mat.diffuse_color[3]=alpha
            mat.node_tree.nodes.get('Principled BSDF').inputs['Alpha'].default_value=alpha
            mat.use_backface_culling=True
        bpy.context.view_layer.update()
        times=list(range(1,self.count+1));cloud=[]
        for ob,(tag,(keys,fn)) in zip(obs,self.moves.items()):
            assert ob.name.endswith(tag)
            ob['动作']=' '.join(sorted(keys))
            transforms=[];sizes=[];seen=set()
            corners=[V(v)/unit for v in ob.bound_box]
            for i,q in enumerate(self.frames):
                if q.mode in keys:
                    tf,scale=fn(i,q,q.phase)
                    if type(scale) in (int,float):scale=(scale,)*3
                else:tf,scale=None,(0,0,0)
                if min(scale)>.000011:
                    seen.add(q.mode)
                    full=tf@S(*scale)
                    cloud.extend(tuple(full@v) for v in corners)
                else:
                    tf=None
                    scale=(0,0,0)
                transforms.append(tf);sizes.append(scale)
            assert seen==keys,(tag,seen,keys)
            # Hold inactive emitters in place to avoid streaks at subframes.
            live=[i for i,v in enumerate(transforms) if v is not None]
            for i,m in enumerate(transforms):
                if m is not None:continue
                if i and transforms[i-1] is not None:transforms[i]=transforms[i-1]
            for i in reversed(range(live[-1])):
                if not min(sizes[i]):transforms[i]=transforms[i+1]
            anode(ob,times,transforms,sizes)
        return obs,cloud

    def sweep(self):
        b=self.b;sk=self.sk
        for s,suffix in SIDES:
            def point(i,s=s,suffix=suffix):
                pose=self.frames[i].pose
                if self.book.kind=='matron':
                    blade=pose.frame('Hand'+suffix)@S(b.hands,b.hands,s*b.hands)
                    return blade@at((0,6.31,1.31),(-8,0,0))@V((0,38.47,-23.34))
                key='Middle3'+suffix
                reach={'wind':11.91,'choir':7.01,'iron':5.6,'eclipse':15.37,'vine':31.76}.get(self.book.kind,7.95)
                return pose.frame(key)@V((0,sk.j[key].size+reach*b.hands,-s*3.14*b.hands))
            def move(i,q,t,s=s,point=point):
                a,b=point(i),point(max(0,i-4))
                d=(b-a).length
                if d<.01:return M.Identity(4),0
                k=lift(t,.21,.367,.533,.713) if s<0 else lift(t,.458,.579,.771,.873)
                return axis(a,b), (k,k,d/100)
            p=self.body('镰尖' if self.book.kind=='matron' else '爪尖'+suffix,
                        'heavy light' if s<0 else 'heavy',move)
            for j in (-1,0,1):
                p.path([(j*(3.1+3*t/14),-1.71*sin(pi*t/14),100*t/14) for t in range(15)],
                    [(.05+.45*max(0.,sin(pi*t/14))**.72)*(1 if j else 1.7) for t in range(15)],
                    'trace' if j else 'pure',6)
    def barrier(self,key='shell'):
        # The first ring follows the ground, the rake of the second suggests
        # the expanding boundary of a curved deflector.
        green=key=='shell'
        ink='jade' if green else 'heat'
        clear='leaf' if green else 'film'
        center=V((0,-6,94*self.h))
        r=1.08*max(self.h,.975)
        def spread(i,q,t):
            env=q.event
            spread=.49+.51*ease((t-.22)/.24)
            return T(center)@R('Z',-77*t),env*r*spread
        p=self.body('受击外壳' if green else '防御层',key,spread)
        p.orb(O,(89.6,85.2,94.1),clear,40,20)
        for s in (-1,1):
            with p.local(rot((s*18,29*s,s*77))):
                arcstroke(p,90.15,-74,48,ink,.768,n=46)
                arcstroke(p,92.32,-70,37,clear,1.58,n=38)
                for j in range(7):
                    a=radians(56+5*j);x=90*cos(a);y=90*sin(a)
                    p.orb((x,y,.1),(.67,.67,1.34),ink,8,4)
        def disc(i,q,t):
            scale=r*q.event*(.74+.26*sin(pi*clamp((t-.22)*1.91)))
            return at((0,-4,2.37),(0,0,180*t)),scale
        p=self.body('稳定环' if green else '护盾地环',key,disc)
        p.hoop(O,Z,65,.56,ink,76,6)
        for j in range(3):
            arcstroke(p,69,120*j,120*j+83,ink,1.12,.21)
            for k in range(7):
                a=radians(j*120+97+k*3)
                p.box((67*cos(a),67*sin(a),.26),(5 if k==3 else 2.82,.62,.38),ink,.08,(0,0,degrees(a)))
    def serum(self):
        def heal(i,q,t):
            return at((0,-6,self.h*(12+169*ease((t-.29)/.54))),(0,0,186*t)),q.event
        p=self.body('血清扫掠','serum',heal)
        p.hoop(O,Z,53,.51,'remedy',56,6,ratio=.81)
        p.hoop((0,0,4.2),Z,53,.24,'jade',56,5,ratio=.81)
        for k in range(8):
            a=k*tau/8
            with p.local(R('Z',degrees(a))):
                mark(p,0,-51,14+8*sin(3*a),7.31)
                p.path([(2,-46,-9),(2,-46,-1)],[.05,.61],'jade',6)


    def whirl(self):
        # Slipstreams follow the two shoulder blades and the pelvis.
        for j,anchor in enumerate(('Shoulder.R','Shoulder.L','Hips')):
            def warp(i,q,t,j=j,anchor=anchor):
                s=(1 if j==1 else -1) if j!=2 else 0
                a=q.pose.start(anchor)+V((s*12,2,3))
                b=a+V((s*17,147,max(4,j*11)+6*cos(t*tau*2)))
                stretch=q.event*(.87+.13*sin(t*tau*3+j*2.09))
                return axis(a,b)@R('Z',t*173+j*77),(q.event,q.event,stretch)
            p=self.body('气流 '+str(j+1),'whirl',warp)
            for k in range(4):
                u=[t/19 for t in range(20)]
                a=[.42+tau*(k/4-.24*x+.39*x*x) for x in u]
                coords=[((3+18*x)*cos(v),(3+18*x)*sin(v),x*(119+23*(k%2))) for x,v in zip(u,a)]
                p.path(coords,[(.05+sin(pi*x)**1.7)*(.52 if k==2 else 1.) for x in u],
                    'core' if k==2 else 'heat' if k==0 else 'faint',6)
        def drift(i,q,t):
            return at((0,2,2),(0,0,14*cos(t*7))),q.event
        p=self.body('疾行残线','whirl',drift)
        for s in (-1,1):
            for j in range(7):
                y=j*15-7
                p.path([(s*(20+j),y,.1),(s*(26+2*j),y+12,5+j),(s*(31+2*j),y+27,7+j*2)],
                       [.06,.85,.03],'pure' if j%3==1 else 'heat',5)
    def mouth(self,q,net=False):
        tf=q.pose.move('Head')@T(self.sk.pos('Head'))@S(self.b.skull*(1.132 if net else 1.114),
                                              self.b.skull,self.b.skull)
        if net:return tf@at((0,-7.37,6.48),(-14,0,0))@V((0,-6.5,0))
        top=tf@V((0,-12.06,6.93))
        low=q.pose.move('Jaw')@(self.sk.pos('Head')+self.b.skull*V((0,-12.06,1.33)))
        return top.lerp(low,.512)
    def howl(self):
        for j in range(4):
            def roar(i,q,t,j=j):
                a=self.mouth(q)
                u=clamp((t-.24-j*.072)/.48)
                k=sin(pi*u)**.65
                d=V((0,-1,.09)).normalized()
                return upward(d,X,a+d*(7+156*u))@R('Z',130*t+j*42),(.08+.93*u)*k
            p=self.body('波前 '+str(j+1),'howl',roar)
            p.hoop(O,Z,67,1.26 if not j%2 else .86,'heat',96,7)
            p.hoop((0,0,-2.88),Z,64,.38,'core',96,5)
            for k in range(4):
                arcstroke(p,74,k*90,k*90+50+9*sin(k*6.3), 'faint',3,1.3)
                arcstroke(p,76,k*90+60,k*90+76,'heat',1.63,1.3,13)
                for u in range(9):
                    angle=radians(k*90+4*u+1.5)
                    r=68.8
                    with p.local(R('Z',degrees(angle))):
                        p.tube((r,0,0),(r+2.14+5.34*sin(pi*u/9)**2,0,0),.45,'core',6,end=.09)
        def near(i,q,t):return upward((0,-1,.09),X,self.mouth(q)),q.event*(.95-.11*cos(t*9*pi))
        p=self.body('喉部热浪','howl',near)
        for j in range(9):
            with p.local(R('Z',j*40)):
                p.path([(4,0,.53),(6.31,.46,12),(14,-1.31,32),(32,3,57)],
                       [.11,.71,.81,.04],'core' if j%3==1 else 'heat',6)
    def snare(self):
        def jet(i,q,t):
            a=self.mouth(q,True)
            u=clamp((t-.362)/.477)
            k=lift(t,.247,.411,.764,.925)
            d=V((.023,-1,.064-.274*u))
            # A short ballistic parabola with a converging knot on each strand.
            c=a+V((3*u,-192*u,8*u-32*u*u))
            return upward(d,X,c)@R('Z',-280*t),k*(.39+.61*ease(u*2))
        p=self.body('口器抛射','snare',jet)
        p.orb(O,(7.43,7.43,8.31),'heat',18,10)
        p.orb(O,(9.7,9.7,10.11),'film',18,10)
        for j in range(5):
            with p.local(R('Z',72*j)):
                p.orb((7.09,.31,1.73),(1.04,1.87,3),'core',10,6)
                p.path([(7,0,0),(9,1,-8),(6,3,-16),(9,6,-23),(7,8,-33)],
                       [1.17,1.27,.71,.56,.09],'faint',7)
        def unravel(i,q,t):
            tf,k=jet(i,q,t)
            return tf@R('Z',465*t),k*ease((t-.385)/.37)
        p=self.body('缠绕展开','snare',unravel)
        for j in range(7):
            with p.local(R('Z',360*j/7)):
                p.path([(4,0,0),(12,3,1.41),(21,-3,-1.76),(37.8,-1.2,5.13),
                        (46,3,9.7),(49,8,12.6),(46,12,15.11)],
                       [1.17,1.11,1.56,1.32,.94,.52,.13],'heat',7)
                for r in (17,29.47,38.9):
                    a=tau/7
                    p.path([(r,0,0),(r*.67*cos(a/2),r*.67*sin(a/2),-5),
                            (r*cos(a),r*sin(a),0)],[.58,.37,.58],'core' if r==17 else 'faint',6)
                p.orb((37.8,-1.2,5.13),(1.96,2.16,2.16),'core',8,5)
        def trail(i,q,t):
            tf,k=jet(i,q,t)
            a=self.mouth(q,True);c=tf.translation
            if (a-c).length<.2:return M.Identity(4),0
            return axis(a,c)@R('Z',-146*t),(k,k,(a-c).length/100)
        p=self.body('甩丝','snare',trail)
        for j in (-1,1):
            p.path([(j*sin(t*.8)*2.4,j*cos(t*.8)*3,t*5) for t in range(21)],
                 [.61-.39*sin(pi*t/20) for t in range(21)],'faint',5)
            for k in range(5):
                p.orb((j*(3.11+2*sin(k)),j*(3+k),29+13*k),(.81,.81,1.34),'heat',8,5)
    def fade(self):
        for curve in blink(self.models):
            keyframe(curve,range(1,self.count+1),
                     [1-.95*q.event if q.mode=='fade' else 1 for q in self.frames])
        def iris(i,q,t):
            d=self.b.skull
            return q.pose.move('Head')@T(self.sk.pos('Head'))@T((0,-9.97*d,11.94*d)),q.event*d
        p=self.body('眼部余光','fade',iris)
        for s in (-1,1):
            p.orb((3.21*s,0,.04),(.61,.21,.32),'core',16,8)
            p.path([(s,0,.05),(3*s,0,0),(6*s,1,.27),(10*s,4,.33)],
                [.01,.23,.17,.01],'heat',6)
        for j in range(2):
            def stage(i,q,t,j=j):
                z=(1-ease((t-.22-j*.12)/.59))*148+4
                return at((0,-12,z),(0,0,170*t+86*j)),q.event
            p=self.body('折光残迹 '+str(j+1),'fade',stage)
            for k in range(15):
                with p.local(R('Z',k*24)):
                    r=31.38+7.11*sin(k*2.47)
                    height=14+22*cos(k*2.184)**2
                    p.path([(r,0,0),(r+1,0,7),(r-1,0,height)],
                       [.02,.35,.02],'faint' if k%3 else 'pale',6)
                    p.box((r,0,3.38),(.83,.83,.83),'heat',.08,(21.11*k,44,7))
            arcstroke(p,33,5,110,'faint',.36)
            arcstroke(p,35,140,250,'heat',.24)


    def block(self):
        def pad(i,q,t):
            hands=(q.pose.start('Hand.L')+q.pose.start('Hand.R'))*.5
            # A single convex shield on the actor's front. No rear forcefield.
            anchor=V((hands.x,hands.y-28,hands.z-31))
            return T(anchor)@R('Z',-8), (q.event,ease(q.event),ease(q.event*1.42))
        p=self.body('正面折板','block',pad)
        def surface(x,z,ofs=0):return V((x,.0042*x*x+ofs,z))
        for i in range(-4,5):
            x=i*13
            l,r=x-6.5,x+6.5
            h=lambda x:83-max(0,abs(x)-36)*.94
            corners=[surface(l,-h(l)),surface(r,-h(r)),surface(r,h(r)),surface(l,h(l))]
            p.emit(corners,[(0,1,2,3)],'film')
            for s in (-1,1):
                p.tube(surface(l,s*h(l)),surface(r,s*h(r)),1.19,'heat',8)
                p.tube(surface(l,s*(h(l)-5.31)),surface(r,s*(h(r)-5.31)),.38,'core',6)
            p.path([surface(x,z) for z in (-h(x),0,h(x))],.113,'faint',5)
        for s in (-1,1):
            p.tube(surface(s*58.5,-h(58.5)),surface(s*58.5,h(58.5)),1.31,'heat',8)
            for d in (-1,1):
                p.path([surface(s*51.62,d*39,-.5),surface(s*51.62,d*58,-.5),surface(s*34,d*75,-.5)],
                       [.07,1.51,.07],'core',7)
        for i in range(-4,5):
            p.path([surface(j*6.5,i*14) for j in range(-9,10)],.11,'faint',5)
        for s in (-1,1):
            p.path([surface(0,-28),surface(s*17,-16),surface(s*17,6),surface(0,12)],1.02,'heat',7)
            for t in (0,1):
                p.path([surface(0,2-t*9),surface(s*11.27,-3-t*9)],
                       [1.42,.78],'core',6)
        def crack(i,q,t):
            m,k=pad(i,q,t)
            return m@T((16,-3,21))@R('Y',307*t),strike(t,.412,.569,.812)
        p=self.body('格挡闪光','block',crack)
        for j in range(15):
            with p.local(R('Y',24*j)@R('Z',17*cos(j))):
                p.path([(1,.1,0),(7.61,-1.57,.17),(16+9*sin(j*9.3),-6.1,1.3)],
                       [.06,.53,.07],'heat' if j%2 else 'pure',6)
        p.hoop(O,Y,13,.39,'trace',32,6)
    def gate(self):
        h=self.h
        for n in range(2):
            off=(82*h*n,0,2.37)
            def portal(i,q,t,n=n,off=off):
                dt=t-n*.101
                k=lift(dt,.104,.318,.613,.823)
                return at(off,(0,0,(1-n*2)*248*t)),k
            p=self.body('传送起点' if not n else '传送终点','gate',portal)
            for j in range(5):
                a=j*72
                arcstroke(p,37.3,a,a+60,'core',.71)
                arcstroke(p,41.4,a+7,a+50,'heat',1.13)
                with p.local(R('Z',a)):
                    for k in range(4):
                        p.box((39,3.41*k-5.09,.41),(5.3 if k==2 else 2,.62,.42),'pure',.15,(0,0,5*k))
            p.hoop(O,Z,29,.43,'heat',64,6)
            p.hoop((0,0,4.11),Z,31,.29,'faint',64,6)
            for j in range(9):
                with p.local(R('Z',40*j)):
                    r=34+4.7*cos(j*1.48)
                    p.path([(r,0,.37),(r,3,16),(r+4,6,61+33*sin(j*5.21))],
                           [.07,.43,.031],'heat' if j%2 else 'faint',6)
            def healing(i,q,t,n=n,off=off):
                k=lift(t,.33,.55,.687,.942)
                return at(V(off)+Z*(86*ease((t-.311)/.58)),(0,0,123*t+90*n)),k
            p=self.body('双向治疗 '+str(n+1),'gate',healing)
            for j in range(4):
                with p.local(R('Z',j*90)):
                    mark(p,0,-34,7+17*cos(j*4.16),9-3*(j%2))
                    p.box((5,-34,7+17*cos(j*4.16)),(1.12,1.12,1.12),'jade',.17)
        def thread(i,q,t):
            k=lift(t,.275,.432,.526,.821)
            return at((0,0,3),(20*sin(t*9),0,0)), (1,k,k) if k>.001 else 0
        p=self.body('双锚轨迹','gate',thread)
        for j in range(6):
            p.path([(k/24*82*h,sin(k*pi/24)*(16*cos(j*6.98+k/5)+11),
                 108*(k/24)+sin(k*pi/24-j*.1)*(29+17*j)) for k in range(25)],
                 [.04+.51*max(0.,sin(k*pi/24))**.5 for k in range(25)],'core' if j==3 else 'heat',6)
    def evolve(self):
        def erupt(i,q,t):
            return at((0,0,3.3),(0,0,91*t)),q.event*self.h
        p=self.body('激变','evolve',erupt)
        for j in range(23):
            with p.local(R('Z',360*j/23)):
                r=71+19*sin(51.3*j);d=(44+91*sin(j*8.34)**2)*(1 if j%2 else .511)
                p.path([(r,0,1),(r+4,0,d*.22),(r+16,3,d*.71),(r+23,7,d)],
                     [.087,3.14,1.12,.035],'heat' if j%3 else 'core',6)
                p.orb((r+14,-1,d*.76),(1.36,1.63,3.48),'trace',6,4,False)
        for j in range(2):
            def wave(i,q,t,j=j):
                u=clamp((t-.244-.14*j)/.5)
                return at((0,0,5+124*u),(0,0,360*u)),self.h*(.74+.39*u)*sin(pi*u)**.34
            p=self.body('破壳 '+str(j+1),'evolve',wave)
            for k in range(5):
                arcstroke(p,85,k*72,k*72+54,'core',.67)
                arcstroke(p,89,k*72+5,k*72+40,'heat',1.38,2)
    def socket(self,q,j=0):
        sk=self.sk;b=self.b
        mount=axis(sk.pos('Hand.R'),sk.pos('LowerArm.R'))@S(-b.hands,b.hands,sk.j['LowerArm.R'].size/30)
        mount=mount@S(1.13,1.13,1)@R('Z',98)
        return q.pose.move('LowerArm.R')@mount@V((j*3.11,-11.7,-7.49))
    def switch(self):
        def lock(i,q,t):
            return upward((0,-1,.06),X,self.socket(q))@R('Z',370*t),q.event
        p=self.body('射线定位','switch beam',lock)
        for j in range(3):
            arcstroke(p,16,j*120,j*120+94,'ray',.83,2.)
            arcstroke(p,19.33,j*120+12,j*120+54,'remedy',.54,1.3)
            for u in range(9):
                with p.local(R('Z',j*120+u*7)):
                    p.box((14,0,2.1),(4.1 if u==4 else 1.9,.53,.61),'remedy',.09)
    def beam(self):
        # The two apertures sit on opposite edges of the right gauntlet.
        # Keep each ray independent all the way to the tip.
        for j in (-1,1):
            def blast(i,q,t,j=j):
                a=self.socket(q,j)
                d=V((.042-.0041*j,-1,-.11-.0102*j))
                k=lift(t,.32,.405,.716,.829)
                return upward(d,X,a)@R('Z',661*t*j), (k,k,k*(.976+.024*cos(t*tau*9)))
            p=self.body('死亡射线 '+str(j),'beam',blast)
            p.orb((0,0,.51),(3.76,3.76,5.31),'ray',24,12)
            p.tube(O,(0,0,308),1.36,'remedy',16,end=.75)
            p.tube(O,(0,0,309),2.46,'halo',16,end=1.42)
            for w in range(2):
                with p.local(R('Z',180*w)):
                    p.path([((3.1+.023*i)*cos(.189*i),(3.1+.023*i)*sin(.189*i),3+i*3.76)
                            for i in range(81)],.448,'ray',6)
                    for k in range(6):
                        z=23+45*k+12*w
                        r=5.14+1.68*sin(k*1.71)
                        p.path([(r,0,z),(r,1,z+8),(r,2,z+31)],[.06,.35,.04],'jade',6)
            def ignition(i,q,t,j=j):
                return T(self.socket(q,j)),q.event
            p=self.body('输出管 '+str(j),'beam switch',ignition)
            p.orb(O,(2.61,2.61,2.61),'ray',12,6)
            p.orb((0,-1,0),(1.9,1.9,1.9),'pure',10,6)

    def create(self,models):
        self.models=models
        self.sweep()
        self.barrier()
        if self.book.kind not in ('matron','eclipse'):self.serum()
        for key in self.book.role.moves:
            if key=='shell':continue
            if key=='ward':self.barrier('ward')
            else:getattr(self,key)()

def syndrome(book,samples,group,models):
    sheet=Field(book,samples)
    sheet.create(models)
    return sheet.build(group)

