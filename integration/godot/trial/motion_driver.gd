## Map numeric events to the existing animation clips. The sampler never
## spends ammunition, changes HP or duplicates the state machine's timers.
extends RefCounted

const Actor = preload("../archive_actor.gd")
const Weapon = preload("../logic/weapon_state.gd")
const Mutation = preload("../logic/mutation_state.gd")
const PEAKS := [459,517,484,474,513,466,507,596]

var weapon: Weapon
var hero: Actor
var opponent: Actor
var enemy: Mutation
var weapon_motion := ""
var enemy_motion := ""
var flash_frames: Array[int] = []
var hand_indices := [-1,-1]
var right_flash := -1
var hit_frame := 0
var tail_shot := -1
var tail_until := -1.0
var first := 0
var last := 0
var start := 0.0
var duration := 0.0
var delay := 0.0
var target_start := 0.0
var target_time := 0.0
var _last_action := ""
var _last_pose := -1
var _last_enemy := ""
var _last_enemy_frame := -1
var _low_pose := {}
var _saved_pose := {}
var _saved_effects := {}
var _target_down := -10.0
var _advance_time := 0.0

func configure(state: Weapon, body: Actor, other: Actor = null) -> Error:
    if not is_instance_valid(body) or not state:
        return ERR_INVALID_PARAMETER
    if not body.animated or body.id != state.id:
        var loaded := body.show_asset(state.id)
        if loaded != OK:
            return loaded
    if weapon and weapon.event.is_connected(_on_weapon):
        weapon.event.disconnect(_on_weapon)
    _restore_stance()
    weapon = state
    hero = body
    opponent = other
    weapon.event.connect(_on_weapon)
    hero.pause()
    _last_action = ""
    _last_pose = -1
    _last_enemy = ""
    _last_enemy_frame = -1
    weapon_motion = ""
    enemy_motion = ""
    _target_down = -10.0
    _advance_time = 0.0
    tail_shot = -1
    tail_until = -1.0
    flash_frames.clear()
    hand_indices.fill(-1)
    right_flash = -1
    if hero.record.clips.has("shoot"):
        var track := Marshalls.base64_to_raw(hero.record.follow)
        var shoot: Dictionary = hero.record.clips.shoot
        for f in range(int(shoot.start),int(shoot.end)+1):
            if track.decode_s16((f-1)*26+18)>100:
                # The camera looks along +Z. Positive local X is the operator's left.
                # The source take often opens on the opposite side from the first input.
                var side := 0 if track.decode_s16((f-1)*26+12)>0 else 1
                if hand_indices[side]<0:
                    hand_indices[side] = flash_frames.size()
                flash_frames.append(f)
        if weapon.independent_hands and hero.record.clips.has("alt"):
            var alt: Dictionary = hero.record.clips.alt
            for f in range(int(alt.start),int(alt.end)+1):
                if track.decode_s16((f-1)*26+18)>100 and track.decode_s16((f-1)*26+12)<0:
                    right_flash = f
                    break
    var err := _attach_enemy()
    if err != OK:
        return err
    _refresh()
    return OK

func _attach_enemy() -> Error:
    _restore_stance()
    _low_pose.clear()
    if enemy and enemy.event.is_connected(_on_mutation):
        enemy.event.disconnect(_on_mutation)
    enemy = weapon.enemy
    if enemy:
        enemy.event.connect(_on_mutation)
    if not is_instance_valid(opponent):
        return OK
    opponent.visible = enemy != null
    if not enemy:
        return OK
    if opponent.id != enemy.id or not opponent.animated:
        var err := opponent.show_asset(enemy.id)
        if err != OK:
            return err
        _last_enemy_frame = -1
        _last_enemy = ""
    opponent.pause()
    return OK

# The shield clip contains the arms and folded panels. Use the same rig's
# planted crouch for the pelvis and both legs when the target ducks.
func _cache_stance(body: Actor) -> void:
    body.play_take("low",false)
    body.pause()
    var clip: Dictionary = body.record.clips.low
    body.seek_frame(roundi(lerpf(clip.start,clip.end,0.5)))
    for joint in ["Hips","UpperLeg.L","LowerLeg.L","Foot.L","Toes.L","UpperLeg.R","LowerLeg.R","Foot.R","Toes.R"]:
        var i := body.skeleton.find_bone(joint)
        if i >= 0:
            _low_pose[i] = body.skeleton.get_bone_pose(i)

func _lower_shield(body: Actor) -> void:
    var rig := body.skeleton
    var hip := rig.find_bone("Hips")
    if hip<0:
        return
    var standing := rig.get_bone_global_pose(hip).origin
    for i in _low_pose:
        _saved_pose[i] = rig.get_bone_pose(i)
        rig.set_bone_pose(i,_low_pose[i])
    var shift := rig.get_bone_global_pose(hip).origin-standing
    for piece in body.model.find_children("*FX*","Node3D",true,false):
        _saved_effects[piece] = piece.position
        piece.position += shift

func _restore_stance() -> void:
    if _saved_pose.is_empty():
        return
    if is_instance_valid(opponent) and is_instance_valid(opponent.skeleton):
        for i in _saved_pose:
            opponent.skeleton.set_bone_pose(i,_saved_pose[i])
        for piece in _saved_effects:
            if is_instance_valid(piece):
                piece.position = _saved_effects[piece]
    _saved_pose.clear()
    _saved_effects.clear()

func _pose(body: Actor, key: String, f: int, other: bool = false) -> void:
    if not body or not body.animated or not body.record.clips.has(key):
        return
    var clip: Dictionary = body.record.clips[key]
    f = clampi(f,int(clip.start),int(clip.end))
    var low: bool = other and key=="block" and enemy.crouched and body.record.clips.has("low")
    if other:
        if _last_enemy == key and _last_enemy_frame == f and low==(not _saved_pose.is_empty()):
            return
        _restore_stance()
        if low and _low_pose.is_empty():
            _cache_stance(body)
        _last_enemy = key
        _last_enemy_frame = f
    else:
        if _last_action == key and _last_pose == f:
            return
        _last_action = key
        _last_pose = f
    if body.selected != key:
        body.play_take(key,false)
        body.pause()
    body.seek_frame(f)
    if low:
        _lower_shield(body)

func _at(body: Actor, key: String, t: float, other: bool = false) -> void:
    var clip: Dictionary = body.record.clips[key]
    _pose(body,key,roundi(lerpf(clip.start,clip.end,clampf(t,0,1))),other)

func _motion(key: String, seconds: float = 0.0, a: float = 0.0, b: float = 1.0) -> void:
    if not hero.record.clips.has(key):
        return
    var clip: Dictionary = hero.record.clips[key]
    weapon_motion = key
    start = weapon.clock
    first = roundi(lerpf(clip.start,clip.end,a))
    last = roundi(lerpf(clip.start,clip.end,b))
    duration = seconds if seconds>0 else maxf(0.04166667,absf(last-first)/24.0)
    delay = 0
    hit_frame = -1

func _shot(e: Dictionary) -> void:
    if hero.record.clips.has("pull"):
        _motion("pull",0.46,0.64,1.0)
        return
    var independent: bool = weapon.independent_hands and int(e.hand) == 1 and hero.record.clips.has("alt")
    var key := "alt" if independent else "shoot"
    _motion(key, clampf(1.0/maxf(weapon.rate,0.1),0.085,0.54))
    if independent:
        var row: Dictionary = hero.record.clips.alt
        if right_flash>0:
            hit_frame = right_flash
            first = mini(last,right_flash+1)
            delay = minf(1.0/24.0,duration*0.48)
        else:
            first = int(row.start)+roundi((row.end-row.start)*0.49)
        return
    if flash_frames.is_empty():
        return
    var index := 0
    if weapon.w.paired or weapon.independent_hands:
        index = maxi(0,hand_indices[int(e.hand)])
    # A full take can contain a burst. Use one flash per numeric fire event.
    hit_frame = flash_frames[index]
    first = hit_frame+1
    if index+1<flash_frames.size():
        last = flash_frames[index+1]-1
        if first>last:
            first = flash_frames[-1]+1
            last = mini(first+2,int(hero.record.clips.shoot.end))
    else:
        last = mini(first+9,int(hero.record.clips.shoot.end))
    delay = minf(1.0/24.0,duration*0.48)

func _on_weapon(e: Dictionary) -> void:
    match e.type:
        "fire":
            _shot(e)
        "reload":
            if weapon_motion=="shoot" and hit_frame>0 and absf(weapon.clock-start)<0.000001:
                tail_shot = hit_frame
                tail_until = weapon.clock+minf(1.0/24.0,e.span*0.09)
            _motion("nock" if hero.record.clips.has("nock") else "reload",e.span)
        "switch":
            if e.message.begins_with("已中断"):
                weapon_motion = ""
            else:
                _motion("draw",maxf(0.04,weapon.ready_at-weapon.clock))
        "form":
            if weapon.id == "C035":
                _motion("link",maxf(0.04,weapon.ready_at-weapon.clock),0.0 if weapon.combined else 0.55,0.51 if weapon.combined else 1.0)
            elif weapon.w.secondary == "tip":
                _motion("tip")
            elif hero.record.clips.has("zoom"):
                _motion("zoom",0.40,0.0 if weapon.zoom else 0.53,0.53 if weapon.zoom else 1.0)
            else:
                _motion("alt",0.6)
        "skill":
            # A loadout ability is reported on the HUD. A weapon's secondary
            # take can be a melee hit, unrelated to placing a medical pack.
            if weapon.gold and weapon.gold.skill and weapon.challenge and not weapon.w.fSkill and e.message.begins_with(weapon.gold.book.skills[weapon.gold.skill].label):
                return
            if weapon.w.secondary in ["grenade","underbarrel"]:
                _motion("alt",0.58)
            else:
                _motion("skill" if hero.record.clips.has("skill") else "alt")
        "down":
            weapon_motion = ""
            tail_shot = -1
            tail_until = -1.0
        "revive":
            _motion("draw",maxf(0.04,weapon.timing.swap))
        "swing":
            if weapon.id=="C032" and not e.alt:
                # Eight damage pulses per second share a single braced grip.
                _motion("slash",0.36,0.46,1.0)
                return
            var key := "power" if e.alt and weapon.melee else "alt" if e.alt else "slash"
            _motion(key,maxf(0.18,weapon.primary_ready-weapon.clock))
            delay = minf(e.lag,duration*0.9)
        "throw":
            _motion("throw",0.55*weapon.features.quickFuseScale if e.get("quick") else 0.55,0.49,1.0)
        "hold":
            if weapon.id=="C032":
                if weapon.saw_start>=0:
                    _motion("slash",weapon.values.sawWarm,0.0,0.46)
                else:
                    _motion("slash",0.31,0.46,1.0)
            elif hero.record.clips.has("spin"):
                _motion("spin",weapon.timing.spin)
        "impact":
            if enemy and weapon.hp == 0:
                _target_down = weapon.clock
                _enemy_take("down",0.64)
            elif enemy and not enemy.shield and not enemy.active_now and not enemy.shell and enemy.transfer.is_empty():
                if enemy_motion.is_empty() or enemy_motion == "hit":
                    _enemy_take("hit",0.27)

func _enemy_take(key: String, seconds: float = 0.0) -> void:
    if not is_instance_valid(opponent) or not opponent.animated or not opponent.record.clips.has(key):
        return
    var clip: Dictionary = opponent.record.clips[key]
    enemy_motion = key
    target_start = weapon.clock
    target_time = seconds if seconds > 0 else (float(clip.end)-float(clip.start))/24.0

func _on_mutation(e: Dictionary) -> void:
    match e.kind:
        "evolve":
            if opponent and opponent.show_asset("V008")==OK:
                opponent.pause()
                _last_enemy = ""
                _enemy_take("evolve")
        "switch","beam","heavy","light","howl","snare","gate","whirl","ward","fade","shell":
            _enemy_take(e.kind)
        "block":
            _enemy_take("block",0.58)
        "energy":
            _enemy_take("block",0.36)
        "break","cancel":
            enemy_motion = ""


func _refresh_hero() -> void:
    var now := weapon.clock
    var age := now-start
    if weapon.gold and not weapon.gold.alive:
        _at(hero,"aim",0.5)
        return
    if now<tail_until and tail_shot>0:
        _pose(hero,"shoot",tail_shot)
        return
    if weapon.id=="C032" and weapon.saw_running and weapon.held:
        var phase: float = (now-weapon.saw_start-weapon.values.sawWarm)*weapon.rate
        _at(hero,"slash",0.46+0.037*sin(phase*TAU))
        return
    if weapon.thrown and weapon.held and weapon.ammo > 0:
        _at(hero,"throw",minf(0.44,0.44*(now-_advance_time)/0.45))
        return
    if hero.record.clips.has("pull") and weapon.held and weapon.charge_start >= 0:
        _at(hero,"pull",0.56*weapon.charge)
        return
    if weapon.held and weapon.charge_start >= 0.0 and weapon.id!="A117" and not flash_frames.is_empty():
        var a := int(hero.record.clips.shoot.start)
        _pose(hero,"shoot",roundi(lerpf(a,flash_frames[0]-1,weapon.charge)))
        return
    if weapon_motion != "" and age < duration:
        if hit_frame >= 0 and age < delay:
            _pose(hero,weapon_motion,hit_frame)
            return
        var f := age/duration
        if hit_frame >= 0:
            f = (age-delay)/maxf(0.001,duration-delay)
        elif delay > 0.00001 and weapon_motion in ["power","alt","slash"]:
            if age <= delay:
                f = 0.46*age/delay
            else:
                f = 0.46+0.54*(age-delay)/maxf(0.001,duration-delay)
        _pose(hero,weapon_motion,roundi(lerpf(first,last,clampf(f,0,1))))
        return
    weapon_motion = ""
    if weapon.thrown and not weapon.ammo:
        _at(hero,"recover",clampf((age-duration)/0.63,0,1))
    elif weapon.combined and hero.record.clips.has("link"):
        _at(hero,"link",0.51)
    elif weapon.zoom and hero.record.clips.has("zoom"):
        _at(hero,"zoom",0.53)
    elif weapon.spool>0.1 and hero.record.clips.has("spin"):
        _at(hero,"spin",fposmod(now,1.0))
    else:
        _at(hero,"aim",0.5+0.48*sin(now*2.04))

func _refresh_enemy() -> void:
    if not is_instance_valid(opponent) or not enemy or not opponent.animated:
        return
    if opponent.id != enemy.id:
        if _attach_enemy() != OK:
            return
        enemy_motion = ""
    var age := weapon.clock-target_start
    var peak: int = PEAKS[int(enemy.id.right(1))-1]
    var ability: String = enemy.actor.ability
    if enemy_motion != "" and age < target_time:
        var f := clampf(age/maxf(0.01,target_time),0,1)
        if enemy_motion == "block":
            f = lerpf(0.0,0.54,f) if enemy.shield else lerpf(0.54,1.0,f)
        if enemy_motion in ["ward","fade","whirl"] and enemy.active_now:
            var clip: Dictionary = opponent.record.clips[enemy_motion]
            var frame := roundi(lerpf(clip.start,peak,minf(1.0,f*1.8)))
            _pose(opponent,enemy_motion,frame,true)
        else:
            _at(opponent,enemy_motion,f,true)
        return
    enemy_motion = ""
    if enemy.shield or (enemy.active_now and ability in ["fade","ward","whirl","gate"]):
        _pose(opponent,ability,peak,true)
    elif enemy.shell and opponent.record.clips.has("shell"):
        _at(opponent,"shell",0.48,true)
    elif enemy.weapon == "beam":
        _at(opponent,"switch",0.94,true)
    elif enemy.id=="V005" and enemy.crouched and opponent.record.clips.has("low"):
        _at(opponent,"low",0.5+0.42*sin(weapon.clock*2.1),true)
    else:
        _at(opponent,"guard",0.52+0.34*sin(weapon.clock*2.51),true)

func _refresh() -> void:
    if weapon.enemy != enemy:
        if _attach_enemy()!=OK:
            return
        if weapon.clock-_target_down>0.65:
            enemy_motion = ""
    _refresh_hero()
    _refresh_enemy()

func advance(dt: float) -> void:
    if weapon and weapon.advance(dt):
        _refresh()

func down(key: String) -> bool:
    if not weapon:
        return false
    if key == "left" and not weapon.held:
        _advance_time = weapon.clock
    var ok := weapon.down(key)
    _refresh()
    return ok

func up(key: String) -> bool:
    if not weapon:
        return false
    var saw := key=="left" and weapon.id=="C032" and weapon.saw_start>=0
    var warming := saw and not weapon.saw_running
    var ok := weapon.up(key)
    if ok and saw:
        if warming:
            var amount := clampf((weapon.clock-_advance_time)/maxf(duration,0.01),0,1)
            _motion("slash",0.15,0.46*amount,0.0)
        else:
            _motion("slash",0.31,0.46,1.0)
    _refresh()
    return ok

func tap(key: String) -> bool:
    var accepted := down(key)
    up(key)
    return accepted

func enemy_use() -> bool:
    var accepted := weapon.activate_enemy()
    _refresh()
    return accepted

func enemy_evolve() -> bool:
    var accepted := weapon.enemy_evolve()
    _refresh()
    return accepted

func enemy_attack(heavy: bool = false) -> Dictionary:
    if not enemy:
        return {}
    var result := enemy.strike({"hero":true,"distance":[1.5,6.0,14.0][weapon.distance],
        "wall":weapon.wall,"heavy":heavy})
    _refresh()
    return result

func stop() -> void:
    if weapon:
        weapon.stop()
        _refresh()

func detach() -> void:
    _restore_stance()
    _low_pose.clear()
    if weapon and weapon.event.is_connected(_on_weapon):
        weapon.event.disconnect(_on_weapon)
    if enemy and enemy.event.is_connected(_on_mutation):
        enemy.event.disconnect(_on_mutation)
    weapon = null
    enemy = null
    hero = null
    opponent = null
