# Integration test for the separate Dustline entry point. Run inside a disposable
# 2.6.1 editor checkout with the optional archive16 folder installed.
extends SceneTree

var g
var view
var bodies
var captures := ""
var errors := 0
var checks := 0
var images := 0
var complete := false
var mini := false
var unmounted := false
var quick := false

func _initialize() -> void:
    launch.call_deferred()

func expect(ok: bool, note: String) -> void:
    checks+=1
    if not ok:
        errors+=1
        printerr("MISMATCH ",note)

func press(key: Key) -> void:
    var e := InputEventKey.new()
    e.keycode=key
    e.physical_keycode=key
    e.pressed=true
    g._input(e)

func still(name: String) -> void:
    if captures.is_empty():
        await process_frame
        return
    g.a16_panel.panel.visible=false
    g.hud.queue_redraw()
    await process_frame
    await RenderingServer.frame_post_draw
    await process_frame
    await RenderingServer.frame_post_draw
    var data := root.get_texture().get_image()
    expect(data!=null and data.save_png(captures.path_join(name+".png"))==OK,"capture "+name)
    images+=1
    print("REALTIME ",name," ",data.get_size())

func tick() -> void:
    var old := [g.weapon_id(),g.weapon,g.mag.duplicate(),g.reserve.duplicate(),g.reload_time,g.reload_max,g.melee,g.windup,
        g.throw_count(),g.player.hp,g.player.infected,g.player.stats.duplicate(),g.ads,g.arms.shot_step,g.clock,
        g.cam.transform,g.cam.fov,g.player.collision_layer,g.player.collision_mask]
    view.tick(g)
    bodies.tick(g,1.0/24.0)
    var after := [g.weapon_id(),g.weapon,g.mag.duplicate(),g.reserve.duplicate(),g.reload_time,g.reload_max,g.melee,g.windup,
        g.throw_count(),g.player.hp,g.player.infected,g.player.stats.duplicate(),g.ads,g.arms.shot_step,g.clock,
        g.cam.transform,g.cam.fov,g.player.collision_layer,g.player.collision_mask]
    expect(after==old,"presentation modified host state")

func host(id: String) -> void:
    var slot: String = view.mapping[id].slot
    g.weapon="ABCD".find(slot)
    match slot:
        "A": g.primary=id
        "B": g.sidearm=id
        "C": g.blade=id
        "D":
            g.weapon=4
            g.belt_active=false
            g.payload=id
    g.ads=0.0
    g.melee=0.0
    g.reload_time=0.0
    g.recoil=0.0
    g.shoot_time=0.0
    g.windup=0.0
    if g.weapon<=1:
        g.stock[g.weapon] = g.Kit.GUNS[id].stock
        g.mag[g.weapon] = g.stock[g.weapon]
        g.reserve[g.weapon] = 2*g.stock[g.weapon]
    tick()
    g.clock+=0.39
    tick()
    expect(g.weapon_id()==id,"select host "+id)

func check_all() -> void:
    var by_type := {}
    var found := 0
    var unchanged := 0
    for s in 4:
        var slots: Array = g.Kit.OPTIONS[s]
        for id in slots:
            expect(view.mapping.has(id),"entry "+id)
            var row: Dictionary = view.mapping[id]
            expect(g.Kit.LABELS[id]==row.label,"display name "+id)
            expect("ABCD"[s]==row.slot,"slot "+id)
            expect(not by_type.has(id),"unique "+id)
            by_type[id]=row.id
            if complete:
                host(id)
                if row.id.is_empty():
                    expect(not view.screen.visible and g.arms.visible,"kept "+id)
                    unchanged+=1
                    continue
                expect(view.current==row.id and view.screen.visible and not g.arms.visible,"visual "+id)
                expect(view.clip=="aim" and view.actor._field(9)<0.001,"aim "+id)
                expect(view.foreground.sleeves==4 and view.foreground.hidden>=12,"arms only "+id)
                if s<2:
                    g.arms.shot_step+=1
                    tick()
                    expect(view.clip in ["pull","shoot"],"trigger "+id)
                    g.clock+=0.26
                    g.reload_max=g.Kit.GUNS[id].reload
                    g.reload_time=0.56*g.reload_max
                    tick()
                    expect(view.clip in ["reload","nock","draw"] and view.actor._field(9)<0.001,"loading "+id)
                else:
                    g.melee_length=0.66
                    g.melee=0.34
                    g.heavy=false
                    tick()
                    expect(view.clip==("slash" if s==2 else "throw"),"use "+id)
                    if s==2:
                        g.heavy=true
                        tick()
                        expect(view.clip=="power","heavy "+id)
                found+=1
                if found%20==0:
                    print("GAME_SLOT ",found," ",id," faults ",errors)
                    await process_frame
    expect(by_type.size()==196,"all slots")
    if complete:
        expect(found==194 and unchanged==2,"assigned count")
        var manual := 0
        for i in 4:
            var slot: String = "ABCD"[i]
            var id: String = ["ak47","eagle","knife","he"][i]
            host(id)
            press(KEY_F2)
            var palette=g.a16_picker
            expect(palette.shown and palette.matching.size()==view.available[slot].size(),"current slot "+slot)
            for code in view.available[slot]:
                palette.filter(code.to_lower())
                expect(palette.selected==code and palette.example.texture!=null,"find "+code)
                palette.show_effect()
                expect(palette.example.texture!=null,"still "+code)
                palette.show_model()
            press(KEY_ESCAPE)
            if g.state=="paused":g.resume()
            for code in view.available[slot]:
                view.chosen[id]=code
                tick()
                g.clock+=0.41
                tick()
                expect(view.actor.id==code and view.clip=="aim","manual "+code)
                expect(view.cache.size()<=4,"bounded cache")
                expect(view.foreground.sleeves==4 and view.foreground.hidden>=12,"manual gloves "+code)
                manual+=1
                if manual%24==0:
                    print("GAME_OVERRIDE ",manual," ",code," faults ",errors)
                    await process_frame
            view.chosen.erase(id)
        expect(manual==240 and view.bad.is_empty(),"240 selectable without failed imports")
    else:
        expect(view.available.A.size()==(7 if mini else 142),"bundle size")

func launch() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture="):captures=arg.trim_prefix("--capture=")
        if arg=="--all":complete=true
        if arg=="--mini":mini=true
        if arg=="--none":unmounted=true
        if arg=="--picker":quick=true
    var packed := load("res://archive16/dustline.tscn") as PackedScene
    if not packed:
        quit(1)
        return
    g=packed.instantiate()
    root.add_child(g)
    if g.get("a16_ready")==null:
        printerr("no adapter")
        quit(1)
        return
    await process_frame
    g.set_physics_process(false)
    g.set_process(false)
    if unmounted:
        expect(not g.a16_ready and g.arms.visible,"offline fallback")
        print("MISSING_BUNDLE ",checks," ",errors)
        quit(int(errors>0))
        return
    expect(g.a16_ready,"loaded")
    if not g.a16_ready:
        quit(1)
        return
    view=g.a16_hands
    bodies=g.a16_infected
    expect(g.prefs_path=="user://prefs-archive16.cfg","isolated settings")
    g.ultimate=true
    g.quality=false
    g.start()
    await physics_frame
    await physics_frame
    g.countdown=0.0
    g.clock=1.0
    g.player.change(false)
    g._camera(0.025)
    expect(g.state=="active" and g.fighters.size()>=9,"live game")
    host("ak47")
    expect(view.current=="A002" and not g.arms.visible,"A002")
    if view.actor:
        print("DETAIL ",view.actor.get_meta("finish")," ",view.finish.uses)
        expect(view.finish.tiles.size()==4 and view.actor.get_meta("finish")>5,"material maps")
        for channel in view.finish.uses:
            expect(view.finish.uses[channel]>0,"applied "+channel)
    expect(view.actor.animated and view.actor.frame_number()==view.pose,"loaded frame")
    expect(view.clip=="aim","aim")
    await still("carbine")
    var picker=g.a16_picker
    var start_clock: float=g.clock
    var start_mag: int=g.mag[0]
    press(KEY_F2)
    expect(picker.shown and picker.selected=="A002" and g.state=="paused","open search")
    expect(picker.matching.size()==(7 if mini else 142),"search pool")
    expect(picker.example.texture!=null and not picker.effect,"weapon photo")
    await still("picker")
    picker.field.text="ak-47"
    picker.filter(picker.field.text)
    expect("A002" in picker.matching,"accept hyphen")
    picker.filter("zz444404")
    expect(picker.selected.is_empty() and picker.confirm.disabled and picker.example.texture==null,"no match")
    picker.field.text="雷霆"
    picker.filter(picker.field.text)
    expect("A069" in picker.matching,"Chinese search")
    picker.field.text="a069"
    picker.filter(picker.field.text)
    expect(picker.selected=="A069" and picker.matching.size()==1,"target by number")
    picker.show_effect()
    expect(picker.effect and picker.example.texture!=null,"effect photo")
    await still("choice")
    press(KEY_ESCAPE)
    expect(not picker.shown and view.chosen.is_empty(),"cancel menu")
    if g.state=="paused":g.resume()
    press(KEY_F2)
    picker.filter("A012")
    press(KEY_ENTER)
    expect(not picker.shown and view.chosen.get("ak47","")=="A012","use choice")
    if g.state=="paused":g.resume()
    tick()
    expect(view.current=="A012" and g.weapon_id()=="ak47" and g.mag[0]==start_mag and g.clock==start_clock,"apply respects state")
    press(KEY_F2)
    picker.restore()
    if g.state=="paused":g.resume()
    tick()
    expect(view.current=="A002" and view.chosen.is_empty(),"default skin")
    g.clock+=0.41
    tick()
    if quick:
        print("PICKER_OK ",checks," checks ",errors," errors ",images," views")
        g.free()
        quit(int(errors>0))
        return
    g.ads=1.0
    tick()
    var fov: float=view.screen.camera.fov
    var expected:=rad_to_deg(2.0*atan(tan(deg_to_rad(28.0))*maxf(1.0,16.0/(9.0*float(view._aspect)))))
    print("SIGHTS ",view.screen.size," ",view._aspect," ",fov," expected ",expected)
    expect(absf(fov-expected)<0.02,"reframe for sights")
    await still("sight")
    g.ads=0.0
    tick()
    var mag: int = g.mag[0]
    g.ballistics.shoot(g)
    tick()
    expect(g.mag[0]==mag-1 and view.clip=="shoot" and view.actor._field(9)>0.05,"one discharge")
    await still("fire")
    g.clock+=0.25
    g.reload_gun()
    g.reload_time*=0.54
    tick()
    expect(view.clip=="reload" and view.actor._field(9)<0.01,"no muzzle reload")
    await still("reload")
    g.reload_time=g.reload_max*0.315
    tick()
    await still("insert")
    var old: String = view.current
    press(KEY_BRACKETRIGHT)
    tick()
    expect(view.current!=old and g.mag[0]==mag-1,"change appearance")
    press(KEY_BACKSLASH)
    tick()
    expect(view.current==old and view.chosen.is_empty(),"return")
    press(KEY_COMMA)
    tick()
    expect(not view.enabled and not view.screen.visible and g.arms.visible,"disable")
    press(KEY_COMMA)
    tick()
    expect(view.enabled and view.screen.visible and not g.arms.visible,"enable")
    g.player.respawn=1.0
    tick()
    expect(not g.arms.visible and not view.screen.visible,"respawn")
    g.player.respawn=0.0
    host("thunder")
    g.heavy=true
    g.melee_length=0.72
    g.melee=0.38
    tick()
    expect(view.current=="C035" and view.clip=="power","cut")
    await still("twin")
    g.melee=0
    tick()
    await still("sickles")
    host("jacko")
    await still("ready")
    g.melee=0.638
    g.windup=0.184
    tick()
    expect(view.current=="D010" and view.clip=="throw","toss")
    expect(not view.foreground.released and view.foreground.parts[0].visible,"grenade visible before launch")
    await still("throw")
    g.melee=g.melee_length*0.631
    g.windup=0.001
    tick()
    expect(view.pose<=53 and view.foreground.parts[0].visible,"grenade at hand before launch")
    g.melee=g.melee_length*0.629
    g.windup=0.0
    tick()
    expect(view.foreground.released and not view.foreground.parts[0].visible,"no duplicate projectile")
    await still("release")
    g.melee=0.0
    tick()
    expect(view.foreground.parts[0].visible,"recovered piece")
    host("smoke")
    expect(view.current.is_empty() and g.arms.visible,"no suitable model")
    host("ak47")
    await check_all()
    host("ak47")
    g._camera(.033)
    # Force one of each form for checking the presentation, all AI and
    # collision nodes are still owned by the running original game.
    for i in 8:
        var pawn=g.fighters[i+1]
        pawn.change(true,i>=6,i==7)
        pawn.position=g.player.position+Vector3((i%4-1.5)*1.7,0,-5.5-2.2*floorf(i/4.0))
        pawn.rotation.y=PI
    for n in 9:
        g.clock+=0.05
        tick()
    expect(bodies.active.size()==8,"eight targets")
    for i in 8:
        var pawn=g.fighters[i+1]
        var state: Dictionary = bodies.active[pawn.get_instance_id()]
        expect(state.rig.id=="V%03d"%(i+1) and not pawn.model.visible,"strain %d"%i)
        expect(state.rig.global_position.distance_to(pawn.model.global_position)<.0001,"parent %d"%i)
        expect(pawn.collision_layer==2 and pawn.collision_mask==1,"capsule %d"%i)
        expect(state.rig.global_basis.z.normalized().dot(-pawn.global_basis.z)>0.995,"facing %d"%i)
    await still("lineup")
    var test=g.fighters[8]
    test.position=g.player.position+Vector3(0,0,-2.8)
    test.attack=.30
    var max_hp: float=test.hp
    var capsule=test._collider.shape
    tick()
    expect(bodies.active[test.get_instance_id()].take=="light" and test.hp==max_hp,"claw")
    await still("mother")
    press(KEY_PERIOD)
    tick()
    expect(bodies.active.is_empty() and test.model.visible and test._collider.shape==capsule,"switch original")
    press(KEY_PERIOD)
    tick()
    expect(bodies.active.size()==8 and not test.model.visible,"reused actors")
    test.change(false)
    tick()
    expect(test.model.visible and bodies.active.size()==7,"return to humans")
    g.ultimate=false
    tick()
    expect(bodies.active.is_empty(),"ultimate mode only")
    g.ultimate=true
    g.go_menu()
    view.tick(g)
    bodies.tick(g,0)
    await process_frame
    print("DUSTLINE_OK ",checks," checks ",errors," errors ",images," views")
    g.free()
    quit(int(errors>0))
