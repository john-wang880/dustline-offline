# Deterministic test of the sample scene with real engine render targets.
extends SceneTree

var page
var dest := ""
var errors := 0
var total := 0

func _initialize() -> void:
    go.call_deferred()

func proof(ok: bool, text: String) -> void:
    if not ok:
        printerr("INVALID ",text)
        errors += 1

func picture(file: String) -> void:
    if dest.is_empty():
        await process_frame
        return
    await process_frame
    await RenderingServer.frame_post_draw
    await process_frame
    await RenderingServer.frame_post_draw
    var image := root.get_texture().get_image()
    if image:
        var err := image.save_png(dest.path_join(file+".png"))
        proof(err==OK,file+" write")
        total += 1
        print("CAPTURE ",file," ",image.get_width()," ",image.get_height())
    else:
        proof(false,"missing pixels")

func go() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture="):
            dest=arg.trim_prefix("--capture=")
    var data := load("res://studio.tscn") as PackedScene
    if not data:
        quit(1)
        return
    page=data.instantiate()
    root.add_child(page)
    await process_frame
    if not page.get("actor") or page.actor.id!="V008":
        printerr("Could not initialize preview")
        if page.get("actor"):
            print("INIT ",page.actor.id," ",page.actor.directory," ",page.actor.file_for("V008"))
            print("HINT ",page.hint.text," ",page.group," ",page.ids.slice(0,3))
        quit(1)
        return
    proof(page.actor.frame_number()==596,"start")
    proof(page.cameras.selected==6 and page.follow and page.burst.visible,"camera")
    await picture("ultimate")
    page.play_feature()
    proof(page.actor.playing and page.actor.selected=="beam","play beam")
    page._scrub(601)
    proof(not page.actor.playing and page.actor.frame_number()==601,"seek")
    page.activate(0,"V007")
    proof(page.actor.id=="V007" and page.actor.frame_number()==507,"ward")
    await picture("ward")
    page.activate(0,"V004")
    page.set_camera(4)
    page._scrub(110)
    proof(is_equal_approx(page.actor.opacity,1.0),"face")
    await picture("face")
    page.set_camera(5)
    page._scrub(474)
    proof(is_equal_approx(page.actor.opacity,0.05),"fade")
    await picture("fade")
    page.activate(1,"P001")
    proof(page.actor.id=="P001","person")
    page.play_feature()
    proof(page.actor.playing and page.actor.selected=="run","run")
    page.activate(2,"A002")
    proof(page.follow and not page.burst.visible,"tracking shot")
    page.set_camera(3)
    proof(page.actor.id=="A002" and page.lens.projection==Camera3D.PROJECTION_PERSPECTIVE,"first person")
    await picture("first")
    page.set_camera(page.cameras.item_count-1)
    page.actor.play_take("shoot")
    page._scrub(39)
    proof(page.burst.visible and page.actor.model.find_child("*Shot*",true,false).scale.x>.97,"fire")
    await picture("fire")
    page.play_feature()
    page.actor.pause()
    proof(page.actor.selected=="reload" and is_equal_approx(page.actor.duration,2.44),"retime")
    page._scrub(84)
    page.set_camera(2)
    proof(page.actor.model.find_child("*Shot*",true,false).scale.x<.0001 and not page.burst.visible,"no muzzle in reload")
    await picture("exchange")
    page.step(-1)
    proof(page.actor.frame_number()==83,"step")
    page.activate(2,"C035")
    page.actor.play_take("link")
    page._scrub(83)
    proof(page.actor.selected=="link","hook")
    page.activate(2,"D010")
    page.set_camera(5)
    proof(page.cameras.selected==5,"throw")
    page.activate(3,"A113")
    proof(not page.actor.animated and not page.podium.visible,"prop")
    await picture("prop")
    page.set_camera(2)
    proof(page.lens.transform.is_finite() and absf(page.lens.transform.basis.determinant()-1)<.001,"top view")
    page.entry.text="A002"
    page.refresh_list()
    proof(page.ids.size()==1,"search")
    page.select_row(0)
    page.play_feature()
    proof(page.actor.animated and page.actor.id=="A002","pair")
    for i in page.tabs.size():
        proof(page.tabs[i].size.x<=126,"button width")
    print("STUDIO_DONE pictures ",total," failures ",errors)
    quit(int(errors>0))
