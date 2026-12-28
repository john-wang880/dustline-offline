"""Bake solved poses to ordinary editable keys, bone sockets and prop pivots."""
from .perform import *
from .stage import *

def keyframe(curve,times,values,interpolation='LINEAR'):
    assert len(times)==len(values)>1
    knots=[0]+[j for j in range(1,len(values)-1)
            if max(abs(values[j]-values[i]) for i in (j+1,j-1))>1e-7]+[len(times)-1]
    curve.keyframe_points.add(len(knots))
    curve.keyframe_points.foreach_set('co',[x for i in knots for x in (times[i],values[i])])
    for point in curve.keyframe_points:point.interpolation=interpolation
    curve.update()
def anode(obj,times,mats,scales=None):
    obj.rotation_mode='QUATERNION'
    action=bpy.data.actions.new(obj.name)
    obj.animation_data_create().action=action
    vals=[(x.translation*unit,x.to_quaternion().normalized()) for x in mats]
    emit_transforms(action,'',times,vals,'Transform',keep_const=True)
    if scales:
        for i in range(3):
            values=[max(.00001,c[i] if type(c) in (tuple,V,list) else c) for c in scales]
            if min(values)<.999999 or max(values)>1.000001:
                keyframe(action.fcurves.new('scale',index=i,action_group='Visibility'),times,values)
    return action
def timeline(sc,rig,uid,book,samples):
    sc.frame_start=1;sc.frame_end=book.end
    markerlist=[]
    for j,take in enumerate(book.takes):
        label='%02d  %s'%(j+1,take.title)
        sc.timeline_markers.new(label,frame=take.start)
        markerlist.append(dict(key=take.key,title=take.title,start=take.start,end=take.end,seconds=take.seconds))
    frames=Keys()
    for i,q in enumerate(samples,1):frames.push(i,q.pose)
    action=frames.apply(rig,uid+' · Motion',custom={'clip_index':json.dumps(markerlist,ensure_ascii=False)})
    for time in book.takes:
        mk=action.pose_markers.new(time.title)
        mk.frame=time.start
    sc['段落']=json.dumps(markerlist,ensure_ascii=False)
    return markerlist,action
def rig_props(rig,book,samples):
    times=list(range(1,book.end+1))
    for m in book.mounts:
        root=m.nodes['Weapon']
        if m.kind!='toss':
            root.parent=rig;root.parent_type='BONE';root.parent_bone=m.bone
        for label,obj in m.nodes.items():
            matrices=[]
            scales=[]
            for q in samples:
                mat=q.get(m,label)
                if label=='Weapon' and m.kind!='toss':
                    # Blender object-to-bone parenting evaluates from the bone tail.
                    mat=(q.pose.frame(m.bone)@T((0,q.pose.s.j[m.bone].size,0))).inverted()@mat
                matrices.append(mat)
                scales.append(q.scales.get((m.side,label),1.))
            anode(obj,times,matrices,scales)
def flash_mesh(m,coll,tag,kind):
    row=HUES[m.uid]
    p=Sculpt(tag,{**BASE,'a':(row['主色'],.02,.24,2.74),
                      'b':(row['辅色'],.08,.18,4.1),'c':(row['高光'],.11,.17,5.7)})
    p.section(kind)
    if kind=='Shot':
        p.orb((4.13,0,0),(7.73,1.79,1.79),'c',14,8)
        for j in range(8):
            with p.local(R('X',j*45)):
                v=(j*3)%7
                p.path([(0,0,0),(3.4,.14,1.21),(7.06,.36,2.12+v*.22),
                    (12+v*.93,1.12,4.4+v*.44)],[.51,1.11,1.02,.046],'b' if j%2 else 'a',9)
                p.tube((7,0,3.38+v*.69),(12+v,0,6.12+v*.72),.28,'c',6,end=.038)
        p.tube((4.51,0,0),(26.18,0,0),1.3,'c',12,end=.09)
        if row['特效编号'] not in ('pulse','blast'):
            p.hoop((6.37,0,0),X,5.27,.32,'a',28,7)
            p.hoop((10.12,0,0),X,6.24,.26,'b',28,7)
    if kind=='Surge':
        p.hoop(O,X,18,.35,'a',48,9)
        p.hoop(O,X,13,.29,'b',48,9)
        p.hoop((-3.52,0,0),X,15.3,.21,'b',48,9)
        p.tube(O,X*71,2.17,'c',14,end=.19)
        for j in range(4):
            with p.local(R('X',90*j)):
                p.path([(t*56,sin(t*tau*1.43)*(14-11*t),cos(t*tau*1.43)*(14-11*t))
                        for t in (i/29 for i in range(30))],
                       [.06+1.04*sin(i*pi/29)**.69 for i in range(30)],'a' if j%2 else 'b',8)
                p.path([(0,-8,17),(.21,0,24),(0,7,17)],[.07,1.15,.07],'b',7)
    if kind=='Sweep':
        for j in range(4):
            radius=max(6,min(80,m.tip.x))*(.74+.086*j)
            p.path([(cos(t)*radius,j-1.5,sin(t)*radius) for t in [i*.053 for i in range(26)]],
                   [.03+(1.04-j*.18)*(sin(pi*i/25)**1.25) for i in range(26)],('a','a','b','c')[j],8)
    if kind=='Ring':
        for i in range(12):
            with p.local(R('Y',i*30)):
                p.path([(-4,0,17.1),(-1,0,22.57),(4.17,0,24.68)],
                       [.042,1.29,.048],'a' if i%2 else 'b',9)
                p.tube((0,0,18.34),(0,0,28+(i%3)*2.61),.67,'c',6,end=.086)
        p.hoop(O,Y,18.3,.52,'b',32)
    return p.finish(None,coll,False)[0]
def actorfx(coll,book,samples):
    times=list(range(1,book.end+1))
    for m in book.mounts:
        specialfx(m,coll,book,times,samples)
        if m.kind in ('rifle','pistol','pull'):
            ob=flash_mesh(m,coll,m.uid,'Shot')
            vals=[a.flashes.get(m.side,0) for a in samples]
            mats=[a.get(m,'Weapon')@T(m.tip) for a in samples]
            anode(ob,times,mats,vals)
            data=bpy.data.lights.new(m.name+' · Pulse','POINT')
            data.color=rgb(HUES[m.uid]['辅色'])[:3]
            data.shadow_soft_size=.12
            lamp=bpy.data.objects.new(data.name,data);coll.objects.link(lamp)
            anode(lamp,times,mats)
            data.animation_data_create().action=bpy.data.actions.new(data.name)
            keyframe(data.animation_data.action.fcurves.new('energy'),times,[x*31 for x in vals])
            if m.uid=='A120':
                ob=flash_mesh(m,coll,m.uid,'Surge')
                mats=[a.get(m,'Weapon')@T(m.tip)@R('X',i*18) for i,a in enumerate(samples)]
                anode(ob,times,mats,[a.event if a.mode=='skill' else 0 for a in samples])
        elif m.kind not in ('toss',):
            ob=flash_mesh(m,coll,m.uid,'Sweep')
            mats=[a.get(m,'Weapon') for a in samples]
            anode(ob,times,mats,[a.event*(1. if a.mode=='power' else .74) for a in samples])
        if m.kind=='toss':
            ob=flash_mesh(m,coll,m.uid,'Ring')
            take=next(z for z in book.takes if z.key=='throw')
            pivot0=samples[round(take.start+.615*take.ticks)-1].get(m,'Weapon').translation
            mats=[T(pivot0-Y*(3.62*(i-take.start-take.ticks*.61)))@R('Y',i*11) for i in times]
            vals=[strike((i-take.start)/take.ticks,.59,.71,.86) for i in times]
            anode(ob,times,mats,vals)

def frame_bounds(ob,points,w,h,dir,pad=1.1):
    d=V(dir).normalized()
    rot=(-d).to_track_quat('-Z','Y')
    inv=rot.inverted()
    pts=[inv@pt for pt in points]
    bot=V(min(v) for v in zip(*pts));top=V(max(v) for v in zip(*pts))
    center=rot@((top+bot)*.5)
    ob.data.type='ORTHO'
    ob.data.ortho_scale=max((top.x-bot.x)*max(h/w,1),(top.y-bot.y)*max(1,w/h))*unit*pad
    ob.location=center*unit+d*6.12
    ob.rotation_euler=rot.to_euler()
    return center

def cameras(scene,rig,book,group,samples):
    w,h=scene.render.resolution_x,scene.render.resolution_y
    b=book.sk.b;z=b.hip+b.torso
    action=[V((s*22,0,z+35)) for s in (-1,1)]
    base=[V((s*29,t*33,.2)) for s in (-1,1) for t in (-1,1)]
    base+=[V((s*25,t*19,z+35)) for s in (-1,1) for t in (-1,1)]
    for i,q in enumerate(samples):
        if q.mode in ('draw','rest','recover'):continue
        for m in book.mounts:
            if m.kind=='toss' and q.focal(m).y<-80:continue
            root=q.get(m,'Weapon')
            for c in (O,m.tip+X*3,m.support,-X*m.rear,V((0,0,12))):
                action.append(root@c)
            if m.shape=='compound':
                action.extend(root@V(c) for c in [(-36,0,47),(-36,0,-40)])
            if m.mag and q.mode=='reload':
                action.append(root@(q.get(m,'Feed')@m.center))
        for k in ('.R','.L'):
            action.extend([q.pose.start('Hand'+k),q.pose.start('LowerArm'+k)])
    action.extend([V((-30,20,z-56)),V((30,20,z-56)),V((0,24,z-54))])
    whole=base+action
    first=cam(group,'01 · 全身',(-331,-357,161),(0,0,z*.65),295)
    frame_bounds(first,whole,w,h,(-1,-1.04,.24),1.084)
    second=cam(group,'02 · 操作近景',(-402,-259,225),(0,-23,z-13),155)
    frame_bounds(second,action,w,h,(-1,-.39,.18),1.1)
    reverse=cam(group,'03 · 反打',(400,-235,184),(0,-29,z-11),149)
    frame_bounds(reverse,action,w,h,(1,-.38,.15),1.1)
    eye=V((2.6,-23.5,z+9.94))
    aim=eye+V((-4,-84,-24))
    if book.main.shape in ('rotary','kac','mk','rage','pod','cannon'):aim-=Z*23
    if book.main.kind in ('toss','pull'):aim+=Z*10
    fp=cam(group,'04 · 主观视角',eye,aim,0,15.3)
    fp.data.clip_start=.048
    side=cam(group,'05 · 侧向全景',(-400,0,z),(0,-23,z-12),221)
    frame_bounds(side,whole,w,h,(-1,-.04,.085),1.077)
    if book.main.kind=='toss':
        take=next(t for t in book.takes if t.key=='throw')
        wide=cam(group,'06 · 抛物线',(-511,-181,163),(0,-132,z*.62),372)
        projected=[q.focal(book.main) for q in samples[take.start-1:take.end]]
        frame_bounds(wide,whole+projected,w,h,(-1,-.13,.16),1.08)
    scene.camera=first
    return first,second,reverse,fp,side

def observe(sc,rig,target=None):
    from shelf import screen_style
    screen_style()
    camera=sc.camera
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                sp=area.spaces.active;sp.show_gizmo=True;sp.lens=48
                rv=sp.region_3d;rv.view_rotation=camera.rotation_euler.to_quaternion()
                rv.view_perspective='ORTHO'
                rv.view_location=V((0,-.15,.97)) if target is None else V(target)
                rv.view_distance=2.97 if target is None else camera.data.ortho_scale*1.05
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.context.view_layer.update()

def check_samples(sc,rig,book,samples,at_frames=None):
    # Re-read after a frame change. Check both armature and parented display pivots.
    maxpos=0.;maxangle=0.;maxprop=0.;spins=0.;maxhand=0.
    previous=None
    if at_frames is None:at_frames=range(1,len(samples)+1)
    for i in at_frames:
        q=samples[i-1];p=q.pose
        sc.frame_set(i)
        for bn in ('Hand.L','Hand.R','Head','Foot.L','Foot.R','Thumb3.R','Index3.L'):
            mat=from_native(rig.pose.bones[bn].matrix)
            expected=p.frame(bn)
            maxpos=max(maxpos,(mat.translation-expected.translation).length)
            maxangle=max(maxangle,max(abs(a-b) for u,v in zip(mat.to_3x3(),expected.to_3x3()) for a,b in zip(u,v)))
        for m in book.mounts:
            a=from_native(m.nodes['Weapon'].matrix_world)
            e=q.get(m,'Weapon')
            maxprop=max(maxprop,(a.translation-e.translation).length)
            if q.scales.get((m.side,'Weapon'),1)>.01:
                for w in (m.tip,O):
                    maxprop=max(maxprop,(a@w-e@w).length)
                if 'Feed' in m.nodes and q.scales.get((m.side,'Feed'),1)>.99:
                    b=from_native(m.nodes['Feed'].matrix_world)
                    v=max(.00001,q.scales.get((m.side,'Feed'),1.))
                    maxprop=max(maxprop,(b@m.center-e@(q.get(m,'Feed')@(m.center*v))).length)
        if previous and i==previous[0]+1:
            for bn in ('UpperArm.R','UpperArm.L','LowerArm.R','LowerArm.L','Hand.R','Hand.L'):
                diff=p.move(bn).to_quaternion().rotation_difference(previous[1].move(bn).to_quaternion())
                spins=max(spins,degrees(min(diff.angle,tau-diff.angle)))
                if bn.startswith('Hand'):maxhand=max(maxhand,(p.start(bn)-previous[1].start(bn)).length)
        previous=(i,p)
    assert maxpos<.015 and maxprop<.035 and maxangle<.0003,(book.uid,maxpos,maxprop,maxangle)
    budget=24*getattr(book,'arm_unit',1.)
    assert spins<65 and maxhand<budget,(book.uid,spins,maxhand,budget)
    return dict(translation_error=round(maxpos*unit,9),axis_error=round(maxangle,9),
                prop_error=round(maxprop*unit,9),arm_step=round(spins,3),wrist_step=round(maxhand*unit,6))
def desc(crew,sc,rig,role,book):
    m=book.main
    name=ITEMS[m.uid]['name']
    sc.name=m.uid+'  '+name+' · '+role.name
    crew['原创角色']=role.name;crew['角色编号']=role.uid
    sc['角色编号']=role.uid;sc['模型编号']=m.uid
    sc['镜头']='01 全身  /  02 操作近景  /  03 反打  /  04 主观视角  /  05 侧向全景'
    rig['造型']=role.name
    txt=bpy.data.texts.new('动作说明.txt')
    txt.write(sc.name+'\n\n')
    txt.write('在 Blender 中按空格预览。时间轴标记对应动作起点，帧率为 24 fps。\n')
    txt.write('01 至 05 号相机分别观察全身、手部操作、反面、主观视角及侧面。')
    if m.kind=='toss':txt.write('06 号相机显示完整抛物线。')
    txt.write('\n\n')
    for take in book.takes:txt.write('%03d–%03d   %s\n'%(take.start,take.end,take.title))
    txt.write('\n骨架已烘焙。动作可在动画编辑器中调整。模型与动作均为原创演绎。\n')
    if m.kind=='toss':txt.write('投掷物有独立轨迹。脱手后不再随手腕运动。\n')
    else:txt.write('握持道具挂在手掌骨骼上。Feed、Spin 和 Slide 为空物体，存在时可单独编辑。\n')
    if book.rule:
        r=book.rule
        txt.write('\n游戏参数试算\n弹量 '+r['弹匣']+' / '+r['备弹']+'    '+r['换弹方式']+'\n')
        if r['换弹秒']:txt.write('换弹 '+r['换弹秒']+' 秒，动作按最接近的整帧计算。\n')
        txt.write(r['功能与限制']+'\n')
        txt.write('评测已知项为'+r['评测已知项']+'。详细来源和推算口径见 catalog 文件夹。\n')
    txt.write('当前为动作演示。技能前摇和轨迹不等同于完整的游戏持续时间。\n')

def specialfx(m,coll,book,times,samples):
    """Distinct readable cues for activation, projectile, join and aura events."""
    uid=m.uid;row=HUES[uid]
    pal={**BASE,'a':(row['主色'],.04,.24,2.1),'b':(row['辅色'],.06,.28,3.2),
         'c':(row['高光'],.17,.18,4.8)}
    def fx(name):
        p=Sculpt(uid,pal);p.section(name);return p
    def apply(p,mat,scale):
        ob=p.finish(None,coll,False)[0]
        anode(ob,times,[mat(i,a) for i,a in enumerate(samples,1)],[scale(i,a) for i,a in enumerate(samples,1)])
    def phase(key,i):
        t=next(q for q in book.takes if q.key==key)
        return clamp((i-t.start)/t.ticks)
    def ring(p,h,r,a,b,w,color,axis=Z):
        with p.local(upward(axis,X,Z*h)):
            p.path([(r*cos(u),r*sin(u),0) for u in [a+(b-a)*t/23 for t in range(24)]],
                   [.04+w*sin(t*pi/23)**.69 for t in range(24)],color,8)
    if uid in ('A113','A118'):
        # A speed aura is centred on the feet and spans the shoulders.
        p=fx('龙威 · 周身增幅' if uid=='A113' else '狂热 · 上升光带')
        p.hoop((0,0,0),Z,47,.55,'a',64,8)
        for j in range(6):
            a=j*tau/6
            ring(p,2,43,a,a+.89,1.05,'b')
            ring(p,5,54,a,a+.91,.48,'a')
            with p.local(R('Z',60*j)):
                p.path([(42,-5,0),(48,0,1),(42,5,0)],[.06,.98,.06],'c',9)
                p.path([(32.1,0,2),(37.7,-2.62,16.29),(40.21,6.4,34.78),(37.8,25,59.42+j*6)],
                       [.13,1.04,.53,.043],'a',8)
                p.path([(36.3,0,6.11),(40.1,1.34,19.72),(42.97,8.44,38.53)],
                       [.06,.65,.044],'c',7)
        key='skill' if uid=='A113' else 'alt'
        apply(p,lambda i,a:T((0,0,1.19))@R('Z',i*7),
              lambda i,a:(a.event,a.event,.1*a.event+1.32*phase(key,i)*a.event) if a.mode==key else 0)
        p=fx('肩侧光翼')
        for s in (-1,1):
            with p.local(S(s,1,1)):
                for j in range(4):
                    p.path([(19.46,6.36,6.1-j*3),(31.73,11.39,9.26-j*4),
                          (39.61,20.24,15.83-j*5),(52.18-j*3.46,31.76,27.48-j*6.48)],
                          [.11,1.49,1.82-.19*j,.07],'b' if j==1 else 'a',9)
        apply(p,lambda i,q:T(q.pose.start('UpperChest')),lambda i,q:q.event if q.mode==key else 0)
    if uid=='A117':
        p=fx('蓄力 · 聚焦环')
        for j in range(4):
            ring(p,0,6.23,j*pi/2,j*pi/2+1.09,.48,'b',X)
        p.hoop(O,X,4.63,.23,'c')
        for j in range(3):
            with p.local(R('X',120*j)):
                p.path([(-28,0,2.73),(-16,0,3.41),(-7,0,2.91),(0,0,0)],[.08,.83,.51,.05],'a')
        apply(p,lambda i,q:q.get(m,'Weapon')@T(m.tip)@R('X',9*i),
             lambda i,q:lift(phase('zoom',i),0,.7,.84,1) if q.mode=='zoom' else 0)
    if uid in ('A097','A121'):
        key='skill' if uid=='A097' else 'alt'
        p=fx('觉醒 · 冲击锥' if uid=='A097' else '暴怒 · 飞散光点')
        for j in range(12):
            with p.local(R('X',30*j)):
                r=17+7.61*(j%3)
                p.path([(0,0,0),(15,0,6.14),(26,1.19,12.31),
                        (53.7+6.71*(j%3),2.74,r)],
                       [.36,1.46,1.27,.05],('a','b','c')[j%3])
                p.orb((45+6.71*(j%3),1.4,r*.78),(1.74,.79,.79),'c',9,5)
        for j in range(3):
            p.hoop((3.41+12.36*j,0,0),X,9.87+7.64*j,.93-j*.21,'b' if j%2 else 'a',38)
        apply(p,lambda i,q:q.get(m,'Weapon')@T(m.tip)@R('X',7*i),
              lambda i,q:q.event if q.mode==key else 0)
    if uid=='A120':
        p=fx('能量刃 · 挥切')
        for j in range(3):
            p.path([(-18,0,-2),(-6,0,-7.45-j*1.55),(16,0,-5.57-j*1.91),(37.62,0,.53)],
                   [.07,1.18,1.3,.05],('a','c','b')[j])
        p.hoop(O,X,6.84,.81,'b')
        apply(p,lambda i,q:q.get(m,'Weapon')@T(m.tip-Z*3.36),
              lambda i,q:q.event if q.mode=='alt' else 0)
    if uid in ('A051','A083','A093'):
        p=fx('下挂 · 远射')
        p.orb(O,2.21,'c')
        p.tube(-X*17,O,.051,'b',12,end=1.2)
        def fly(i,q):
            u=clamp((phase('alt',i)-.46)/.44)
            return q.get(m,'Weapon')@T(m.tip+V((142*u-19,0,-5.67+35*u-39*u*u)))@R('Y',34*u-12)
        apply(p,fly,lambda i,q:lift(phase('alt',i),.42,.49,.75,.91))
    if uid in ('C035','C038') and m.side<0:
        p=fx('烈风 · 直线旋转' if uid=='C035' else '旋风 · 周围')
        for j in range(8):
            a=j*.54
            r=10+j*3.46 if uid=='C035' else 36+j*4.64
            ring(p,j*8.87,r,a,a+1.57*pi,.62+.59*(j%3),('a','b','c','b')[j%4])
            with p.local(R('Z',j*45)):
                p.path([(8,-1,0),(r,-2,19.4),(r+6.4,3.6,45.2),(r+6.7,16,68.6)],
                        [.09,1.09,.49,.04],'a')
        def path(i,q):
            u=clamp((phase('power',i)-.34)/.59)
            return T((0,-31-92*u if uid=='C035' else -6.5,48.1 if uid=='C035' else 17.43))@R('Z',i*33)
        apply(p,path,lambda i,q:lift(phase('power',i),.29,.51,.77,.961))
        if uid=='C035':
            p=fx('刃具 · 合体环')
            p.tube(-X*3.67,X*3.67,3.34,'gunmetal',16)
            for j in (-2.31,0,2.31):p.hoop(X*j,X,3.35,.48,'b',24)
            def join(i,q):return q.get(m,'Weapon')@T(-X*13.04)
            apply(p,join,lambda i,q:lift(phase('link',i),.22,.31,.68,.77))
