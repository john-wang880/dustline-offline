extends SceneTree
var page
var folder := ""
var checks := 0
var failures := 0

func key(code: Key) -> void:
    for down in [true,false]:
        var event:=InputEventKey.new()
        event.pressed=down
        event.keycode=code
        event.physical_keycode=code
        root.push_input(event,true)

func click_at(point: Vector2, idx: MouseButton=MOUSE_BUTTON_LEFT) -> void:
    for down in [true,false]:
        var event:=InputEventMouseButton.new()
        event.button_index=idx
        event.position=point
        event.global_position=point
        event.pressed=down
        event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        root.push_input(event,true)

func click(button: Button) -> void:
    check(button.is_visible_in_tree() and not button.disabled,"button "+button.text)
    click_at(button.get_global_transform_with_canvas()*(button.size*0.5))

func _initialize() -> void:
    exercise.call_deferred()

func check(test: bool, note: String) -> void:
    checks+=1
    if not test:
        failures+=1
        printerr("BAD_RANGE ",note)

func sample(key: String) -> void:
    if not folder: return
    await process_frame
    page._paint(true)
    await process_frame
    await RenderingServer.frame_post_draw
    await process_frame
    await RenderingServer.frame_post_draw
    var frame := root.get_texture().get_image()
    check(frame.save_png(folder.path_join(key+".png"))==OK,"capture "+key)
    print("RANGE_IMAGE ",key)

func exercise() -> void:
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
    print("RANGE_COUNT ",page.weapon_ids.size()," ",page.enemy_ids.size())
    var shot = page.shot
    check(shot.id=="A002","default")
    var capacity: int=shot.max_ammo
    var stock: int=shot.total_start-capacity
    check(shot.ammo==capacity and shot.reserve==stock,"ammo")
    page.step(0.1)
    await sample("first")
    page.press("left")
    page.release("left")
    var damage: int = shot.hit_value()
    check(shot.part==0 and shot.stats.damage==damage,"chest "+str(shot.stats.damage))
    check(shot.ammo==capacity-1 and shot.stats.hits==1,"first shot")
    await sample("shoot")
    page.command("g")
    page.step(0.8)
    page.refocus()
    page.press("left")
    page.release("left")
    var blocked := roundi(damage*float(shot.enemy.rules.shieldRatio))
    check(shot.enemy.shield and shot.stats.damage==damage+blocked,"shield "+str(shot.stats.damage))
    page.step(0.11)
    await sample("shield")
    page.command("r")
    page.step(shot.load_time*0.4)
    check(not shot.loading.is_empty() and page.avatar.selected=="reload","reloading")
    await sample("reload")
    page.step(shot.load_time*0.6+0.01)
    check(shot.ammo==capacity and shot.reserve==stock-2,"reload complete")
    page.yaw+=0.73
    page.press("left")
    page.release("left")
    check(shot.ammo==capacity-1 and shot.stats.hits==2,"off body missed")
    key(KEY_Z)
    page.step(0.4)
    click(page.hud.actions.menu)
    check(page.panel.visible,"open drawer")
    var clock: float=shot.clock
    page._process(0.2)
    key(KEY_T)
    check(shot.clock==clock and not page.captured,"pause in drawer")
    click(page.panel.distances[2])
    check(absf(page.volume.range_m-10.0)<0.02 and shot.ammo==capacity-1,"target distance")
    click(page.panel.options.crouch)
    check(shot.enemy.crouched and page.foe.selected=="block","shield crouch")
    await sample("panel")
    click(page.panel.options.crouch)
    click(page.panel.options.quality)
    check(page.lightweight and page.arms.stretch_shrink==2,"lightweight mode")
    click(page.panel.options.quality)
    check(not page.lightweight and page.arms.stretch_shrink==1,"standard mode")
    page.panel.search.text="A117"
    page.panel._refresh()
    check(page.panel.ids.size()==1 and page.panel.ids[0]=="A117","weapon search")
    page.panel._choose(0)
    key(KEY_TAB)
    check(not page.panel.visible and page.shot.id=="A117","equip from drawer")
    click_at(page.get_global_transform_with_canvas()*Vector2(640,400),MOUSE_BUTTON_RIGHT)
    check(page.shot.zoom==1 and page.motion.zoom==1 and page.captured,"right click scope")
    page.step(0.5)
    check(not page.arms.visible and page.camera.fov==25,"scope settled")
    await sample("zoom")
    click_at(page.get_global_transform_with_canvas()*Vector2(640,400))
    check(page.shot.stats.hits==1 and page.shot.ammo==page.shot.max_ammo-1,"fire scoped")
    key(KEY_ESCAPE)
    check(not page.captured,"release cursor")
    key(KEY_3)
    check(page.shot.melee and page.volume.range_m<2.0,"knife slot")
    await sample("knife")
    page.press("left")
    page.release("left")
    page.step(0.51)
    check(page.shot.stats.hits==1,"light hit")
    page.relocate(1)
    page.step(1.3)
    page.press("right")
    page.release("right")
    page.step(1.15)
    check(page.shot.stats.shots==2 and page.shot.stats.hits==1,"heavy too far")
    key(KEY_4)
    check(page.shot.thrown,"throwable slot")
    page.press("left")
    page.step(0.28)
    check(page.shot.ammo>0 and page.avatar.selected=="throw","throw held")
    page.release("left")
    page.step(0.30)
    check(page.fx.charge.visible and page.shot.stats.hits==0,"throw in flight")
    await sample("throw")
    page.step(0.31)
    check(page.shot.stats.hits==1 and not page.fx.charge.visible,"throw contact")
    await sample("blast")
    key(KEY_R)
    check(page.shot.ammo==page.shot.max_ammo and page.shot.stats.returned==1,"throw replenished")
    page.step(1.3)
    page.yaw=1.45
    page.press("left")
    page.release("left")
    page.step(0.67)
    check(page.shot.stats.hits==1,"missed throw")
    page.select_weapon("A002")
    page.select_foe("V007")
    key(KEY_E)
    page.step(2.57)
    key(KEY_G)
    page.step(1.12)
    key(KEY_T)
    page.step(0.90)
    var beam_capacity: int=int(page.shot.enemy.estimates.beamCapacity)
    check(page.foe.id=="V008" and page.shot.enemy.weapon=="beam" and page.shot.enemy.ray_ammo==beam_capacity-1,"evolution")
    check(page.target=="V008" and page.shot.mutant=="V008" and page.panel.options.late.disabled,"evolved target sync")
    await sample("beam")
    key(KEY_H)
    check(page.hud.folded,"HUD collapsed")
    key(KEY_H)
    check(not page.hud.folded,"HUD restored")
    page._move(Vector2(1,0),0.5,false,false)
    page.step(0.01)
    check(page.shot.moving and absf(page.camera.position.x)>1,"walk")
    key(KEY_SPACE)
    page._move(Vector2.ZERO,0.21,false,false)
    check(page.jump_height>0.4,"jump")
    page._move(Vector2.ZERO,0.85,false,false)
    check(page.jump_height==0,"landed")
    page.toggle("patrol",true)
    page.step(0.6)
    check(absf(page.foe.position.x)>0.3,"moving target")
    print("RANGE_DONE ",checks," checks ",failures," errors")
    quit(int(failures>0))
