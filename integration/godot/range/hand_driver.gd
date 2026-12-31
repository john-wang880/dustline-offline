## The main driver continues to play aim, fire and switch actions. A reload
## carrying an explicit hand index overrides that hand's branch only.
extends "../trial/motion_driver.gd"

var layer_revision:=0
var load_weight:=0.0
var hand_frames:Array[int]=[-1,-1]
var hand_spans:Array[float]=[0.0,0.0]
var samples:Array[Array]=[]
var branches:=[[],[]]
var fittings:=[[],[]]
var repeat_beam:=false

func configure(state:Weapon, body:Actor, other:Actor=null) -> Error:
    samples.clear()
    hand_frames.fill(-1)
    hand_spans.fill(0.0)
    branches=[[],[]]
    fittings=[[],[]]
    load_weight=0.0
    repeat_beam=false
    layer_revision+=1
    return super.configure(state,body,other)

func _on_weapon(e:Dictionary) -> void:
    if e.type=="reload" and e.has("hand") and weapon.has_method("hand_loading") and hero.record.clips.has("reload"):
        hand_spans[int(e.hand)]=float(e.span)
        return
    super._on_weapon(e)

func _on_mutation(e:Dictionary) -> void:
    if e.kind=="beam":
        # A complete charge-up is longer than the minimum firing interval.
        # Consecutive shots resume the pulse instead of rewinding the arm.
        repeat_beam=enemy_motion=="beam" and weapon.clock-target_start<target_time
    super._on_mutation(e)
    if e.kind=="beam" and repeat_beam:
        target_time=enemy.estimates.beamWait+0.48
    elif e.kind in ["heavy","light"] and enemy_motion==e.kind:
        target_time=enemy.estimates.heavyWait if e.kind=="heavy" else enemy.estimates.lightWait

func _collect(rig:Skeleton3D,joint:int,indices:Array) -> void:
    indices.append(joint)
    for child in rig.get_bone_children(joint):
        _collect(rig,child,indices)

func _sample_hands() -> void:
    var rig:=hero.skeleton
    for hand in 2:
        var suffix:=".L" if not hand else ".R"
        var shoulder:=rig.find_bone("Shoulder"+suffix)
        if shoulder<0:
            return
        _collect(rig,shoulder,branches[hand])
        for socket in rig.find_children("*","BoneAttachment3D",true,false):
            if socket.bone_name=="Hand"+suffix:
                fittings[hand].append_array(socket.find_children("*","Node3D",true,false))
    # Sample the same GLB used for playback, including the detachable feed,
    # rigid weapon, animated lights and the entire preparation and recovery.
    var action:=hero.selected
    var restore:=hero.frame_number()
    var take: Dictionary=hero.record.clips.reload
    hero.play_take("reload",false)
    hero.pause()
    for frame in range(int(take.start),int(take.end)+1):
        hero.seek_frame(frame)
        var result:=[]
        for hand in 2:
            var sample:Array[Transform3D]=[]
            for bone in branches[hand]:
                if bone==branches[hand][0]:
                    sample.append(rig.get_bone_global_pose(bone))
                else:
                    sample.append(rig.get_bone_pose(bone))
            for piece in fittings[hand]:
                sample.append(piece.transform)
            result.append(sample)
        samples.append(result)
    hero.play_take(action,false)
    hero.pause()
    hero.seek_frame(restore)

func hand_progress(hand:int) -> float:
    if hand_spans[hand]<=0 or not weapon.call("hand_loading",hand):
        return -1.0
    var until:float=weapon.get("hand_until")[hand]
    return clampf(1.0-(until-weapon.clock)/float(hand_spans[hand]),0,1)

func _refresh_hero() -> void:
    var layered:bool=hand_frames[0]>=0 or hand_frames[1]>=0
    if layered:
        # The base driver may skip a repeated frame. Reset any prior hand
        # edits before sampling it, including the first frame after cancel.
        hero.seek_frame(hero.frame_number())
    super._refresh_hero()
    if not hand_spans[0] and not hand_spans[1]:
        return
    if samples.is_empty():
        _sample_hands()
    load_weight=0.0
    for hand in 2:
        var t:=hand_progress(hand)
        var idx:=-1 if t<0.0 or samples.is_empty() else roundi(t*(samples.size()-1))
        if idx!=hand_frames[hand]:
            layer_revision+=1
        hand_frames[hand]=idx
        if idx<0:
            hand_spans[hand]=0.0
            continue
        var weight:=smoothstep(0.03,0.308,t)*(1.0-smoothstep(0.771,0.982,t))
        load_weight=maxf(load_weight,weight)
        var pose:Array=samples[idx][hand]
        var rig:=hero.skeleton
        var i:=0
        for bone in branches[hand]:
            var local: Transform3D=pose[i]
            if i==0:
                # The torso belongs to the other animation. Preserve the
                # sampled shoulder position in the shared skeleton space.
                var parent:=rig.get_bone_parent(bone)
                if parent>=0:
                    local=rig.get_bone_global_pose(parent).affine_inverse()*local
            rig.set_bone_pose(bone,local)
            i+=1
        for piece in fittings[hand]:
            piece.transform=pose[i]
            i+=1

func frame_reload(camera:Camera3D) -> void:
    if load_weight<=0.0 or weapon.id!="A086":
        return
    # Leave room above the firing hand for the hit counter and HP display.
    var view:=Transform3D(Basis(Vector3.UP,PI+0.031)*Basis(Vector3.RIGHT,-0.64),Vector3(0.016,1.524,0.08))
    camera.transform=camera.transform.interpolate_with(view,load_weight)
    camera.fov=lerpf(camera.fov,77.0,load_weight)

func _refresh_enemy() -> void:
    if opponent and enemy and enemy.id=="V008" and enemy_motion=="beam" and repeat_beam:
        var elapsed:=weapon.clock-target_start
        if elapsed<target_time:
            var span:float=maxf(0.01,enemy.estimates.beamWait)
            var t:=lerpf(0.42,0.78,elapsed/span) if elapsed<span else lerpf(0.78,1.0,(elapsed-span)/0.48)
            _at(opponent,"beam",t,true)
            return
    if opponent and enemy and enemy.id=="V006" and enemy_motion in ["gate",""] and (enemy.transfer or enemy.phase):
        # The clip already carries the root to the other beacon. Keep this
        # arrival pose during the active phase and play its exit only once.
        var clip:Dictionary=opponent.record.clips.gate
        var pivot:int=PEAKS[5]
        var f:=float(pivot)
        if enemy.transfer:
            var lead:float=maxf(0.001,enemy.estimates.gateWindup)
            f=lerpf(clip.start,pivot,clampf(1.0-(enemy.transfer.at-enemy.time)/lead,0.0,1.0))
        elif enemy.phase:
            var leave:=smoothstep(0.0,0.59,enemy.intangible-enemy.time)
            f=lerpf(clip.end,pivot,leave)
        _pose(opponent,"gate",roundi(f),true)
        return
    super._refresh_enemy()
