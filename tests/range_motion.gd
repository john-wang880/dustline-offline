## Drive the real input map, then step the scene at deterministic intervals.
## The injected events are local to this Godot process.
extends SceneTree

var page
var checks:=0
var errors:=0
var folder:=""
var angles:=Vector2.ZERO

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        errors+=1
        if errors<=12:
            printerr("BAD_MOVEMENT ",label)

func key(code: Key, pressed: bool) -> void:
    var event:=InputEventKey.new()
    event.keycode=code
    event.physical_keycode=code
    event.pressed=pressed
    event.ctrl_pressed=pressed if code==KEY_CTRL else Input.is_key_pressed(KEY_CTRL)
    event.shift_pressed=pressed if code==KEY_SHIFT else Input.is_key_pressed(KEY_SHIFT)
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func mouse(button: MouseButton, pressed: bool) -> void:
    var event:=InputEventMouseButton.new()
    event.position=page.get_global_transform_with_canvas()*Vector2(640,400)
    event.global_position=event.position
    event.button_index=button
    event.button_mask=(MOUSE_BUTTON_MASK_LEFT if button==MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT) if pressed else 0
    event.pressed=pressed
    Input.parse_input_event(event)
    Input.flush_buffered_events()

func right() -> void:
    mouse(MOUSE_BUTTON_RIGHT,true)
    mouse(MOUSE_BUTTON_RIGHT,false)

func view_check(label: String) -> void:
    var cam: Camera3D=page.camera
    var eye: Vector3=page.foot+Vector3.UP*(page.jump_height-page.crouch_delta)
    var axis: Vector3=page.volume.aim()
    check(cam.position.is_equal_approx(eye),label+" eye position")
    check(Vector2(page.pitch,page.yaw).is_equal_approx(angles),label+" view drift")
    check(axis.distance_to(cam.project_ray_normal(Vector2(640,400)))<0.00001,label+" centre ray")
    var tip:=cam.unproject_position(eye+axis*2.0)
    check(tip.distance_to(Vector2(640,400))<0.01,label+" screen centre")
    var relative: Basis=page.rest_pose.basis.inverse()*page.arms.camera.transform.basis
    check(relative.get_rotation_quaternion().get_angle()<0.12,label+" arm displacement")

func sample(label: String) -> void:
    if not folder:
        return
    page._paint(true)
    for i in 3:
        await process_frame
        await RenderingServer.frame_post_draw
    var frame:=root.get_texture().get_image()
    check(frame.save_png(folder.path_join(label+".png"))==OK,"capture "+label)
    if page.arms.visible:
        var fg: Image=page.arms.view.get_texture().get_image()
        fg.resize(160,100,Image.INTERPOLATE_BILINEAR)
        var count:=0
        for x in range(77,84):
            for y in range(47,54):
                count+=int(fg.get_pixel(x,y).a>0.4)
        check(count==0,label+" foreground blocking reticle")

func place() -> void:
    page.relocate(2)
    angles=Vector2(page.pitch,page.yaw)

func locomotion() -> void:
    var spans:=[]
    for modifier in [KEY_C,KEY_SHIFT,KEY_NONE,KEY_CTRL]:
        place()
        var start: Vector3=page.foot
        if modifier: key(modifier,true)
        key(KEY_D,true)
        check(Input.is_key_pressed(KEY_D),"injected movement key")
        for j in 18:
            page._process(1.0/60.0)
        spans.append(start.distance_to(page.foot))
        check(page.shot.moving and page.motion.stride>0.0,"movement")
        check(page.motion.running==(modifier==KEY_CTRL),"sprint modifier")
        if modifier==KEY_C:
            check(page.crouch_delta>=0.40,"crouched")
        var pose: Transform3D=page.arms.camera.transform
        check(not pose.is_equal_approx(page.rest_pose),"arm movement")
        for j in 4:
            page._paint(true)
        check(pose.is_equal_approx(page.arms.camera.transform),"no cumulative transforms")
        view_check("walk "+str(modifier))
        if modifier==KEY_CTRL:
            await sample("sprint")
            var frozen: float=page.shot.clock
            page.settings()
            page._process(0.25)
            check(frozen==page.shot.clock and pose.is_equal_approx(page.arms.camera.transform),"pause on menu")
            page.settings()
        key(KEY_D,false)
        if modifier: key(modifier,false)
        for j in 60: page._process(1.0/60.0)
        check(not page.shot.moving and page.arms.camera.transform.is_equal_approx(page.rest_pose),"steady after stop")
    print("RANGE_STEP ",spans)
    check(spans[0]<spans[1] and spans[1]<spans[2] and spans[2]<spans[3],"speeds")
    place()
    key(KEY_W,true)
    key(KEY_D,true)
    key(KEY_CTRL,true)
    var first: Vector3=page.foot
    for j in 18: page._process(1.0/60.0)
    check(absf(first.distance_to(page.foot)-spans[3])<0.001,"diagonal speed")
    page.refocus()
    angles=Vector2(page.pitch,page.yaw)
    mouse(MOUSE_BUTTON_LEFT,true)
    check(page.captured and page.shot.stats.hits==1,"firing while running")
    var pellet: Dictionary=page.shot.markers.back()
    var expected: Vector3=page.volume.aim(pellet.x,pellet.y)
    var actual: Vector3=page.shot.contact.point-page.camera.position
    check(actual.normalized().distance_to(expected)<0.00001,"sampled ray matches impact")
    page._process(0.03)
    check(not page.motion.running,"firing cancels sprint")
    mouse(MOUSE_BUTTON_LEFT,false)
    key(KEY_CTRL,false)
    key(KEY_W,false)
    key(KEY_D,false)
    page.capture(false)
    page.command("reset")

func jump() -> void:
    place()
    key(KEY_SPACE,true)
    key(KEY_SPACE,false)
    page._process(0.15)
    var speed: float=page.jump_speed
    key(KEY_SPACE,true)
    key(KEY_SPACE,false)
    check(speed>0 and page.jump_speed==speed,"no airborne jump")
    page._process(0.22)
    check(page.jump_height>0.78 and page.shot.moving,"apex")
    view_check("apex")
    for frame in 45:
        page._process(1.0/60)
        if page.jump_height<=0.0:
            break
    check(page.motion.landing>0 and page.jump_height==0.0,"touchdown")
    page._process(0.044)
    view_check("landing")
    check(page.motion.landing>0.5 and not page.shot.moving,"settling")
    await sample("landing")
    for i in 48: page._process(1.0/60)
    check(page.motion.landing==0.0 and page.arms.camera.transform.is_equal_approx(page.rest_pose),"landed")

func scope() -> void:
    page.select_weapon("A117")
    place()
    var hip: float=page.camera.fov
    right()
    check(page.shot.zoom==1 and page.motion.zoom==1,"open scope")
    check(is_equal_approx(hip,page.camera.fov),"no zoom snap")
    page._process(0.08)
    var mid: float=page.camera.fov
    check(mid<hip and mid>25.0 and absf(page.motion.scope-0.5)<0.001,"scope blend")
    check(page.arms.visible and page.arms.self_modulate.a>0 and page.arms.self_modulate.a<1.0,"fading foreground")
    view_check("scope transition")
    await sample("scope-in")
    right()
    check(is_equal_approx(mid,page.camera.fov),"reverse from current FOV")
    page._process(0.04)
    check(page.camera.fov>mid and page.camera.fov<hip,"zoom reverse")
    right()
    page._process(0.18)
    view_check("scope")
    check(page.camera.fov==25.0 and page.motion.scope==1.0 and not page.arms.visible,"zoom complete")
    key(KEY_CTRL,true)
    key(KEY_W,true)
    page._process(0.1)
    check(not page.motion.running,"scoped speed")
    key(KEY_W,false)
    key(KEY_CTRL,false)
    page.refocus()
    mouse(MOUSE_BUTTON_LEFT,true)
    mouse(MOUSE_BUTTON_LEFT,false)
    key(KEY_R,true)
    key(KEY_R,false)
    page._process(0.06)
    check(not page.shot.loading.is_empty() and page.camera.fov>25 and page.camera.fov<hip,"reload zoom out")
    page._process(0.12)
    check(page.camera.fov==hip and page.arms.visible and page.arms.self_modulate.a==1.0,"restore field of view")
    page.capture(false)
    for id in page.weapon_ids:
        if page.book.data.weapons[id].secondary!="zoom":
            continue
        page.select_weapon(id)
        place()
        right()
        page._process(0.2)
        right()
        page._process(0.05)
        check(page.camera.fov>12.0 and page.camera.fov<25.0,"switch magnification")
        page._process(0.1)
        view_check("second magnification")
        check(page.camera.fov==12.0,"second zoom")
        break

func run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture=") and DisplayServer.get_name()!="headless":
            folder=arg.trim_prefix("--capture=")
    if change_scene_to_file("res://range/range.tscn")!=OK:
        quit(2)
        return
    await scene_changed
    page=current_scene
    page.set_process(false)
    if not page.enabled:
        quit(3)
        return
    if "low" in OS.get_cmdline_user_args():
        page.quality(true)
    await locomotion()
    await jump()
    await scope()
    page.capture(false)
    print("RANGE_MOTION ",checks," checks ",errors," errors")
    quit(int(errors>0))
