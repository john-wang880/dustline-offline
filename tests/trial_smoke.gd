# Exercise both panes of the optional input-and-animation demonstrator.
extends SceneTree

var page
var dest := ""
var errors := 0
var total := 0

func _initialize() -> void:
    go.call_deferred()

func proof(ok: bool, note: String) -> void:
    if not ok:
        errors += 1
        printerr("INVALID ",note)

func sample(file: String) -> void:
    page._paint(true)
    if dest.is_empty():
        await process_frame
        return
    await process_frame
    await RenderingServer.frame_post_draw
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    var result := image.save_png(dest.path_join(file+".png"))
    proof(result==OK,file+" output")
    total += 1
    print("PICTURE ",file," ",image.get_width()," ",image.get_height())

func step(delta: float) -> void:
    page.driver.advance(delta)
    page._paint()

func pick(key: String) -> void:
    page.entry.text = key
    page._filter()
    proof(page.ids.size()==1,"matched "+key)
    page._select_row(0)
    proof(page.shot.id==key,"selected "+key)

func foe(key: String) -> void:
    for i in page.target_pick.item_count:
        if page.target_pick.get_item_metadata(i)==key:
            page.target_pick.select(i)
            page._target_changed(i)
            return
    proof(false,"missing "+key)

func go() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture="):
            dest=arg.trim_prefix("--capture=")
    var data := load("res://trial/trial.tscn") as PackedScene
    if not data:
        quit(1)
        return
    page = data.instantiate()
    root.add_child(page)
    page.set_process(false)
    if not page.get("accessible"):
        printerr("Trial failed to start")
        quit(1)
        return
    await process_frame
    proof(page.actor.id=="A002" and page.other.id=="V005","initial pair")
    proof(page.shot.ammo==30 and page.shot.reserve==60,"inventory")
    page._key_button("g")
    step(0.85)
    page._press("left")
    page._release("left")
    proof(page.shot.stats.damage==34 and page.shot.ammo==29,"shield")
    proof(page.actor.frame_number()==39 and page.other.selected=="block","muzzle against shield")
    await sample("shield")
    step(.16)
    page.side_pick.select(2)
    page._surface_changed(2)
    page._press("left")
    page._release("left")
    proof(page.shot.stats.damage==227,"rear damage")
    step(.2)
    page._key_button("r")
    step(1.16)
    page.normal_view.select(3)
    page._camera_changed(3)
    proof(page.actor.selected=="reload" and page.actor._field(9)<.01,"reload")
    await sample("reload")
    page._pause()
    var clock: float = page.shot.clock
    page._process(0.11)
    proof(is_equal_approx(page.shot.clock,clock),"pause")
    page._pause()
    step(1.32)
    proof(page.shot.ammo==30 and page.shot.reserve==58,"completed")
    page.normal_view.select(1)
    page._camera_changed(1)
    page._press("left")
    step(.29)
    page._release("left")
    proof(page.shot.stats.shots>=5,"held")
    await sample("first")
    page.normal_view.select(0)
    page.side_pick.select(0)
    foe("V004")
    page._key_button("g")
    step(2.2)
    proof(absf(page.other.opacity-0.05)<0.001,"fade")
    await sample("ghost")
    foe("V007")
    proof(page.fire_keys.e.disabled,"only evolve when late")
    page.flags.late.set_pressed_no_signal(true)
    page._toggled("late")
    proof(not page.fire_keys.e.disabled,"evolution enabled")
    page._key_button("e")
    proof(page.other.id=="V008" and page.shot.hp==40000,"evolution")
    step(2.4)
    page._key_button("g")
    step(1.3)
    page._key_button("t")
    step(1.18)
    proof(page.other.selected=="beam" and page.shot.enemy.weapon=="beam","beam")
    await sample("beam")
    page.mode_pick.select(2)
    page._mode_changed(2)
    pick("A113")
    page._prime()
    page._key_button("f")
    step(.63)
    proof(page.board.visible and page.shot.buff and page.actor.selected=="skill","skill against target")
    await sample("skill")
    page._press("left")
    step(.65)
    page._release("left")
    proof(page.shot.ammo==page.shot.max_ammo and page.shot.stats.spent==0,"free")
    if "B028" in page.library_ids:
        pick("B028")
        page._press("left")
        step(1.2)
        proof(page.shot.ammo==6 and page.actor._field(9)<0.001,"B028 hold")
        page._release("left")
        proof(page.shot.ammo==5 and page.actor._field(9)>0.05,"B028 release")
    pick("C035")
    page._key_button("r")
    step(.42)
    proof(page.shot.combined and page.actor.selected=="link","link")
    page._prime()
    page._press("right")
    page._release("right")
    step(.09)
    proof(page.shot.stats.skills==1,"gale")
    await sample("gale")
    pick("D010")
    page._press("left")
    step(.78)
    proof(page.shot.ammo==1 and page.actor.selected=="throw","hold")
    page._release("left")
    step(.63)
    proof(page.shot.stats.damage>0 and page.shot.ammo==0 and page.actor.selected=="recover","throw")
    page._key_button("q")
    proof(page.shot.ammo==1,"refill")
    for key in page.fire_keys:
        var b: Button = page.fire_keys[key]
        proof(b.position.x+b.size.x<1263,"layout "+key)
    print("TRIAL_DONE ",page.library_ids.size()," weapons ",total," images ",errors," errors")
    page.free()
    quit(1 if errors else 0)
