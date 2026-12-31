## Run range.tscn with F6. The scene needs only the current Godot Live tree,
## its own relative model directory and an installed Archive 16 trial font.
extends Control

const Rules = preload("../logic/archive_rules.gd")
const Actor = preload("../archive_actor.gd")
const Driver = preload("hand_driver.gd")
const View = preload("../trial/presentation.gd")
const Volume = preload("target_volume.gd")
const RangeShot = preload("range_shot.gd")
const Bay = preload("bay.gd")
const Hud = preload("hud.gd")
const Console = preload("console.gd")
const Impacts = preload("impacts.gd")
const TargetFX = preload("target_fx.gd")
const CompactSkin = preload("compact_skin.gd")
const ViewMotion = preload("view_motion.gd")
const DISTANCES := [1.72,4.5,10.0,18.0]
const LIMBS := ["胸部","头部","腿部","腹部"]
const START := Vector3(0,1.49,4.5)

var font := FontFile.new()
var space: Bay
var camera: Camera3D
var avatar := Actor.new()
var foe: Actor
var arms: View
var hud: Hud
var panel: Console
var fx: Impacts
var response:=TargetFX.new()
var book := Rules.new()
var driver := Driver.new()
var shot: RangeShot
var volume: Volume
var weapon_ids := PackedStringArray()
var enemy_ids := PackedStringArray()
var weapon := "A002"
var target := "V005"
var serum := true
var late := false
var crouched := false
var enabled := false
var patrol := false
var path_phase := 0.0
var motion := ViewMotion.new()
var rest_pose := Transform3D.IDENTITY
var jump_speed := 0.0
var jump_height := 0.0
var crouch_delta := 0.0
var lightweight := false
var classic := false
var challenge_weapons := false
var arm_skin := CompactSkin.new()
var foe_skin := CompactSkin.new()
var last_slots := {}
var held := {}
var captured := false
var resume_capture := false
var standard_resolution := 1.0
var yaw := 0.0
var pitch := 0.0
var foot := START
var previous_frame := -1
var previous_layer := -1
var notice := ""
var notice_until := -1.0
var hit_at := -5.0
var hit_point := Vector3.ZERO
var hit_value := 0
var hit_part := -1
var hit_scale := 1.0
var exercise := ""
var instruction := ""
var down_at := -5.0

func _ready() -> void:
    standard_resolution=get_viewport().scaling_3d_scale
    var directory := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--root="):
            directory=arg.trim_prefix("--root=")
    font.data=FileAccess.get_file_as_bytes("res://trial/Trial.otf")
    theme=Theme.new()
    theme.default_font=font
    theme.default_font_size=15
    var status := avatar.configure(directory)
    if status==OK:
        status=book.configure(avatar.catalog if avatar.catalog.has("gold") else {})
    if status!=OK:
        avatar.free()
        _fault("索引读取失败。请保留 Live 模型和动作目录。",status)
        return
    for code in book.weapon_ids():
        if avatar.catalog.items.get(code,{}).has("animation"):
            weapon_ids.append(code)
    for code in book.mutation_ids():
        if avatar.catalog.items.get(code,{}).has("animation"):
            enemy_ids.append(code)
    if weapon_ids.is_empty() or enemy_ids.is_empty():
        avatar.free()
        _fault("缺少持械或变异体动作。请使用完整解压的 Live 包。",ERR_DOES_NOT_EXIST)
        return
    if weapon not in weapon_ids:
        weapon=weapon_ids[0]
    if target not in enemy_ids:
        target=enemy_ids[0]
    space=Bay.new()
    camera=Camera3D.new()
    foe=Actor.new()
    foe.catalog=avatar.catalog
    foe.directory=avatar.directory
    arms=View.new()
    hud=Hud.new()
    panel=Console.new()
    fx=Impacts.new()
    volume=Volume.new(foe,camera)
    add_child(space)
    space.build(font)
    space.add_child(foe)
    space.add_child(fx)
    fx.setup(camera)
    space.add_child(response)
    response.setup(camera)
    space.add_child(camera)
    camera.current=true
    camera.near=0.035
    camera.far=47
    camera.position=foot
    camera.fov=56
    arms.size=Vector2(1280,800)
    add_child(arms)
    arms.mount(avatar)
    arms.view.msaa_3d=Viewport.MSAA_DISABLED
    add_child(hud)
    hud.setup(self)
    add_child(panel)
    panel.setup(self)
    for id in weapon_ids:
        if not last_slots.has(id[0]) or id in ["A002","B028","C035","D004"]:
            last_slots[id[0]]=id
    equip(weapon,target)
    if enabled:
        relocate(1)

func _refresh_arms(model: Node3D) -> void:
    # GL compatibility may upload skin matrices a frame after an on-demand
    # viewport was redrawn. Refresh even if the new weapon is paused in aim.
    if DisplayServer.get_name()=="headless":
        return
    await RenderingServer.frame_post_draw
    if enabled and is_instance_valid(model) and model==avatar.model:
        arms.view.render_target_update_mode=SubViewport.UPDATE_ONCE

func _fault(reason: String, status: Error) -> void:
    enabled=false
    if captured:
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if hud:
        hud.hide()
        panel.hide()
    var label := Label.new()
    label.text=reason+"  "+error_string(status)
    label.position=Vector2(45,60)
    add_child(label)

func allowed(code: String) -> bool:
    return not challenge_weapons or code not in ["D002","D004"]

func equip(code: String, strain: String) -> bool:
    if code not in weapon_ids or strain not in enemy_ids:
        return false
    if not allowed(code):
        _note(code+"    挑战不可用")
        return false
    stop()
    var params := {"mutant":strain, "ideal":false, "withSerum":serum, "late":late, "crouched":crouched and strain=="V005"}
    var mount := avatar.id!=code
    params.goldProfile="2016" if classic else "strong"
    var fresh := RangeShot.new(book.data,code,"challenge" if challenge_weapons else "bio",params)
    if challenge_weapons:
        # This custom practice combines challenge weapon handling with the
        # same animated V target. It is independent of the trial loadout.
        fresh.mutant=strain
        fresh.clear_target()
    fresh.volume=volume
    var result := driver.configure(fresh,avatar,foe)
    if result!=OK:
        _fault("模型加载失败。请核对相对路径及文件版本。",result)
        return false
    if shot:
        shot.event.disconnect(_on_event)
    weapon=code
    target=strain
    exercise=""
    instruction=""
    last_slots[code[0]]=code
    shot=fresh
    shot.event.connect(_on_event)
    # Body, helmet and harness are not part of the foreground. Keep the full
    # rig with both sleeves, animated fingers, detachable parts and effects.
    for node in avatar.model.find_children("*","MeshInstance3D",true,false):
        var key := String(node.name)
        if key.begins_with("P") and key.length()>8 and key.substr(1,3).is_valid_int():
            node.visible = key.substr(5,2) in ["04","05"]
    foe.position=Vector3.ZERO
    space.pad.position=foe.position
    space.shade.position=foe.position
    fx.reset()
    response.reset()
    fx.foreground(avatar.model,code)
    motion.reset()
    path_phase=0
    enabled=true
    hit_at=-5.0
    hit_scale=1.0
    down_at=-5.0
    notice_until=-1.0
    previous_frame=-1
    _paint(true)
    if mount:
        _refresh_arms(avatar.model)
    panel.sync()
    return true

func select_weapon(code: String) -> void:
    var was_melee := shot.melee
    if not equip(code,target):
        return
    if shot.melee and volume.range_m>2.25:
        relocate(0)
    elif was_melee and not shot.melee and volume.range_m<2.25:
        relocate(1)
    else:
        refocus()
    _note("已装备  "+shot.w.name)

func select_foe(code: String) -> void:
    if equip(weapon,code):
        refocus()

func next_weapon(change: int) -> void:
    var index := posmod(weapon_ids.find(weapon)+change,weapon_ids.size())
    while not allowed(weapon_ids[index]):
        index=posmod(index+change,weapon_ids.size())
    select_weapon(weapon_ids[index])

func quality(low: bool) -> void:
    lightweight=low
    arms.stretch_shrink=2 if low else 1
    get_viewport().scaling_3d_scale=0.56 if low else standard_resolution
    _paint(true)
    _refresh_arms(avatar.model)

func relocate(slot: int) -> void:
    if shot.deployed:
        _note("收起支架后可移动")
        return
    foot=Vector3(0,START.y,DISTANCES[slot])
    jump_speed=0
    jump_height=0
    crouch_delta=0
    motion.reset_gait()
    shot.moving=false
    camera.position=foot
    refocus()

func refocus() -> void:
    shot.synchronize()
    var line := volume.center()-camera.global_position
    yaw=atan2(-line.x,-line.z)
    pitch=asin(line.normalized().y)
    _camera()
    _paint(true)

func _camera() -> void:
    camera.position=foot+Vector3.UP*(jump_height-crouch_delta)
    camera.rotation=Vector3(pitch,yaw,0)
    motion.lens(shot.zoom,0.0,shot.single_optic)
    camera.fov=motion.fov
    shot.synchronize()

func _on_event(event: Dictionary) -> void:
    # Underbarrel shells are skill events with their own ray samples. A
    # launcher produces a world-space projectile in RangeShot._alt instead.
    if event.type=="fire" or (event.type=="skill" and shot.w.secondary=="underbarrel" and event.get("bulletCount",0)>0):
        var hand:=int(event.get("hand",-1)) if shot.independent_hands or shot.w.paired else -1
        for sample in shot.volley:
            fx.shot(sample,shot.clock,shot.zoom>0,hand,shot.id=="A097" and event.get("visual","")=="H003")
    match event.type:
        "throw":
            shot.launched_quick=event.get("quick",false)
            if shot.launched_quick:
                held.erase("left")
                _note("右键    快速投掷")
        "swing":
            if event.message in ["烈风","龙卷风","一闪"]:
                _note(event.message)
        "impact":
            hit_at=shot.clock
            hit_point=shot.contact.get("point",volume.center())
            hit_value=event.amount
            hit_part=shot.contact.get("part",-1)
            if event.get("label","").begins_with("直线贯穿"):
                fx.shot(shot.contact,shot.clock,false,-1,true)
            if event.get("label","").begins_with("烈风"):
                fx.gale(hit_point,shot.clock)
            var recent: Dictionary=shot.enemy.history.back() if shot.enemy.history else {}
            hit_scale=recent.get("scale",1.0) if recent.get("kind")=="hit" else 1.0
            fx.hit(hit_point,shot.clock,shot.blast_at==shot.clock,hit_scale<1.0)
            if hit_value>0 or hit_scale<1.0:
                var blast:bool=shot.blast_at==shot.clock
                response.impact(foe,shot.clock,volume.center() if blast else hit_point,hit_part,hit_scale<1.0,blast)
        "kill":
            down_at=shot.clock
            _note(event.message)
        "form","supply","ready","warning","skill","reload","lock","misfire","enemy","switch","miss","setup":
            if event.type=="reload" and event.has("hand"):
                # The two on-screen timers carry the live remaining time.
                notice_until=-1.0
            else:
                _note(event.message)
            if event.type=="miss" and shot.blast_at==shot.clock:
                fx.hit(shot.landing,shot.clock,true,false)
            elif event.type=="miss" and event.message.begins_with("烈风"):
                fx.gale(shot.contact.point,shot.clock)

func _note(text: String) -> void:
    notice=text
    notice_until=shot.clock+1.25

func press(key: String) -> bool:
    if not enabled or panel.visible or held.has(key):
        return false
    if key=="left" and shot.w.secondary=="hold" and not shot.right_held:
        _note("先按住右键，再按左键")
        return false
    if key=="right" and shot.mount_available and not shot.deployed and (jump_speed!=0 or jump_height>0):
        _note("落地后可架枪")
        return false
    held[key]=true
    _camera()
    var accepted := driver.down(key)
    if key=="right" and shot.deployed:
        motion.reset_gait()
    _paint()
    return accepted

func release(key: String) -> void:
    if not enabled or not held.has(key):
        return
    held.erase(key)
    _camera()
    driver.up(key)
    _paint()

func command(key: String) -> void:
    if not enabled:
        return
    if key in ["g","t","e"] and shot.clock<shot.spawn_at:
        _note("目标已击破")
        return
    _camera()
    match key:
        "g":
            if shot.enemy.id=="V002":
                # Use the original radius at real range. The numeric sandbox
                # samples distances 1.5, 6 and 14 for its three presets.
                shot.distance=1 if volume.range_m<=shot.enemy.rules.howlRadius else 2
            driver.enemy_use()
        "t":
            var out := shot.enemy.strike({"hero":true,"distance":volume.range_m,"heavy":Input.is_key_pressed(KEY_SHIFT)})
            driver.advance(0.0)
            if out:
                _note(out.text+"    "+str(out.damage) if out.hit else out.text)
            else:
                _note("对手攻击冷却中")
        "e":
            if shot.enemy.id=="V007":
                if "V008" not in enemy_ids:
                    _note("当前包缺少终极母体")
                    return
                if not shot.enemy.late:
                    shot.enemy.final_stage(shot.enemy.rules.ultimateAt)
                    shot.late=true
                    shot.sync_enemy()
                if driver.enemy_evolve():
                    # Keep the drawer, respawns and subsequent equipment changes
                    # on the same target as the actual 3D actor.
                    target=shot.enemy.id
                    shot.mutant=target
                    panel.sync()
                    _note("终极母体    G 切换射线    T 攻击")
                refocus()
            else:
                _note("选择母体后可进化")
        "p": shot.prime()
        "ability":
            if shot.w.fSkill:
                driver.tap("f")
            elif not held.has("right"):
                driver.tap("right")
        "focus": refocus()
        "reset":
            var lesson := exercise
            var detail := instruction
            equip(weapon,target)
            exercise=lesson
            instruction=detail
            refocus()
        "r","q":
            if shot.thrown:
                if shot.ammo==0 and not shot.pending_blast:
                    # A new grenade has its own fuse and input state. The
                    # numeric sandbox normally creates a new state here.
                    if "quick_throw" in shot:
                        shot.set("quick_throw",false)
                    shot.launched_quick=false
                    shot.release_at=-1.0
                    held.erase("left")
                    shot._earn(shot.max_ammo)
                    driver.tap("q")
                    _note("投掷物已补充")
                else:
                    _note("投掷完成后可补充")
            else:
                var interrupted: bool=key=="q" and (not shot.loading.is_empty() or driver.load_weight>0)
                driver.tap(key)
                if interrupted and shot.loading.is_empty():
                    _note("已中断装填    切回 %.2f 秒" % (shot.ready_at-shot.clock))
        _: driver.tap(key)
    _paint()

func _paint(force: bool=false) -> void:
    _camera()
    arm_skin.show(avatar.model,lightweight,true,force)
    foe_skin.show(foe.model,lightweight,false,force)
    var frame := avatar.frame_number()
    var layered:=previous_layer!=driver.layer_revision
    if frame!=previous_frame or layered or force:
        previous_frame=frame
        previous_layer=driver.layer_revision
        arms.draw_pose(4,force or layered)
        var paired: bool=shot.melee or shot.w.paired or shot.independent_hands
        if paired:
            arms.camera.fov+=9
        arms.camera.rotate_object_local(Vector3.RIGHT,0.05 if paired else 0.17)
        if not paired:
            arms.camera.rotate_object_local(Vector3.UP,0.045)
        # Keep the trigger hand, magazine and support hand within the crop.
        # A drawn vertical bow needs extra horizontal clearance at centre.
        arms.camera.translate_object_local(Vector3(0,0,0.12))
        arms.camera.rotate_object_local(Vector3.RIGHT,-0.04)
        if shot.w.secondary=="tip":
            arms.camera.rotate_object_local(Vector3.UP,0.365)
        elif weapon.begins_with("B") and not paired:
            var offset := 0.33 if weapon=="B028" else 0.155 if weapon in ["B019","B021"] else 0.059
            arms.camera.rotate_object_local(Vector3.UP,offset)
        elif shot.thrown:
            # The resting grenade is at waist height. Follow the early arm
            # movement before the hand passes over the shoulder.
            var lift := 1.0
            if avatar.selected=="throw":
                var throw_clip: Dictionary = avatar.record.clips["throw"]
                var t := inverse_lerp(throw_clip.start,throw_clip.end,frame)
                lift=1.0-smoothstep(0.11,0.45,t)
            elif not shot.ammo:
                lift=0.0
            arms.camera.rotate_object_local(Vector3.RIGHT,-0.61*lift)
        elif avatar.selected=="reload" and weapon.begins_with("A") and not paired:
            # The loose magazine is carried below the firing crop. Ease out
            # to include the support hand while the rifle turns on its side.
            var clip: Dictionary=avatar.record.clips.reload
            var t:=inverse_lerp(float(clip.start),float(clip.end),float(frame))
            var open:=smoothstep(0.02,0.30,t)*(1.0-smoothstep(0.68,0.98,t))
            arms.camera.translate_object_local(Vector3(0,0,0.032*open))
            arms.camera.fov+=8.0*open
            arms.camera.rotate_object_local(Vector3.RIGHT,-0.18*open)
            arms.camera.rotate_object_local(Vector3.UP,0.158*open)
        driver.frame_reload(arms.camera)
        rest_pose=arms.camera.transform
    var opacity := 1.0-smoothstep(0.02,0.76,motion.scope)
    arms.visible=opacity>0.001
    arms.self_modulate.a=opacity
    var moving_pose:=motion.pose(rest_pose,0.65 if shot.thrown or shot.melee else 1.0)
    if not arms.camera.transform.is_equal_approx(moving_pose):
        arms.camera.transform=moving_pose
        if arms.visible:
            arms.view.render_target_update_mode=SubViewport.UPDATE_ONCE
    if not shot.zoom and avatar._field(9)>0.001:
        var tip := arms.camera.to_local(avatar.to_global(avatar._vec(6)))
        if tip.z < -0.04:
            var factor := tan(deg_to_rad(camera.fov)*0.5)/tan(deg_to_rad(arms.camera.fov)*0.5)
            var point := Vector3(-tip.x*factor/tip.z,-tip.y*factor/tip.z,-1)
            var hand:=-1
            if shot.independent_hands or shot.w.paired:
                hand=0 if avatar._vec(6).x>0 else 1
            fx.align_tip(camera.global_transform*(point*0.78),shot.clock,hand)
    fx.update(shot)
    space.shade.position=volume.ground
    response.update(shot,foe,driver.enemy_motion,shot.clock-driver.target_start)
    hud.sync()
    hud.queue_redraw()

func step(seconds: float) -> void:
    _patrol(seconds)
    _camera()
    driver.advance(seconds)
    motion.lens(shot.zoom,seconds,shot.single_optic)
    if patrol and foe.selected=="guard":
        driver._at(foe,"walk",fposmod(shot.clock*1.12,1.0),true)
    _paint()

func _patrol(seconds: float) -> void:
    if not patrol or driver.enemy_motion=="down":
        return
    var speed := shot.enemy.movement
    if shot.effects.has("冻结") or shot.effects.has("眩晕"):
        speed=0
    elif shot.effects.has("减速"):
        speed*=0.55
    path_phase=fposmod(path_phase+seconds*speed*0.81,TAU)
    foe.position.x=1.58*sin(path_phase)
    space.pad.position=foe.position
    space.shade.position=foe.position

func toggle(name_: String, on: bool) -> void:
    match name_:
        "classic","challenge":
            if name_=="classic":
                classic=on
            elif not on or weapon not in ["D002","D004"]:
                challenge_weapons=on
            else:
                _note(weapon+"    挑战不可用")
                panel.sync()
                return
            equip(weapon,target)
            refocus()
        "quality": quality(on)
        "patrol":
            patrol=on
            if not on:
                path_phase=0
                foe.position.x=0
                space.pad.position=foe.position
                space.shade.position=foe.position
                driver.advance(0.0)
                refocus()
        "crouch":
            crouched=on
            shot.crouched=on
            shot.enemy.crouched=on
            driver.advance(0.0)
            refocus()
        "serum":
            serum=on
            select_foe(target)
        "late":
            late=on
            select_foe(target)
    panel.sync()

func _move(input: Vector2, seconds: float, slow: bool, crouch: bool, sprint: bool=false) -> void:
    if shot.deployed:
        shot.moving=false
        motion.walk(seconds,Vector2.ZERO,false,false,0.0,0.0)
        return
    var run:=sprint and not slow and not crouch and not shot.zoom and not shot.held and not shot.right_held
    run=run and not shot.pending and shot.loading.is_empty() and driver.load_weight<=0 and shot.clock>=maxf(shot.ready_at,shot.primary_ready)
    var speed := (1.45 if crouch else 2.05 if slow else 5.80 if run else 3.95)*shot.speed
    var walk := Vector3(input.x,0,input.y).rotated(Vector3.UP,yaw).limit_length(1.0)
    var start:=foot
    foot+=walk*seconds*speed
    foot.x=clampf(foot.x,-4.77,4.77)
    foot.z=clampf(foot.z,-3.39,21.06)
    var away := foot-volume.ground
    away.y=0
    var radius := 1.08 if foe.id!="V008" else 1.30
    if not shot.enemy.phase and away.length()<radius:
        var away_dir := Vector3.BACK if away.is_zero_approx() else away.normalized()
        foot+=away_dir*(radius-away.length())
    var impact:=0.0
    if jump_speed!=0 or jump_height>0:
        jump_height=maxf(0,jump_height+jump_speed*seconds-5.1*seconds*seconds)
        jump_speed-=seconds*10.2
        if jump_height<=0.0:
            impact=maxf(0.0,-jump_speed)
            jump_speed=0.0
    var delta:=(foot-start).rotated(Vector3.UP,-yaw) if not walk.is_zero_approx() else Vector3.ZERO
    shot.moving=not delta.is_zero_approx() or jump_height>0
    crouch_delta=move_toward(crouch_delta,0.42 if crouch else 0.0,seconds*2.65)
    motion.walk(seconds,Vector2(delta.x,delta.z),run,jump_height>0.0,jump_speed,impact)

func _process(delta: float) -> void:
    if not enabled or panel.visible:
        return
    var dt := minf(delta,0.25)
    var walk := Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),
        int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
    _move(walk,dt,Input.is_key_pressed(KEY_SHIFT),Input.is_key_pressed(KEY_C),Input.is_key_pressed(KEY_CTRL))
    step(dt)

func stop() -> void:
    held.clear()
    driver.stop()

func capture(on: bool) -> void:
    if not on:
        stop()
    captured=on
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE
    hud.sync()
    hud.queue_redraw()

func settings() -> void:
    if panel.visible:
        panel.close()
        capture(resume_capture)
    else:
        resume_capture=captured
        capture(false)
        panel.open()
    hud.sync()
    hud.queue_redraw()

func _notification(what: int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and enabled:
        resume_capture=false
        capture(false)

func _input(event: InputEvent) -> void:
    if not enabled:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode==KEY_TAB or (event.keycode==KEY_ESCAPE and panel.visible):
            settings()
        elif panel.visible:
            return
        elif event.keycode==KEY_ESCAPE:
            capture(false)
        else:
            match event.keycode:
                KEY_R: command("r")
                KEY_Q: command("q")
                KEY_G: command("g")
                KEY_T: command("t")
                KEY_E: command("e")
                KEY_P: command("p")
                KEY_F: command("f")
                KEY_Z: command("focus")
                KEY_H: hud.fold()
                KEY_HOME: command("reset")
                KEY_SPACE:
                    if shot.deployed:
                        _note("右键收起支架后可移动")
                    elif jump_height<=0.0:
                        jump_speed=4.15
                KEY_BRACKETLEFT: next_weapon(-1)
                KEY_BRACKETRIGHT: next_weapon(1)
                KEY_1,KEY_2,KEY_3,KEY_4:
                    var slot := "ABCD"[event.keycode-KEY_1]
                    if last_slots.has(slot):
                        var selected: String=last_slots[slot]
                        if not allowed(selected):
                            for id in weapon_ids:
                                if id[0]==slot and allowed(id):
                                    selected=id
                                    break
                        select_weapon(selected)
                _: return
        get_viewport().set_input_as_handled()
    if panel.visible:
        return
    if event is InputEventMouseMotion and captured:
        var sensitivity := 0.00225*camera.fov/56.0
        yaw=wrapf(yaw-event.relative.x*sensitivity,-PI,PI)
        pitch=clampf(pitch-event.relative.y*sensitivity,-1.39,1.39)
        _camera()
        get_viewport().set_input_as_handled()
    if event is InputEventMouseButton:
        var key := "left" if event.button_index==MOUSE_BUTTON_LEFT else "right" if event.button_index==MOUSE_BUTTON_RIGHT else ""
        if not event.pressed:
            if key: release(key)
            return
        var local: Vector2=get_global_transform_with_canvas().affine_inverse()*event.position
        if not captured and hud.interactive_at(local):
            return
        if key:
            capture(true)
            press(key)
        elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            next_weapon(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
        else:
            return
        get_viewport().set_input_as_handled()

func _exit_tree() -> void:
    driver.detach()
    get_viewport().scaling_3d_scale=standard_resolution
    if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
