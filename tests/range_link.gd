## Integrated weapon rules. Run with -- low or --capture=DIR as needed.
extends SceneTree

var p
var checks:=0
var errors:=0
var folder:=""

func _initialize() -> void:
    run.call_deferred()

func check(pass_:bool,label:String) -> void:
    checks+=1
    if not pass_:
        errors+=1
        printerr("BAD_LINK ",p.weapon," ",label)

func tap(side:String="left") -> void:
    p.press(side)
    p.release(side)

func click(b:Button) -> void:
    for down in [true,false]:
        var e:=InputEventMouseButton.new()
        e.position=b.get_global_transform_with_canvas()*(b.size*0.5)
        e.global_position=e.position
        e.button_index=MOUSE_BUTTON_LEFT
        e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        e.pressed=down
        root.push_input(e,true)

func key(k:Key,down:bool) -> void:
    var e:=InputEventKey.new()
    e.keycode=k
    e.physical_keycode=k
    e.pressed=down
    Input.parse_input_event(e)
    Input.flush_buffered_events()

func shot(label:String) -> void:
    if not folder:return
    p._paint(true)
    for i in 3:
        await process_frame
        await RenderingServer.frame_post_draw
    check(root.get_texture().get_image().save_png(folder.path_join(label+".png"))==OK,"save "+label)

func profiles() -> void:
    p.settings()
    var opts:Dictionary=p.panel.options
    check(opts.strong.button_pressed and not opts.classic.button_pressed,"initial profile")
    click(opts.classic)
    check(p.shot.classic and not opts.strong.button_pressed and opts.classic.button_pressed,"2016")
    click(opts.strong)
    check(not p.shot.classic,"strong")
    click(opts.challenge)
    check(p.shot.challenge and p.shot.enemy.id==p.target and p.shot.hp==p.shot.enemy.hp,"challenge target")
    await shot("challenge")
    for code in ["D002","D004"]:
        if code in p.weapon_ids:
            check(p.panel.items.is_item_disabled(p.panel.ids.find(code)) and not p.allowed(code),"excluded "+code)
    p.settings()
    for code in ["A028","A030","A056"]:
        if code not in p.weapon_ids:continue
        p.select_weapon(code)
        var s=p.shot
        if not s.w.features.get("equalHip"):continue
        var spread:float=s.aim.scatter
        tap("right")
        p.step(0.18)
        check(s.zoom and is_equal_approx(s.aim.scatter,spread),"same challenge spread")
        p.toggle("classic",true)
        s=p.shot
        spread=s.aim.scatter
        tap("right")
        check(s.zoom and s.aim.scatter<spread,"2016 sight")
        p.toggle("classic",false)
    if "A051" in p.weapon_ids:
        p.select_weapon("A051")
        check(p.shot.extra==p.shot.values.get("challengeSecondary",p.shot.values.get("secondary",1)),"launcher stock")
    p.toggle("challenge",false)
    check(p.shot.bio and not p.shot.challenge,"bio restored")
    for code in ["A079","A111"]:
        if code not in p.weapon_ids:continue
        p.select_weapon(code)
        if not p.shot.single_optic:continue
        var fov:float=p.camera.fov
        tap("right")
        p.step(0.19)
        check(p.shot.zoom==1 and is_equal_approx(p.camera.fov,fov),"1x lens")
        tap()
        check(p.shot.stats.hits==1,"1x aim")
        await shot(code+"-optic")
        tap("right")
        p.step(0.19)
        check(not p.shot.zoom and p.arms.visible,"exit sight")

func rotary() -> void:
    if "A031" in p.weapon_ids:
        p.select_weapon("A031")
        if p.shot.mount_available:
            var s=p.shot
            var start:Vector3=p.foot
            tap("right")
            key(KEY_D,true)
            key(KEY_SPACE,true)
            p._process(0.16)
            check(s.deployed and start==p.foot and not s.moving and p.jump_height==0,"stationary mount")
            key(KEY_SPACE,false)
            tap("right")
            p._process(0.16)
            check(not s.deployed and p.foot.distance_to(start)>0.1 and s.moving,"free movement")
            key(KEY_D,false)
            p._process(0.06)
            p.refocus()
            tap("right")
            p.press("left")
            check(s.stats.shots==1,"instant fire")
            p.step(5.3/s.rate)
            p.release("left")
            check(s.stats.shots==6 and s.recent_impacts.size()>=2,"sustained marks")
            await shot("brace")
            p.command("r")
            check(not s.deployed and not s.loading.is_empty(),"reload folds mount")
            p.command("q")
            p.step(s.timing.swap+0.1)
            tap("right")
            check(s.deployed,"remount")
            p.command("q")
            check(not s.deployed,"swap folds mount")
            p.toggle("classic",true)
            s=p.shot
            check(s.timing.spin>0.0,"original warmup")
            p.press("left")
            p.step(s.timing.spin-0.01)
            check(not s.stats.shots,"preheating")
            p.step(0.02)
            p.release("left")
            check(s.stats.shots==1,"preheat complete")
            p.toggle("classic",false)
    if "A049" in p.weapon_ids:
        p.select_weapon("A049")
        var s=p.shot
        if s.w.features.get("keepSpin"):
            tap()
            p.step(s.timing.spin+0.23)
            check(s.spool==1 and not s.stats.shots,"locked spin")
            tap()
            check(s.stats.shots==1,"fire from locked spin")
            p.command("r")
            check(not s.spin_lock and s.spool==0,"spin interrupted")

func grenade() -> void:
    if "A083" not in p.weapon_ids:return
    p.select_weapon("A083")
    if not p.shot.has_method("grenade_damage"):return
    for classic in [false,true]:
        p.toggle("classic",classic)
        p.relocate(1)
        var s=p.shot
        tap("right")
        p.step(0.36)
        var direct:int=roundi(s.grenade_damage(0))
        check(s.stats.damage==direct and not s.part,"direct explosion")
        p.step(s.secondary_ready-s.clock+0.02)
        p.yaw+=1.45
        tap("right")
        p.step(0.33)
        var falloff:int=roundi(s.grenade_damage(s.blast_gap))
        check(s.stats.damage==direct+falloff and falloff>0 and falloff<direct,"blast attenuation")
        print("RANGE_BLAST ",classic," ",direct," at ",s.blast_gap," m ",falloff)
    p.toggle("classic",false)

func reloading(hand:int) -> void:
    var s=p.shot
    var self_key:="left" if hand==0 else "right"
    var other_key:="right" if hand==0 else "left"
    var other:=1-hand
    tap(self_key)
    p.command("r")
    check(s.hand_loading(hand) and not s.hand_loading(other) and not s.loading,"separate timers")
    var span:float=s.hand_until[hand]-s.clock
    var phase:=0.655 if not hand else 0.34
    p.step(span*phase)
    var d=p.driver
    var idx:int=d.hand_frames[hand]
    check(idx>=0 and d.load_weight>0.96,"held pose")
    if idx<0:return
    var rig:Skeleton3D=p.avatar.skeleton
    var expected:Transform3D=d.samples[idx][hand][0]
    var joint:int=d.branches[hand][0]
    check(rig.get_bone_global_pose(joint).is_equal_approx(expected),"shoulder before")
    var n:int=s.stats.shots
    tap(self_key)
    check(s.stats.shots==n,"loading hand blocked")
    tap(other_key)
    check(s.stats.shots==n+1 and s.arms[other]==s.capacity[other]-1,"other hand fires")
    check(rig.get_bone_global_pose(joint).is_equal_approx(expected),"shoulder independent of chest")
    var pixel:Vector2=p.arms.camera.unproject_position(p.arms.pulse.global_position)
    var bounds:=Rect2(Vector2.ZERO,Vector2(p.arms.view.size))
    check(bounds.has_point(pixel),"shooting side in frame")
    check(pixel.y>bounds.size.y*0.135,"shooting side below top HUD")
    await shot("A086-loading-"+self_key)
    p.command("r")
    check(s.hand_loading(hand) and s.hand_loading(other),"staggered overlaps")
    p.step(s.hand_until[hand]-s.clock+0.02)
    check(not s.hand_loading(hand) and s.hand_loading(other),"first finished")
    tap(self_key)
    check(s.stats.shots==n+2 and s.arms[hand]==s.capacity[hand]-1,"hand ready")
    p.command("q")
    check(not s.hand_loading(other) and d.load_weight==0 and d.hand_frames==[-1,-1],"hand cancel")
    check(s.ammo+s.reserve+s.stats.spent==s.total_start,"ammunition conserved")

func arms() -> void:
    if "A086" not in p.weapon_ids:return
    p.select_weapon("A086")
    if not p.shot.w.features.get("independentReload"):return
    for hand in 2:
        p.command("reset")
        await reloading(hand)
    p.command("reset")
    var s=p.shot
    p.press("left")
    p.step((s.capacity[0]-0.75)/s.rate)
    p.release("left")
    check(s.arms[0]==0 and s.hand_loading(0),"automatic hand reload")
    p.step(s.load_time+0.05)
    check(s.arms[0]==s.capacity[0] and s.stats.reloads==1,"automatic refill")

func run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture=") and DisplayServer.get_name()!="headless":
            folder=arg.trim_prefix("--capture=")
    if change_scene_to_file("res://range/range.tscn")!=OK:
        quit(2)
        return
    await scene_changed
    p=current_scene
    p.set_process(false)
    if not p.enabled:
        quit(3)
        return
    p.quality("low" in OS.get_cmdline_user_args())
    await profiles()
    await rotary()
    grenade()
    await arms()
    print("RANGE_LINK ",checks," checks ",errors," errors")
    quit(int(errors>0))
