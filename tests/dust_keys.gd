# UI input through the root of an unmodified Dustline editor checkout with
# archive16 installed. Pass -- --archive16=<model root> when using Link.
extends SceneTree

var cases := 0
var errors := 0

func _initialize() -> void:
    examine.call_deferred()

func check(ok: bool, what: String) -> void:
    cases+=1
    if not ok:
        errors+=1
        printerr("MISMATCH ",what)

func tap(code: Key, point: int = 0) -> void:
    for state in [true,false]:
        var k:=InputEventKey.new()
        k.keycode=code
        k.physical_keycode=code
        k.pressed=state
        k.unicode=point if state else 0
        root.push_input(k,true)

func enter_string(s: String) -> void:
    for i in s.length():
        tap(s.to_upper().unicode_at(i) as Key,s.unicode_at(i))
    await process_frame
    await process_frame

func press(node: Control) -> void:
    var point:=node.get_global_rect().get_center()
    var motion:=InputEventMouseMotion.new()
    motion.position=point
    motion.global_position=point
    root.push_input(motion,true)
    for down in [true,false]:
        var mouse:=InputEventMouseButton.new()
        mouse.button_index=MOUSE_BUTTON_LEFT
        mouse.position=point
        mouse.global_position=point
        mouse.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
        mouse.pressed=down
        root.push_input(mouse,true)

func examine() -> void:
    var path:="res://archive16/dustline.tscn"
    if not ResourceLoader.exists(path) or change_scene_to_file(path)!=OK:
        quit(2)
        return
    await scene_changed
    var g=current_scene
    await process_frame
    if not g.get("a16_ready"):
        quit(3)
        return
    var p=g.a16_picker
    var hands=g.a16_hands
    check(g.prefs_path=="user://prefs-archive16.cfg" and not FileAccess.file_exists("user://prefs.cfg"),"isolated")
    check(g.state=="menu" and p and not p.shown,"host menu")
    g.primary="ak47"
    g.ultimate=true
    g.quality=false
    tap(KEY_F2)
    await process_frame
    check(p.shown and p.field.has_focus() and p.selected=="A002" and g.state=="menu","open in menu")
    tap(KEY_DOWN)
    check(p.selected!="A002","move down")
    tap(KEY_UP)
    check(p.selected=="A002","move up")
    tap(KEY_PAGEDOWN)
    check(p.selected!="A002","page")
    tap(KEY_F2)
    check(not p.shown and hands.chosen.is_empty() and g.state=="menu","cancel in menu")
    tap(KEY_ENTER)
    await physics_frame
    await physics_frame
    check(g.state=="active","start")
    g.set_physics_process(false)
    g.set_process(false)
    g.countdown=0.0
    g.clock=1.2
    g.player.change(false)
    g.weapon=0
    g.primary="ak47"
    hands.tick(g)
    g.clock+=0.61
    hands.tick(g)
    var base:=[g.mag.duplicate(),g.reserve.duplicate(),g.player.hp,g.clock,g.weapon_id()]
    check(hands.current=="A002","default weapon")
    tap(KEY_F2)
    await process_frame
    check(p.shown and p.field.has_focus() and g.state=="paused","paused")
    await enter_string("a069")
    check(p.field.text=="a069" and p.selected=="A069" and p.matching.size()==1,"input search")
    var sample=p.example.texture
    press(p.brightness)
    check(p.effect and p.example.texture!=null and p.example.texture!=sample,"click effects")
    press(p.original)
    check(not p.effect and p.example.texture!=null,"click appearance")
    tap(KEY_ENTER)
    hands.tick(g)
    check(g.state=="active" and hands.current=="A069" and not p.shown,"apply and return")
    tap(KEY_F2)
    await process_frame
    await enter_string("z0")
    tap(KEY_ENTER)
    check(p.shown and p.confirm.disabled and p.matching.size()==0 and p.example.texture==null,"disabled empty")
    tap(KEY_ESCAPE)
    check(not p.shown and g.state=="active" and hands.current=="A069","cancel preserves choice")
    tap(KEY_F2)
    await process_frame
    press(p.reset)
    hands.tick(g)
    check(g.state=="active" and hands.current=="A002" and hands.chosen.is_empty(),"click default")
    tap(KEY_F2)
    await process_frame
    await enter_string("a012")
    press(p.confirm)
    hands.tick(g)
    check(g.state=="active" and hands.current=="A012" and not p.shown,"click accept")
    tap(KEY_BACKSLASH)
    hands.tick(g)
    check(hands.current=="A002","default shortcut")
    tap(KEY_BRACKETRIGHT)
    hands.tick(g)
    check(hands.current!="A002","cycle next")
    tap(KEY_BRACKETLEFT)
    hands.tick(g)
    check(hands.current=="A002","cycle previous")
    tap(KEY_COMMA)
    hands.tick(g)
    check(g.arms.visible and not hands.screen.visible,"show game model")
    tap(KEY_COMMA)
    hands.tick(g)
    check(not g.arms.visible and hands.screen.visible,"show equipped model")
    tap(KEY_PERIOD)
    check(not g.a16_infected.enabled,"disable roles")
    tap(KEY_PERIOD)
    check(g.a16_infected.enabled,"enable roles")
    check(base==[g.mag.duplicate(),g.reserve.duplicate(),g.player.hp,g.clock,g.weapon_id()],"game state unchanged")
    tap(KEY_ESCAPE)
    check(g.state=="paused","ordinary escape")
    tap(KEY_F2)
    check(not p.shown and g.state=="paused","paused menu consumes keys")
    tap(KEY_ESCAPE)
    check(g.state=="active","ordinary resume")
    g.go_menu()
    hands.tick(g)
    g.a16_infected.tick(g,.016)
    await process_frame
    check(not FileAccess.file_exists("user://prefs.cfg"),"base preferences untouched")
    print("DUST_INPUT ",cases," checks ",errors," failures")
    quit(int(errors>0))
