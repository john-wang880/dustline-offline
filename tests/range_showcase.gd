## Verify updated weapon displays on the same unmodified project index. The
## optional PNGs are taken directly from the Godot viewport after skin upload.
extends SceneTree

const PAIRS := {
    "A002":"V005","A034":"V001","A069":"V003",
    "A097":"V004","A113":"V007","A120":"V008"
}

var page
var folder:=""
var checks:=0
var errors:=0
var count:=0

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        errors+=1
        printerr("BAD_SHOWCASE ",page.weapon," ",label)

func sample(label: String) -> void:
    if not folder:
        return
    page._paint(true)
    for i in 3:
        await process_frame
        await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    check(image.save_png(folder.path_join(page.weapon+"-"+label+".png"))==OK,"capture "+label)
    if label in ["hold","run","fire","reload"]:
        var arm: Image=page.arms.view.get_texture().get_image()
        arm.resize(160,100,Image.INTERPOLATE_BILINEAR)
        var obstructed:=0
        for x in range(77,84):
            for y in range(47,54):
                obstructed+=int(arm.get_pixel(x,y).a>0.4)
        check(obstructed==0,label+" clear crosshair")

func inspect_flash() -> void:
    check(page.arms.pulse.visible and page.arms.pulse.light_energy>0.0,"muzzle light")
    var tip: Vector3=page.arms.pulse.global_position
    var camera: Camera3D=page.arms.camera
    var viewport: Vector2=page.arms.view.size
    var pos: Vector2=camera.unproject_position(tip)/viewport*Vector2(1280,800)
    check(not camera.is_position_behind(tip) and Rect2(0,0,1280,800).has_point(pos),"projected tip in frame")
    var mismatch:=INF
    for effect in page.fx.sparks:
        if effect.kind=="trace":
            mismatch=pos.distance_to(page.camera.unproject_position(effect.from))
            break
    check(mismatch<0.25,"trace starts at projected muzzle")
    print("RANGE_TIP ",page.weapon," ",pos," delta ",mismatch)

func test_weapon(id: String, target: String) -> void:
    check(page.equip(id,target),"equipped")
    page.relocate(1)
    page.step(0.09)
    page.refocus()
    await sample("hold")
    for i in 16:
        page._move(Vector2.LEFT,1.0/60.0,false,false,true)
        page.step(1.0/60.0)
    check(page.motion.running,"run")
    await sample("run")
    page.relocate(1)
    var s=page.shot
    var capacity: int=s.ammo
    var stock: int=s.reserve
    page.press("left")
    page.release("left")
    check(s.stats.hits==1 and s.ammo==capacity-1,"first hit")
    inspect_flash()
    await sample("fire")
    page.step(1.0/s.rate+0.45)
    page.command("r")
    check(not s.loading.is_empty(),"reload")
    var span: float=s.loading.until-s.clock
    page.step(span*0.43)
    check(page.avatar.selected=="reload","reload pose")
    await sample("reload")
    page.step(span*0.57+0.05)
    check(s.ammo==capacity and s.reserve==stock-1 and not s.loading,"magazine restored")
    if target=="V004":
        page.command("g")
        page.step(1.25)
        check(page.foe.opacity<0.15 and s.enemy.active_now,"fade active")
        print("RANGE_OPACITY ",page.foe.opacity)
        await sample("fade")
        page.step(maxf(0.0,s.enemy.active-s.enemy.time)+1.7)
        check(page.foe.opacity>0.99 and not s.enemy.active_now,"fade cleared")
    count+=1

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
    page.quality("low" in OS.get_cmdline_user_args())
    for id in PAIRS:
        if id in page.weapon_ids and PAIRS[id] in page.enemy_ids:
            await test_weapon(id,PAIRS[id])
    print("RANGE_SHOWCASE ",count," weapons ",checks," checks ",errors," errors")
    quit(int(errors>0 or count==0))
