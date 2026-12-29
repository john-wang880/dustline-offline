## Native GL check for the actual transparent foreground. Pass --capture=DIR
## to save optional 8 x 6 contact sheets marked at the centre of the reticle.
extends SceneTree

var page
var folder := ""
var checks := 0
var errors := 0
var sheet: Image
var report: FileAccess

func _initialize() -> void:
    run.call_deferred()

func run() -> void:
    if DisplayServer.get_name()=="headless":
        print("RANGE_FRAMING skipped without a render device")
        quit()
        return
    if change_scene_to_file("res://range/range.tscn")!=OK:
        quit(2)
        return
    await scene_changed
    page=current_scene
    page.set_process(false)
    if not page.enabled:
        quit(3)
        return
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture="):
            folder=arg.trim_prefix("--capture=")
    if folder:
        report=FileAccess.open(folder.path_join("framing.csv"),FileAccess.WRITE)
        if not report:
            quit(4)
            return
        report.store_line("id,center_pixels,visible_pixels,left,top,width,height")
    page.hud.hide()
    page.space.hide()
    # Test the original foreground unless the reduced one is requested.
    page.quality("low" in OS.get_cmdline_user_args())
    page.arms.stretch_shrink=2
    await process_frame
    var n:=0
    var moving: bool="run" in OS.get_cmdline_user_args()
    for id in page.weapon_ids:
        page.select_weapon(id)
        if moving:
            page.relocate(2)
            page._move(Vector2.LEFT,0.25,false,false,true)
        page.step(0.14)
        await process_frame
        await RenderingServer.frame_post_draw
        await process_frame
        await RenderingServer.frame_post_draw
        var img: Image=page.arms.view.get_texture().get_image()
        var bounds := img.get_used_rect()
        img.resize(160,100,Image.INTERPOLATE_BILINEAR)
        var center := 0
        var pixels := 0
        for x in 160:
            for y in 100:
                if img.get_pixel(x,y).a<0.4:
                    continue
                if absi(x-80)<=3 and absi(y-50)<=3:
                    center+=1
                pixels+=1
        checks+=2
        if center>0:
            errors+=1
            printerr("RANGE_FRAMING_OCCLUDED ",id," ",center)
        if pixels<580:
            errors+=1
            printerr("RANGE_FRAMING_EMPTY ",id," ",pixels)
        if report:
            report.store_line("%s,%d,%d,%d,%d,%d,%d" % [id,center,pixels,bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y])
            if n%48==0:
                sheet=Image.create(1280,600,false,Image.FORMAT_RGBA8)
                sheet.fill(Color("24364c"))
            var cell:=Vector2i(n%8*160,floori(float(n%48)/8)*100)
            sheet.blend_rect(img,Rect2i(0,0,160,100),cell)
            sheet.fill_rect(Rect2i(cell.x+79,cell.y+49,3,3),Color("ffc08d"))
        n+=1
        if n%48==0 or n==page.weapon_ids.size():
            if report:
                sheet.save_png(folder.path_join("framing-%03d.png" % n))
                report.flush()
            print("FRAMED ",n," weapons ",errors," errors")
    if report:
        report.close()
    print("RANGE_FRAMING ",n," weapons ",checks," checks ",errors," errors")
    quit(int(errors>0))
