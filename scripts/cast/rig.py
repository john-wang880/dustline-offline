"""A portable biped rest pose, pole-vector IK and baked FK animation curves."""
from .form import *
from dataclasses import dataclass,field
SIDES=((-1,'.R'),(1,'.L'))
FINGERS=('Index','Middle','Ring','Little')
DIGITS=('Thumb',)+FINGERS
@dataclass
class Stature:
    hip:float=94
    torso:float=52
    shoulders:float=20
    hips:float=10.6
    hunch:float=0
    elbow:float=32.4
    forearm:float=26.75
    legs:float=1
    neck:float=10
    skull:float=1
    hands:float=1
    bulk:float=1
    legs_width:float=1
    up:float=1
    cheek:float=0
    lean:float=0
    arms:float=8
    chin:float=0
    creature:bool=False

@dataclass
class Joint:
    parent:str
    frame:M
    end:V
    deform:bool=True
    @property
    def start(self):return self.frame.translation
    @property
    def size(self):return (self.start-self.end).length
class Skeleton:
    def __init__(self,body):
        self.b=body
        self.j={}
        self.make()
    def pos(self,name):return self.j[name].start
    def tail(self,name):return self.j[name].end.copy()
    def rest(self,name):return self.j[name].frame.copy()
    def bone(self,name,parent,p,q,x=X,deform=True):
        assert name not in self.j,name
        a=V(p);b=V(q)
        frame=forward(b-a,x,a)
        self.j[name]=Joint(parent,frame,b,deform)
        assert self.j[name].size>.02
        return b
    def make(self):
        b=self.b
        z=b.hip;h=b.hunch;d=b.torso
        self.bone('Root',None,O,Y*15,deform=False)
        p=self.bone('Hips','Root',(0,0,z),(0,-h*.075,z+.226*d))
        p=self.bone('Spine','Hips',p,(0,-h*.26,z+.49*d))
        p=self.bone('Chest','Spine',p,(0,-h*.69,z+.805*d))
        p=self.bone('UpperChest','Chest',p,(0,-h,z+d+3))
        p=self.bone('Neck','UpperChest',p,(0,-h-b.chin-1.2,z+d+b.neck))
        self.bone('Head','Neck',p,p+Z*20*b.skull)
        if b.creature:
            self.bone('Jaw','Head',p+V((0,-1.5,8))*b.skull,p+V((0,-13,-1))*b.skull)
            self.bone('Crown','Head',p+V((0,3,15))*b.skull,p+V((0,13,25))*b.skull)
        for s,k in SIDES:
            hip=V((s*b.hips,0,z))
            knee=V((s*(b.hips+2),-2.85-b.lean,z*.543))
            ankle=V((s*(b.hips+3),b.lean*.33,8.7*b.legs))
            foot=ankle+V((s*1,-12.6,-4))*b.legs
            self.bone('UpperLeg'+k,'Hips',hip,knee)
            self.bone('LowerLeg'+k,'UpperLeg'+k,knee,ankle)
            self.bone('Foot'+k,'LowerLeg'+k,ankle,foot)
            self.bone('Toes'+k,'Foot'+k,foot,foot+V((s*.2,-6,0))*b.legs)
            clav=V((s*d*.062,-.95*h,z+.95*d))
            u=V((s*b.shoulders,-h,z+d))
            elbow=u+V((s*b.arms,1.15,-sqrt(b.elbow**2-1.15**2-b.arms**2)))
            hand=elbow+V((s*b.arms*.54,-4.4,-sqrt(b.forearm**2-4.4**2-(b.arms*.54)**2)))
            self.bone('Shoulder'+k,'UpperChest',clav,u,-Y)
            self.bone('UpperArm'+k,'Shoulder'+k,u,elbow,-Y)
            self.bone('LowerArm'+k,'UpperArm'+k,elbow,hand,-Y)
            self.bone('Hand'+k,'LowerArm'+k,hand,hand-Z*(9.35*b.hands),-Y)
            palm=self.rest('Hand'+k)@S(b.hands)
            for i,digit in enumerate(FINGERS):
                ln=(1,1.077,.98,.802)[i]
                p=palm@V((3.3-i*2.15,(9.03,9.57,9.1,8.65)[i],-.14*s))
                axis=palm.to_3x3()@V(((1.6-i)*.052,1,0))
                self.chain(digit,k,p,axis,[4.22*ln,2.64*ln,2.17*ln],-Y)
            p=palm@V((3.49,2.23,-s*.96))
            self.chain('Thumb',k,p,palm.to_3x3()@V((.709,.705,-.21*s)),[4.1,3.21,2.74],Z*-1)
            hold=palm@V((0,8,-s*3.2))
            self.bone('Grip'+k,'Hand'+k,hold,hold+Z*4*b.hands,X,False)
            if b.creature:
                p=u+V((0,1.8,1.4))*b.bulk
                self.bone('Mantle'+k,'UpperChest',p,p+V((s*6,9.5,10)),Y)
                p=V((s*10*b.bulk,-h*.58+10*b.bulk,z+d*.7))
                self.bone('Drape'+k,'Chest',p,p+V((s*13,14,4)),Z)
        if b.creature:
            p=V((10.31,8.15,2.07))*b.bulk+Z*z
            for i in range(4):
                p=self.bone('Strap'+str(i+1),'Hips' if not i else 'Strap'+str(i),p,
                    p+V((1.74,(5.4,1.17,-.47,1.34)[i],-7.14))*b.bulk)
    def chain(self,name,k,p,d,lens,hint):
        link='Hand'+k
        for i,length in enumerate(lens):
            n=name+str(i+1)+k
            p=self.bone(n,link,p,p+d*length,hint)
            link=n
    def spawn(self,name,coll):
        data=bpy.data.armatures.new(name+' · Rig')
        rig=bpy.data.objects.new(data.name,data)
        coll.objects.link(rig)
        view=bpy.context.view_layer
        view.objects.active=rig
        rig.select_set(True)
        bpy.ops.object.mode_set(mode='EDIT')
        for label,j in self.j.items():
            b=data.edit_bones.new(label)
            b.head=j.start*unit;b.tail=j.end*unit
            b.use_deform=j.deform
            if j.parent:
                b.parent=data.edit_bones[j.parent]
                if (b.head-b.parent.tail).length<.000001:b.use_connect=True
            b.align_roll(j.frame.to_3x3()@Z)
        bpy.ops.object.mode_set(mode='OBJECT')
        data.display_type='STICK'
        data.show_names=False
        rig.show_in_front=False
        rig.display_type='WIRE'
        for c in list(data.collections):data.collections.remove(c)
        labels=['Body','Hands','Sockets','Growth']
        tabs={k:data.collections.new(k) for k in labels}
        for name,j in self.j.items():
            actual=from_native(data.bones[name].matrix_local)
            assert max(abs(a-b) for u,v in zip(j.frame,actual) for a,b in zip(u,v))<.0002,name
            k='Body'
            if any(name.startswith(d) for d in DIGITS):k='Hands'
            if name.startswith('Grip'):k='Sockets'
            if name.startswith(('Mantle','Crown','Drape','Jaw','Strap')):k='Growth'
            tabs[k].assign(data.bones[name])
            data.bones[name].color.palette={'Body':'THEME04','Hands':'THEME03','Sockets':'THEME09','Growth':'THEME02'}[k]
        if not self.b.creature:data.collections.remove(tabs['Growth'])
        rig.select_set(False)
        return rig

def solve(a,b,c,d,pole):
    """Two-link reach, clamped to physical arm or leg length."""
    a,pole,d=V(a),V(pole),V(d)
    x=(d-a).normalized()
    reach=clamp((d-a).length,abs(b-c)+.01,b+c-.035)
    to=(pole-a).normalized()
    n=to-x*x.dot(to)
    if n.length<.0001:n=x.orthogonal()
    n.normalize()
    along=(reach*reach+b*b-c*c)/(2*reach)
    hinge=a+x*along+n*sqrt(max(0,b*b-along*along))
    return hinge,a+x*reach

class Pose:
    """Pose matrices in art units, with rigid parent transforms by default."""
    def __init__(self,skeleton):
        self.s=skeleton
        self.delta={}
        self.stretch={}
        self.checks=[]
    def move(self,name):
        if name is None:return M.Identity(4)
        return self.delta.get(name) if name in self.delta else self.move(self.s.j[name].parent)
    def frame(self,name):return self.move(name)@self.s.rest(name)
    def start(self,name):return self.move(name)@self.s.pos(name)
    def end(self,name):return self.move(name)@self.s.tail(name)
    def root(self,shift=O,turn=(0,0,0)):
        self.delta['Root']=at(shift,turn)
    def orient(self,name,r,shift=O):
        q=self.s.j[name];p=q.start
        self.delta[name]=self.move(q.parent)@T(V(shift)+p)@r@T(-p)
    def turn(self,name,angle,shift=O):self.orient(name,rot(angle),shift)
    def local(self,name,angle):
        q=self.s.j[name]
        self.delta[name]=self.move(q.parent)@q.frame@rot(angle)@q.frame.inverted()
    def aim(self,name,a,b,hint=X):
        mat=forward(V(b)-V(a),hint,a)
        self.delta[name]=mat@self.s.rest(name).inverted()
    def hand(self,s,wrist,x,y,elbow,twist=.28):
        k='.L' if s>0 else '.R'
        u,f,h=[base+k for base in ('UpperArm','LowerArm','Hand')]
        shoulder=self.start(u)
        a,b=solve(shoulder,self.s.j[u].size,self.s.j[f].size,wrist,elbow)
        n=(a-shoulder).cross(b-a).normalized()
        hx=V(x).normalized()
        front=(n.cross(a-shoulder)).normalized()
        if front.dot((b-a))<0:front=-front
        self.aim(u,shoulder,a,front)
        side=n.cross(b-a).normalized()
        # Rotate the forearm toward the dorsal wrist without spinning on the pole.
        # The elbow plane carries roll through singular wrist orientations.
        # Crossing the forearm axis must never switch the sign in one frame.
        self.aim(f,a,b,side.lerp(hx,min(.43,twist+.08)))
        self.aim(h,b,b+V(y),hx)
        self.stretch[h]=(b-V(wrist)).length
        return b
    def leg(self,s,target,knee,angles=(0,0,0)):
        k='.L' if s==1 else '.R'
        u,l,f=[base+k for base in ('UpperLeg','LowerLeg','Foot')]
        a=self.start(u)
        b,c=solve(a,self.s.j[u].size,self.s.j[l].size,V(target),V(knee))
        hint=(b-a).cross(c-b).normalized()
        if hint.x<0:hint=-hint
        self.aim(u,a,b,hint)
        self.aim(l,b,c,hint)
        r=rot(angles)
        self.delta[f]=T(c)@r@T(-self.s.pos(f))
        self.stretch[f]=(c-V(target)).length
    def fingers(self,s,curl=.42,index=None,thumb=None,spread=0):
        k='.L' if s>0 else '.R'
        for i,digit in enumerate(FINGERS):
            if not i and index is not None:
                angles=index if isinstance(index,(list,tuple)) else [v*index for v in (62,75,46)]
            elif isinstance(curl,(list,tuple)):
                angles=curl
            else:angles=[(61.5+i*2.7)*curl,(78+i)*curl,(53+i*.9)*curl]
            for j,ang in enumerate(angles):
                yaw=((i-1.5)*spread-18*clamp(1.2-angles[0]/35) if not i and index is not None else (i-1.5)*spread)
                self.local(digit+str(j+1)+k,(-s*ang,0,yaw if j==0 else 0))
        if thumb is None:thumb=.75
        # Opposition brings the thumb around the back, then toward the fingers.
        hand=self.frame('Hand'+k)
        for i,(base,pinch) in enumerate([((.74,.69,.26),(.23,.21,.96)),
                  ((.46,.83,.31),(-.11,.84,.44)),((.29,.96,.16),(-.55,.81,-.26))]):
            name='Thumb'+str(i+1)+k
            a=V(base).lerp(V(pinch),clamp(thumb));a.z*=-s
            start=self.start(name)
            self.aim(name,start,start+hand.to_3x3()@a,hand.to_3x3()@(Y-X))

    def channels(self):
        for name,j in self.s.j.items():
            if name not in self.delta:continue
            # Blender's basis is expressed in rest bone space, relative to the parent.
            m=j.frame.inverted()@self.move(j.parent).inverted()@self.move(name)@j.frame
            t=m.translation
            if name not in ('Root','Hips'):assert t.length<.002,(name,t[:])
            yield name,t*unit,m.to_quaternion().normalized()
class Keys:
    def __init__(self):
        self.keys=[]
    def push(self,t,pose):self.keys.append((t,pose))
    def apply(self,rig,name,stash=False,custom=None):
        action=bpy.data.actions.new(name)
        action.use_fake_user=True
        dense=[(t,{key:(p,q) for key,p,q in pose.channels()}) for t,pose in self.keys]
        for bone in rig.data.bones:
            label=bone.name
            prefix='pose.bones["'+label+'"].'
            values=[d.get(label,(O,Q())) for t,d in dense]
            times=[t for t,_ in dense]
            emit_transforms(action,prefix,times,values,label,only_rot=label not in ('Root','Hips'))
        if custom:
            for k,v in custom.items():action[k]=v
        slot=rig.animation_data_create()
        if not stash:slot.action=action
        return action

def emit_transforms(action,prefix,times,values,label,only_rot=False,keep_const=False,linear=True):
    qs=[q.copy() for v,q in values]
    for i in range(1,len(qs)):
        if qs[i-1].dot(qs[i])<0:qs[i].negate()
    for prop,vals,default in [('location',[p for p,q in values],O),('rotation_quaternion',qs,Q())]:
        if only_rot and prop=='location':continue
        for i,col in enumerate(zip(*vals)):
            if not keep_const and max(abs(x-default[i]) for x in col)<.000002:continue
            fc=action.fcurves.new(prefix+prop,index=i,action_group=label)
            picks=[0]+[j for j in range(1,len(col)-1) if max(abs(col[j]-col[z]) for z in (j-1,j+1))>1e-6]+[len(col)-1]
            if not linear:picks=list(range(len(times)))
            fc.keyframe_points.add(len(picks))
            fc.keyframe_points.foreach_set('co',[v for j in picks for v in (times[j],col[j])])
            for p in fc.keyframe_points:p.interpolation='LINEAR' if linear else 'BEZIER'
            fc.update()
