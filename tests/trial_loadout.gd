## Exercise the Live panel, challenge actions and changes to a live opponent.
## Pass --capture=DIR after -- to save native 1280x800 UI views.
extends SceneTree

var page
var sheet
var folder := ""
var checks := 0
var failed := 0

func _initialize() -> void:
    exercise.call_deferred()

func check(result: bool, detail: String) -> void:
    checks += 1
    if not result:
        printerr("TRIAL_CONTROL_ERROR ",detail)
        failed += 1

func key(code: Key) -> void:
    for pressed in [true,false]:
        var event := InputEventKey.new()
        event.keycode = code
        event.physical_keycode = code
        event.pressed = pressed
        root.push_input(event,true)

func click(control: Control) -> void:
    var point := control.get_global_rect().get_center()
    check(control.is_visible_in_tree() and not control.disabled,control.text+" available")
    for pressed in [true,false]:
        var event := InputEventMouseButton.new()
        event.button_index = MOUSE_BUTTON_LEFT
        event.position = point
        event.global_position = point
        event.pressed = pressed
        event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
        root.push_input(event,true)

func choose(picker: OptionButton, index: int) -> void:
    picker.select(index)
    picker.item_selected.emit(index)

func tick(seconds: float) -> void:
    page.driver.advance(seconds)
    page._paint()

func pick(id: String) -> void:
    page.entry.text = id
    page._filter()
    page._select_row(0)
    check(page.shot.id==id,"select "+id)

func foe(id: String) -> void:
    for i in page.target_pick.item_count:
        if page.target_pick.get_item_metadata(i)==id:
            choose(page.target_pick,i)
            return
    check(false,"missing opponent "+id)

func fits(label: Label) -> void:
    var font := label.get_theme_font("font")
    var w := font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x
    check(w<=label.size.x+1.0,label.text+" overflows by "+str(w-label.size.x))

func sample(name: String) -> void:
    page._paint(true)
    if sheet.visible:
        for label in sheet.labels.values():
            fits(label)
    else:
        for label in [page.badge,page.enemy_display,page.energy_title,page.readouts.energy,page.readouts.effect,page.hint]:
            fits(label)
        if page.party.visible:
            fits(page.party)
    if folder.is_empty():
        return
    await process_frame
    await RenderingServer.frame_post_draw
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    check(image.save_png(folder.path_join(name+".png"))==OK,"save "+name)
    print("TRIAL_IMAGE ",name)

func exercise() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture="):
            folder = arg.trim_prefix("--capture=")
    if change_scene_to_file("res://trial/trial.tscn")!=OK:
        quit(2)
        return
    await scene_changed
    page = current_scene
    page.set_process(false)
    if not page.accessible:
        quit(3)
        return
    await process_frame
    sheet = page.loadout
    check(page.shot.id=="A002" and page.shot.enemy.id=="V005","initial loadout")
    check(page.shot.hp==5500 and page.shot.reserve==60,"base inventory")
    click(page.conditions.withSerum)
    check(page.shot.hp==4500 and not page.shot.enemy.with_serum,"serum removed")
    key(KEY_G)
    tick(0.85)
    choose(page.zone_pick,2)
    check(page.shot.enemy.shield and page.shot.enemy_factor()==1 and page.badge.text=="腿部外露","shield legs")
    var rig: Skeleton3D = page.other.skeleton
    var hip := rig.find_bone("Hips")
    var foot := rig.find_bone("Foot.L")
    var height := rig.get_bone_global_pose(hip).origin.y
    var floor_y := rig.get_bone_global_pose(foot).origin.y
    click(page.conditions.crouched)
    check(page.shot.enemy.shield and page.shot.enemy_factor()<1,"live crouching")
    check(rig.get_bone_global_pose(hip).origin.y<height-0.04,"crouched pelvis")
    check(absf(rig.get_bone_global_pose(foot).origin.y-floor_y)<0.001,"planted foot")
    click(page.conditions.crouched)
    check(is_equal_approx(rig.get_bone_global_pose(hip).origin.y,height),"restore stance")
    click(page.conditions.crouched)
    click(page.conditions.stationary)
    click(page.fire_keys.left)
    var hp: int = page.shot.hp
    check(hp<4500 and page.shot.enemy.can_rest,"pending recovery")
    await sample("leg")
    tick(2.999)
    check(page.shot.hp==hp,"before recovery")
    tick(0.001)
    check(page.shot.hp==4500 and is_equal_approx(page.hp_meter.size.x,360.0),"passive HP bar sync")
    click(page.conditions.withSerum)
    check(page.shot.hp==5500 and page.shot.ammo==29 and not page.shot.enemy.shield,"reset opponent only")
    check(page.other.selected=="low","low guard persists when shield closes")
    click(page.conditions.stationary)
    choose(page.zone_pick,0)
    foe("V006")
    page.shot.impact(600,"测试")
    key(KEY_G)
    tick(0.41)
    check(page.shot.hp==4200 and is_equal_approx(page.hp_meter.size.x,336.0),"teleport HP bar sync")
    foe("V007")
    click(page.flags.late)
    check(page.shot.hp==page.shot.enemy.max_hp and page.shot.hp>11000,"immediate final stage HP sync")
    key(KEY_E)
    key(KEY_G)
    key(KEY_T)
    tick(0.41)
    check(page.shot.enemy.id=="V008" and page.badge.text.contains("19 / 20"),"beam stock")
    await sample("ray")
    key(KEY_G)
    tick(0.59)
    check(page.shot.enemy.ray_ammo==20,"beam refill while claw selected")
    tick(11.0)
    key(KEY_G)
    key(KEY_T)
    check(page.shot.enemy.shell and page.enemy_display.text.contains("外壳"),"shell while recharging")
    fits(page.enemy_display)
    key(KEY_G)
    click(page.loadout_key)
    var time: float = page.shot.clock
    key(KEY_T)
    key(KEY_G)
    page._process(0.15)
    check(sheet.visible and page.shot.clock==time and page.shot.enemy.weapon=="claw","modal blocks time and input")
    click(sheet.full_button)
    check(sheet.preview.pieces==3,"ordinary primary with three companions")
    key(KEY_ESCAPE)
    check(not sheet.visible and page.shot.reserve==60,"discard draft")

    if "A127" in page.library_ids:
        key(KEY_K)
        click(sheet.examples.aid)
        check(sheet.preview.pieces==4 and sheet.preview.level==4,"four permanent items")
        check(sheet.preview.stock("A127").extraReserve==152,"strong default")
        await sample("loadout")
        click(sheet.period_buttons.A)
        click(sheet.single_button)
        check(sheet.preview.pieces==0 and not sheet.preview.skill,"preserve temporary primary")
        choose(sheet.slot_pickers.B,2)
        var sidearm: String = sheet.draft.slots.B
        click(sheet.full_button)
        check(sidearm!="" and sidearm!="B006" and sheet.draft.slots.B==sidearm,"fill only empty slots")
        check(not sheet.preview.skill and sheet.preview.pieces==3,"fill preserves temporary status")
        click(sheet.examples.aid)
        click(sheet.period_buttons.C)
        check(sheet.preview.pieces==3 and sheet.preview.level==2,"temporary melee excluded")
        click(sheet.tier_buttons["2016"])
        check(sheet.preview.stock("A127").extraReserve==38,"2016 reserve")
        await sample("classic")
        click(sheet.apply_button)
        check(not sheet.visible and page.shot.challenge and page.shot.gold.level==2,"apply example")
        check(page.shot.reserve==114 and is_equal_approx(page.shot.load_time,2.44),"2016 weapon timings")
        key(KEY_K)
        click(sheet.examples.aid)
        click(sheet.tier_buttons.strong)
        click(sheet.apply_button)
        check(page.shot.reserve==228 and is_equal_approx(page.shot.load_time,1.854),"restore strong timing")
        click(page.fire_keys.f)
        tick(0.47)
        check(page.shot.gold.pack>0 and page.shot.speed>1,"activated aid")
        await sample("aid")
        click(page.challenge_keys.u)
        check(page.shot.gold.ally_hp==100 and page.shot.gold.pack==0,"ally picked up")
        key(KEY_X)
        check(not page.shot.gold.alive and page.fire_keys.left.disabled,"down")
        await sample("down")
        key(KEY_X)
        check(page.shot.vital==100 and page.shot.gold.revives==1,"revive")
        key(KEY_HOME)
        key(KEY_F)
        key(KEY_Y)
        check(page.shot.vital==100 and not page.shot.gold.pack,"self picked up")
        for i in 2:
            click(page.challenge_keys.x)
            click(page.challenge_keys.x)
        check(not page.shot.gold.revives and page.shot.gold.alive,"two revives")
        key(KEY_X)
        check(page.challenge_keys.x.text.contains("重新开始"),"restart offered when exhausted")
        key(KEY_X)
        check(page.shot.gold.revives==2 and page.shot.vital==65,"restart trial")
        choose(page.target_number,4)
        check(page.shot.targets==5,"live group size")
        choose(page.presets,1)
        check(page.shot.targets==5 and page.shot.gold.level==4,"direct challenge preset")
    for ability in ["jump","quake","roar"]:
        if sheet.EXAMPLES[ability] not in page.library_ids:
            continue
        key(KEY_K)
        click(sheet.examples[ability])
        choose(sheet.target_count,3)
        click(sheet.apply_button)
        check(page.shot.targets==4,"target count")
        key(KEY_F)
        tick(0.24)
        check(page.board.skill==ability and page.board.fraction>0,"skill indicator "+ability)
        match ability:
            "jump": check(is_equal_approx(page.shot.gold.snapshot().jump,2.2),"jump boost")
            "quake": check(page.shot.stats.damage==960 and page.shot.effects.has("击退"),"quake")
            "roar": check(page.shot.speed>1 and page.shot.gold.snapshot().damage>1,"roar boost")
        await sample(ability)
    if "D004" in page.library_ids:
        choose(page.mode_pick,0)
        pick("D004")
        check(page.fire_keys.left.disabled and page.hint.text.contains("仅限变异"),"mode hint")
        await sample("restricted")
        choose(page.mode_pick,1)
        click(page.fire_keys.left)
        tick(0.6)
        check(page.shot.ammo==0 and page.shot.stats.damage>0,"enabled in mutation mode")
    if "D009" in page.library_ids:
        # The 100-HP range dummy respawns after a single close hit. Use a
        # surviving challenge target to read the stun on the original actor.
        choose(page.mode_pick,2)
        pick("D009")
        click(page.fire_keys.left)
        tick(0.6)
        check(page.shot.effects.has("眩晕"),"strong D009 stun")
        key(KEY_K)
        click(sheet.tier_buttons["2016"])
        click(sheet.apply_button)
        click(page.fire_keys.left)
        tick(0.6)
        check(not page.shot.effects.has("眩晕"),"classic D009")
    page._reset_trial()
    check(page.shot.id=="A002" and page.shot.hp==5500 and page.shot.targets==1,"restore original settings")
    print("LOADOUT_UI ",page.library_ids.size()," weapons ",checks," checks ",failed," failures")
    quit(int(failed>0))
