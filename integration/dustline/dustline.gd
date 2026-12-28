## Launch this optional scene with F6. No changes to main.tscn, its script,
## the equipment database, collision shapes or progress are required.
extends "res://main.gd"

const A16Reader = preload("res://archive16/archive_actor.gd")
const A16View = preload("res://archive16/hands.gd")
const A16Actors = preload("res://archive16/infection.gd")
const A16Picker = preload("res://archive16/picker.gd")
const A16Toast = preload("res://archive16/notice.gd")
const ROOT16 := "res://archive16/"
@export_dir var assets_path: String = ""
var a16_hands := A16View.new()
var a16_infected := A16Actors.new()
var a16_picker := A16Picker.new()
var a16_panel := A16Toast.new()
var a16_ready := false
var a16_host := ""

func _ready() -> void:
    prefs_path="user://prefs-archive16.cfg"
    super._ready()
    add_child(a16_picker)
    add_child(a16_panel)
    add_child(a16_hands)
    add_child(a16_infected)
    var folder := _a16_folder()
    if folder.is_empty():
        a16_panel.indicate("没有找到 Archive16 模型。继续使用原装备。",5.0)
        return
    var source := A16Reader.new()
    var err := source.configure(folder,ROOT16+"armory.json")
    var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(ROOT16+"wardrobe.json"))
    if err!=OK or not value is Dictionary or not value.has("bindings"):
        source.free()
        a16_panel.indicate("未能读取素材索引。继续使用原装备。",5.0)
        return
    a16_hands.mount(source,value.bindings)
    a16_infected.mount(source)
    a16_ready = true
    a16_panel.indicate("F2 搜索外观    /    [  ] 轮换    /    逗号切武器    /    句号切变异体",4.5)

func _a16_folder() -> String:
    var root := ProjectSettings.globalize_path("res://")
    var choices := [ROOT16+"models",root.path_join("../Archive16"),root.path_join(".."),root.path_join("../..")]
    if not assets_path.is_empty():
        choices.push_front(assets_path)
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--archive16="):
            choices.push_front(arg.trim_prefix("--archive16="))
    for path: String in choices:
        var p := ProjectSettings.globalize_path(path).simplify_path()
        if DirAccess.dir_exists_absolute(p.path_join("playback")) or DirAccess.dir_exists_absolute(p.path_join("repertory")):
            return p
    return ""

func _a16_host() -> String:
    return primary if state=="menu" else weapon_id()

func _input(event: InputEvent) -> void:
    if a16_ready and a16_picker.shown:
        if event is InputEventKey and a16_picker.key_event(event):
            get_viewport().set_input_as_handled()
        return
    if a16_ready and event is InputEventKey and event.pressed and not event.echo and state in ["menu","active"] and panel=="" and not scores and not map_open:
        var code: int = event.keycode if event.keycode!=0 else event.physical_keycode
        if code in [KEY_F2,KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_BACKSLASH,KEY_COMMA,KEY_PERIOD] and not event.alt_pressed and not event.ctrl_pressed:
            var host := _a16_host()
            match code:
                KEY_F2:
                    if a16_hands.mapping.has(host):
                        a16_picker.present(self,host)
                    else:
                        a16_panel.indicate("请切回人类武器")
                KEY_COMMA:
                    a16_hands.enabled = not a16_hands.enabled
                    a16_panel.indicate("武器外观    /    "+a16_hands.label_for(host))
                KEY_PERIOD:
                    a16_infected.enabled = not a16_infected.enabled
                    a16_panel.indicate("终极变异    /    "+("独立外观" if a16_infected.enabled else "原外观"))
                _:
                    var step := -1 if code==KEY_BRACKETLEFT else 1 if code==KEY_BRACKETRIGHT else 0
                    a16_panel.indicate("外观试用    /    "+a16_hands.cycle(host,step)+"    /    保留原参数")
            get_viewport().set_input_as_handled()
            return
    super._input(event)

func _process(delta: float) -> void:
    super._process(delta)
    if not a16_ready:
        return
    a16_hands.tick(self)
    a16_infected.tick(self,delta)
    var host := _a16_host()
    if state=="active" and host!=a16_host and not a16_hands.current.is_empty():
        a16_panel.indicate("外观    /    "+a16_hands.label_for(host),1.3)
    a16_host = host
