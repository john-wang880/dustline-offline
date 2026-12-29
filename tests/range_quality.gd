## Verify the optional compact meshes, live material links, unchanged bones and
## high-detail restoration. Optionally capture paired images at 1280 x 800.
extends SceneTree

var page
var checks := 0
var errors := 0
var folder := ""
var sheets := {}
var ids := {}

func _initialize() -> void:
    run.call_deferred()

func check(ok: bool, label: String) -> void:
    checks+=1
    if not ok:
        printerr("BAD_QUALITY ",page.weapon," ",page.foe.id," ",label)
        errors+=1

func verify(layer, actor) -> void:
    check(is_instance_valid(layer.proxy),"compact mesh")
    if not is_instance_valid(layer.proxy):
        return
    check(layer.proxy.visible and layer.enabled,"proxy visible")
    check(layer.display_triangles>0 and layer.display_triangles<layer.original_triangles,"simplified")
    check(layer.model_id==actor.model.get_instance_id(),"current model")
    check(layer.proxy.get_node(layer.proxy.skeleton)==actor.skeleton,"rig attached")
    var materials:={}
    var valid:=true
    for part in layer.original:
        if part.visible or part.skin!=layer.proxy.skin:
            valid=false
        for i in part.mesh.get_surface_count():
            materials[part.get_active_material(i)]=true
    check(valid,"one visible skin")
    for i in layer.proxy.mesh.get_surface_count():
        if not materials.erase(layer.proxy.get_active_material(i)):
            valid=false
    check(valid and not materials,"shared live materials")
    if actor.id not in ids:
        ids[actor.id]=true
        print("RANGE_MESH ",actor.id," ",layer.original_triangles," -> ",layer.display_triangles)

func restored(layer) -> void:
    var ok: bool=not layer.enabled and (not is_instance_valid(layer.proxy) or not layer.proxy.visible)
    for node in layer.original+layer.effects:
        if not node.visible:
            ok=false
    check(ok,"original restored")

func sample(label: String, cell: int=-1) -> void:
    if not folder:
        return
    page._paint(true)
    if cell>=0:
        page.arms.hide()
        page.hud.hide()
    for i in 3:
        await process_frame
        await RenderingServer.frame_post_draw
    var image:=root.get_texture().get_image()
    if cell>=0:
        var panel: Image=sheets[label]
        var x:=floori(float(image.get_width())*0.5)
        var y:=floori(float(image.get_height())*0.54)
        var w:=roundi(float(image.get_width())*0.356)
        var h:=roundi(float(image.get_height())*0.724)
        var center:=image.get_region(Rect2i(x-w/2,y-h/2,w,h))
        center.convert(Image.FORMAT_RGB8)
        center.resize(400,508,Image.INTERPOLATE_BILINEAR)
        panel.blit_rect(center,Rect2i(0,0,400,508),Vector2i(cell%4*400,(cell>>2)*508))
        page.hud.show()
        page._paint(true)
    else:
        check(image.save_png(folder.path_join(label+".png"))==OK,label+" capture")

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
    if folder:
        for k in ["standard","low"]:
            sheets[k]=Image.create(1600,1016,false,Image.FORMAT_RGB8)
    check(not page.lightweight and not page.foe_skin.enabled,"default quality")
    for n in page.enemy_ids.size():
        var code=page.enemy_ids[n]
        page.select_foe(code)
        page.relocate(1)
        page.step(0.1)
        page.refocus()
        var before: Dictionary=page.shot.sight()
        var rig: int=page.foe.skeleton.get_instance_id()
        var clip: int=page.foe.frame_number()
        await sample("standard",n)
        page.quality(true)
        verify(page.foe_skin,page.foe)
        verify(page.arm_skin,page.avatar)
        var after: Dictionary=page.shot.sight()
        check(before.part==0 and before==after,"identical hit")
        check(rig==page.foe.skeleton.get_instance_id() and clip==page.foe.frame_number(),"same rig and pose")
        await sample("low",n)
        page.press("left")
        page.release("left")
        check(page.shot.stats.hits==1,"fire")
        if code=="V005":
            await sample("low-shot")
        page.step(0.46)
        page.command("g")
        page.step(0.88)
        if code=="V004":
            check(page.foe.opacity<1,"fade")
        elif code=="V005":
            check(page.foe.selected=="block" and page.foe_skin.effects.any(func(o):return o.visible),"shield effects")
            await sample("low-shield")
        elif code=="V007":
            page.command("e")
            verify(page.foe_skin,page.foe)
            check(page.foe.id=="V008","evolved rig")
        page.quality(false)
        restored(page.foe_skin)
        restored(page.arm_skin)
    if folder:
        for k in sheets:
            check(sheets[k].save_png(folder.path_join(k+"-targets.png"))==OK,k+" sheet")
    page.select_foe("V005")
    page.quality(true)
    var picks: PackedStringArray="A002 A031 A056 A057 A093 A113 A117 A125 B019 B028 B036 C032 C035 D004 D009".split(" ")
    for id in page.weapon_ids:
        if "all" not in OS.get_cmdline_user_args() and id not in picks:
            continue
        page.select_weapon(id)
        verify(page.arm_skin,page.avatar)
        var proxy=page.arm_skin.proxy
        page.command("reset")
        check(page.arm_skin.proxy==proxy,"same asset cache")
        for node in page.arm_skin.original:
            check(not node.visible,"hidden after reset")
    page.quality(false)
    restored(page.foe_skin)
    restored(page.arm_skin)
    print("RANGE_QUALITY ",ids.size()," models ",checks," checks ",errors," errors")
    quit(int(errors>0))
