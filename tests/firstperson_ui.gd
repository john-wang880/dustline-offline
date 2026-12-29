# Exercise the packaged F5 scene with real Godot GUI events. Run under a
# display driver for the extra PNG and preview tests, headless for input only.
extends SceneTree

const Preview = preload("res://preview.gd")
const Scene = preload("res://preview.tscn")
var app: Preview
var output := ""
var report := ""
var errors := 0
var checks := 0
var gpu := false
var exports := 0

func _initialize() -> void:
    run.call_deferred()

func expect(value: bool,context: String) -> void:
    checks += 1
    if value:return
    errors += 1
    printerr("FIRST_UI_MISMATCH ",context)

func keycode(code: Key,ctrl := false,symbol := 0) -> void:
    for down in [true,false]:
        var input := InputEventKey.new()
        input.pressed = down
        input.keycode = code
        input.physical_keycode = code
        input.ctrl_pressed = ctrl
        input.unicode = symbol
        root.push_input(input,true)

func click(at: Vector2) -> void:
    var move := InputEventMouseMotion.new()
    move.position = at
    move.global_position = at
    root.push_input(move,true)
    for down in [true,false]:
        var input := InputEventMouseButton.new()
        input.position = at
        input.global_position = at
        input.button_index = MOUSE_BUTTON_LEFT
        input.pressed = down
        root.push_input(input,true)

func photo(filename: String) -> void:
    await process_frame
    await process_frame
    if gpu and output:
        await RenderingServer.frame_post_draw
        var file := output.path_join(filename+".png")
        expect(root.get_texture().get_image().save_png(file) == OK,"snapshot "+file)

func straight_edge(image: Image) -> bool:
    var pixels := image.get_data()
    for i in range(3,pixels.size(),4):
        if pixels[i] > 0 and pixels[i] < 255 and pixels[i-3] > pixels[i]:return true
    # Drivers without MSAA do not produce partially covered pixels.
    return image.detect_alpha() != Image.ALPHA_BLEND

func test_export() -> void:
    var previous := ""
    for index in 2:
        if index == 0:
            click(Vector2(1190,26))
        else:
            keycode(KEY_P)
        expect(app.exporting,"capture scheduled")
        keycode(KEY_RIGHT)
        await RenderingServer.frame_post_draw
        await process_frame
        expect(not app.exporting and app.hands.frame == 83,"capture is atomic")
        var path := app.last_export
        expect(path != previous and FileAccess.file_exists(path),"unique PNG name")
        if not FileAccess.file_exists(path):return
        expect(path.begins_with(ProjectSettings.globalize_path("user://frames/A002_07_0083")),"path")
        var image := Image.load_from_file(path)
        expect(image != null and image.get_size() == Vector2i(1280,720),"PNG size")
        expect(image.get_pixel(16,16).a == 0 and image.get_used_rect().get_area() > 25000,"alpha and model")
        expect(straight_edge(image),"straight alpha edges")
        expect(app.message.text.contains(path) and app.notice.visible,"save notification")
        if previous:
            expect(FileAccess.get_sha256(path) == FileAccess.get_sha256(previous),"same frame")
        previous = path
        exports += 1
    await photo("saved")
    expect(app.notice.size.y < 200,"notification height")
    keycode(KEY_ESCAPE)

func run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--shots="):output = arg.trim_prefix("--shots=")
        if arg.begins_with("--report="):report = arg.trim_prefix("--report=")
    gpu = DisplayServer.get_name() != "headless"
    if gpu and output:DirAccess.make_dir_recursive_absolute(output)
    app = Scene.instantiate()
    root.add_child(app)
    await photo("preview")
    var arms := app.hands
    expect(app.configured and arms.id == "A002" and arms.frame == 27,"startup")
    if not app.configured:
        app.free()
        quit(2)
        return
    expect(app.keys.size() >= 12 and app.keys == app.matches,"empty search")
    expect(arms.get_global_rect() == Rect2(300,58,960,540),"inset")
    expect(arms.view.size == Vector2i(1280,720),"render area")
    keycode(KEY_F,true)
    expect(app.search.has_focus(),"focus")
    for code in [KEY_P,KEY_H,KEY_B,KEY_V,KEY_R,KEY_L,KEY_SPACE,KEY_3,KEY_LEFT,KEY_DOWN]:
        keycode(code,false,code if code <= KEY_Z else 0)
    expect(app.panel.visible and not app.exporting and app.showing == 0,"typing does not change panels")
    expect(not arms.loop and arms.sight == 0. and not arms.playing and arms.frame == 27,"typing does not control playback")
    await process_frame
    await process_frame
    expect(app.search.text.length() >= 7 and app.matches.is_empty(),"no matches")
    keycode(KEY_ESCAPE)
    expect(not app.search.has_focus() and app.search.text == "" and app.matches == app.keys,"reset search")
    keycode(KEY_F,true)
    for code in [KEY_A,KEY_K,KEY_MINUS,KEY_4,KEY_7]:
        keycode(code,false,code+32 if code in [KEY_A,KEY_K] else code)
    await process_frame
    await process_frame
    expect(app.matches.has("A002") and app.matches.size() < app.keys.size(),"case and punctuation")
    keycode(KEY_ENTER)
    expect(not app.search.has_focus() and arms.id == "A002","name submit")
    keycode(KEY_ESCAPE)
    keycode(KEY_DOWN)
    expect(arms.id == app.keys[app.keys.find("A002")+1],"next")
    click(Vector2(205,140))
    await process_frame
    await process_frame
    expect(arms.id == "A002","previous button")
    keycode(KEY_4)
    expect(arms.segment == "reload" and arms.frame == 56 and arms.playing,"take")
    arms.advance(.5)
    keycode(KEY_R)
    expect(arms.frame == 56 and arms.playing,"restart")
    click(Vector2(345,689))
    expect(not arms.playing,"pause")
    keycode(KEY_RIGHT)
    expect(arms.frame == 57,"step forward")
    keycode(KEY_LEFT)
    expect(arms.frame == 56,"step back")
    click(Vector2(306,654))
    expect(arms.frame == 1 and arms.segment == "Preview","scrub outside")
    keycode(KEY_SPACE)
    arms.advance(arms.duration+1.)
    expect(not arms.playing and arms.frame == 132,"full completion")
    keycode(KEY_L)
    click(app.takes.get_child(4).get_global_rect().get_center())
    arms.advance(arms.duration*1.5)
    expect(arms.loop and arms.playing and arms.segment == "reload" and is_equal_approx(arms.frame,85.5),"loop clip button")
    keycode(KEY_L)
    keycode(KEY_0)
    expect(arms.segment == "Preview" and arms.frame == 1,"interrupt with full Preview")
    keycode(KEY_4)
    click(Vector2(306+948.*82./131.,654))
    expect(arms.frame == 83 and not arms.playing and arms.segment == "reload","scrub within take")
    await photo("reload")
    if gpu:await test_export()
    click(Vector2(306+948.*26./131.,654))
    var hip := arms.eye.transform
    keycode(KEY_V)
    expect(arms.eye.transform != hip,"different points of view")
    expect(arms.sight == 1.,"second camera")
    await photo("sight")
    click(Vector2(743,28))
    expect(arms.sight == 0.,"first camera")
    var pulse := false
    for frame in range(36,56):
        app._seek(frame)
        if arms.flash.visible:
            pulse = true
            await photo("shot")
            break
    expect(pulse,"muzzle flash in shoot clip")
    app._seek(83)
    for state in [1,2,0]:
        keycode(KEY_B)
        expect(app.showing == state,"backdrop")
        if state == 2:await photo("checker")
    keycode(KEY_H)
    expect(not app.panel.visible and arms.get_global_rect() == Rect2(0,0,1280,720),"clean view")
    await photo("clean")
    click(Vector2(200,400))
    expect(app.panel.visible and arms.id == "A002","return click consumed")
    for word in ["南瓜","c035","A125","A097"]:
        keycode(KEY_F,true)
        app.search.clear()
        for letter in word:keycode(KEY_UNKNOWN,false,letter.unicode_at(0))
        await process_frame
        await process_frame
        expect(app.matches.size() >= 1 and app.matches.size() < app.keys.size(),"filter "+word)
        if app.matches.is_empty():continue
        keycode(KEY_ENTER)
        expect(arms.id in app.matches and not app.search.has_focus(),"apply "+word)
        if word == "南瓜":expect(arms.id == "D010","Chinese")
        else:expect(arms.id.to_lower() == word.to_lower(),"catalog ID")
        keycode(KEY_ESCAPE)
        await photo(arms.id)
        expect(app.takes.get_global_rect().end.x <= 1260,"clip layout")
        expect(app.rows.get_global_rect().encloses(app.lookup[arms.id].get_global_rect()),"selected row visible")
    var details := {"models":app.keys.size(),"checks":checks,"exports":exports,"errors":errors}
    print("FIRST_UI ",JSON.stringify(details))
    if report:
        var file := FileAccess.open(report,FileAccess.WRITE)
        file.store_line(JSON.stringify(details,"  "))
        file.close()
    app.free()
    quit(int(errors>0))
