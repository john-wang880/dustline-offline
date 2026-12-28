"""Pose generator for the actor clips. Samples are authored in local rig space."""
from .binding import *

def track(t,points):
    if t<=points[0][0]:return points[0][1]
    if t>=points[-1][0]:return points[-1][1]
    for (ta,a),(tb,b) in zip(points,points[1:]):
        if ta<=t<=tb:return mix(a,b,ease((t-ta)/(tb-ta)))
    raise ValueError(t)
def lift(t,a,b,c,d):
    return track(t,[(a,0),(b,1),(c,1),(d,0)])
def strike(t,a,b,c):
    return track(t,[(a,0),(b,1),(c,0)])
def vec(t,points):
    return track(t,[(a,V(b)) for a,b in points])
def mf(a,b,t):
    return T(a.translation.lerp(b.translation,t))@a.to_quaternion().slerp(b.to_quaternion(),t).to_matrix().to_4x4()
def affine(m,v):return m.to_3x3()@V(v)
def about(point,angles):return T(point)@rot(angles)@T(-V(point))
def shift(m,vec):return T(vec)@m
def foot(sk,s,step=0):return V((s*(sk.b.hips+8.59),-s*step,8.7*sk.b.legs))
def torso(sk,breath=0,turn=-20,lean=9,dip=6,drive=0,tilt=0,look=0,shiftx=0,pitch=0,spread=16):
    p=Pose(sk)
    # Body counter-rotation keeps the face toward the action.
    p.turn('Hips',(lean*.33,tilt*.22,turn*.48),(shiftx,3.31-drive,-dip+breath*.27))
    p.turn('Spine',(lean*.36+breath*.37,tilt*.34,turn*.24))
    p.turn('Chest',(lean*.28,tilt*.29,turn*.21))
    p.turn('UpperChest',(lean*.03,tilt*.15,turn*.07))
    p.turn('Neck',(-lean*.48+pitch*.33,-tilt*.12,(look-turn)*.39))
    p.turn('Head',(-lean*.36+pitch*.67,-tilt*.17,(look-turn)*.61))
    for s,k in SIDES:
        t=foot(sk,s,spread)
        p.leg(s,t,V((s*34,-56,51)),(0,0,s*(12 if s>0 else 25)))
    return p
def stand(sk,t):
    wave=sin(t*tau);turn=cos(t*tau)
    p=torso(sk,wave,-7+turn*2,3.86,4.5,-.21*wave,1.86,-8.36+turn*1.6,1.61,2+turn,9.1)
    for s,k in SIDES:
        p.orient('UpperArm'+k,rot((9+wave*2+s*1.3,3.1*s,-4.35*s)))
        p.turn('LowerArm'+k,(-26.31-s*3.7+turn*1.27,s*4.13,s*5.72))
        p.turn('Hand'+k,(4.7,-2.41*s,0))
        p.fingers(s,.47+sin(t*tau+s)*.025,.29,.39,1.28)
    return p
class Contact:
    """The hand frame can rotate about a palm contact with a prop or its feed."""
    def __init__(self,s,loc,x,y,dims,roll=0,curl=.9,index=None,thumb=.81,spread=0,outside=None):
        f=forward(y,x,loc)@R('Y',roll)
        self.s=s;self.curl=curl;self.index=index;self.thumb=thumb;self.spread=spread
        self.frame=f@T((-.07,-7.46,s*3.45) if dims is None else dims)
        self.pole=V((s*39.13,-3.01,102.3)) if outside is None else V(outside)
    def __add__(self,delta):
        self.frame=T(delta)@self.frame
        return self
    def blend(self,b,t):
        if t<=1e-6:return self
        if t>=1-1e-6:return b
        assert self.s==b.s
        self.frame=mf(self.frame,b.frame,t)
        self.pole=self.pole.lerp(b.pole,t)
        self.curl=mix(self.curl,b.curl,t);self.thumb=mix(self.thumb,b.thumb,t)
        self.spread=mix(self.spread,b.spread,t)
        a=V(self.index) if self.index is not None else V((61.5,78,53))*self.curl
        end=V(b.index) if b.index is not None else V((61.5,78,53))*b.curl
        self.index=tuple(a.lerp(end,t))
        return self
    def command(self,p):
        s=self.s
        p.hand(s,self.frame.translation,affine(self.frame,X),affine(self.frame,Y),self.pole)
        p.fingers(s,self.curl,self.index,self.thumb,self.spread)
    def reach(self,p):
        k='.R' if self.s<0 else '.L'
        a=p.start('UpperArm'+k)
        b=self.frame.translation
        maxd=p.s.j['UpperArm'+k].size+p.s.j['LowerArm'+k].size-.11
        return a+(b-a).normalized()*maxd-b if (b-a).length>maxd else O.copy()
def seated(p,contacts):
    """Project shared hand contacts onto the intersection of both reach spheres."""
    delta=O.copy()
    for _ in range(5):
        step=0
        for c in contacts:
            d=c.reach(p)
            if d.length>.0004:
                delta+=d
                for a in contacts:a+d
                step+=d.length
        if step<.0004:break
    return delta
def closed(m,a,b,p,idx=0,curl=.95):
    s=m.side;scale=p.s.b.hands
    if m.kind in ('rifle','pistol','stick','saw','pull'):
        slope={'rotary':0,'lever':39,'m3':42,'scout':44,'mauser':20,'p90':31,'saw':4,
               'compound':8,'sling':0,'tonfa':0,'kac':6}.get(m.shape,14.85)
        x=R('Y',slope).to_3x3()@Z
        y=R('Y',slope).to_3x3()@X
        trigger=m.kind in ('rifle','pistol')
        angles=(5+idx*13,22+idx*15,13+idx*31) if trigger else None
        if m.kind=='saw':
            x=X;y=-Z
        return Contact(s,a.translation,affine(a,x),affine(a,y),
            V((.19,-7.26,s*3.56))*scale,curl=curl,index=angles,thumb=.88,
            outside=(s*(41 if m.kind!='pull' else 27),-1.2,101.6))
    if m.kind=='blade':
        return Contact(s,a.translation,affine(a,X),affine(a,-Z),
            V((0,-7.06,s*3.68))*scale,curl=.933,index=(62,72,52),thumb=.93,
            outside=(s*39.2,2.24,104))
    if m.kind=='fist':
        return Contact(s,a.translation,affine(a,Z),affine(a,X),
            V((0,-7.23,s*2.29))*scale,curl=1.165,thumb=1.01,
            outside=(s*39.21,-2,103))
    if m.kind=='toss':
        return Contact(s,a.translation,affine(a,Z),affine(a,X),
            V((0,-6.74,s*6.83))*scale,curl=.486,index=(23.6,32.5,27),thumb=.57,spread=3.24,
            outside=(s*46,1.44,114))
    raise KeyError(m.kind)
def cradle(m,a,p):
    scale=p.s.b.hands
    c=a@(m.support if m.kind!="rifle" or m.rear<31.5 or m.shape in SUPPORT else m.support-X*2.16)
    if m.kind=='pistol':
        return Contact(1,a@V((.67,.63,-1.87)),affine(a,Z+.22*X),affine(a,X-.22*Z),
            V((-.31,-6.71,4.45))*scale,curl=.78,index=(45,65,44),thumb=.53,outside=(27,-19,101))
    if m.shape in ('rotary','kac'):
        return Contact(1,c,affine(a,-X),affine(a,-Y-.24*Z),V((0,-7.02,4.01))*scale,
                     curl=.95,thumb=.89,outside=(32,-19,116))
    if m.shape in ('mk','rage','pod','cannon','saw'):
        return Contact(1,c,affine(a,Z),affine(a,X),V((.42,-7.04,3.91))*scale,curl=.9,
                  thumb=.81,outside=(26,-12,105))
    if m.kind=='pull':
        return Contact(-1,c,affine(a,Z),affine(a,X),V((0,-8.28,-3.32))*scale,
                  curl=.64,index=(42,91,59),thumb=.82,outside=(-39,21.14,135))
    return Contact(1,c,affine(a,X),affine(a,-Y+.13*X-.08*Z),V((-.38,-7.84,5.14))*scale,
              roll=-5,curl=.801,index=(45,57,42),thumb=.76,outside=(22.63,-17,98))
def free(s,loc,angles=(0,0,0),curl=.32,thumb=.34,spread=3):
    f=rot(angles)
    return Contact(s,V(loc),affine(f,Z),affine(f,-Y),(0,0,0),curl=curl,thumb=thumb,spread=spread)
def latch(m,a,feed,p,curl=.76):
    s=1
    c=a@(feed@m.center)
    if m.shape in ('m500','python','peacemaker','revolver','p90','snow','cross'):
        return Contact(s,c,affine(a,-X),affine(a,-Y),(.26,-7.39,6.71),curl=.49,thumb=.56,
                       outside=(35,-17,100))
    return Contact(s,c,affine(a,Z+.18*X),affine(a,X-Y*.31),(-1.63,-5.94,4.3),curl=curl,
                   index=(42,61,47),thumb=.8,outside=(29.17,-15.6,98))
@dataclass
class Sample:
    pose:Pose
    transforms:dict=field(default_factory=dict)
    scales:dict=field(default_factory=dict)
    flashes:dict=field(default_factory=dict)
    mode:str=''
    event:float=0.
    offsets:list=field(default_factory=list)
    def put(self,m,key,value):
        self.transforms[m.side,key]=value
    def get(self,m,key):return self.transforms.get((m.side,key),M.Identity(4))
    def focal(self,m):
        mat=self.get(m,'Weapon')
        return mat.translation

@dataclass
class Take:
    key:str
    title:str
    start:int
    end:int
    seconds:float
    @property
    def ticks(self):return self.end-self.start

class Routine:
    """Sequence a complete prop demonstration on one continuous 24-fps timeline."""
    def __init__(self,sk,mounts):
        self.sk=sk;self.mounts=mounts
        self.main=m=mounts[0];self.uid=m.uid
        self.pair=len(mounts)>1
        self.rule=r=RULES.get(self.uid,{})
        self.alt=r.get('右键','重击' if m.kind in ('blade','fist') else '无独立副动作')
        self.spell=r.get('F技能','')
        self.rate=float(r.get('每秒次数') or 2.5)
        self.grenade=m.kind=='toss'
        self.mechanic=m.mode
        self.takes=[]
        self.tt=1
        self.add('draw','切出',float(r.get('切换秒') or .68))
        self.add('aim','持握',.625)
        if self.grenade:
            self.add('throw','蓄势与投出',1.54)
            self.add('recover','收手',.61)
        elif m.kind in ('fist','blade','stick','saw'):
            self.add('slash','连击' if self.pair else '轻击',max(.63,min(1.32,(2.34 if self.pair else 1.26)/self.rate)))
            if m.shape=='sickles':self.add('link','组合与拆分',2.21)
            self.add('power',self.alt,1.32 if m.shape in ('sickles','saw') else 1.04)
        elif m.kind=='pull':
            self.add('pull','拉满与释放',1.51)
            self.add('nock','搭箭' if m.shape=='compound' else '补弹',float(r.get('换弹秒') or 1.36))
            if m.shape=='compound':self.add('tip','切换箭头',1.48)
        else:
            if self.alt=='按住预热':self.add('spin',self.alt,.83)
            if self.alt in ('切换瞄准倍率','开关瞄具','开镜蓄力','按住待击'):
                self.add('zoom',self.alt,1.14 if self.alt=='开镜蓄力' else .67)
            self.add('shoot','交替射击' if self.pair and m.shape!='viper' else '射击',max(.79,min(1.84,2.39/self.rate)))
            if self.alt in ('刺刀','枪托','能量刃','近战刀','下挂榴弹','狂热','暴怒模式','三连发切换','右手开火'):
                self.add('alt',self.alt,1.08)
            if self.spell:self.add('skill',self.spell,1.55)
            if (r.get('换弹秒') or (self.uid[0]=='E' and m.mag)) and m.mode!='连续弹池':
                self.add('reload',m.mode,float(r.get('换弹秒') or 2.17))
        self.add('rest','复位',.67)
    def add(self,key,title,seconds):
        start=self.tt;end=start+max(6,round(seconds*24))
        self.takes.append(Take(key,title,start,end,seconds));self.tt=end+1
    @property
    def end(self):return self.takes[-1].end
    def at(self,f):
        for sub in self.takes:
            if sub.start<=f<=sub.end:
                t=(f-sub.start)/sub.ticks
                return self.perform(sub.key,t,sub.ticks,f)
        raise IndexError(f)
    def location(self,key,fraction=.5):
        sub=next(s for s in self.takes if s.key==key)
        return sub.start+round(sub.ticks*fraction)
    def perform(self,key,t,ticks,f):
        if self.main.kind in ('blade','fist','saw','stick'):return self.melee(key,t,ticks,f)
        if self.main.kind=='toss':return self.throw(key,t,ticks,f)
        if self.main.kind=='pull':return self.drawbow(key,t,ticks,f)
        return self.rifle(key,t,ticks,f)
    def fire_pulse(self,key,t,ticks):
        pulse={-1:0.,1:0.};flash={-1:0.,1:0.};fired=0
        if key=='shoot' or (key=='alt' and self.alt in ('下挂榴弹','右手开火')):
            r=self.rate
            if self.rule.get('左键','') in ('单发','手动单发') and not self.pair:r=min(r,1.13)
            if key=='alt':r=1
            moment=t*ticks
            offset=round(ticks*(.17 if key=='shoot' else .49))
            interval=24/r
            limit=max(1.1,min(6.1,interval*.98))
            count=0
            while round(offset+interval*count)<ticks*.69:
                start=round(offset+interval*count)
                side=1 if self.pair and self.main.shape!='viper' and count%2 else -1
                if 0<=moment-start<max(4,limit):
                    u=moment-start
                    x=track(u,[(0,.71),(.9,1),(max(2.1,limit),.14),(max(3.76,limit+.94),0)])
                    pulse[side]=max(pulse[side],x)
                    flash[side]=max(flash[side],max(0,1-u*1.18))
                if moment>=start:fired+=1
                count+=1
        return pulse,flash,fired
    def reload_move(self,m,t):
        shape=m.shape
        moving=lift(t,0,.16,.82,1)
        # Empty and charged states are both staged below the camera between beats.
        outward=lift(t,.26,.42,.57,.71)
        easeout=lift(t,.31,.46,.51,.64)
        contact=lift(t,.053,.23,.737,.932)
        q,r=V((0,0,0)),V((0,0,0))
        vis=1.;grip=.814
        if m.mode=='逐发补入':
            count=int(self.rule['弹匣'])
            progress=clamp((t-.095)/.82)*count
            cycle=progress%1
            amt=sin(cycle*pi)**2 if progress<count else 0
            contact=lift(t,0,.1,.91,1)
            q=V((-1.43,6.19,-9.67))*amt+V((0,1.42,-1.31))*moving
            r=V((5,26,5))*amt
            vis=lift(cycle,.001,.24,.8,.994)*contact
            grip=.72
        elif shape in ('m500','python','peacemaker','revolver'):
            q=V((-.38,6,-2.3))*lift(t,.12,.31,.71,.86)
            r=V((360*ease((t-.34)/.31),0,0));grip=.51
        elif shape=='p90':
            q=V((.41,3.46,13.1))*outward+V((-4.72,16.12,2.1))*easeout
            r=V((3.4,6.43,18.77))*easeout
        elif shape=='sterling':
            q=V((-2.94,-12.12,-6.27))*outward+V((-11.37,-1.41,-8.13))*easeout
            r=V((17.21,5.28,2.45))*easeout
        elif shape=='cross':
            q=V((2.53,12.9,9.77))*outward
            r=V((3.86,-7.23,2.05))*outward
            vis=lift(t,.34,.41,1,1)
        elif shape=='flint' or shape=='snow':
            q=V((-7.2,11.33,9.76))*outward
            vis=lift(t,.19,.32,.64,.72)
        elif shape=='launcher':
            q=V((0,7.46,0))*outward
            r=V((120*ease((t-.34)/.31),0,0))
        else:
            direction=V((0,0,-1))
            if m.kind=='pistol':direction=V((-.22,0,-1))
            if shape in ('ak','ak12','an94','type56','q03','rpk','galil'):direction=V((.19,0,-1))
            q=direction*(13.91 if m.kind=='rifle' else 12.76)*outward
            if m.shape=='pp19':q.x+=10.31*outward
            if shape=='rotary':q.z*=.77
            q+=V((-11.77,3.71,-8.77))*easeout
            r=V((10.38,9.64,-18.45))*easeout
        return T(q)@about(m.center,r),contact,grip,vis

    def rifle(self,key,t,ticks,f):
        m0=self.main;sk=self.sk
        pulse,flash,fired=self.fire_pulse(key,t,ticks)
        wave=sin((f-1)/58*tau)
        dip=1-ease(t) if key=='draw' else ease(t) if key=='rest' else 0.
        prep=lift(t,0,.23,.76,1) if key=='reload' else 0.
        sight=lift(t,0,.44,.87,1) if key=='zoom' else 0.
        special=lift(t,0,.21,.73,1) if key=='skill' else 0.
        swipe=key=='alt' and self.alt in ('刺刀','能量刃','枪托','近战刀')
        attack=strike(t,.26,.49,.86) if swipe else 0.
        coil=strike(t,0,.25,.54) if swipe else 0.
        ignite=lift(t,0,.3,.59,1) if key=='alt' and self.alt in ('狂热','暴怒模式') else 0
        kick=max(pulse.values())
        twist=-7 if self.pair else -22.45
        turn=twist+attack*19-coil*8+prep*11+dip*6+special*13
        lean=9.8+attack*7-kick*2.11-prep*4
        pose=torso(sk,wave,turn,lean,7.72+2.26*attack+dip*1.24,attack*5.46-coil*2.38,
                   -1.57 if self.pair else -3.12,3.73*prep+coil*3.64,-2.3+1.05*attack,prep*12.1-special*6)
        sample=Sample(pose,mode=key,event=max(special,ignite,attack,sight))
        h=sk.b.hip+sk.b.torso
        for m in self.mounts:
            s=m.side;sh=m.shape
            light=m.kind=='pistol'
            gripwheel=sh in ('rotary','kac')
            heavy=sh in ('rotary','kac','mk','rage','cannon','pod')
            recoil=pulse[s];shot=flash[s]
            back=clamp(m.rear+10.48,33.87,46.42)
            x=-14.27;y=-back;z=h-17.29
            if light:x=-5.91;y=-54.21;z=h-11.54
            if sh=='kac':x,y,z=-18.22,-24, h-29.1
            if sh=='rotary':x,y,z=-22.91,-20.4,h-40.1
            if sh in ('cannon','pod'):x,y,z=-22.5,-27,h-31.1
            if sh in ('rage','mk'):x,y,z=-15.98,-27,h-23.81
            if self.pair:
                x=s*18.56;y=-47.42;z=h-(13.04 if light else 16.8)+s*.73
            x+=s*7.54*dip+prep*4.31+special*2.13+attack*.79+wave*.1
            y+=dip*17.61+3.33*recoil+prep*(14.58 if light else 4.12)-attack*12.84+coil*7.64
            z+=wave*.37-17.32*dip-7.55*prep+1.12*recoil+4.34*sight+8.11*special-3.85*coil-3.55*attack
            blast=1 if light else .68 if heavy else .57
            pitch=2.61+35.37*dip-6.63*blast*recoil-17.51*prep-1.45*sight-13.21*special-6.23*ignite
            roll=2.71*s+dip*9*s+prep*(29 if s==-1 else -29)+shot*.78+1.82*wave-special*15
            yaw=-90-s*(4.9 if self.pair else 1.74)+dip*5.16*s+prep*19.73-sight*1.37 +coil*2
            if sh=='sterling':
                roll+=prep*59.37;y+=prep*6.98;z+=prep*7.14;yaw+=prep*21.34
            if gripwheel:
                z+=dip*13.86;pitch-=dip*12.46
            if key=='alt' and self.alt=='枪托':yaw+=attack*76;roll-=attack*20
            if key=='alt' and self.alt=='能量刃':yaw+=attack*38-coil*36
            if key=='alt' and self.alt=='三连发切换':roll-=21.05*strike(t,.02,.32,.69)
            if sh=='viper' and s==1:
                x,y,z=19.55+attack*-15,-35-attack*18,h-32+attack*11
                pitch=-27-21*coil+attack*53;yaw=-69-attack*72+coil*24;roll=19
                if dip>0:y+=9*dip;z-=14*dip
            a=at((x,y,z),(roll,pitch,yaw))
            feed=M.Identity(4);contact=0.;grip=.8;visible=1.
            if key=='reload':
                phase=clamp((t-(0 if s==-1 else .34))/.66) if self.pair and sh!='viper' else t
                feed,contact,grip,visible=self.reload_move(m,phase)
                if self.pair and sh!='viper':
                    a=T((s*4.7*contact,1.24*contact,-12.31*contact))@a@R('Z',s*38.84*contact)
            elif m.mode=='逐发补入' or sh in ('snow','flint'):visible=0
            elif sh=='cross' and (key=='shoot' and fired or key in ('skill','alt')):visible=0.
            main=closed(m,a,None,pose,recoil)
            contacts=[main]
            if not self.pair:
                other=cradle(m,a,pose)
                if contact:
                    grasp=latch(m,a,feed,pose,grip)
                    if sh=='sterling':
                        grasp=Contact(1,a@(feed@m.center),affine(a,-Y),affine(a,X),
                                      (.42,-7.01,4.05),curl=.76,thumb=.8,outside=(25,-28,98))
                    other=other.blend(grasp,contact)
                if sh in ('cannon','pod'):
                    other=free(1,(23.84,-36.44,h-26.32),(-39,7,1),.86)
                contacts.append(other)
            d=seated(pose,contacts)
            sample.offsets.append(d.length)
            a=T(d)@a
            for c in contacts:c.command(pose)
            sample.put(m,'Weapon',a);sample.put(m,'Feed',feed)
            pump=strike(t,.37,.57,.82) if key=='shoot' and sh=='m3' else 0
            slide=max(recoil*1.93,pump*6.31,3.9*strike(t,.73,.83,.94) if key=='reload' else 0)
            sample.put(m,'Slide',T((-slide,0,0)))
            if sh=='rotary':
                phase=(t*t if key=='spin' else 1+t*2.4 if key=='shoot' else 3.4+.16*ease(t) if key=='reload' else 3.56 if key=='rest' else 0)
                sample.put(m,'Spin',about((22.64,4.54,-.32),(phase*900,0,0)))
            sample.scales[m.side,'Feed']=max(visible,0.)
            sample.flashes[m.side]=shot
        return sample

    def melee(self,key,t,ticks,f):
        wave=sin((f-1)/51*tau)
        dip=1-ease(t) if key=='draw' else ease(t) if key=='rest' else 0.
        power=key=='power';quick=key=='slash';paired=self.pair
        active=quick or power
        arc={}
        for m in self.mounts:
            side=m.side
            if paired and quick:
                u=clamp(t*1.55-(.55 if side>0 else 0))
            else:u=t
            if not active:arc[side]=(0.,0.,0.,0.)
            else:
                wind=strike(u,.01,.26,.48)
                cross=strike(u,.27,.51,.87)
                follow=strike(u,.48,.73,.99)
                gain=1.08 if power else .82
                arc[side]=wind*gain,cross*gain,follow*gain,lift(u,.25,.41,.58,.8)
        a,b,c,d=arc[-1]
        if paired:
            a1,b1,c1,d1=arc[1]
            action=max(b,b1)
            twist=a1*13+b*28+c*19-a*13-b1*28-c1*19
            fx=max(d,d1)
        else:twist=b*28+c*19-a*13;fx=d;action=b
        p=torso(self.sk,wave,-9+twist,7+action*8,7.83+action*2.93,a*-4+action*6.5,2+twist*.16,2*wave,-1,action*7)
        q=Sample(p,mode=key,event=fx)
        h=self.sk.b.hip+self.sk.b.torso
        for m in self.mounts:
            a,b,c,d=arc[m.side];s=m.side
            punch=m.kind=='fist'
            saw=m.kind=='saw'
            x=s*(16.6+11.91*a-4.01*b+dip*7.12);y=-39.1+dip*17.54;z=h-20.05-dip*27.97+wave*.41
            if punch:
                x-=s*(3.01+2.61*b);y+=16*a-28*b+3.58*c
                z+=8.16+4.83*a+6.64*b-9.23*c
                pitch=5.7+38*dip-9.3*b;roll=s*(4.7+44*b);yaw=-90-s*(13.8+6*b)
            elif saw:
                x=-14.5+7.41*b;y=-29.4+12*dip-14.2*b+7.96*a
                z+=10*a-7.2*b
                pitch=6-27*a+7*b+28*dip;roll=-7;yaw=-92-13*a+13*b
            else:
                x-=s*(b*10.9+c*((11.3 if s==1 else 18.1) if paired else 30.22))
                y+=17.92*a-24.04*b-5.11*c
                z+=a*(29.31 if power else 15.82)+b*(6.12+1.21*s)-c*(13.31 if power else 7.73)
                if paired and power:z+=d*10.23*s
                pitch=-42.72-36.2*a+30.93*b+62*c+64.2*dip
                yaw=-90+s*(9.24+37.32*a-23.64*b-67*c)
                roll=s*(8.02+33.71*b+47.34*c-16*a)
                if m.kind=='stick':pitch+=11.98;roll*=.66
                if m.shape=='scythe':pitch+=11.83;y+=7.32
            tool=at((x,y,z),(roll,pitch,yaw))
            if key=='link':
                joined=lift(t,0,.279,.721,1)
                swing=sin(2*pi*clamp((t-.31)/.38))*joined
                u=V((1,.26*swing,.41+.61*swing)).normalized()
                cbase=V((1.31*swing,-43.8-9.1*abs(swing),h-19.1+2.27*swing))
                bar=space(s*u,Y.cross(s*u).normalized(),(s*u).cross(Y.cross(s*u)).normalized())
                grip=cbase+u*(s*(13.04+4.77*(1.-joined)))
                tool=mf(tool,T(grip)@bar,joined)
                q.event=strike(t,.23,.33,.51)
            hand=closed(m,tool,None,p)
            contacts=[hand]
            if not paired:
                if saw:
                    contacts.append(Contact(1,tool@m.support,affine(tool,Y),affine(tool,X),(0,-7.13,3.76),
                                         curl=.89,thumb=.76,outside=(28.2,-9.3,105)))
                else:
                    wi=V((18.55+5.83*dip,-27.67-2.34*wave+12.7*d+14*dip,h-18.53-34*dip-2.77*d))
                    contacts.append(free(1,wi,(-25+24*dip,12,-21.76-34.58*d),.46+.31*d,.49))
            delta=seated(p,contacts);q.offsets.append(delta.length)
            for contact in contacts:contact.command(p)
            q.put(m,'Weapon',T(delta)@tool)
        return q
    def throw(self,key,t,ticks,f):
        sk=self.sk;m=self.main;wave=sin((f-1)/55*tau)
        draw=1-ease(t) if key=='draw' else 0.
        t=t if key=='throw' else 1. if key in ('recover','rest') else 0.
        release=.61
        cock=strike(t,.18,.435,.625)
        snap=strike(t,.436,.644,.99)
        pull=lift(t,.005,.172,.21,.399)
        finish=ease((t-.645)/.35)
        p=torso(sk,wave,-9-34* cock+42*snap+16*finish,7-6* cock+15*snap,7.61+snap*3.28,5.24*snap,
                -4.32*cock+8.67*snap,-5* cock,-2.32+1.68*wave,-3-6* cock)
        q=Sample(p,mode=key,event=snap)
        h=sk.b.hip+sk.b.torso
        def path(u):
            a=vec(u,[(0,(-12,-31,-18)),(.18,(-7,-39,-13)),(.33,(-26,-16,-1)),
              (.436,(-38,13,13)),(.518,(-37,5.4,29)),(release,(-19,-45,24)),
              (.73,(-2,-54,-2)),(.84,(4,-34,-26)),(1,(-16,-20,-38))])
            a+=V((-8*draw,11*draw,h-19*draw))
            ang=vec(u,[(0,(13,-5,-82)),(.18,(9,14,-109)),(.44,(71,-42,-57)),
                    (.518,(34,-58,-69)),(release,(15,-11,-80)),(.78,(21,31,-59)),(1,(9,44,-92))])
            return at(a,ang)
        target=path(t)
        closedhand=closed(m,target,None,p)
        openratio=ease((t-.54)/.102)
        closedhand.curl=mix(.58,.045,openratio)+.42*finish
        closedhand.thumb=mix(.73,.18,openratio)
        closedhand.index=tuple(V((19,38,24)).lerp(V((5,3,2)),openratio))
        closedhand.spread+=5.45*openratio;closedhand.pole=V((-54,6+cock*34,105+cock*29+21*snap))
        delta=seated(p,[closedhand])
        closedhand.command(p);q.offsets.append(delta.length)
        dest=V((16+10*draw,-31-24* cock+12*draw,h-19-17*draw+14*cock-13*snap-6*finish))
        left=free(1,dest,(-5+45*snap,7.89,-19*pull),.34+snap*.4,.44)
        pinch=Contact(1,target@V((0,0,5.5)),Z,-X-Y*.31,(0,-6.96,2.99),curl=.76,index=(32,61,42),thumb=.89)
        left=left.blend(pinch,pull)
        left+left.reach(p);left.command(p)
        if t<=release:q.put(m,'Weapon',T(delta)@target)
        else:
            dt=(t-release)*ticks/24 if key=='throw' else .65
            q.put(m,'Weapon',T((11.3*dt,-687*dt,167*dt-490.5*dt*dt))@path(release)@R('Y',793*dt)@R('Z',205*dt))
        if key in ('rest','recover'):q.scales[-1,'Weapon']=0.
        q.put(m,'Pin',T((0,8.47*strike(t,.19,.35,.51),4.15*pull)))
        if t>.31:q.scales[-1,'Pin']=0.
        return q

    def drawbow(self,key,t,ticks,f):
        sk=self.sk;m=self.main;wave=sin(f*tau/64)
        stow=1-ease(t) if key=='draw' else ease(t) if key=='rest' else 0.
        thrust=lift(t,.018,.49,.65,.967) if key=='pull' else 0.
        nock=lift(t,0,.19,.67,.934) if key=='nock' else 0.
        tip=lift(t,0,.31,.68,1) if key=='tip' else 0.
        aim=thrust
        draw=lift(t,.046,.48,.625,.701) if key=='pull' else 0
        griptravel=lift(t,.046,.48,.75,.986) if key=="pull" else 0
        release=key=='pull' and t>=.641
        linger=lift(t,.643,.72,.79,1) if key=='pull' else 0
        p=torso(sk,wave,-37.34-10.67*aim,6.41,6.67,2.77*aim,3.87*aim,
               -.32,0,nock*9.42-3.47*aim)
        q=Sample(p,mode=key,event=tip)
        pos=V((3-7.11*aim+2.67*nock+7*stow,-55.8-9.1*aim+3.34*nock+13.67*stow,
               sk.b.hip+sk.b.torso-12.52+.47*wave+12.92*aim-9.74*nock-21.09*stow))
        sling=m.shape=='sling'
        if sling:pos.z-=7.1
        a=at(pos,(-9.14+7*aim+32*nock+45.74*tip+37.91*stow,5.71-5*aim+6.39*nock+22.38*stow,
                   -58.3-18.67*aim+5.16*nock))
        palm=closed(m,a,None,p)
        drawn=(14.51 if not sling else 34.42)*draw
        notch=m.support-X*drawn
        q.offsets.append(0)
        grab=a@(m.support-X*(14.51 if not sling else 34.42)*griptravel)
        grab+=V((-5.76,0,0)) if sling else V((0,0,0))
        hand=Contact(-1,grab,affine(a,Z),affine(a,X),(.11,-8.28,-2.74),
                  curl=.61-.49*linger,index=(42-34*linger,81-71*linger,48-40*linger),
                  thumb=.77-.51*linger,outside=(-39,29.14,133.31))
        r=.0
        if key=='pull':r=lift(t,.613,.757,.79,1)
        if r:
            release_hand=free(-1,(-22.46,-5.01,148.51),(-18,3,-11),.16,.14)
            release_hand.pole=V((-43,28.45,127.38))
            hand=hand.blend(release_hand,r)
        if nock or tip:
            k=V((-4.72,-31.67,113.24)) if not sling else V((-6.31,-28.65,115.11))
            temp=free(-1,k,(-7,2,-7),.58,.79)
            hand=hand.blend(temp,nock if nock else tip)
        delta=seated(p,[palm,hand]);q.offsets[0]=delta.length
        palm.command(p);hand.command(p)
        a=T(delta)@a
        q.put(m,'Weapon',a)
        release_dist=max(0,(t-.647)*ticks/24)*1288 if release else 0
        load=V((5.29,-10.84,-16.34))*nock if key=='nock' else O.copy()
        change=ease((t-.14)/.7) if key=='tip' else 1. if key=='rest' and not sling else 0.
        exchange=T((-drawn+release_dist,0,0))@T(load)@about(m.center,(0,-17.4*nock,0))
        if change>0:
            # Put the spare point on the string as the original arrow goes below.
            main_tip=V((19.61,-2.86,3.38))-V(GRIPS[m.shape])
            backup=V((16.41,5.23,-7.13))-V(GRIPS[m.shape])
            newnode=T(main_tip-X*(59.24-54.16*.97))@R('Y',12)@T(-backup)
            older=T(backup)@R('Y',-12)@T(-main_tip)
            exchange=T((0,-13*sin(pi*change),-8*sin(pi*change)))@mf(M.Identity(4),older,change)
            q.put(m,'Spare',T((0,11*sin(pi*change),5*sin(pi*change)))@mf(M.Identity(4),newnode,change))
        q.put(m,'Feed',exchange)
        scale=0 if release_dist>193 else 1
        if key=='nock':scale=ease((t-.16)/.16)
        q.scales[1,'Feed']=scale
        q.flashes[1]=max(0,1-abs(t-.675)*25) if key=='pull' else 0.
        for label,anchor in string_bases(m):
            d=notch-anchor
            q.put(m,label,upward(d,Y,anchor))
            q.scales[1,label]=(1,1,d.length/10.)
        return q
