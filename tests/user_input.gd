# Dispatch public input events through the same root viewport as the application.
extends SceneTree

var failures := 0
var cases := 0

func _initialize() -> void:
    exercise.call_deferred()

func verify(ok: bool, title: String) -> void:
    cases += 1
    if not ok:
        failures += 1
        printerr("INPUT_ERROR ",title)

func key(code: Key) -> void:
    for pressed in [true,false]:
        var e := InputEventKey.new()
        e.keycode = code
        e.physical_keycode = code
        e.pressed = pressed
        root.push_input(e,true)

func button(x: float, y: float, pressed: bool, which: MouseButton = MOUSE_BUTTON_LEFT) -> void:
    var e := InputEventMouseButton.new()
    e.position = Vector2(x,y)
    e.global_position = e.position
    e.button_index = which
    e.button_mask = (1 << (which-1)) if pressed else 0
    e.pressed = pressed
    root.push_input(e,true)

func click(x: float, y: float, which: MouseButton = MOUSE_BUTTON_LEFT) -> void:
    button(x,y,true,which)
    button(x,y,false,which)

func exercise() -> void:
    var path := "res://trial/trial.tscn"
    if not ResourceLoader.exists(path) or change_scene_to_file(path)!=OK:
        quit(2)
        return
    await scene_changed
    var page = current_scene
    page.set_process(false)
    if not page.get("accessible"):
        quit(3)
        return
    await process_frame
    key(KEY_G)
    verify(page.shot.enemy.shield,"G toggles shield")
    page.driver.advance(0.60)
    var ammo: int = page.shot.ammo
    button(600,346,true)
    verify(page.shot.held,"click inside view")
    page.driver.advance(0.25)
    button(880,681,false)
    verify(not page.shot.held and page.pressed_state.is_empty(),"release outside")
    verify(ammo-page.shot.ammo>=2,"held fire")
    var after: int = page.shot.ammo
    page.driver.advance(0.6)
    click(316,538)
    verify(page.shot.ammo==after-1,"left action button")
    key(KEY_R)
    verify(not page.shot.loading.is_empty(),"R")
    key(KEY_SPACE)
    verify(page.paused,"space pause")
    var time: float = page.shot.clock
    page._process(.1)
    click(618,366)
    verify(is_equal_approx(time,page.shot.clock) and not page.shot.loading.is_empty(),"paused shot")
    key(KEY_SPACE)
    key(KEY_Q)
    verify(not page.paused and page.shot.loading.is_empty(),"resume, cancel")
    key(KEY_C)
    verify(page.normal_view.selected==1,"first camera")
    click(620,320,MOUSE_BUTTON_WHEEL_UP)
    verify(page.subject.zoom>1 and is_equal_approx(page.opponent.zoom,1),"individual zoom")
    click(116,141)
    verify(page.entry.has_focus(),"focus search")
    key(KEY_C)
    verify(page.normal_view.selected==1,"shortcut suppressed")
    page.entry.text="D010"
    page.entry.emit_signal("text_changed","D010")
    key(KEY_ENTER)
    await process_frame
    verify(page.shot.id=="D010","search enter")
    button(554,320,true)
    page.driver.advance(0.63)
    verify(page.shot.held and page.shot.ammo==1,"grenade held")
    button(554,320,false)
    page.driver.advance(0.65)
    verify(page.shot.ammo==0,"grenade released")
    key(KEY_Q)
    verify(page.shot.ammo==1,"grenade reset")
    button(532,345,true)
    page.notification(MainLoop.NOTIFICATION_APPLICATION_FOCUS_OUT)
    button(532,345,false)
    verify(not page.shot.held and page.shot.ammo==1,"focus loss cancels held action")
    click(1168,35)
    await process_frame
    await process_frame
    verify(current_scene!=null and current_scene.scene_file_path=="res://studio.tscn","model library")
    if current_scene!=null and "standalone" not in OS.get_cmdline_user_args():
        click(920,32)
        await process_frame
        await process_frame
        verify(current_scene!=null and current_scene.scene_file_path==path,"back to trial")
    print("APP_INPUT ",cases," checks ",failures," failures")
    quit(int(failures>0))
