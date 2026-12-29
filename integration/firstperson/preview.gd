## Local inspector for the transparent first-person layer. All controls and
## backgrounds live outside the SubViewport used to save the transparent PNG.
extends Control

const Hands = preload("res://fp/hands.gd")
const CANVAS := Vector2(1280,720)
const INSET := Vector2(300,58)
const TEXT := Color("f1f5f7")
const SOFT := Color("a8bac6")
const EDGE := Color("344652")
const ACCENT := Color("ffb576")
const INK := Color("111b22")
const DARK := Color("0e151b")
const PANEL := Color("16222b")
const BUTTON := Color("233440")
const ACTIVE := Color("47372e")
const PAPER := ["影棚","浅灰","方格"]

var hands := Hands.new()
var panel := Control.new()
var search := LineEdit.new()
var rows := ScrollContainer.new()
var column := VBoxContainer.new()
var count := Label.new()
var title := Label.new()
var code_label := Label.new()
var info := Label.new()
var frame_label := Label.new()
var phase := Label.new()
var empty := Label.new()
var notice := PanelContainer.new()
var message := Label.new()
var copy := Button.new()
var timer := Timer.new()
var rail := Rail.new()
var cameras: Array[Button] = []
var takes := HBoxContainer.new()
var play: IconButton
var repeat: IconButton
var paper: IconButton
var gradient := GradientTexture2D.new()
var showing := 0
var keys: Array[String] = []
var matches: Array[String] = []
var lookup := {}
var clips: Array[String] = []
var exporting := false
var last_export := ""
var configured := false

# One scale for the whole Preview. A click outside the selected take switches
# to the full timeline, preserving the absolute Blender frame number.
class Rail extends Control:
    signal scrub(number: int)
    var frame := 1.0
    var total := 1
    var start := 1
    var stop := 1
    var marks: Array[int] = []
    var dragging := false

    func _gui_input(event: InputEvent) -> void:
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
            dragging = event.pressed
        elif not (event is InputEventMouseMotion and dragging):
            return
        if dragging:
            var u := clampf((event.position.x-6.)/(size.x-12.),0.,1.)
            scrub.emit(1+roundi(u*(total-1)))
        accept_event()

    func _draw() -> void:
        var unit := (size.x-12.)/maxf(1.0,total-1.)
        var x := 6.+(frame-1.)*unit
        var y := size.y/2.
        draw_rect(Rect2(6,y-2,size.x-12.,4),EDGE)
        draw_rect(Rect2(6.+(start-1)*unit,y-2,(stop-start)*unit,4),Color("768b95"))
        draw_rect(Rect2(6.+(start-1)*unit,y-2,(frame-start)*unit,4),ACCENT)
        for mark in marks:
            draw_rect(Rect2(5.+(mark-1)*unit,y-5,2,10),SOFT)
        draw_circle(Vector2(x,y),6.,ACCENT,true,-1.,true)

# Small vector icons avoid platform-dependent symbols in the subset font.
class IconButton extends Button:
    var symbol := ""
    func _draw() -> void:
        var ink := INK if symbol in ["play","pause"] else TEXT
        var delta := Vector2(-1,1) if symbol == "prev" else Vector2.ONE
        var origin := Vector2(20,size.y/2.) if text else size/2.
        draw_set_transform(origin,0,delta)
        match symbol:
            "play","prev","next":
                if symbol != "play":
                    draw_rect(Rect2(5,-7,2,14),ink)
                draw_colored_polygon(PackedVector2Array([Vector2(-5,-7),Vector2(5,0),Vector2(-5,7)]),ink)
            "pause":
                for x in [-5,2]:
                    draw_rect(Rect2(x,-7,3,14),ink)
            "up","down":
                var y := 3 if symbol == "up" else -3
                draw_polyline(PackedVector2Array([Vector2(-5,y),Vector2(0,-y),Vector2(5,y)]),ink,1.8,true)
            "restart":
                draw_arc(Vector2.ZERO,6.5,-PI*.52,PI*1.1,28,ink,1.7,true)
                draw_polyline(PackedVector2Array([Vector2(-8,-8),Vector2(-6,0),Vector2(0,-4)]),ink,1.7,true)

func _style(fill: Color,edge: Color = Color.TRANSPARENT,radius := 6) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = fill
    box.border_color = edge
    box.set_border_width_all(0 if edge.a == 0 else 1)
    box.set_corner_radius_all(radius)
    box.set_content_margin_all(0)
    return box

func _place(node: Control,x: float,y: float,w: float,h: float,parent: Control = panel) -> void:
    node.position = Vector2(x,y)
    node.size = Vector2(w,h)
    parent.add_child(node)

func _label(node: Label, value: String,x: int,y: int,w: int,h: int,px := 16,tint := TEXT,parent: Control = panel) -> void:
    node.text = value
    node.add_theme_color_override("font_color",tint)
    node.add_theme_font_size_override("font_size",px)
    node.clip_text = true
    node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _place(node,x,y,w,h,parent)

func _paint(btn: Button,selected := false,hot := false) -> void:
    btn.add_theme_stylebox_override("normal",_style(ACCENT if hot else (ACTIVE if selected else BUTTON)))
    btn.add_theme_stylebox_override("hover",_style(Color("ffcb99") if hot else (Color("5a4231") if selected else EDGE)))
    btn.add_theme_stylebox_override("pressed",_style(Color("eb9b54") if hot else Color("4c4139")))
    for name_ in ["font_color","font_hover_color","font_pressed_color"]:
        btn.add_theme_color_override(name_,INK if hot else (ACCENT if selected else TEXT))

func _make(btn: Button,value: String,action: Callable,icon := "") -> void:
    btn.text = value
    btn.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    btn.focus_mode = FOCUS_NONE
    btn.pressed.connect(action)
    if not icon.is_empty():btn.symbol = icon
    _paint(btn)

func _button(value: String,x: int,y: int,w: int,h: int,action: Callable,tip := "",icon := "") -> IconButton:
    var btn := IconButton.new()
    _make(btn,value,action,icon)
    btn.tooltip_text = tip
    _place(btn,x,y,w,h)
    return btn

func _ready() -> void:
    var font := FontFile.new()
    font.data = FileAccess.get_file_as_bytes("res://Studio.otf")
    theme = Theme.new()
    theme.default_font = font
    theme.default_font_size = 16
    gradient.gradient = Gradient.new()
    gradient.gradient.colors = PackedColorArray([Color("557080"),Color("354e5e"),Color("202f3c")])
    gradient.gradient.offsets = PackedFloat32Array([0,.55,1])
    gradient.fill = GradientTexture2D.FILL_RADIAL
    gradient.fill_from = Vector2(.48,.46)
    gradient.fill_to = Vector2(.48,1.15)
    gradient.width = 960
    gradient.height = 540
    # Downscale the entire fixed-resolution overlay instead of changing the
    # camera or the saved frame size when entering/exiting the inspector.
    hands.size = CANVAS
    hands.position = INSET
    hands.scale = Vector2.ONE*.75
    add_child(hands)
    panel.size = CANVAS
    panel.mouse_filter = MOUSE_FILTER_IGNORE
    add_child(panel)
    _label(Label.new(),"第一人称动作",68,7,195,34,23)
    _label(Label.new(),"A R C H I V E    1 6",69,39,190,22,13,ACCENT)
    var src := ""
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--assets="):src = arg.trim_prefix("--assets=")
    var status := hands.configure(src)
    _library()
    _transport()
    _notification_panel()
    if status != OK:
        for control: Control in panel.get_children():control.hide()
        _label(Label.new(),"无法载入动作库  /  "+error_string(status),340,235,880,50,25)
        _label(Label.new(),"请将 foreglb 和 FirstPerson 解压到同一层目录，保留 fp/manifest.json，重新启动。",340,303,880,58,18)
        return
    _filter("")
    configured = true
    _show("A002" if "A002" in keys else keys[0])
    hands.pose_changed.connect(func(_code,_frame):_progress())
    hands.completed.connect(func(_code,_clip):_progress())

func _library() -> void:
    search.placeholder_text = "编号或名称    Ctrl+F"
    search.clear_button_enabled = true
    search.max_length = 60
    for ch in ["normal","focus"]:
        var box := _style(DARK,ACCENT if ch == "focus" else EDGE)
        box.content_margin_left = 36
        box.content_margin_right = 10
        search.add_theme_stylebox_override(ch,box)
    search.add_theme_color_override("font_color",TEXT)
    search.add_theme_color_override("font_placeholder_color",SOFT)
    search.add_theme_color_override("caret_color",ACCENT)
    search.draw.connect(func():
        search.draw_arc(Vector2(16,18),6.,0.,TAU,30,SOFT,1.6,true)
        search.draw_line(Vector2(20,22),Vector2(25,27),SOFT,1.6,true))
    search.text_changed.connect(_filter)
    search.text_submitted.connect(_submit)
    _place(search,18,76,244,40)
    _label(count,"",22,123,152,37,15,SOFT)
    _button("",190,128,33,28,_move.bind(-1),"上一件   ↑","up")
    _button("",229,128,33,28,_move.bind(1),"下一件   ↓","down")
    _label(empty,"没有匹配项",27,179,220,36,16,SOFT)
    _place(rows,14,168,252,480)
    rows.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    rows.get_v_scroll_bar().add_theme_stylebox_override("scroll",_style(PANEL))
    var grip := _style(EDGE)
    grip.content_margin_left = 3
    grip.content_margin_right = 3
    rows.get_v_scroll_bar().add_theme_stylebox_override("grabber",grip)
    rows.add_child(column)
    column.size_flags_horizontal = SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation",2)
    keys.assign(hands.items.keys())
    keys.sort()
    for code in keys:
        var item: Dictionary = hands.items[code]
        var row := Button.new()
        _make(row,"",_show.bind(code))
        row.custom_minimum_size.y = 38
        row.add_theme_stylebox_override("normal",_style(PANEL))
        column.add_child(row)
        var tag := Label.new()
        _label(tag,code,11,0,56,38,15,SOFT,row)
        var caption := Label.new()
        _label(caption,item.title,71,0,167,38,16,TEXT,row)
        lookup[code] = row
    _label(Label.new(),"空格  播放 / 暂停       R  重播",24,658,241,26,15,SOFT)
    _label(Label.new(),"↑ ↓  切换装备         ← →  逐帧",24,683,241,26,15,SOFT)

func _transport() -> void:
    _label(code_label,"",300,7,63,44,18,ACCENT)
    _label(title,"",365,6,203,45,23)
    _label(info,"",570,7,132,44,15,SOFT)
    cameras.append(_button("07  主观",710,12,91,34,_cam.bind(0),"主观动作    V"))
    cameras.append(_button("08  瞄准",805,12,91,34,_cam.bind(1),"举起瞄准    V"))
    paper = _button("底图 · 影棚",914,12,118,34,_backdrop,"切换预览底图    B")
    _button("隐藏  H",1040,12,88,34,_toggle_hud,"按 H 或单击画面返回")
    var export_btn := _button("透明 PNG",1140,12,120,34,_export,"保存当前帧    P")
    _paint(export_btn,true)
    _place(takes,300,608,960,32)
    takes.add_theme_constant_override("separation",6)
    rail.mouse_default_cursor_shape = CURSOR_POINTING_HAND
    rail.scrub.connect(_seek)
    _place(rail,300,641,960,28)
    play = _button("    播放",300,670,93,36,_toggle_play,"播放 / 暂停    Space","play")
    _paint(play,false,true)
    _button("",400,670,40,36,_restart,"重播    R","restart")
    _button("",447,670,40,36,_step.bind(-1),"上一帧    ←","prev")
    _button("",494,670,40,36,_step.bind(1),"下一帧    →","next")
    repeat = _button("循环",548,670,78,36,_loop,"循环当前片段    L")
    _label(phase,"",653,670,344,36,16,SOFT)
    _label(frame_label,"",1002,670,258,36,17,TEXT)
    frame_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func _notification_panel() -> void:
    notice.add_theme_stylebox_override("panel",_style(INK,EDGE))
    var box := HBoxContainer.new()
    box.add_theme_constant_override("separation",14)
    notice.add_child(box)
    message.custom_minimum_size.x = 740
    message.size.x = 740
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message.size_flags_horizontal = SIZE_EXPAND_FILL
    message.add_theme_font_size_override("font_size",15)
    message.add_theme_color_override("font_color",TEXT)
    box.add_child(message)
    _make(copy,"复制路径",_copy_path)
    copy.custom_minimum_size = Vector2(96,34)
    copy.size_flags_vertical = SIZE_SHRINK_CENTER
    box.add_child(copy)
    var close := Button.new()
    _make(close,"×",notice.hide)
    close.custom_minimum_size = Vector2(34,34)
    close.size_flags_vertical = SIZE_SHRINK_CENTER
    box.add_child(close)
    notice.get_theme_stylebox("panel").set_content_margin_all(12)
    _place(notice,316,74,928,0)
    notice.hide()
    add_child(timer)
    timer.one_shot = true
    timer.timeout.connect(notice.hide)

func _alert(value: String,path := "") -> void:
    if not panel.visible:_toggle_hud()
    message.text = value+("\n"+path if path else "")
    copy.visible = not path.is_empty()
    copy.text = "复制路径"
    notice.show()
    notice.size.y = 0
    timer.start(12.)

func _copy_path() -> void:
    DisplayServer.clipboard_set(last_export)
    copy.text = "已复制"

func _normal(value: String) -> String:
    var result := value.to_lower()
    for delim in [" ","　","-","_","·","－","—","/"]:
        result = result.replace(delim,"")
    return result

func _filter(value: String) -> void:
    var query := _normal(value)
    matches.clear()
    for code in keys:
        var item: Dictionary = hands.items[code]
        var match_row := query.is_empty() or query in _normal(code+" "+item.title+" "+item.get("category",""))
        lookup[code].visible = match_row
        if match_row:matches.append(code)
    empty.visible = matches.is_empty()
    count.text = "装备   %d / %d" % [matches.size(),keys.size()]
    rows.scroll_vertical = 0
    if hands.id in matches and query.is_empty():_reveal()

func _submit(value: String) -> void:
    # LineEdit can defer text_changed until the end of a pasted IME edit.
    _filter(value)
    if matches.is_empty():return
    var query := _normal(value)
    for code in matches:
        if query == _normal(code) or query == _normal(hands.items[code].title):
            _show(code)
            return
    _show(matches[0])

func _reveal() -> void:
    # Wait for the filtered rows to receive their new minimum sizes.
    await get_tree().process_frame
    if hands.id in matches:rows.ensure_control_visible(lookup[hands.id])

func _mark(code: String,active: bool) -> void:
    if code.is_empty():return
    var row: Button = lookup[code]
    row.add_theme_stylebox_override("normal",_style(ACTIVE if active else PANEL))
    row.get_child(0).add_theme_color_override("font_color",ACCENT if active else SOFT)
    row.get_child(1).add_theme_color_override("font_color",ACCENT if active else TEXT)

func _show(code: String) -> void:
    search.release_focus()
    notice.hide()
    if hands.id == code:return
    var previous := hands.id
    var lens := int(hands.sight)
    var looping := hands.loop
    var status := hands.show_asset(code)
    if status != OK:
        _alert("无法载入 "+code+".glb  /  "+error_string(status)+"。请核对文件和 fp/manifest.json 是否配套。")
        return
    _mark(previous,false)
    _mark(code,true)
    _reveal()
    code_label.text = code
    title.text = hands.entry.title
    info.text = hands.entry.get("category","")+"    /    "+hands.entry.rig
    for child in takes.get_children():
        takes.remove_child(child)
        child.queue_free()
    clips.clear()
    _add_clip(Hands.FULL,"整段")
    rail.marks.clear()
    rail.total = int(hands.entry.frames)
    for take: Dictionary in hands.entry.clips:
        _add_clip(take.key,take.title)
        if take.start > 1:rail.marks.append(int(take.start))
    var pose := roundi(hands.frame)
    hands.play_take(Hands.FULL,looping)
    _seek(pose)
    _cam(lens)
    _paint(repeat,looping)

func _add_clip(key: String,caption: String) -> void:
    var btn := Button.new()
    var digit := str(clips.size())
    _make(btn,digit+"   "+caption,_take.bind(key))
    btn.tooltip_text = key+"    /    "+digit
    btn.size_flags_horizontal = SIZE_EXPAND_FILL
    btn.custom_minimum_size.x = 48+caption.length()*16
    takes.add_child(btn)
    clips.append(key)

func _move(step: int) -> void:
    if matches.is_empty():return
    var i := matches.find(hands.id)
    if i < 0:i = -1 if step > 0 else 0
    _show(matches[posmod(i+step,matches.size())])

func _progress() -> void:
    if not hands.actor:return
    frame_label.text = "第 %03d / %03d 帧      24 FPS" % [roundi(hands.frame),rail.total]
    rail.frame = hands.frame
    rail.start = hands.first
    rail.stop = hands.last
    rail.queue_redraw()
    for i in clips.size():
        var btn: Button = takes.get_child(i)
        var selected := hands.segment == clips[i]
        if selected != btn.get_meta("chosen",false):
            _paint(btn,selected)
            btn.set_meta("chosen",selected)
    var f := roundi(hands.frame)
    for cut: Dictionary in hands.entry.clips:
        if cut.start <= f and f <= cut.end:
            phase.text = "%s    /    %s     %03d – %03d" % [cut.title,cut.key,cut.start,cut.end]
            break
    var mode := "pause" if hands.playing else "play"
    if play.symbol != mode:
        play.symbol = mode
        play.text = "    暂停" if hands.playing else "    播放"
        play.queue_redraw()

func _cam(index: int) -> void:
    hands.set_sights(float(index))
    for i in cameras.size():_paint(cameras[i],i == index)

func _take(key: String) -> void:
    hands.play_take(key,hands.loop)
    _progress()

func _restart() -> void:
    _take(hands.segment)

func _loop() -> void:
    hands.loop = not hands.loop
    _paint(repeat,hands.loop)

func _seek(number: int) -> void:
    hands.pause()
    hands.seek_frame(number)
    _progress()

func _step(amount: int) -> void:
    _seek(clampi(roundi(hands.frame)+amount,1,rail.total))

func _toggle_play() -> void:
    if hands.playing:hands.pause()
    else:hands.resume()
    _progress()

func _toggle_hud() -> void:
    if not hands.actor:return
    panel.visible = not panel.visible
    rail.dragging = false
    notice.hide()
    hands.position = INSET if panel.visible else Vector2.ZERO
    hands.scale = Vector2.ONE*(.75 if panel.visible else 1.)
    queue_redraw()

func _backdrop() -> void:
    showing = (showing+1)%PAPER.size()
    paper.text = "底图 · "+PAPER[showing]
    queue_redraw()

func _straight_alpha(image: Image) -> void:
    # PNG stores straight RGB. Undo the viewport's premultiplication only on
    # export, leaving the GPU texture and its premultiplied display untouched.
    if image.get_format() != Image.FORMAT_RGBA8:image.convert(Image.FORMAT_RGBA8)
    var pixels := image.get_data()
    for i in range(3,pixels.size(),4):
        var alpha := pixels[i]
        if alpha == 0 or alpha == 255:continue
        for channel in range(i-3,i):
            pixels[channel] = mini(255,roundi(255.0*pixels[channel]/alpha))
    image.set_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,pixels)

func _export() -> void:
    if exporting or not hands.actor:return
    # Snap to the nearest actual frame and wait until it has been rendered.
    # Lock input for that one draw so a different asset can't enter this PNG.
    exporting = true
    _seek(roundi(hands.frame))
    await RenderingServer.frame_post_draw
    var shot := hands.get_frame_texture().get_image()
    exporting = false
    if not shot or shot.is_empty():
        _alert("图层读取失败，请检查图形驱动。")
        return
    var stem := "user://frames/%s_%02d_%04d" % [hands.id,7+int(hands.sight),roundi(hands.frame)]
    var path := stem+".png"
    var index := 1
    while FileAccess.file_exists(path):
        index += 1
        path = stem+"_%02d.png" % index
    var status := DirAccess.make_dir_recursive_absolute(path.get_base_dir())
    if status == OK:
        _straight_alpha(shot)
        status = shot.save_png(path)
    if status != OK:
        _alert("PNG 保存失败  /  "+error_string(status))
        return
    last_export = ProjectSettings.globalize_path(path)
    _alert("已保存透明 PNG   ·   %d × %d" % [shot.get_width(),shot.get_height()],last_export)

func _input(event: InputEvent) -> void:
    if not configured:return
    if exporting:
        get_viewport().set_input_as_handled()
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        if not panel.visible:
            _toggle_hud()
            get_viewport().set_input_as_handled()
        elif not search.get_global_rect().has_point(event.position):
            search.release_focus()
    if not event is InputEventKey or not event.pressed:return
    if search.has_focus():
        if event.keycode == KEY_ESCAPE:
            search.clear()
            _filter("")
            search.release_focus()
            get_viewport().set_input_as_handled()
        return
    if event.is_command_or_control_pressed() and event.keycode == KEY_F:
        if not panel.visible:_toggle_hud()
        search.grab_focus()
        search.select_all()
        get_viewport().set_input_as_handled()
        return
    if event.alt_pressed or event.ctrl_pressed or event.meta_pressed:return
    if event.echo and event.keycode not in [KEY_LEFT,KEY_RIGHT]:return
    match event.keycode:
        KEY_UP:_move(-1)
        KEY_DOWN:_move(1)
        KEY_LEFT:_step(-1)
        KEY_RIGHT:_step(1)
        KEY_SPACE:_toggle_play()
        KEY_R:_restart()
        KEY_V:_cam(1-int(hands.sight))
        KEY_B:_backdrop()
        KEY_H:_toggle_hud()
        KEY_P:_export()
        KEY_L:_loop()
        KEY_ESCAPE:
            if not panel.visible:_toggle_hud()
            elif notice.visible:notice.hide()
            elif search.text:
                search.clear()
                _filter("")
            else:return
        _:
            var digit := int(event.keycode)-KEY_0
            if digit < 0 or digit >= clips.size():return
            _take(clips[digit])
    get_viewport().set_input_as_handled()

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO,CANVAS),DARK)
    if panel.visible:
        draw_rect(Rect2(0,0,280,720),PANEL)
        draw_line(Vector2(280,0),Vector2(280,720),EDGE)
        draw_line(Vector2(18,654),Vector2(262,654),EDGE)
        for i in 3:
            var x := 19.+i*11.
            var y := 18.+i*4.
            var stripe := PackedVector2Array([Vector2(x+10,y),Vector2(x+18,y),Vector2(x+8,51),Vector2(x,51)])
            draw_colored_polygon(stripe,ACCENT.lerp(Color("bb6a39"),i*.24))
        draw_rect(Rect2(299,57,962,542),EDGE)
        draw_set_transform(INSET,0.,Vector2(.75,.75))
    match showing:
        0:_studio()
        1:draw_rect(Rect2(Vector2.ZERO,CANVAS),Color("dce2e3"))
        2:
            draw_rect(Rect2(Vector2.ZERO,CANVAS),Color("7a8891"))
            for y in 18:
                for x in 16:
                    draw_rect(Rect2(x*80+(y%2)*40,y*40,40,40),Color("66757e"))

func _studio() -> void:
    draw_texture_rect(gradient,Rect2(Vector2.ZERO,CANVAS),false)
    var net := Color(0.75,0.86,0.96,.062)
    # A low-contrast perspective floor and framing guides, behind every mesh.
    for i in range(-14,15):
        var origin := Vector2(640+i*34,392)
        var fraction := minf(1.,(640.-absi(i)*34.)/maxf(1.,absi(i)*84.))
        draw_line(origin,origin+Vector2(i*84,328)*fraction,net,1.,true)
    for i in 9:
        var y := 392+pow(i,1.7)*8.
        draw_line(Vector2(0,y),Vector2(1280,y),net)
    if not panel.visible:return
    var paint := Color(.81,.9,1.,.38)
    for dir in [Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]:
        var corner: Vector2 = CANVAS*.5-Vector2(607,327)*dir
        draw_line(corner,corner+Vector2(24*dir.x,0),paint,2.)
        draw_line(corner,corner+Vector2(0,24*dir.y),paint,2.)
    for i in range(-6,7):
        var x := 640+i*16
        draw_rect(Rect2(x,32,2,12 if i%3 == 0 else 6),paint)
