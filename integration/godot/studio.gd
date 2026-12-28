## Read-only demonstration. Run with Godot 4.7.2, with this project inside
## integration/godot. The external GLBs are never imported into the editor.
extends Control

const Actor = preload("res://archive_actor.gd")
const WIDTH := 944
const HEIGHT := 470
const INK := Color("ecf4fa")
const MUTED := Color("9cb4c4")
const MINT := Color("6ae2cb")
const GOLD := Color("ffca83")
const NIGHT := Color("0b121b")
const PANEL := Color("141f2d")
const BLOCK := Color("1b2a3b")
const LINE := Color("2f4052")
const DEEP := Color("0d1722")
const GROUPS := ["mutant", "operator", "equipped", "prop"]
const LABELS := ["终极变异", "人物", "持械", "道具"]
const PEAKS := [459,517,484,461,513,466,507,596]
const SPEEDS := [0.25,0.5,1.0,1.5,2.0]

var actor := Actor.new()
var stage: Node3D
var podium: Node3D
var burst: OmniLight3D
var aim_point := Vector3.ZERO
var original_axis := Vector3.BACK
var orbit_distance := 4.0
var orbit := Vector2.ZERO
var pan := Vector2.ZERO
var follow := false
var detail_back: ColorRect
var marker_back: ColorRect
var lens: Camera3D
var viewport: SubViewport
var window: SubViewportContainer
var title: Label
var code_label: Label
var caption: Label
var hint: Label
var details: Label
var marker: Label
var time_head: Label
var live: Label
var count_label: Label
var entry: LineEdit
var playlist: ItemList
var timeline: HSlider
var menu: OptionButton
var cameras: OptionButton
var speeds: OptionButton
var toggle: Button
var loop: Button
var action: Button
var back: Button
var forward: Button
var groups := {}
var tabs: Array[Button] = []
var ids: Array[String] = []
var group := 0
var active_index := -1
var last_frame := -1
var original_scale := 1.0
var original_fov := 1.0
var zoom := 1.0
var turning := false
var _font: Font

func _ready() -> void:
    _build_theme()
    _layout()
    _room()
    var base := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--root="):
            base = arg.trim_prefix("--root=")
    var err: Error = actor.configure(base)
    if err != OK:
        hint.text = "找不到素材库。请保留原目录层级和 armory.json。"
        push_error("Archive 16 configure " + error_string(err))
        set_process(false)
        return
    for key in GROUPS:
        groups[key] = []
    for k: String in actor.catalog.items:
        var item: Dictionary = actor.catalog.items[k]
        if item.has("animation"):
            groups[item.type].append(k)
        if item.has("still"):
            groups.prop.append(k)
    for i in GROUPS.size():
        var codes: Array = groups[GROUPS[i]]
        codes.sort()
        tabs[i].text = LABELS[i] + "   " + str(codes.size())
        tabs[i].disabled = codes.is_empty()
    count_label.text = "%d 件道具    /    %d 套动作" % [groups.prop.size(), groups.equipped.size()+groups.operator.size()+groups.mutant.size()]
    if not groups.equipped.is_empty() and ResourceLoader.exists("res://trial/trial.tscn"):
        _button("联动试用",863,16,119,38,_open_trial)
    actor.finished.connect(_end_take)
    for n in GROUPS.size():
        if not tabs[n].disabled:
            activate(n, "V008" if n==0 else "")
            return

func _open_trial() -> void:
    get_tree().change_scene_to_file("res://trial/trial.tscn")

func _build_theme() -> void:
    var font_path := ProjectSettings.globalize_path("res://Studio.otf")
    if FileAccess.file_exists(font_path):
        var file := FontFile.new()
        file.data = FileAccess.get_file_as_bytes(font_path)
        file.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
        _font = file
    else:
        var os_font := SystemFont.new()
        os_font.font_names = PackedStringArray(["Noto Sans CJK SC","Microsoft YaHei","PingFang SC","sans-serif"])
        _font = os_font
    theme = Theme.new()
    theme.default_font = _font
    theme.default_font_size = 15
    var dark := _box(DEEP,LINE)
    var normal := _box(BLOCK,LINE)
    var hover := _box(Color("264053"),Color("456176"))
    var chosen := _box(Color("18423f"),Color("398374"))
    var focus := _box(Color.TRANSPARENT,MINT)
    for k in ["Button","OptionButton","LineEdit","ItemList","PopupMenu","Label"]:
        theme.set_color("font_color", k, INK)
        theme.set_color("font_hover_color", k, MINT)
        theme.set_color("font_pressed_color", k, MINT)
        theme.set_color("font_selected_color", k, MINT)
        theme.set_color("font_hover_pressed_color", k, MINT)
        theme.set_stylebox("normal", k, dark if k in ["LineEdit","ItemList"] else normal)
        theme.set_stylebox("hover", k, hover)
        theme.set_stylebox("pressed", k, chosen)
        theme.set_stylebox("hover_pressed", k, chosen)
        theme.set_stylebox("focus", k, focus)
    theme.set_stylebox("panel","ItemList",_box(DEEP,DEEP))
    theme.set_stylebox("selected","ItemList",chosen)
    theme.set_stylebox("selected_focus","ItemList",chosen)
    theme.set_stylebox("panel","PopupMenu",_box(PANEL,LINE))
    theme.set_constant("v_separation","ItemList",16)
    theme.set_constant("h_separation","ItemList",10)
    theme.set_constant("v_separation","PopupMenu",9)
    theme.set_color("font_placeholder_color","LineEdit",MUTED)
    theme.set_color("caret_color","LineEdit",MINT)
    theme.set_color("font_color","Label",INK)
    theme.set_stylebox("normal","Label",StyleBoxEmpty.new())

func _box(colour: Color, border: Color) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = colour
    box.border_color = border
    box.set_corner_radius_all(6)
    box.set_border_width_all(1)
    box.content_margin_left = 11
    box.content_margin_right = 11
    box.content_margin_top = 5
    box.content_margin_bottom = 5
    return box

func _add(c: Control, x: int, y: int, w: int, h: int) -> void:
    add_child(c)
    c.position = Vector2(x,y)
    c.size = Vector2(w,h)

func _label(content: String, x: int, y: int, w: int, h: int, px: int, colour: Color=INK) -> Label:
    var c := Label.new()
    c.text = content
    c.clip_text = true
    c.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    c.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    c.add_theme_font_size_override("font_size", px)
    c.add_theme_color_override("font_color", colour)
    c.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _add(c,x,y,w,h)
    return c

func _bar(x: int, y: int, w: int, h: int, tint: Color) -> void:
    var c := ColorRect.new()
    c.color = tint
    c.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _add(c,x,y,w,h)

func _button(content: String, x: int, y: int, w: int, h: int, op: Callable) -> Button:
    var b := Button.new()
    b.text = content
    b.pressed.connect(op)
    b.focus_mode = Control.FOCUS_CLICK
    _add(b,x,y,w,h)
    return b

func _select(x: int, y: int, w: int, h: int, op: Callable) -> OptionButton:
    var c := OptionButton.new()
    c.fit_to_longest_item = false
    c.item_selected.connect(op)
    _add(c,x,y,w,h)
    return c

func _band(x: int, y: int, w: int, h: int) -> ColorRect:
    var box := ColorRect.new()
    box.color = Color(0.028, 0.055, 0.085, 0.84)
    box.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _add(box, x, y, w, h)
    return box

func _fit_band(band: ColorRect, label: Label) -> void:
    band.visible = not label.text.is_empty()
    if band.visible:
        band.size.x = minf(label.size.x, _font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,label.get_theme_font_size("font_size")).x)+21.0

func _layout() -> void:
    _bar(0,0,1280,800,NIGHT)
    _bar(0,0,1280,70,Color("101a27"))
    _bar(0,69,1280,1,LINE)
    _bar(0,70,292,730,PANEL)
    _bar(291,70,1,730,LINE)
    for i in 3:
        _bar(24+i*8,22+i*5,5,27-i*5,MINT)
    _label("ARCHIVE   /   16",60,10,188,49,21)
    _label("模型与动作",309,10,241,49,21)
    count_label = _label("",486,11,385,49,15,MUTED)
    _label("GODOT   4    /    24 FPS",1015,10,242,49,15,MINT).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    for i in range(4):
        var b := _button(LABELS[i],16+132*(i%2),88+45*floori(i/2.0),125,37,activate.bind(i,""))
        b.toggle_mode = true
        tabs.append(b)
    entry = LineEdit.new()
    entry.placeholder_text = "搜编号、别名或武器名"
    entry.clear_button_enabled = true
    entry.text_changed.connect(func(_q): refresh_list())
    entry.text_submitted.connect(func(_q):
        if ids.size() > 0:
            select_row(0)
    )
    _add(entry,16,187,258,40)
    playlist = ItemList.new()
    playlist.item_selected.connect(select_row)
    playlist.allow_reselect = true
    playlist.auto_height = false
    playlist.same_column_width = true
    playlist.max_columns = 1
    _add(playlist,16,240,258,507)
    live = _label("",20,751,250,40,13,MUTED)
    code_label = _label("",314,78,86,40,17,MINT)
    title = _label("",389,75,405,44,26)
    caption = _label("",314,113,918,28,14,MUTED)
    cameras = _select(939,83,203,39,set_camera)
    _button("复位",1153,83,102,39,home)
    window = SubViewportContainer.new()
    _add(window,312,151,WIDTH,HEIGHT)
    window.stretch = true
    window.mouse_default_cursor_shape = Control.CURSOR_MOVE
    window.gui_input.connect(view_input)
    viewport = SubViewport.new()
    viewport.size = Vector2i(WIDTH,HEIGHT)
    viewport.msaa_3d = Viewport.MSAA_4X
    viewport.own_world_3d = true
    window.add_child(viewport)
    marker_back = _band(321,159,405,32)
    marker = _label("",331,159,400,32,14,GOLD)
    detail_back = _band(315,579,636,31)
    _band(1077,579,170,31)
    _label("拖动旋转    /    滚轮缩放",1001,577,233,35,13,MUTED).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    details = _label("",324,577,635,35,14,MINT)
    _bar(312,621,WIDTH,1,LINE)
    time_head = _label("",315,637,250,33,16)
    timeline = HSlider.new()
    timeline.min_value = 1
    timeline.step = 1
    timeline.value_changed.connect(_scrub)
    _add(timeline,575,638,677,34)
    menu = _select(313,686,285,42,set_take)
    back = _button("上一帧",610,686,86,42,step.bind(-1))
    toggle = _button("播放",705,686,86,42,toggle_play)
    toggle.add_theme_color_override("font_color",NIGHT)
    toggle.add_theme_color_override("font_hover_color",NIGHT)
    for style in ["normal","hover","pressed","focus"]:
        toggle.add_theme_stylebox_override(style,_box(MINT,MINT))
    forward = _button("下一帧",800,686,86,42,step.bind(1))
    loop = _button("循环",897,686,76,42,set_loop)
    loop.toggle_mode = true
    speeds = _select(984,686,103,42,set_speed)
    for n in SPEEDS:
        speeds.add_item(str(n).trim_suffix(".0")+"×")
    speeds.select(2)
    action = _button("主技能",1098,686,158,42,play_feature)
    hint = _label("读取本地目录",314,742,937,45,14,MUTED)
    _bar(312,739,WIDTH,1,LINE)

func _room() -> void:
    stage = Node3D.new()
    viewport.add_child(stage)
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("111d2b")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("c9d7e4")
    env.ambient_light_energy = 0.69
    env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.21
    world.environment = env
    stage.add_child(world)
    for data in [[Vector3(-3.5,4.6,2.2),Color("ffecd5"),2.33],
            [Vector3(2.1,2,-3.8),Color("8bd9ff"),2.27],
            [Vector3(4,1,3),Color("bcdfff"),0.72]]:
        var light := DirectionalLight3D.new()
        light.light_color = data[1]
        light.light_energy = data[2]
        stage.add_child(light)
        light.look_at_from_position(data[0], Vector3.ZERO)
    lens = Camera3D.new()
    stage.add_child(lens)
    lens.current = true
    actor.process_priority = -1
    stage.add_child(actor)
    burst = OmniLight3D.new()
    burst.omni_range = 1.32
    burst.omni_attenuation = 1.5
    burst.visible = false
    stage.add_child(burst)
    podium = Node3D.new()
    stage.add_child(podium)
    var plate := CylinderMesh.new()
    plate.radial_segments = 92
    plate.top_radius = 0.87
    plate.bottom_radius = 0.89
    plate.height = 0.05
    platform_mesh(plate,Color("283b4c"),-0.031)
    var line := TorusMesh.new()
    line.inner_radius = 0.790
    line.outer_radius = 0.796
    line.rings = 110
    line.ring_segments = 6
    platform_mesh(line,Color("5eb5b8"),-0.006)

func platform_mesh(mesh: Mesh, color: Color, y: float) -> void:
    var obj := MeshInstance3D.new()
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.roughness = 0.42
    obj.mesh = mesh
    obj.material_override = mat
    obj.position.y = y
    podium.add_child(obj)

func activate(index: int, preferred: String="") -> void:
    if index < 0 or index >= GROUPS.size() or tabs[index].disabled:
        return
    group = index
    for i in tabs.size():
        tabs[i].set_pressed_no_signal(group==i)
    entry.clear()
    refresh_list()
    if not ids.is_empty():
        var pos := ids.find(preferred)
        select_row(maxi(0,pos))

func refresh_list() -> void:
    playlist.clear()
    ids.clear()
    var q := entry.text.to_lower().strip_edges()
    for code: String in groups[GROUPS[group]]:
        var r: Dictionary = actor.catalog.items[code]
        var context := " ".join([code,r.title,r.group,r.get("alias",""),r.get("term",""),r.get("pair","")]).to_lower()
        if not q.is_empty() and not context.contains(q):
            continue
        ids.append(code)
        var key := playlist.add_item(code+"    "+str(r.title))
        playlist.set_item_tooltip(key,code+"   "+r.title+"   /   "+r.group)
    active_index = ids.find(actor.id)
    if active_index >= 0:
        playlist.select(active_index)
        playlist.ensure_current_is_visible()
    live.text = "匹配  %d    /    %d" % [ids.size(),groups[GROUPS[group]].size()]

func select_row(index: int) -> void:
    if index < 0 or index >= ids.size():
        return
    var uid := ids[index]
    var err: Error = actor.show_asset(uid,group==3)
    if err != OK:
        if active_index >= 0:
            playlist.select(active_index)
        hint.text = uid+"  加载失败。检查目录和文件版本。  "+error_string(err)
        return
    active_index = index
    actor.rotation = Vector3.ZERO
    actor.position = Vector3.ZERO
    actor.clip_speed = SPEEDS[speeds.selected]
    playlist.select(index)
    playlist.ensure_current_is_visible()
    var r: Dictionary = actor.record
    title.text = r.title
    code_label.text = uid
    var extra: String = r.get("alias","")
    if group==1:
        extra = "索引  "+str(r.term)
    if group==2:
        extra = "配套  "+str(r.pair)
    caption.text = str(r.group) + ("    /    "+extra if not extra.is_empty() else "")
    if actor.animated:
        caption.text += "    /    %d 根骨骼    /    %d 段动作" % [r.bones,r.clips.size()]
    cameras.clear()
    menu.clear()
    for node in [menu,back,toggle,forward,loop,speeds]:
        node.disabled = not actor.animated
    timeline.editable = actor.animated
    timeline.max_value = int(r.get("frames",1))
    timeline.set_value_no_signal(1)
    timeline.visible = actor.animated
    podium.visible = actor.animated and group!=2
    marker.text = ""
    details.text = ""
    hint.text = "仅加载了本地素材，展示比例与接入游戏时的实际尺寸可以分别调整。"
    var w: Dictionary = actor.weapon_data()
    action.disabled = false
    if actor.animated:
        for i in r.camera.lenses.size():
            cameras.add_item("%02d    %s" % [i+1,r.camera.lenses[i][0]])
        cameras.add_item("00    跟随动作")
        menu.add_item("完整动作",0)
        menu.set_item_metadata(0,"Preview")
        for key: String in r.clips:
            var c: Dictionary = r.clips[key]
            menu.add_item("%s   /   %03d – %03d" % [c.title,c.start,c.end])
            menu.set_item_metadata(menu.item_count-1,key)
        var pick := "Preview"
        var frame := int(r.camera.reference)
        var camera := cameras.item_count-1 if group==2 else 0
        if group == 0:
            var m: Dictionary = actor.mutation_data()
            pick = str(m.ability)
            frame = PEAKS[int(uid.right(1))-1]
            camera = cameras.item_count-1
            action.text = m.caption
            details.text = "生命  %d       对英雄轻击  %d       重击  %d" % [m.health,m.light,m.heavy]
            hint.text = m.input+"     "+m.summary+"   动画时长与技能持续时间分别设置。"
        elif group==1:
            action.text = "奔跑"
            hint.text = "独立人物动作。输入 "+str(r.pair)+" 可在持械页找到配套武器。"
        else:
            action.text = "换弹" if r.clips.has("reload") else ("重击" if r.clips.has("power") else "整段播放")
            if not w.is_empty():
                if int(w.mag)>0:
                    details.text = "弹量  %d / %d" % [w.mag,w.reserve]
                    if float(w.timing.reload)>0.0:
                        details.text += "      装填  %.2f 秒" % float(w.timing.reload)
                hint.text = w.primary+"    /    "+w.altName+"    "+w.description
        actor.play_take(pick,false)
        actor.seek_frame(frame)
        actor.pause()
        put_take(pick)
        set_camera(camera)
    else:
        action.text = "查看持械"
        action.disabled = not r.has("animation") or tabs[2].disabled
        details.text = "静态模型    /    "+str(r.group)
        menu.add_item("无骨架")
        for s in ["斜侧","正侧","俯视","反面"]:
            cameras.add_item(s)
        set_camera(0)
    update_time(true)

func set_camera(n: int) -> void:
    if not actor.model or n < 0 or n >= cameras.item_count:
        return
    cameras.select(n)
    actor.rotation = Vector3.ZERO
    follow = false
    if actor.animated:
        follow = n == cameras.item_count-1
        if not follow:
            actor.configure_camera(lens,n+1,float(WIDTH)/HEIGHT)
    else:
        var parts: Array = actor.model.find_children("*","MeshInstance3D",true,false)
        var box := AABB()
        var first := true
        for instance: MeshInstance3D in parts:
            var space: Transform3D = actor.global_transform.affine_inverse()*instance.global_transform
            var bounds: AABB = space * instance.get_aabb()
            box = bounds if first else box.merge(bounds)
            first = false
        var center := box.get_center()
        actor.position = -center
        var positions := [Vector3(-0.365,0.176,1),Vector3(0,0,1),Vector3(0,1,0.0001),Vector3(0,0,-1)]
        var eye: Vector3 = positions[n]
        lens.look_at_from_position(eye.normalized()*4.0,Vector3.ZERO,Vector3.UP)
        var screen_bounds: AABB = lens.global_transform.affine_inverse()*Transform3D(Basis.IDENTITY,-center)*box
        var span := maxf(screen_bounds.size.y,screen_bounds.size.x*HEIGHT/WIDTH)
        lens.set_orthogonal(maxf(span*1.23,.02),.001,65.0)
    zoom = 1.0
    orbit = Vector2.ZERO
    pan = Vector2.ZERO
    if not follow:
        _base_view(0.0 if lens.projection==Camera3D.PROJECTION_PERSPECTIVE else lens.global_position.dot(lens.global_basis.z))
    _apply_view()

func _base_view(distance: float) -> void:
    original_scale = lens.size
    original_fov = lens.fov
    orbit_distance = distance
    original_axis = lens.global_basis.z.normalized()
    aim_point = lens.global_position - distance * original_axis

func _apply_view() -> void:
    actor.update_light(burst,0.84)
    if follow:
        actor.configure_follow(lens,float(WIDTH)/HEIGHT)
        _base_view(10.0)
    var yaw := atan2(original_axis.x,original_axis.z) + orbit.x
    var pitch := clampf(asin(clampf(original_axis.y,-1.0,1.0)) + orbit.y,-1.5707,1.5707)
    var axis := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
    var basis := Basis.looking_at(-axis,Vector3.UP)
    var shift := basis.x*pan.x + basis.y*pan.y
    lens.global_transform = Transform3D(basis,aim_point + axis*orbit_distance + shift)
    if lens.projection == Camera3D.PROJECTION_ORTHOGONAL:
        lens.size = original_scale / zoom
    else:
        lens.fov = clampf(rad_to_deg(2*atan(tan(deg_to_rad(original_fov)*0.5)/zoom)),8,163)

func home() -> void:
    set_camera(cameras.selected)

func view_input(e: InputEvent) -> void:
    if not actor.model:
        return
    if e is InputEventMouseButton:
        if e.button_index == MOUSE_BUTTON_LEFT:
            turning = e.pressed
        elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            zoom = clampf(zoom*(1.13 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.13),.42,5.0)
            _apply_view()
        if e.double_click:
            home()
    if e is InputEventMouseMotion:
        if turning and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
            orbit += Vector2(-e.relative.x,e.relative.y)*0.008
            _apply_view()
        elif e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
            var unit := lens.size if lens.projection == Camera3D.PROJECTION_ORTHOGONAL else 0.55/zoom
            pan += Vector2(-e.relative.x,e.relative.y)*unit/HEIGHT
            _apply_view()

func put_take(key: String) -> void:
    for i in menu.item_count:
        if menu.get_item_metadata(i)==key:
            menu.select(i)
            break
    loop.set_pressed_no_signal(actor.repeating)

func set_take(n: int) -> void:
    if not actor.animated or n < 0 or n >= menu.item_count:
        return
    var key: String = menu.get_item_metadata(n)
    actor.play_take(key,loop.button_pressed)
    update_time(true)

func play_feature() -> void:
    if not actor.model:
        return
    if not actor.animated and actor.record.has("animation"):
        activate(2,actor.id)
        return
    if not actor.animated:
        return
    var key := "Preview"
    if group==0:
        key = actor.mutation_data().ability
        if cameras.selected != 5 and not follow:
            set_camera(cameras.item_count-1)
    elif group==1:
        key = "run"
        set_camera(1)
    elif actor.record.clips.has("reload"):
        key = "reload"
    elif actor.record.clips.has("power"):
        key = "power"
    if key=="reload" and actor.play_reload()==OK:
        actor.repeating = loop.button_pressed
    else:
        actor.play_take(key,loop.button_pressed)
    put_take(key)
    update_time(true)

func set_speed(n: int) -> void:
    actor.clip_speed = SPEEDS[n]

func set_loop() -> void:
    actor.repeating = loop.button_pressed

func _end_take(_id: String,_key: String) -> void:
    update_time(true)

func update_time(force: bool=false) -> void:
    if force:
        _fit_band(detail_back,details)
    if not actor.animated:
        marker_back.visible = false
        time_head.text = "独立静态模型"
        toggle.text = "播放"
        marker.text = ""
        return
    var frame: int = actor.frame_number()
    if frame == last_frame and not force:
        return
    last_frame = frame
    _apply_view()
    toggle.text = "暂停" if actor.playing else "播放"
    time_head.text = "F  %03d   /   %03d       %5.2f 秒" % [frame,actor.record.frames,(frame-1)/24.0]
    timeline.set_value_no_signal(frame)
    marker.text = actor.record.clips.get(actor.segment,{}).get("title","")
    if actor.record.has("opacity") and actor.opacity<0.999:
        marker.text += "    /    不透明度 %.1f%%" % (actor.opacity*100.0)

    _fit_band(marker_back,marker)

func _scrub(val: float) -> void:
    if not actor.animated:
        return
    actor.pause()
    actor.seek_frame(roundi(val))
    put_take(actor.selected)
    update_time(true)

func step(direction: int) -> void:
    if actor.animated:
        _scrub(clampi(actor.frame_number()+direction,1,actor.record.frames))

func toggle_play() -> void:
    if not actor.animated:
        return
    if actor.playing:
        actor.pause()
    else:
        actor.resume()
    update_time(true)

func _process(_delta: float) -> void:
    if actor.animated:
        update_time()

func _unhandled_key_input(e: InputEvent) -> void:
    if not (e is InputEventKey and e.pressed) or entry.has_focus():
        return
    match e.keycode:
        KEY_SPACE:
            if not e.echo:
                toggle_play()
        KEY_LEFT:
            step(-1)
        KEY_RIGHT:
            step(1)
        KEY_HOME:
            home()
        KEY_F:
            if not e.echo:
                play_feature()
        _:
            return
    accept_event()
