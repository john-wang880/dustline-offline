## Verify command buttons, keyboard and state-driven skill feedback. Use
## --resolution 800x500 before --script to exercise window-space scaling.
extends SceneTree

var p
var total:=0
var errors:=0
var folder:=""

func _initialize() -> void:
    run.call_deferred()

func check(ok:bool,label:String) -> void:
    total+=1
    if not ok:
        errors+=1
        if errors<=25:printerr("BAD_SKILL ",p.weapon," ",label)

func key(code:Key) -> void:
    for down in [true,false]:
        var e:=InputEventKey.new()
        e.pressed=down
        e.keycode=code
        e.physical_keycode=code
        Input.parse_input_event(e)
        Input.flush_buffered_events()

func click(b:Button) -> void:
    # A native window receives device pixels. Convert back to those pixels
    # before injecting the event, as the platform would.
    var logical:=b.get_global_transform_with_canvas()*(b.size*0.5)
    var point:=root.get_final_transform()*logical
    for down in [true,false]:
        var e:=InputEventMouseButton.new()
        e.position=point
        e.global_position=point
        e.button_index=MOUSE_BUTTON_LEFT
        e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        e.pressed=down
        root.push_input(e,false)
    check(not p.captured,"button fired outside UI "+b.text)
    if p.captured:p.capture(false)

func tap(side:String="left") -> void:
    p.press(side)
    p.release(side)

func snapshot(label:String) -> void:
    var shown:Array[Rect2]=[]
    for b in p.hud.actions.values():
        if not b.visible:continue
        var rect:Rect2=b.get_global_rect()
        check(Rect2(0,0,1280,800).encloses(rect),"button visible "+b.text)
        for other in shown:
            if rect.intersects(other):check(false,"button overlap "+b.text)
        shown.append(rect)
    if not folder:return
    p._paint(true)
    for i in 3:
        await process_frame
        await RenderingServer.frame_post_draw
    var frame:=root.get_texture().get_image()
    check(frame.get_size()==root.size,"requested resolution")
    check(frame.save_png(folder.path_join(label+".png"))==OK,"save "+label)

func opponents() -> void:
    var ui:Dictionary=p.hud.actions
    if "V007" in p.enemy_ids and "V008" in p.enemy_ids:
        p.select_foe("V007")
        check(ui.evolve.visible and ui.foe.text.contains("护盾"),"mother commands")
        click(ui.foe)
        check(p.shot.enemy.active_now,"G button")
        await snapshot("V007")
        click(ui.evolve)
        check(p.target=="V008" and not ui.evolve.visible,"E button")
        p.step(2.35)
        key(KEY_G)
        check(ui.strike.text.contains("射线") and ui.foe.text.contains("近战"),"switch instructions")
        p.step(1.12)
        click(ui.strike)
        var v=p.shot.enemy
        check(v.ray_ammo==int(v.estimates.beamCapacity)-1,"T button")
        p.step(v.estimates.beamWait+0.03)
        key(KEY_T)
        p.step(v.estimates.beamWait*0.27)
        check(p.foe.selected=="beam" and p.driver.repeat_beam,"repeat animation")
        await snapshot("V008-repeat")
        key(KEY_G)
        check(v.weapon=="claw" and ui.strike.text.contains("攻击"),"switch back")
    if "V003" in p.enemy_ids:
        p.select_foe("V003")
        key(KEY_G)
        check(p.shot.disarmed,"seal active")
        if ui.ability.visible:
            key(KEY_P)
            check(ui.ability.disabled,"blocked skill")
        await snapshot("V003")
        p.step(p.shot.disable_until-p.shot.clock+0.04)
        check(not p.shot.disarmed,"seal clears")
    p.select_foe("V005")

func abilities() -> void:
    var ui:Dictionary=p.hud.actions
    for id in ["A097","A113","A118","A120","A121"]:
        if id not in p.weapon_ids:continue
        p.select_weapon(id)
        p.relocate(1)
        var s=p.shot
        check(ui.prime.visible and ui.ability.visible and ui.ability.disabled,"precharge offered")
        click(ui.prime)
        check(s.energy>=100 and p.notice.contains("预充") and not ui.ability.disabled,"precharge feedback")
        if id=="A097" and s.awake_alt:
            check(ui.ability.text.contains("右键"),"dual activation hint")
            tap("right")
        else:
            click(ui.ability)
        check(s.stats.skills==1,"activated")
        match id:
            "A097":
                check(s.awake>0 and p.avatar.selected=="skill","awakening")
                p.step(0.56)
                await snapshot("A097-awake")
                tap()
                check(s.stats.hits==1 and p.fx.sparks.any(func(i):return i.get("powered",false)),"awakened volley")
            "A113":
                tap()
                check(s.free_ammo and s.ammo==s.max_ammo,"ammo skill")
                key(KEY_H)
                check(not ui.prime.visible and not ui.ability.visible,"fold")
                key(KEY_H)
                check(ui.ability.visible,"unfold")
            "A118":
                check(s.buff and s.speed>1.0,"speed skill")
                p.step(s.values.duration+0.03)
                check(not s.buff and is_equal_approx(s.speed,1.0),"buff ends")
            "A120":
                check(s.stats.hits==1 and p.fx.sparks.any(func(i):return i.get("powered",false)),"penetration")
                p.yaw+=1.2
                key(KEY_P)
                key(KEY_F)
                check(s.stats.skills==2 and s.stats.hits==1,"off-axis miss")
            "A121":
                check(s.rage_mode and s.rage==s.values.maxRage,"rage mode")
                tap()
                check(s.rage==s.values.maxRage-1,"one shell")
                await snapshot("A121-rage")

func gale() -> void:
    if "C035" not in p.weapon_ids:return
    p.select_weapon("C035")
    var ui:Dictionary=p.hud.actions
    check(not ui.ability.visible,"bio has no gale")
    p.toggle("challenge",true)
    var s=p.shot
    if not s.features.has("galeUses"):return
    check(ui.ability.visible and is_equal_approx(s.energy_seconds,s.features.galeSeconds),"charge time")
    key(KEY_R)
    check(s.combined and is_equal_approx(p.driver.duration,s.features.joinSeconds),"join take")
    p.step(0.49*s.features.joinSeconds)
    tap()
    check(not s.pending and p.avatar.selected=="link","form lock")
    await snapshot("C035-join")
    p.step(s.ready_at-s.clock+0.1)
    key(KEY_R)
    check(not s.combined and is_equal_approx(p.driver.duration,s.features.splitSeconds),"split take")
    p.step(s.ready_at-s.clock+0.1)
    p.relocate(1)
    click(ui.prime)
    var count:int=int(s.features.galeUses)
    for i in count:
        check(s.gale_count==count-i,"charged use "+str(i))
        p.refocus()
        if i==0:click(ui.ability)
        else:tap("right")
        p.step(0.13)
        check(s.stats.hits==i+1 and s.effects.has("击飞"),"ranged hit")
        if i==0:await snapshot("C035-gale")
        p.step(maxf(0.0,s.primary_ready-s.clock+0.02))
    check(s.gale_count==0 and s.stats.skills==count,"gale exhausted")
    p.toggle("challenge",false)

func throw_test() -> void:
    if "D009" not in p.weapon_ids:return
    p.select_weapon("D009")
    if not p.shot.fast_throw:return
    var expanded:float=p.shot.throw_radius
    for old in [true,false]:
        p.toggle("classic",old)
        p.relocate(2)
        var s=p.shot
        var normal:float=s.throw_delay
        var lo:=0.0
        var hi:float=p.volume.HALF_WIDTH-0.01
        for k in 16:
            var x:float=0.5*(lo+hi)
            if p.volume.gap(Vector3(x,0,0))<0.5*(4.0+expanded):lo=x
            else:hi=x
        var ray:Vector3=Vector3(hi,0,0)-p.camera.global_position
        p.yaw=atan2(-ray.x,-ray.z)
        p.pitch=asin(ray.normalized().y)
        p._camera()
        if old:
            tap("right")
            check(s.ammo==1 and not s.pending_blast,"classic has no quick throw")
            tap()
        else:
            p.press("left")
            p.step(0.15)
            tap("right")
            check(not s.held and not p.held.has("left"),"no stale hold")
            p.release("left")
            check(s.launched_quick and s.flight_time<normal and s.stats.shots==1,"single quick fuse")
            check(p.fx.charge.visible and not p.fx.held_model.visible,"instant handoff")
        p.step(0.17)
        await snapshot("D009-"+("classic" if old else "quick"))
        p.step(s.flight_time+0.02)
        check(s.blast_gap>4.0 and s.blast_gap<expanded,"radius sample")
        check(s.stats.hits==(0 if old else 1),"expanded radius")
        key(KEY_R)
        p.step(s.timing.swap+0.1)
        tap()
        check(not s.launched_quick and is_equal_approx(s.flight_time,normal),"new ordinary fuse")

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
    if "A120" in p.weapon_ids:p.select_weapon("A120")
    await opponents()
    await abilities()
    await gale()
    await throw_test()
    print("RANGE_SKILLS ",root.size," ",total," checks ",errors," errors")
    quit(int(errors>0))
