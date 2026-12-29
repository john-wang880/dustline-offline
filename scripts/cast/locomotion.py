"""Rooted locomotion, crouch, evasion and combat for the independent cast.

All paths are in centimetre-like scene coordinates. Gait timing uses a footfall
phase, a linear contact interval and an asymmetric toe-lift/heel-strike path.
The origin stays at the centre so engines can supply their own ground velocity.
"""
from .perform import *
from .strain import SCENES

def path(t,table):
    if t<=table[0][0]:return list(table[0][1:])
    if t>=table[-1][0]:return list(table[-1][1:])
    for a,b in zip(table,table[1:]):
        if a[0]<=t<=b[0]:return [mix(x,y,ease((t-a[0])/(b[0]-a[0]))) for x,y in zip(a[1:],b[1:])]

def stride(t,s,fast):
    # L then R. Heel makes contact at phase zero. The planted leg travels back
    # linearly in local space as the game advances the root by the stride speed.
    u=(t+(0 if s>0 else .5))%1
    contact=.335 if fast else .598
    rear=35.1 if fast else 29.91
    front=24.84 if fast else 28.2
    toe=37 if fast else 26
    if u<=contact:
        f=u/contact
        y=mix(-front,rear,f)
        pitch=track(f,[(0,-11),(.19,0),(.73,0),(1,toe)])
        z=lift_angle(pitch)
        curl=min(0,-pitch*.98)
    else:
        f=(u-contact)/(1-contact)
        back=15.9 if fast else 3.74
        y,z,pitch=path(f,[
           (0,rear,lift_angle(toe),toe),(.19,rear+back,35.6 if fast else 13.06,64 if fast else 43),
           (.31,rear+back*.81,40.84 if fast else 15.11,69 if fast else 46),
           (.6,0.,21.91 if fast else 9.64,44 if fast else 19),
           (.82,-front-3.6,9.76 if fast else 3.54,7 if fast else -6),
           (1,-front,lift_angle(-11),-11)])
        curl=-toe*max(0,1-f*5)
        z=max(z,lift_angle(pitch))
    return y,z,pitch,curl

def lift_angle(angle):
    a=radians(angle)
    return max(0,15.02*sin(a)-7.98*(1-cos(a)) if angle>=0 else
               -6.36*sin(a)-8.11*(1-cos(a)))

def pulse2(t,a,b,c):
    return lift(t,a,b,b,c)

class Solo:
    """Segments use matching entry/exit poses and independent loop end points."""
    def __init__(self,sk,role):
        self.sk=sk;self.b=b=sk.b;self.role=role;self.uid=role.uid
        self.mon=b.creature
        self.arm_unit=(b.elbow+b.forearm)/59.15
        self.kind=role.kind if self.mon else role.frame
        self.brute=self.kind in ('eclipse','matron','iron','choir')
        self.lithe=self.kind in ('silk','orchid','wind','slim')
        self.wt=1.14 if self.brute else 1.04 if self.kind in ('broad','robot') else .94 if self.lithe else 1.
        self.h=b.hip/94.
        self.reach=self.arm_unit
        self.kit=b.bulk
        self.mounts=[]
        self.takes=[];self.tt=1
        self.add('idle','待机',3.,False)
        self.add('ready','警戒',.84)
        self.add('guard','戒备呼吸',1.84,False)
        self.add('step','迈步',.49)
        self.add('walk','行走',1.05)
        self.add('accelerate','起跑',.61)
        self.add('run','奔跑',.76)
        self.add('brake','收步',.54)
        self.add('crouch','下蹲',.58)
        self.add('low','低姿警戒',1.55,False)
        self.add('rise','站起',.58)
        self.add('jump','跳跃落地',1.64,False)
        self.add('dodge','侧闪',1.18)
        self.add('hit','受击',1.04)
        self.add('light','爪击' if self.mon else '直拳',1.1 if self.mon else .91)
        self.add('heavy','双爪重击' if self.mon else '摆拳与肘击',
                 1.296 if self.kind=='orchid' else 1.43)
        if self.mon:
            for k in role.moves:
                self.add(k,SCENES[k],{
                  'evolve':2.13,'beam':2.24,'switch':1.01,'whirl':1.62,
                  'fade':2.28,'gate':2.34,'block':1.77,'howl':1.83
                }.get(k,1.7),False)
            if 'shell' not in role.moves:self.add('shell',SCENES['shell'],1.74,False)
            if self.kind not in ('matron','eclipse'):
                self.add('serum',SCENES['serum'],1.52,False)
        else:
            self.add('signal','招手示意',1.69)
            self.add('point','指向',1.73)
        self.add('down','失衡跪地',1.31)
        self.add('recover','撑地起身',1.41)
        self.add('release','解除警戒',.87)
    def add(self,key,title,seconds,weighted=True):
        ticks=max(8,round(seconds*(self.wt if weighted else 1)*24))
        if key in ('run','walk') and ticks%2:ticks+=1
        self.takes.append(Take(key,title,self.tt,self.tt+ticks,ticks/24))
        self.tt+=ticks+1
    end=Routine.end
    at=Routine.at
    location=Routine.location
    def footwork(self,a,s,fixed,r,roll,out,toe):
        return fixed,(r,roll,out),toe
    def bend(self,a,s,shoulder,pole):
        return pole
    def stance(self,a,s,q):
        return q
    def gesture(self,a,s,q):
        return q
    def biome(self,key,t):
        high=1 if self.mon else 0
        resting=key in ('idle','ready','release')
        intensity=0 if key=='idle' else ease(t) if key=='ready' else 1-ease(t) if key=='release' else 1
        breath=sin(t*tau) if key in ('idle','guard','low') else 0
        glance=(1-cos(t*tau))*.5 if key in ('idle','guard','low') else 0
        walk=run=phase=0
        if key=='step':walk=ease(t)
        if key=='walk':walk=1;phase=t
        if key=='accelerate':walk=1-ease(t);run=ease(t)
        if key=='run':run=1;phase=t
        if key=='brake':run=1-ease(t)
        gait=walk+run
        low=1 if key=='low' else ease(t) if key=='crouch' else 1-ease(t) if key=='rise' else 0.
        # Scalar drivers go to spine, feet, secondary organs, wrist lines and effects.
        flex=power=force=wind=clap=step=brace=hop=compress=air=0.
        fall=ease(t) if key=='down' else ease(1-t) if key=='recover' else 0.
        fx=release=pose=lead=tilt=angle=lean=look=lateral=fore=drop=pitch=0.
        swing=-cos(phase*tau)
        bob=cos((phase-.105)*tau*2)
        effort=0
        if self.kind=='wind':
            lean+=10.77*intensity*(1-gait*.51)
            pitch-=2.81*intensity
            drop+=5.17*intensity
        if key=='jump':
            crouch=track(t,[(0,0),(.19,1),(.328,0),(.688,0),(.804,1),(1,0)])
            air=lift(t,.216,.446,.565,.79)
            apex=clamp((t-.309)/.384)
            # A ballistic arc with a fifteen-frame flight phase.
            hop=4*apex*(1-apex)*44.75
            compress+=15.6*crouch+5.24*air
            drop+=20.6*crouch+5.9*air;lean+=16.31*crouch-3.43*air
            pitch-=7.81*air;fore-=5.37*crouch
            effort=air
        if key=='dodge':
            step=lift(t,.076,.354,.6,.937)
            lean=14.7*step
            lateral=29.4*step
            drop=14*step+5.9*sin(2*pi*t)**2
            pitch=3.23*step
            tilt=27.46*strike(t,0,.29,.6)-18.52*strike(t,.37,.68,1)
            angle=-22.1*step;look=-14.41*step
        if key=='hit':
            force=strike(t,.021,.284,.78)
            brace=strike(t,.26,.68,1)
            lean=-22.7*force+12.38*brace
            drop=9.82*force+8.11*brace
            pitch=-15.92*strike(t,.13,.28,.69)+7.*brace
            tilt=-8.4*force
            fore=-11.7*force
            angle=22.72*force-3.33*brace
            look=-12.38*force
        if key=='light':
            wind=strike(t,0,.225,.49)
            power=lift(t,.223,.521,.56,.97)
            pose=lift(t,.09,.25,.39,.71)
            lean=10.2*power-5.21*wind
            fore=9.33*power-4.01*wind
            drop=3.71*wind+5.07*power
            tilt=3.94*power-6.34*wind
            angle=42.*power-17.9*wind
            pitch=-4.2*power
            effort=power
        if key=='heavy':
            wind=strike(t,0,.239,.47)
            power=lift(t,.21,.49,.56,.81)
            clap=lift(t,.46,.687,.742,1.)
            pose=lift(t,.04,.235,.33,.55)
            lean=-11.5*wind+21.91*power+14.17*clap
            drop=4.6*wind+12.33*power+9.67*clap
            fore=-4.21*wind+12.11*power+6.7*clap
            tilt=-11.7*wind+12.1*power-7.2*clap
            pitch=-3.13*wind-7.6*power
            angle=-18.41*wind+47.16*power-22.33*clap
            effort=max(power,wind,clap)

        if key in ('signal','point'):
            pose=lift(t,0,.36,.7,1.)
            angle=-16*pose if key=='point' else -8.32*pose
            look=26.45*pose if key=='point' else -5.24*pose
            lean=6.2*pose if key=='point' else 0
        if key in SCENES:
            wind=strike(t,.01,.22,.43)
            power=lift(t,.234,.415,.707,.972)
            pose=lift(t,.04,.276,.715,1)
            release=strike(t,.32,.44,.62)
            fx=lift(t,.27,.397,.729,.927)
            effort=power*.74
            drop=8.3*wind+4.01*power
            pitch=-5.72*power+6.4*wind
            lean=8.73*wind-7.18*power
            if key=='whirl':
                fore=13.94*power
                lean=12*wind+19.73*power
                angle=29.61*sin(tau*2*t)*power
                drop=9.17*pose+4*power*cos(tau*4*t+.69)
            elif key=='howl':
                pitch=-16.92*power+12.17*wind
                lean=-14.1*power+21.74*wind
                drop=16.2*wind+4.21*pose
                tilt=3*power*sin(t*tau*4)
            elif key=='snare':
                lean=-8.61*wind+17.1*power;fore=9.2*power-4*wind
                pitch=5.11*wind+5.11*release-4.11*power
            elif key=='block':
                drop=15.66*pose;lean=10*power;angle=-8.82*power
            elif key in ('beam','switch'):
                lean=-9.89*wind-5.9*power
                angle=15.88*pose
                pitch=3.48*release-3.11*wind
                fore=-6.2*release
                drop=7.37*wind+4.21*pose
                tilt=1.66*power*cos(tau*4*t)
            elif key in ('evolve','ward','shell'):
                pitch=-14.87*power+12*wind
                drop=17.1*wind+3.98*power
                lean=19*wind-17.68*power
            elif key in ('fade','gate'):
                angle=30.26*wind-14.6*power
                pitch=7.32*wind-7.35*power
                tilt=-7.6*wind+5.74*power
                lean=9.81*pose
                drop=7.61*wind+9.49*power
                fore=6.14*power
        if fall:
            lean+=54.7*fall+9.16*strike(fall,.32,.67,.94)
            tilt+=-12.44*fall
            fore+=-10.77*fall
            angle+=-13.92*fall
            drop+=42.67*fall
            pitch+=23.22*fall
        lean+=mix(3.7+high*3.68,9.3+high*5.81,intensity)+breath*.82
        lean+=-3.53*walk+10.16*run+14.38*low
        tilt+=-1.73*intensity+gait*3.4*sin(phase*tau)
        pitch+=2.89-2*intensity+glance*3.46+3.04*low
        look+=(-12*glance if resting else 6.7*glance)
        angle+=mix(-3.27,-16.09 if not self.mon else -10.31,intensity)*(1-gait)
        angle+=swing*(13.44*walk+22.4*run)
        lateral+=sin((phase-.037)*tau)*(3.56*walk+3*run)
        fore+=2.4*intensity-3.2-9.4*low+run*4.15
        drop+=mix(2.84+high*1.04,7.22+high*2.79,intensity)+breath*.59+23.5*low
        drop+=walk*(.76+bob*1.74)+run*(.51+4.91*bob)
        return locals()
    def perform(self,key,t,ticks,f):
        a=self.biome(key,t)
        sk=self.sk;b=sk.b
        g=a['gait'];high=a['high']
        tilt=a['tilt'];lean=a['lean'];yaw=a['angle'];look=a['look'];pitch=a['pitch'];fall=a['fall']
        dip=a['drop'];shift=a['lateral'];fore=a['fore'];hop=a['hop']
        pose=Pose(sk)
        # Maximum planted reach is set by hip translation before IK. This
        # avoids ankle skating when shifting into a wide step or leaning forward.
        feet={}
        for s,k in SIDES:
            width=(7.8+high*1.94+a['intensity']*2.49+2.66*a['low'])*self.h
            stagger=5.1+a['intensity']*(10.57 if not high else 7.76)
            fixed=V((s*(b.hips+width),-s*stagger*self.h,8.7*b.legs))
            offset=V((0,0,0))
            r=0;toe=0;roll=0;out=s*(11.45+7.1*(s<0))*(1-g)
            if g:
                w=0
                target=O.copy()
                for fast,amount in ((False,a['walk']),(True,a['run'])):
                    if not amount:continue
                    y,z,angle,curl=stride(a['phase'],s,fast)
                    target+=V((s*(b.hips*.76+1.04),y*self.h,z*b.legs+8.7*b.legs))*amount
                    r+=angle*amount;toe+=curl*amount
                fixed=fixed*(1-g)+target
                if key in ('step','brake'):fixed.z+=sin(t*pi)*5.31*b.legs
            if key=='jump':
                fixed.y+=a['air']*(-18.31 if s>0 else 35.84)*self.h
                fixed.z+=(hop+a['air']*(16.94 if s>0 else 10.55))*self.h
                r=(6.58 if s>0 else 32.91)*a['air']
                toe=-7*a['air']
            if key=='dodge':
                amp=lift(t,.026,.293,.56,.924) if s>0 else lift(t,.26,.54,.71,.986)
                fixed.x+=amp*(26.41 if s>0 else 17.76)*self.h
                fixed.z+=(strike(t,.026,.174,.293)+strike(t,.56,.746,.924) if s>0 else
                        strike(t,.26,.41,.54)+strike(t,.71,.84,.986))*8.7*b.legs
            if fall:
                # Rear boot pivots up onto the toe as the back knee descends.
                if s<0:
                    r=65.2*fall
                    fixed.y+=41.6*fall*self.h
                    fixed.z+=lift_angle(r)*b.legs
                    toe=-62*fall
                else:fixed.y-=2.8*self.h*fall
            feet[s]=self.footwork(a,s,fixed,r,roll,out,toe)
        p=V((shift,-fore,-dip+hop))*self.h
        twist=yaw*(.38-.95*g)
        hip=(lean*.23,tilt*.32,twist)
        pose.turn('Hips',hip,p)
        for s,k in SIDES:
            loc=feet[s][0];u='UpperLeg'+k;l='LowerLeg'+k
            end=pose.start(u)
            d=end-loc
            limit=sk.j[u].size+sk.j[l].size-.42
            z=sqrt(max(0,limit**2-d.x**2-d.y**2))
            if d.z>z:
                p.z-=d.z-z;pose.turn('Hips',hip,p)
        pose.turn('Spine',(lean*.33,tilt*.22,(yaw-twist)*.43))
        pose.turn('Chest',(lean*.34,tilt*.32,(yaw-twist)*.37))
        pose.turn('UpperChest',(lean*.1,tilt*.14,(yaw-twist)*.2))
        pose.turn('Neck',(-lean*.41+pitch*.31,-tilt*.22,(look-yaw)*.39))
        pose.turn('Head',(-lean*.42+pitch*.69,-tilt*.19,(look-yaw)*.61))
        for s,k in SIDES:
            fixed,angles,toe=feet[s]
            u=pose.start('UpperLeg'+k)
            pole=u+V((s*(14+15*a['low']+21*fall),-73,-32))*self.h
            pose.leg(s,fixed,pole,angles)
            pose.turn('Toes'+k,(toe,0,0))
            self.arm(pose,a,s,k)
        if self.mon:self.extra(pose,a)
        if key=='gate':
            # Demonstrate the phase displacement, then walk the stage origin back
            # to zero while the entrance closes. Game-space distance is data-driven.
            offset=V((82*self.h,0,0))*lift(t,.354,.526,.651,.991)
            for name in list(pose.delta):pose.delta[name]=T(offset)@pose.delta[name]
            pose.root(offset)
        q=Sample(pose,mode=key,event=a['fx'])
        q.phase=t
        return q

    def arm(self,p,a,s,k):
        # wrist target (out, forward, vertical), elevation, roll, sweep and curl.
        key=a['key'];t=a['t'];g=a['gait'];swing=a['swing'];low=a['low']
        attack=a['power'];wind=a['wind'];base=a['pose'];brake=a['brace'];fall=a['fall']
        beta=a['intensity'];breath=a['breath']
        q=[10.61+4.6*self.mon,6.14+1.91*s+3.01*breath,-55.14+self.mon*1.24,
           13.32+breath*4.,6.,3.,.397]
        front=s>0
        def tween(amount,*dest):
            if not amount:return
            for j,v in enumerate(dest):q[j]=mix(q[j],v,clamp(amount))
        if self.mon:
            tween(beta,17.84+2.87*s,31.21+5.25*s+breath*1.3,-29.33+s*5.47+breath*1.31,
                 43.42+s*7.,-11,5,.316+.055*breath)
        else:
            tween(beta,-4.24+3.7*s,31.86+s*6.81+breath*.74,-1.63-4.53*s+1.2*breath,
                 137.11-7*s,13.,17.1,.81+.03*breath)
        if self.kind=='matron':
            tween(beta,18.31+s*5.16,32.11+5.31*s,-12.4-8.27*s,92.04-8.11*s,4.,5.,.72)
        if self.kind=='vine':
            tween(beta,17.3,33.61+6.41*s,-19+9.71*s,64.33-4.19*s,0,12,.27)
        if self.kind in ('silk','orchid'):
            tween(beta,12.11+5.1*s,28.06+7.44*s,-13.21-8.46*s,94.16-23.37*s,-17,12,.24)
        q=self.stance(a,s,q)
        tween(low,10.87 if self.mon else 1.04,39.4+2.93*s,-14.21-s*7+breath,
             61.14 if self.mon else 102,11,7.,.32 if self.mon else .62)
        if g:
            w=s*swing
            walk=a['walk'];run=a['run']
            delta=(sin(a['phase']*tau)*s)
            w2=w*.97-delta*.18
            z=-50.78+6.56*w2+4.56*w2**2
            q1=[7.11,4.6+27.91*w2,z,15.5+31.29*w2,4.,7.,.378]
            q2=[7.74+2.51*w2,15.68+29.41*w2,-26.77+24.74*w2+9.63*w2**2,
                83.91+w2*53.63,11.,14.67,.74]
            if self.mon:
                q1=[16.67,8.73+28.43*w2,z+4.06,23+39.17*w2,4,2.,.33]
                q2=[18.77,9.06+38.2*w2,-28.41+16.48*w2+6.27*w2*w2,
                     39.13+42.71*w2,-7.,4.,.38]
            tween(g,*[mix(x,y,run/g) for x,y in zip(q1,q2)])
        if key=='jump':
            crouch=a['crouch']
            tween(crouch,11.77,15.49,-23.61,49,12,0,.37)
            tween(a['air'],15.03,27.02-6*s,3.24-12*s,98-28*s,-11,7,.33)
        if key=='dodge':
            tween(a['step'],18+16.11*s,26.7,-20.56-18.7*s,61-47*s,18,12,.54)
        if key=='hit':
            tween(a['force'],21.77,14.15,-14.74,78.81,-11,-6,.28)
            tween(brake,4.17,23.73,-19.86+6*s,78,10,18,.39)
        if key in ('light','heavy'):
            heavy=key=='heavy';hook=a['clap']
            if not front:
                if self.mon:
                    tween(wind,33.31,7.14,1.62 if not heavy else 12.61,67,-43,-26,.21)
                    tween(attack,12.61 if not heavy else 16.61,53.11,3.6 if not heavy else -4.71,
                           93.27,-39,16,.31)
                    tween(hook,-10.16,31.33,-32.,52.7+8.2*s,-23,32,.41)
                else:
                    tween(wind,17.67 if heavy else 3.44,18.37,-3.08,137,-6,12,.97)
                    tween(attack,22.11 if heavy else 20.11,53.16 if not heavy else 38.26,
                          6.91 if not heavy else 9.37,94.67,-63,30.,.98)
                    tween(hook,-9.31,24.32,0.34,126.33,0,44.11,.83)
            else:
                tween(wind,5.66,28.71,9.12 if not self.mon else -6.3,123.,-2.,7.,.38 if self.mon else .97)
                tween(attack,18.4 if self.mon else 7.21,13.24 if self.mon else 21.91,
                       -17.11 if self.mon else 1.21,91 if self.mon else 118.,12,5,.42 if self.mon else .93)
                if self.mon:tween(hook,13.61,49.44,-6.87,88.,-32,18.4,.35)
                else:tween(hook,-6.37,32.94,8.72,112.,-32,44.,.89)
        if key=='signal':
            if not front:tween(base,24.31+15*sin(t*tau*2.4),18.4,31.06,168.,45.,9.04,.08)
        if key=='point':
            if front:tween(base,18.6,50.37,3.22,83.72,-54.,-18.39,.92)
        if key in SCENES:
            if key=='whirl':
                c=-s*cos(t*tau*2)
                tween(base,15.84,11.46+c*34.41,-24.88+14*c,38.+48*c,-17,-6,.29)
            elif key=='howl':
                tween(wind,-9.31,24.17,-27.19,54,0,38,.61)
                tween(attack,40.61,-9.11,-22.6,6.24,-41,-21,.26)
            elif key=='block':
                tween(base,-5.81,32.47,8.83,132,31.,12,.78)
                tween(attack,-10.12,41.73,6.94,158,56,31,.74)
            elif key=='snare':
                tween(wind,-6.3,25.94,2.16,136,-43.,23,.21)
                tween(attack,26.61,13.33,-24.71,37,23,-4,.36)
            elif key in ('beam','switch'):
                tween(wind,-9.43,29.07,-8.57,103,-13,37,.24)
                if front:
                    tween(attack,12.16,21.72,-23.47,39.04,-26.,14.04,.36)
                else:
                    tween(attack,12.37,55.91 if key=='beam' else 47.32,4.71,67.7,-22.,11.33,.36)
            elif key in ('evolve','ward','shell','serum'):
                tween(wind,-16.14,30.51,-9.67,111.,13,47,.54)
                if key=='serum':tween(attack,-8.31,33.61,-6.87+s*5.48,113.67,0,32,.36)
                else:tween(attack,45.51,7.24,17.83 if key=='evolve' else -8.13,
                       130.87 if key=='evolve' else 84.14,17.,-41,.14)
            elif key in ('fade','gate'):
                tween(wind,-8.81,30.71,-12.6+8.02*s,96.47+16*s,31,24,.31)
                tween(attack,15+18*s,34.41,-6-18*s,99.43-33*s,9.,3.,.18)
        out,forward_y,up,theta,twist,angle,curl=self.gesture(a,s,q)
        wrist=p.start('UpperArm'+k)+V((s*out,-forward_y,up))*self.reach
        if fall:
            anchor=V((s*30,-42.63+s*8.62,13.64 if not self.mon else 19.54))*self.h
            if front:anchor+=V((6.,-17.,5.41) if self.mon else (3.,17.,21.4))*self.h
            elif not self.mon:anchor+=V((-1.,-16.,6.4))*self.h
            wrist=wrist.lerp(anchor,fall)
            theta=mix(theta,74.22 if not front else 48,fall)
            twist=mix(twist,-67.42,fall)
            angle=mix(angle,5.4,fall)
            curl=mix(curl,.23,fall)
        # Preserve the dorsal frame by moving on an orthogonal arc. The elbow
        # pole follows the rib cage, even near the extended punch.
        direction=R('Z',-s*angle)@R('X',-theta)@R('Z',s*twist)
        shoulder=p.start('UpperArm'+k)
        distance=wrist-shoulder
        pole=shoulder+V((s*(39.33+13.8*a['low']+11.3*fall),
                     24.33+20*g,-44.7+11*g))*self.reach
        pole=self.bend(a,s,shoulder,pole)
        p.hand(s,wrist,direction@(-Y),direction@(-Z),pole,.16)
        index=mix(curl,.022,base) if key=='point' and front else None
        p.fingers(s,curl,index,.51 if self.kind=='matron' else .16 if self.mon else .19+.69*curl,
                  7.9-curl*5 if self.mon else (1-curl)*4.71)
    def extra(self,p,a):
        key=a['key'];t=a['t'];breath=a['breath'];g=a['gait'];wave=sin(a['phase']*tau)
        stress=a['effort'];breathing=1-cos(t*tau) if key in ('idle','guard','low') else 0
        flex=a['wind']-a['power'];fall=a['fall']
        flare=0
        if key in ('beam','gate','evolve','howl','whirl','shell','ward'):flare=a['power']
        gape=9.14+a['intensity']*3.6+breath*4.48+stress*13
        if key in ('howl','snare'):gape+=a['power']*17.77
        if self.kind in ('silk','orchid'):gape=.36+.44*stress+.19*breath
        if self.kind in ('iron','matron','eclipse'):gape=1.27+2.22*stress+.74*breath
        p.turn('Jaw',(gape,0,0))
        p.turn('Crown',(.86*breath+1.33*stress+1.27*wave*g,0,-.67*stress))
        for s,k in SIDES:
            p.turn('Mantle'+k,(-stress*9.1-2.6*breath,s*(4.28*stress+1.1*breath+wave*7*g),s*flex*8))
            p.turn('Drape'+k,(-9.2*flare+3.91*wave*g,(s*(4.32*breath+9*stress)+g*7.3*wave+fall*4.5),
                            -s*(14.7*flare+5.1*breath+4.43*stress)))
        for j in range(4):
            tail=sin(a['phase']*tau-.63*j)*g
            roll=sin(t*tau-.63*j)+sin(.63*j)
            p.turn('Strap'+str(j+1),(5.44*g*wave+2.1*breath+4.67*stress+7.6*fall,0,
                 6.61*tail+4.67*roll*(1-g)+3.87*flex+sin(.9*j)*2.8))
