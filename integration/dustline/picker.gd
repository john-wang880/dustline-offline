## Searchable, slot-specific appearance browser. The host game's inventory is
## left alone. Search and indexed image lookups stay on the local machine.
extends CanvasLayer

const BASE := "res://archive16/"
const ACCENT := Color("73e3cd")
const INK := Color("0c1c27")
const TEXT := Color("ecf3f6")
const MUTED := Color("a0b9c6")
const HIGHLIGHT := Color("ffbf83")
const SLOTS := {"A":"主武器","B":"副武器","C":"近战","D":"投掷"}
const PANEL := Vector2(1084,654)

var host
var view
var previous := ""
var slot := ""
var selected := ""
var target := ""
var shown := false
var started_live := false
var effect := false
var data := {}
var matching: Array[String] = []
var _list: Array = []
var _font := FontFile.new()
var screen := Control.new()
var card := Panel.new()
var field := LineEdit.new()
var rows := ItemList.new()
var count := Label.new()
var category := Label.new()
var label := Label.new()
var info := Label.new()
var tag := Label.new()
var actor := Label.new()
var example := TextureRect.new()
var backdrop := TextureRect.new()
var confirm := Button.new()
var reset := Button.new()
var bottom := Label.new()
var original := Button.new()
var brightness := Button.new()
var none := Label.new()

func box(fill: Color, stroke: Color = Color.TRANSPARENT, radius: int = 8, padding: int = 0) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = fill
    s.border_color = stroke
    s.set_corner_radius_all(radius)
    s.set_border_width_all(1 if stroke.a>0.0 else 0)
    s.content_margin_left = padding
    s.content_margin_right = padding
    s.content_margin_top = 0
    s.content_margin_bottom = 0
    s.anti_aliasing = true
    return s

func place(node: Control, x: int, y: int, w: int, h: int) -> void:
    card.add_child(node)
    node.position = Vector2(x,y)
    node.size = Vector2(w,h)

func text_line(node: Label, value: String, x: int,y: int,w: int,h: int,px: int=17,color: Color=TEXT) -> void:
    node.text = value
    node.clip_text = true
    node.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    node.mouse_filter = Control.MOUSE_FILTER_IGNORE
    node.add_theme_font_size_override("font_size",px)
    node.add_theme_color_override("font_color",color)
    place(node,x,y,w,h)

func button(node: Button, value: String, x: int,y: int,w: int,h: int, action: Callable, hot: bool=false) -> void:
    node.text = value
    node.focus_mode = Control.FOCUS_NONE
    node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    node.add_theme_stylebox_override("normal",box(ACCENT if hot else Color("203743")))
    node.add_theme_stylebox_override("hover",box(Color("a3f7e2") if hot else Color("2f4a58")))
    node.add_theme_stylebox_override("pressed",box(Color("66cdbb") if hot else Color("162b37")))
    node.add_theme_stylebox_override("disabled",box(Color("202f39")))
    for key in ["font_color","font_hover_color","font_pressed_color"]:
        node.add_theme_color_override(key,INK if hot else TEXT)
    node.add_theme_font_size_override("font_size",17)
    node.pressed.connect(action)
    place(node,x,y,w,h)

func bar(x: int,y: int,w: int,h: int,col: Color) -> void:
    var b := ColorRect.new()
    b.color=col
    b.mouse_filter=Control.MOUSE_FILTER_IGNORE
    place(b,x,y,w,h)

func _ready() -> void:
    layer = 20
    add_child(screen)
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    screen.visible = false
    screen.mouse_filter = Control.MOUSE_FILTER_STOP
    screen.resized.connect(_align)
    var theme := Theme.new()
    if FileAccess.file_exists(BASE+"Layer.otf"):
        _font.data = FileAccess.get_file_as_bytes(BASE+"Layer.otf")
        theme.default_font = _font
    theme.default_font_size = 17
    screen.theme = theme
    var veil := ColorRect.new()
    veil.color=Color(0.025,0.059,0.088,0.79)
    screen.add_child(veil)
    veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    screen.add_child(card)
    card.size=PANEL
    card.add_theme_stylebox_override("panel",box(Color("10232f"),Color("3b5662"),15))
    _align()
    text_line(Label.new(),"武器外观",32,16,174,48,30)
    text_line(category,"",208,21,706,40,17,MUTED)
    button(Button.new(),"关闭  Esc",935,22,119,38,close)
    bar(30,82,1024,1,Color("29424e"))
    field.placeholder_text="搜索编号、名称或别名"
    field.clear_button_enabled=true
    field.add_theme_stylebox_override("normal",box(Color("0b1a25"),Color("345261"),7,14))
    field.add_theme_stylebox_override("focus",box(Color.TRANSPARENT,ACCENT,7,14))
    field.add_theme_color_override("font_color",TEXT)
    field.add_theme_color_override("font_placeholder_color",MUTED)
    field.add_theme_color_override("caret_color",ACCENT)
    field.add_theme_color_override("selection_color",Color("32657a"))
    field.text_changed.connect(filter)
    field.text_submitted.connect(func(_s): apply_choice())
    place(field,30,105,302,46)
    text_line(count,"",33,159,282,29,15,MUTED)
    rows.add_theme_stylebox_override("panel",box(Color("0d1e29"),Color("253d48"),8,8))
    rows.add_theme_stylebox_override("selected",box(Color("24504f"),Color("4a9a91"),6))
    rows.add_theme_stylebox_override("selected_focus",box(Color("24504f"),ACCENT,6))
    rows.add_theme_stylebox_override("hovered",box(Color("1b3543"),Color.TRANSPARENT,6))
    rows.add_theme_stylebox_override("cursor",StyleBoxEmpty.new())
    rows.add_theme_stylebox_override("cursor_unfocused",StyleBoxEmpty.new())
    rows.add_theme_stylebox_override("focus",StyleBoxEmpty.new())
    rows.add_theme_constant_override("v_separation",11)
    rows.add_theme_constant_override("icon_margin",11)
    rows.add_theme_color_override("font_color",Color("bdcfd8"))
    rows.add_theme_color_override("font_selected_color",Color("d4fff4"))
    rows.add_theme_font_size_override("font_size",17)
    rows.same_column_width=true
    rows.fixed_column_width=257
    rows.item_selected.connect(_selected)
    rows.item_activated.connect(func(_i):apply_choice())
    rows.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    place(rows,30,194,302,361)
    button(reset,"恢复默认对应",30,577,302,47,restore)
    var stage := Panel.new()
    stage.add_theme_stylebox_override("panel",box(Color("192e3c"),Color("2a4453"),9))
    place(stage,359,104,695,355)
    var grad := Gradient.new()
    grad.colors=PackedColorArray([Color("2e4759"),Color("172a39")])
    var image := GradientTexture2D.new()
    image.gradient=grad
    image.fill=GradientTexture2D.FILL_RADIAL
    image.fill_from=Vector2(.5,.55)
    image.fill_to=Vector2(.5,1.15)
    image.width=640
    image.height=342
    backdrop.texture=image
    backdrop.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    backdrop.mouse_filter=Control.MOUSE_FILTER_IGNORE
    place(backdrop,367,111,679,341)
    example.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    example.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    example.mouse_filter=Control.MOUSE_FILTER_IGNORE
    place(example,385,153,643,277)
    text_line(tag,"",383,118,344,28,16,ACCENT)
    text_line(none,"",396,193,620,160,21,MUTED)
    none.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    button(original,"外观",871,118,78,32,show_model)
    button(brightness,"特效",954,118,78,32,show_effect)
    text_line(label,"",359,466,484,52,27)
    text_line(info,"",844,469,208,47,17,HIGHLIGHT)
    info.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    text_line(actor,"",361,516,684,34,16,MUTED)
    bar(359,565,694,1,Color("29424e"))
    text_line(bottom,"",361,579,480,45,16,MUTED)
    button(confirm,"应用外观",875,577,179,47,apply_choice,true)

func _align() -> void:
    if not card.is_inside_tree():return
    var ratio := minf(1.0,minf((screen.size.x-36)/PANEL.x,(screen.size.y-36)/PANEL.y))
    ratio=maxf(0.1,ratio)
    card.scale=Vector2.ONE*ratio
    card.position=((screen.size-ratio*PANEL)*0.5).round()

func show_model() -> void:
    effect = false
    _picture()

func show_effect() -> void:
    effect = true
    _picture()

func _picture() -> void:
    original.add_theme_color_override("font_color",TEXT if effect else ACCENT)
    brightness.add_theme_color_override("font_color",ACCENT if effect else TEXT)
    original.add_theme_stylebox_override("normal",box(Color("1a3040") if effect else Color("23474c")))
    brightness.add_theme_stylebox_override("normal",box(Color("23474c") if effect else Color("1a3040")))
    example.texture=null
    backdrop.modulate=Color("404f68") if effect else Color.WHITE
    if selected.is_empty():
        none.text="没有匹配的外观"
        return
    var ext := "-fx.webp" if effect else ".webp"
    var path := BASE+"previews/"+selected+ext
    if not FileAccess.file_exists(path):
        none.text="此包没有预览图"
        return
    var photo := Image.new()
    if photo.load_webp_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
        none.text="未能解码图片"
        return
    none.text=""
    photo.generate_mipmaps()
    example.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    example.texture=ImageTexture.create_from_image(photo)

func _selected(index: int) -> void:
    if index<0 or index>=matching.size():
        selected=""
        label.text=""
        tag.text=""
        actor.text=""
        info.text=""
        confirm.disabled=true
        _picture()
        return
    selected=matching[index]
    var row: Dictionary=view.shelf.catalog.items[selected]
    var names:=PackedStringArray()
    for take in row.clips.values():
        if take.title not in ["切出","复位"]:
            names.append(take.title)
    var notes: Dictionary=data.get(selected,{})
    label.text=row.title
    info.text=selected+"    /    "+str(row.group)
    tag.text=str(notes.get("year",""))+"    /    "+str(row.rig)+"   "+str(notes.get("alias",""))
    actor.text="  ·  ".join(names)
    actor.tooltip_text=actor.text
    confirm.disabled=false
    _picture()

func _findable(value: String) -> String:
    var s := value.strip_edges().to_lower()
    for ch in [" ","-","_","·","－","—","/"]:
        s=s.replace(ch,"")
    return s

func filter(value: String="") -> void:
    var chosen := previous if value.is_empty() else selected
    matching.clear()
    rows.clear()
    var query := _findable(value)
    var exact := -1
    for code: String in _list:
        var row:Dictionary=view.shelf.catalog.items[code]
        var alts:String=data.get(code,{}).get("names","")
        if not query.is_empty() and _findable(code+" "+row.title+" "+row.group+" "+alts).find(query)<0:
            continue
        if query==_findable(code) or query==_findable(row.title):exact=matching.size()
        matching.append(code)
        var name := code+"     "+str(row.title)
        var i:=rows.add_item(name)
        rows.set_item_tooltip(i,name+"    "+str(row.group))
    count.text=SLOTS[slot]+"    "+str(matching.size())+"  /  "+str(_list.size())
    var idx := exact if exact>=0 else maxi(0,matching.find(chosen))
    if matching.is_empty():
        _selected(-1)
        return
    rows.select(idx)
    rows.ensure_current_is_visible()
    _selected(idx)

func present(game, key: String) -> void:
    if shown or not game.a16_hands.mapping.has(key):
        return
    host=game
    view=game.a16_hands
    if data.is_empty() and FileAccess.file_exists(BASE+"labels.json"):
        var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(BASE+"labels.json"))
        if meta is Dictionary:data=meta
    target=key
    previous=view.asset_for(key) if view.enabled else ""
    slot=view.mapping[key].slot
    _list=view.available[slot].duplicate()
    var item: String=view.mapping[key].id
    if not item.is_empty() and view.present.has(item) and item not in _list:
        _list.push_front(item)
    category.text="当前装备    /    "+str(view.mapping[key].label)+"      ·      "+view.label_for(key).get_slice("    /",0)
    bottom.text="仅替换外观与动作。弹药、伤害与命中沿用游戏。"
    started_live=game.state=="active"
    if started_live:game.pause()
    shown=true
    screen.visible=true
    effect=false
    field.text=""
    _align()
    filter()
    field.grab_focus()

func close() -> void:
    if not shown:return
    shown=false
    field.release_focus()
    rows.release_focus()
    screen.visible=false
    example.texture=null
    if started_live and host.state=="paused" and (DisplayServer.get_name()=="headless" or host.get_window().has_focus()):
        host.resume()
    started_live=false

func apply_choice() -> void:
    if not shown or selected.is_empty() or selected not in _list:
        return
    view.chosen[target]=selected
    view.enabled=true
    host.a16_panel.indicate("外观试用    /    "+view.label_for(target)+"    /    保留原参数")
    close()

func restore() -> void:
    if not shown:return
    host.a16_panel.indicate("外观恢复    /    "+view.cycle(target,0))
    close()

func key_event(event: InputEventKey) -> bool:
    if not shown or not event.pressed:return false
    if field.has_focus() and field.has_method("has_ime_text") and field.call("has_ime_text"):return false
    match event.keycode:
        KEY_ESCAPE,KEY_F2:
            if not event.echo:close()
        KEY_ENTER,KEY_KP_ENTER:
            if not event.echo:apply_choice()
        KEY_DOWN,KEY_UP,KEY_PAGEDOWN,KEY_PAGEUP:
            if matching.is_empty():return true
            var step:=1 if event.keycode in [KEY_DOWN,KEY_UP] else 8
            var dir:=1 if event.keycode in [KEY_DOWN,KEY_PAGEDOWN] else -1
            var idx:=clampi(matching.find(selected)+step*dir,0,matching.size()-1)
            rows.select(idx)
            rows.ensure_current_is_visible()
            _selected(idx)
        _:return false
    return true
