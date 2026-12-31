## Run the dual-view scene with F6. It uses the same components as Studio and
## retains the original model viewer as a separate scene.
extends "../studio.gd"

const Rules = preload("../logic/archive_rules.gd")
const TrialView = preload("presentation.gd")
const Plot = preload("plot.gd")
const Driver = preload("motion_driver.gd")
const Loadout = preload("loadout.gd")
const ZONE := ["胸部","头部","腿部","腹部"]
const RANGES := ["近距","中距","远距"]
const FACE := ["front","side","back","above","below"]
const SIDE_TEXT := ["正面","侧面","背面","上方","下方"]
const MODES := ["match","bio","challenge","mech","head","chicken"]
const ROWS := ["全部武器","主武器","副武器","近战","投掷"]
const AMBER := Color("f7b77b")
const PAPER := Color("dddddf")
const LIME := Color("80ead0")
const ALERT := Color("ff9c82")
const ICE := Color("9badc0")
const ABILITIES := {"aid":"急救","jump":"跳跃","quake":"震击","roar":"咆哮"}

var book := Rules.new()
var driver := Driver.new()
var shot: Rules.Weapon
var other := Actor.new()
var subject := TrialView.new()
var opponent := TrialView.new()
var dots := Plot.new()
var board := Plot.new()
var current_id := ""
var library_ids := PackedStringArray()
var mode_pick: OptionButton
var category: OptionButton
var target_pick: OptionButton
var target_label: Label
var presets: OptionButton
var target_number: OptionButton
var number_label: Label
var side_pick: OptionButton
var zone_pick: OptionButton
var distance_pick: OptionButton
var normal_view: OptionButton
var pause_key: Button
var precharge: Button
var loadout := Loadout.new()
var settings := Loadout.defaults()
var loadout_key: Button
var conditions := {}
var challenge_keys := {}
var party: Label
var badge: Label
var cooldown: Label
var energy_title: Label
var hits_title: Label
var pressed_state: Dictionary = {}
var flags := {}
var fire_keys := {}
var readouts := {}
var charge_meter: ColorRect
var hp_meter: ColorRect
var enemy_display: Label
var ammo_display: Label
var title_band: ColorRect
var ammo_band: ColorRect
var motion_band: ColorRect
var fx_title: Label
var weapon_title: Label
var enemy_title: Label
var message_labels: Array[Label] = []
var activity: Array[Dictionary] = []
var paused := false
var user_speed := 1.0
var accessible := false
var _chosen_mode := "bio"
var _user_target := "V005"
var _last_serial := -1

func _ready() -> void:
    _build_theme()
    var path := ProjectSettings.globalize_path("res://trial/Trial.otf")
    if FileAccess.file_exists(path):
        var file := FontFile.new()
        file.data = FileAccess.get_file_as_bytes(path)
        _font = file
        theme.default_font = file
    _interface()
    var base := ProjectSettings.globalize_path("res://").path_join("../..").simplify_path()
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--root="):
            base = arg.trim_prefix("--root=")
    var err := actor.configure(base)
    if err == OK:
        # Bridge also supports an older model index. In that case use the
        # bundled rule tables and expose only IDs from the local GLB list.
        var updated: bool = actor.catalog.has("gold") and actor.catalog.get("mutation",{}).get("rules",{}).has("restDelay")
        err = book.configure(actor.catalog if updated else {})
    if err != OK:
        _fault("读取失败。请完整解压模型目录和试用包。"+error_string(err))
        return
    # Both readers use the same immutable GLB ledger, with separate instances.
    other.catalog = actor.catalog
    other.directory = actor.directory
    for uid in book.weapon_ids():
        if actor.catalog.items.has(uid) and actor.catalog.items[uid].has("animation"):
            library_ids.append(uid)
    if library_ids.is_empty():
        _fault("需要包含持械动作的模型库。请配合试用包或全量 Godot 包使用。")
        return
    for key in MODES:
        mode_pick.add_item(book.data.modes[key])
    mode_pick.select(1)
    presets.add_item("自选配装…")
    for skill in Loadout.EXAMPLES:
        var id: String = Loadout.EXAMPLES[skill]
        var index := presets.item_count
        presets.add_item("%s    %s" % [id,book.data.gold.skills[skill].label])
        presets.set_item_metadata(index,id)
        presets.set_item_disabled(index,id not in library_ids)
    for n in int(book.data.gold.maxTargets):
        target_number.add_item("%d 个" % (n+1))
    target_pick.add_item("基础靶")
    target_pick.set_item_metadata(0,"")
    for uid in book.mutation_ids():
        if not actor.catalog.items.has(uid):
            continue
        var row: Dictionary = book.data.mutation.strains[uid]
        target_pick.add_item(uid+"    "+row.term)
        target_pick.set_item_metadata(target_pick.item_count-1,uid)
        if uid == _user_target:
            target_pick.select(target_pick.item_count-1)
    accessible = true
    current_id = "A002" if "A002" in library_ids else library_ids[0]
    _filter()
    _restart()

func _fault(note: String) -> void:
    accessible = false
    hint.text = note
    hint.add_theme_color_override("font_color",ALERT)
    set_process(false)

func _pill(text: String, x: int, y: int, w: int, callback: Callable) -> Button:
    var b := _button(text,x,y,w,37,callback)
    b.add_theme_font_size_override("font_size",14)
    b.focus_mode = Control.FOCUS_NONE
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    return b

func _toggle_flag(key: String, text: String, x: int, w: int, enabled: bool = false) -> void:
    var b := _pill(text,x,101,w,_toggled.bind(key))
    b.toggle_mode = true
    b.set_pressed_no_signal(enabled)
    flags[key] = b

func _action_key(key: String, text: String, x: int, w: int, help: String) -> void:
    var b := _pill(text,x,518,w,_key_button.bind(key))
    b.tooltip_text = help
    fire_keys[key] = b
    if key == "left" or key=="right":
        b.button_down.connect(_press.bind(key))
        b.button_up.connect(_release.bind(key))
    if key == "left":
        for k in ["normal","hover","pressed","focus"]:
            b.add_theme_stylebox_override(k,_box(LIME if k!="pressed" else Color("4bbda6"),LIME))
        for k in ["font_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
            b.add_theme_color_override(k,NIGHT)

func _combo(values: Array, x: int, y: int, w: int, callback: Callable) -> OptionButton:
    var b := _select(x,y,w,37,callback)
    b.fit_to_longest_item = false
    b.clip_text = true
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size",14)
    for text in values:
        b.add_item(text)
    return b

func _setting(text: String,x: int,w: int) -> void:
    _label(text,x+1,70,w,26,13,ICE)

func _surface_box(box: Rect2i, target_view: bool) -> void:
    var bg := Plot.new()
    bg.tint = Color("725451") if target_view else Color("315568")
    _add(bg,box.position.x,box.position.y,box.size.x,box.size.y)
    var panel := opponent if target_view else subject
    if target_view:
        board.kind = "target"
        _add(board,box.position.x,box.position.y,box.size.x,box.size.y)
    _add(panel,box.position.x,box.position.y,box.size.x,box.size.y)
    panel.mount(other if target_view else actor,target_view)
    for edge in [0,1]:
        var x: int = box.position.x+(box.size.x-1)*edge
        for flank in [0,1]:
            var y: int = box.position.y+(box.size.y-1)*flank
            _bar(x-edge*12,y,13,1,Color("8093a5"))
            _bar(x,y-flank*12,1,13,Color("8093a5"))

func _measure(key: String,text: String,x: int,y: int,w: int,ink: Color = INK) -> void:
    var heading := _label(text,x,y,w,21,13,ICE)
    if key == "energy":
        energy_title = heading
    elif key == "hits":
        hits_title = heading
    readouts[key] = _label("—",x,y+23,w,32,21,ink)

func _condition(key: String, title_text: String, x: int, w: int, help: String) -> void:
    var button := _pill(title_text,x,564,w,_condition_changed.bind(key))
    button.toggle_mode = true
    button.set_pressed_no_signal(key=="withSerum")
    button.tooltip_text = help
    button.size.y = 32
    conditions[key] = button

func _interface() -> void:
    _bar(0,0,1280,800,NIGHT)
    _bar(0,0,1280,62,Color("101a27"))
    _bar(0,61,1280,1,LINE)
    _bar(0,62,258,738,PANEL)
    _bar(257,62,1,738,LINE)
    for i in 3:
        _bar(22+i*8,19+i*4,5,24-i*4,LIME)
    _label("ARCHIVE   /   16",55,7,186,47,20)
    _label("武器联动试用",277,7,210,47,21)
    _label("离线试算    /    24 FPS",425,8,152,47,14,LIME)
    loadout_key = _pill("K    黄金配装",581,13,166,_open_loadout)
    loadout_key.tooltip_text = "黄金配装、版本选择与四种挑战技能示例。按 K 打开。"
    loadout_key.add_theme_stylebox_override("normal",_box(Color("332b24"),Color("856544")))
    loadout_key.add_theme_color_override("font_color",GOLD)
    _pill("恢复初始设置",757,13,129,_reset_trial)
    speeds = _combo(["0.25 ×","0.5 ×","1 ×","1.5 ×","2 ×"],896,13,93,_speed)
    speeds.select(2)
    pause_key = _pill("暂停",999,13,81,_pause)
    _pill("返回模型库",1090,13,170,_show_library)
    category = _combo(ROWS,16,82,225,_category_changed)
    entry = LineEdit.new()
    entry.clear_button_enabled = true
    entry.placeholder_text = "查编号或武器名"
    entry.text_changed.connect(func(_q): _filter())
    entry.text_submitted.connect(func(_q):
        if not ids.is_empty():
            _select_row(0)
        entry.release_focus()
    )
    _add(entry,16,130,225,40)
    playlist = ItemList.new()
    playlist.max_columns = 1
    playlist.same_column_width = true
    playlist.allow_reselect = true
    playlist.focus_mode = Control.FOCUS_NONE
    playlist.item_selected.connect(_select_row)
    playlist.add_theme_font_size_override("font_size",14)
    _add(playlist,16,184,225,559)
    live = _label("",20,747,215,42,13,ICE)
    _setting("模式",276,100)
    mode_pick = _combo([],276,101,122,_mode_changed)
    target_label = _label("变异目标",407,70,173,26,13,ICE)
    target_pick = _combo([],406,101,186,_target_changed)
    presets = _combo([],406,101,186,_preset_changed)
    presets.allow_reselect = true
    presets.tooltip_text = "快速试用永久四件套。选择自选配装可更换装备与期限。"
    _setting("来向",600,74)
    side_pick = _combo(SIDE_TEXT,600,101,91,_surface_changed)
    _setting("受击部位",699,88)
    zone_pick = _combo(ZONE,699,101,91,_surface_changed)
    _setting("距离",798,78)
    distance_pick = _combo(RANGES,798,101,91,_surface_changed)
    _setting("条件    /    可多选",898,230)
    _toggle_flag("wall","隔墙",897,63)
    _toggle_flag("armor","护甲",967,63)
    _toggle_flag("moving","移动",1037,63)
    _toggle_flag("ideal","必中",1107,63,true)
    _toggle_flag("late","终极",1177,83)
    number_label = _label("目标数",1178,70,82,26,13,ICE)
    target_number = _combo([],1177,101,83,_number_changed)
    target_number.tooltip_text = "调整群体技能和范围攻击的目标数，保留当前试算。"
    _surface_box(Rect2i(276,155,610,345),false)
    _surface_box(Rect2i(900,155,360,345),true)
    title_band = _band(285,164,250,34)
    weapon_title = _label("",296,164,232,34,16,LIME)
    normal_view = _combo(["跟随镜头","第一人称","操作近景","反打","全身","侧面"],738,165,137,_camera_changed)
    _band(909,164,340,34)
    enemy_title = _label("",920,164,185,34,16,AMBER)
    badge = _label("",1107,164,130,34,14,LIME)
    badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    ammo_band = _band(285,455,270,35)
    ammo_display = _label("",296,454,253,36,17)
    motion_band = _band(687,455,189,35)
    fx_title = _label("",694,455,172,35,14,LIME)
    fx_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _band(909,455,340,35)
    enemy_display = _label("",922,455,314,36,16,INK)
    charge_meter = ColorRect.new()
    charge_meter.color = LIME
    _add(charge_meter,276,497,610,3)
    hp_meter = ColorRect.new()
    hp_meter.color = AMBER
    _add(hp_meter,900,497,360,3)
    _action_key("left","左键  射击",276,136,"按下后持续操作，松开停止。也可以在左侧场景内按鼠标左键。")
    _action_key("right","右键",420,146,"右键功能因武器而异。可以按住并同时使用左键。")
    _action_key("r","R  换弹",574,87,"按 R 装填或切换双镰形态。")
    _action_key("f","F  技能",669,100,"按 F 触发当前模式可用的主动技能。")
    _action_key("q","Q  切回",777,109,"切回当前武器，可中断装填。")
    _action_key("g","G  对手技能",900,128,"使用对方技能，终极母体可切换射线和近战。")
    _action_key("t","T  攻击",1036,105,"试算对手攻击英雄。按住 Shift 再按 T 触发重击。")
    _action_key("e","E  进化",1149,111,"选择母体并开启终极时刻后，按 E 进化。")
    for action in [["y","Y  自己拾取",900,128],["u","U  给队友",1036,105],["x","X  阵亡",1149,111]]:
        challenge_keys[action[0]] = _pill(action[1],action[2],518,action[3],_key_button.bind(action[0]))
    _condition("withSerum","血清 +1000",900,119,"变异血清增加开局生命。切换会重置对手，保留当前武器状态。")
    _condition("stationary","静止恢复",1027,111,"静止且未受伤 3 秒后开始恢复。再次点击表示移动。")
    _condition("crouched","蹲下护腿",1146,114,"铁甲体展开正面盾后，站立露出腿部，蹲下保护腿部。")
    party = _label("",900,562,360,35,14,MUTED)
    hint = _label("",276,562,610,35,14,ICE)
    hint.mouse_filter = Control.MOUSE_FILTER_PASS
    _bar(276,606,610,172,PANEL)
    _bar(900,606,360,172,PANEL)
    _measure("total","命中伤害",294,619,146,LIME)
    _measure("hits","命中 / 出手",451,619,151)
    _measure("spread","散布",617,619,116)
    _measure("energy","能量",294,703,132)
    _measure("time","装填剩余",451,703,142)
    _measure("effect","状态",617,703,133,AMBER)
    _bar(294,689,565,1,LINE)
    dots.kind="small"
    _add(dots,767,614,104,72)
    precharge = _pill("预充",767,718,102,_prime)
    cooldown = _label("",753,718,126,37,15,LIME)
    cooldown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _label("动作与结算",917,615,159,32,16,AMBER)
    time_head = _label("",1080,615,161,32,14,ICE)
    time_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    for j in 4:
        var line := _label("",917,649+29*j,327,25,14,INK if j==0 else MUTED)
        message_labels.append(line)
    _bar(276,781,984,1,LINE)
    add_child(loadout)
    loadout.applied.connect(_apply_loadout)

func _filter() -> void:
    if not accessible:
        return
    var query := entry.text.strip_edges().to_lower()
    var group_index := category.selected
    playlist.clear()
    ids.clear()
    for key in library_ids:
        if group_index>0 and key.left(1)!="ABCD"[group_index-1]:
            continue
        var w: Dictionary = book.data.weapons[key]
        var caption: String = key+"    "+w.name
        var skill: String = book.data.gold.items[key].skill
        var tag: String = book.data.gold.skills[skill].label if skill else ""
        var context: String = (caption+" "+w.group+" "+w.altName+" "+tag).to_lower()
        if not query.is_empty() and not context.contains(query):
            continue
        var index := playlist.add_item(caption)
        playlist.set_item_tooltip(index,caption+"    /    "+w.group)
        ids.append(key)
    var now := ids.find(current_id)
    if now >= 0:
        playlist.select(now)
        playlist.ensure_current_is_visible()
    live.text = "匹配  %d   /   %d    ·    持械动作" % [ids.size(),library_ids.size()]

func _category_changed(_n: int) -> void:
    entry.clear()
    _filter()
    if not ids.is_empty() and not ids.has(current_id):
        _select_row(0)

func _select_row(n: int) -> void:
    if not accessible or n < 0 or n>=ids.size():
        return
    current_id = ids[n]
    entry.release_focus()
    playlist.select(n)
    playlist.ensure_current_is_visible()
    _restart()

func _mode_changed(_n: int) -> void:
    if accessible:
        _restart()

func _target_changed(_n: int) -> void:
    if accessible:
        _restart()

func _open_loadout() -> void:
    if not accessible or not shot or loadout.visible:
        return
    entry.release_focus()
    _release_all()
    loadout.open(book.data,library_ids,current_id,_chosen_mode,settings)

func _apply_loadout(code: String, game: String, choices: Dictionary) -> void:
    settings = choices
    mode_pick.select(MODES.find(game))
    if code != current_id:
        current_id = code
        category.select(0)
        entry.clear()
        _filter()
    _restart()

func _refresh_preset() -> void:
    presets.select(0)
    if shot.gold and shot.gold.pieces==4:
        for i in range(1,presets.item_count):
            if presets.get_item_metadata(i)==current_id:
                presets.select(i)
                break

func _preset_changed(index: int) -> void:
    if index == 0:
        _refresh_preset()
        _open_loadout()
        return
    var code: String = presets.get_item_metadata(index)
    if code in library_ids:
        Loadout.complete(settings,book.data.gold,code)
        _apply_loadout(code,"challenge",settings)

func _number_changed(index: int) -> void:
    settings.targets = index+1
    shot.targets = settings.targets
    _show_hint()
    _paint(true)

func _condition_changed(key: String) -> void:
    if not shot or not shot.enemy:
        return
    var enabled: bool = conditions[key].button_pressed
    match key:
        "withSerum":
            # Rebuild just the opponent. No reload, mode or camera change.
            shot.target({"withSerum":enabled})
            driver.advance(0.0)
            _line("携带血清，目标已重置" if enabled else "卸下血清，目标已重置",AMBER)
        "stationary":
            shot.stationary = enabled
            shot.enemy.rest(enabled)
            _line("静止恢复已开启" if enabled else "移动，中断恢复",AMBER)
        "crouched":
            shot.crouched = enabled
            shot.enemy.crouched = enabled
            driver.advance(0.0)
            _line("正面盾保护腿部" if enabled else "站立时腿部外露",AMBER)
    _paint(true)

func _params() -> Dictionary:
    var params := Loadout.parameters(settings,current_id)
    params.merge({"part":zone_pick.selected,"distance":distance_pick.selected,
        "facing":FACE[side_pick.selected],
        "mutant":_user_target if _chosen_mode=="bio" else "",
        "armor":flags.armor.button_pressed,"wall":flags.wall.button_pressed,
        "moving":flags.moving.button_pressed,"ideal":flags.ideal.button_pressed,
        "late":flags.late.button_pressed,
        "withSerum":conditions.withSerum.button_pressed,
        "stationary":conditions.stationary.button_pressed,
        "crouched":conditions.crouched.button_pressed and _user_target=="V005"})
    return params

func _surface_changed(_n: int) -> void:
    if not shot:
        return
    var params := _params()
    for key in ["part","distance","facing","armor","wall","moving","ideal"]:
        shot.set(key,params[key])
    shot.behind = shot.facing=="back"
    _paint(true)

func _toggled(key: String) -> void:
    if not shot:
        return
    if key == "late":
        if flags.late.button_pressed and shot.enemy and not shot.enemy.late:
            shot.enemy.final_stage(45)
            shot.late = true
            shot.sync_enemy()
            driver.advance(0.0)
            _line("进入终极时刻",AMBER)
            _paint(true)
        else:
            _restart()
    else:
        _surface_changed(0)

func _restart() -> void:
    if not accessible or current_id.is_empty():
        return
    if shot:
        _release_all()
        if shot.event.is_connected(_on_notice):
            shot.event.disconnect(_on_notice)
    _chosen_mode = MODES[mode_pick.selected]
    _user_target = target_pick.get_item_metadata(target_pick.selected)
    var params := _params()
    params["behind"] = params.facing=="back"
    var fresh := book.weapon(current_id,_chosen_mode,params)
    if not fresh:
        _fault("没有找到 "+current_id+" 的参数。")
        return
    var status := driver.configure(fresh,actor,other)
    if status!=OK:
        _fault("无法加载 "+current_id+"。请核对模型包与索引。"+error_string(status))
        return
    shot = fresh
    shot.event.connect(_on_notice)
    activity.clear()
    _last_serial = -1
    paused = false
    pause_key.text = "暂停"
    var w := shot.w
    var tier := "2016 档" if shot.classic else "增强档"
    loadout_key.text = "K   黄金配装  /  %s" % tier
    var count := shot.gold.pieces if shot.gold else 0
    loadout_key.tooltip_text = "黄金套装 %d / 4 件生效。按 K 更换配装或试用四种挑战技能。" % count
    weapon_title.text = current_id+"    "+w.name
    weapon_title.tooltip_text = current_id+"  "+w.name
    _fit_band(title_band,weapon_title)
    target_label.text = "四件套挑战示例" if shot.challenge else "变异目标"
    target_pick.visible = not shot.challenge
    target_pick.disabled = not shot.bio
    presets.visible = shot.challenge
    _refresh_preset()
    number_label.visible = not shot.bio
    target_number.visible = not shot.bio
    target_number.select(shot.targets-1)
    flags.late.visible = shot.bio
    flags.late.disabled = not shot.enemy or shot.enemy.id=="V008"
    side_pick.disabled = not shot.bio and not shot.melee and current_id!="D002"
    flags.armor.disabled = shot.bio
    zone_pick.disabled = shot.thrown
    flags.ideal.disabled = shot.thrown or shot.melee
    fire_keys.left.text = "左键  "+("投掷" if shot.thrown else "轻击" if shot.melee else "蓄力" if w.timing.charge and current_id!="A117" else "射击")
    fire_keys.right.text = "右键  "+("无" if w.secondary=="none" else w.altName)
    fire_keys.right.tooltip_text = w.altName+"    "+w.description
    var golden := _has_gold_skill()
    var native_skill: bool = shot.can_use and w.fSkill
    var short: String = ABILITIES[shot.gold.skill] if golden else Rules.Weapon.SKILLS[current_id] if native_skill else "技能"
    fire_keys.f.text = "F  "+short
    fire_keys.f.tooltip_text = _gold_help() if golden else w.description
    fire_keys.q.text = "Q  重置" if shot.thrown else "Q  切回"
    fire_keys.g.disabled = not shot.enemy
    fire_keys.t.disabled = not shot.enemy
    fire_keys.e.disabled = not shot.enemy or shot.enemy.id!="V007" or not shot.enemy.late
    for key in ["g","t","e"]:
        fire_keys[key].visible = not shot.challenge
    for button in challenge_keys.values():
        button.visible = shot.challenge
    for key in conditions:
        conditions[key].visible = shot.enemy != null
    conditions.withSerum.disabled = not shot.enemy or not shot.enemy.actor.gearBonus
    conditions.withSerum.text = "母体无加成" if conditions.withSerum.disabled else "血清 +1000"
    conditions.crouched.disabled = not shot.enemy or shot.enemy.id!="V005"
    party.visible = not shot.enemy
    precharge.visible = not golden
    cooldown.visible = golden
    energy_title.text = "黄金技能    %d 级" % shot.gold.level if golden else "能量"
    hits_title.text = "武器出手 / 技能" if golden else "命中 / 出手"
    _show_hint()
    _line("试算开始    "+book.data.modes[_chosen_mode]+"  /  "+current_id,LIME)
    if golden:
        _line("F  "+shot.gold.snapshot().label+"    /    %d 级" % shot.gold.level,GOLD)
    elif _forbidden():
        _line("变异手雷仅限变异模式",ALERT)
    else:
        _line("按空格暂停，C 切换主观镜头",ICE)
    subject.reset_camera()
    opponent.reset_camera()
    _paint(true)

func _reset_trial() -> void:
    if not accessible:
        return
    mode_pick.select(1)
    settings = Loadout.defaults()
    current_id = "A002" if "A002" in library_ids else library_ids[0]
    category.select(0)
    entry.clear()
    _filter()
    target_pick.select(0)
    for n in target_pick.item_count:
        if target_pick.get_item_metadata(n)=="V005":
            target_pick.select(n)
    for knob in [side_pick,zone_pick,distance_pick,normal_view]:
        knob.select(0)
    for flag in flags:
        flags[flag].set_pressed_no_signal(flag=="ideal")
    for key in conditions:
        conditions[key].set_pressed_no_signal(key=="withSerum")
    speeds.select(2)
    user_speed = 1.0
    _restart()

func _prime() -> void:
    if shot and not _downed():
        shot.prime()
        _paint(true)

func _speed(n: int) -> void:
    user_speed = SPEEDS[n]

func _pause() -> void:
    if not shot:
        return
    paused = not paused
    pause_key.text = "继续" if paused else "暂停"
    if paused:
        _release_all()
    _paint(true)

func _show_library() -> void:
    _release_all()
    get_tree().change_scene_to_file("res://studio.tscn")

func _camera_changed(_n: int) -> void:
    if shot:
        subject.reset_camera()
        _paint(true)

func _line(message: String, tint: Color = INK) -> void:
    activity.push_front({"time":shot.clock if shot else 0.0, "note":message, "tint":tint})
    if activity.size()>4:
        activity.pop_back()
    for i in 4:
        var label := message_labels[i]
        if i>=activity.size():
            label.text = ""
            continue
        var item: Dictionary = activity[i]
        label.text = "%05.2f    %s" % [item.time,item.note]
        label.tooltip_text = item.note
        label.add_theme_color_override("font_color",item.tint.lerp(ICE,i*0.17))

func _on_notice(e: Dictionary) -> void:
    var hue := INK
    match e.type:
        "lock","warning","misfire","miss","down":
            hue = ALERT
        "enemy","impact":
            hue = AMBER
        "form","skill","supply","reload","ready","heal","revive":
            hue = LIME
    _line(e.message,hue)
    if e.type=="skill" and _has_gold_skill():
        _line(_gold_help(),GOLD)

func _press(key: String) -> void:
    if not shot or paused or loadout.visible or _downed() or pressed_state.has(key):
        return
    pressed_state[key] = true
    driver.down(key)
    _paint(true)

func _release(key: String) -> void:
    if not shot or not pressed_state.has(key):
        return
    pressed_state.erase(key)
    driver.up(key)
    _paint(true)

func _release_all() -> void:
    pressed_state.clear()
    if shot:
        driver.stop()

func _key_button(key: String) -> void:
    if not accessible or not shot or loadout.visible or key in ["left","right"]:
        return
    if paused:
        _line("已暂停，按空格继续",ICE)
        return
    if _downed() and key!="x":
        return
    if key in ["g","t","e"] and not shot.enemy:
        return
    if key in ["x","y","u"] and (not shot.challenge or not shot.gold):
        return
    match key:
        "y","u":
            shot.gold_pickup(key=="u")
        "x":
            if shot.gold.alive:
                _release_all()
                shot.gold_down()
            elif shot.gold.revives>0:
                shot.gold_revive()
            else:
                _restart()
                return
            driver.advance(0.0)
        "g":
            driver.enemy_use()
        "t":
            var result := driver.enemy_attack(Input.is_key_pressed(KEY_SHIFT))
            if not result.is_empty():
                _line(result.text+"    伤害 "+str(result.damage),AMBER)
            elif shot.enemy.weapon=="beam" and shot.enemy.ray_ammo==0:
                _line("射线耗尽，%.2f 秒后补充" % maxf(0,shot.enemy.ray_at-shot.enemy.time),AMBER)
            else:
                _line("正在传送" if shot.enemy.transfer else "对手攻击冷却中",AMBER)
        "e":
            if not driver.enemy_evolve():
                _line("只有终极时刻的母体可进化",ICE)
        "q":
            if shot.thrown:
                _restart()
            else:
                driver.tap(key)
        _:
            driver.tap(key)
    _paint(true)

func _downed() -> bool:
    return shot.gold != null and not shot.gold.alive

func _forbidden() -> bool:
    return shot.id=="D004" and not shot.bio

func _has_gold_skill() -> bool:
    return shot.challenge and shot.gold!=null and shot.id.begins_with("A") and shot.id in shot.gold.counted and shot.gold.skill!=""

func _gold_help() -> String:
    var fx := shot.gold.effect
    match shot.gold.skill:
        "aid": return "药包 +%d 生命    移速 ×%s" % [fx.heal,fx.speed]
        "jump": return "跳跃 ×%s    持续 %s 秒" % [fx.jump,fx.duration]
        "quake": return "伤害 %d × %d    击退 %s 单位" % [fx.hit,shot.targets,fx.knockback]
        "roar": return "伤害 ×%s    移速 ×%s" % [fx.damage,fx.speed]
    return ""

func _show_hint() -> void:
    var w := shot.w
    var tip := "按住左键，松开投出。Q 重新领取。" if shot.thrown else "在左侧画面按鼠标左右键，Q 切回武器。"
    hint.add_theme_color_override("font_color",ALERT if _forbidden() else ICE)
    if _forbidden():
        hint.text = "D004 变异手雷仅限变异模式。切换到「变异」后再投掷。"
        fire_keys.left.text = "仅限变异"
    elif _has_gold_skill():
        var effect := _gold_help()
        var detail := "Y 自己拾取，U 给队友。" if shot.gold.skill=="aid" else "K 可更改目标数和配装。"
        hint.text = "F  "+effect+"    ·    "+detail
    elif current_id=="D015" and shot.bio:
        hint.text = ("近爆对照 342" if shot.classic else "近爆强档约 1300，加成条件未明")+"   ·   K 切换规则档"
    elif current_id=="D011":
        hint.text = "第一响后跳向旁边。第二响按新的爆点判距。"
    elif current_id=="D019":
        hint.text = "松手后约 3.2 秒结算。投出前按住可等待。"
    elif current_id=="C035" and shot.challenge:
        hint.text = "R 组合或拆分    ·    满能后右键使用三次烈风    ·    击杀加速蓄能"
    elif current_id=="A097" and shot.can_use:
        hint.text = "右键刺刀或满能觉醒    ·    左键射出    ·    F 也可演示觉醒"
    elif current_id=="D009":
        hint.text = ("2016 档无快投和眩晕。" if shot.classic else "右键快投并提前爆炸。")+"    "+tip
    else:
        hint.text = "%s    /    %s    ·    %s" % [w.primary,w.altName,tip]
    hint.tooltip_text = hint.text+"    "+w.description
    fire_keys.left.tooltip_text = hint.tooltip_text

func _paint_actions() -> void:
    var dead := _downed()
    var golden := _has_gold_skill()
    precharge.disabled = dead or not shot.can_use
    fire_keys.left.disabled = dead or _forbidden()
    fire_keys.right.disabled = dead or shot.w.secondary=="none" or (shot.w.secondary=="quickThrow" and shot.classic)
    if current_id=="A097":
        fire_keys.right.text = "右键  "+("启动觉醒" if shot.can_use and shot.energy>=100.0 and not shot.awake else "刺刀")
    fire_keys.r.disabled = dead or (shot.melee and current_id!="C035") or shot.thrown or shot.timing.load=="pool"
    fire_keys.f.disabled = dead or not (golden or (shot.can_use and shot.w.fSkill))
    fire_keys.q.disabled = dead
    if golden:
        fire_keys.f.disabled = dead or shot.gold.cooldown>0 or not shot.loading.is_empty() or shot.clock+0.0000001<shot.ready_at
        cooldown.text = "冷却 %.1f 秒" % shot.gold.cooldown if shot.gold.cooldown>0 else "—" if dead else "F 已就绪"
        if shot.gold.skill=="quake":
            board.show_skill("quake",0.0 if dead else (shot.effects.get("击退",0.0)-shot.clock)/0.5)
        else:
            board.show_skill(shot.gold.skill,shot.gold.active/shot.gold.effect.duration)
    else:
        board.show_skill("",0.0)
    subject.modulate = Color("6c7786") if dead else Color.WHITE
    if not shot.challenge:
        if not shot.enemy:
            party.text = "K  配装与挑战示例     /     %d 个目标" % shot.targets
        return
    var g := shot.gold
    var can_pick := g!=null and not dead and g.pack>0
    challenge_keys.y.disabled = not can_pick or shot.vital>=book.data.gold.maxHP
    challenge_keys.u.disabled = not can_pick or g.ally_hp>=book.data.gold.maxHP
    challenge_keys.x.disabled = g==null
    challenge_keys.x.text = "X  阵亡" if not dead else "X  复活 ×%d" % g.revives if g.revives else "X  重新开始"
    if g:
        var extra := "药包 %.1f 秒" % g.pack if g.pack>0 else "套装 %d 件" % g.pieces
        party.text = "自身 %d    队友 %d    复活 %d 次    %s" % [shot.vital,g.ally_hp,g.revives,extra]

func _state_note() -> String:
    if _downed():
        return "已阵亡"
    if _forbidden():
        return "模式受限"
    if shot.disarmed:
        return "封锁 %.1f" % maxf(0,shot.disable_until-shot.clock)
    if shot.loading:
        return "装填中"
    if shot.thrown and shot.ammo==0:
        for action in shot.events:
            if action.kind=="throw" or action.kind=="second":
                return ("起爆 " if action.kind=="throw" else "第二响 ")+("%.2f" % maxf(0,action.at-shot.clock))
        return "已投出"
    if shot.clock<shot.ready_at:
        return "切换中"
    if shot.slow_until > shot.clock:
        return "减速 %.1f" % (shot.slow_until-shot.clock)
    if _has_gold_skill() and shot.gold.active>0:
        return "%s %.1f" % [ABILITIES[shot.gold.skill],shot.gold.active]
    if _has_gold_skill() and shot.gold.skill=="quake" and shot.effects.has("击退"):
        return "命中震击"
    if shot.buff:
        return "强化 %.1f" % (shot.bonus_until-shot.clock)
    if shot.awake:
        return "觉醒 %d" % shot.awake
    if shot.gale_left:
        return "烈风 %d" % shot.gale_left
    if shot.rage:
        return "暴怒 %d" % shot.rage
    if shot.charge_start>=0:
        return "蓄力 %d%%" % roundi(shot.charge*100)
    if shot.spool>0.001:
        return "预热 %d%%" % roundi(shot.spool*100)
    if shot.zoom:
        return "瞄准 %d" % shot.zoom
    if shot.combined:
        return "组合"
    if shot.burst_mode:
        return "三连发"
    if shot.ice:
        return "冰霜箭"
    if shot.extra>0:
        return "榴弹 %d" % shot.extra
    return "就绪"

func _enemy_note() -> String:
    if not shot.enemy:
        if _downed():
            return "按 X 复活" if shot.gold.revives else "按 X 重新开始"
        if _has_gold_skill() and shot.gold.active>0:
            var fx := shot.gold.effect
            match shot.gold.skill:
                "aid": return "移速 ×%s" % fx.speed
                "jump": return "跳跃 ×%s" % fx.jump
                "roar": return "伤害 ×%s" % fx.damage
        if shot.effects:
            return "、".join(shot.effects.keys())
        return "基础靶"
    var v := shot.enemy
    if v.id=="V008":
        var shell := "  外壳" if v.shell else ""
        if v.ray_at>0:
            return ("%s  补充 %.1f 秒" % ["射线" if v.weapon=="beam" else "近战",maxf(0,v.ray_at-v.time)])+shell
        return ("死亡射线" if v.weapon=="beam" else "近战")+shell
    if v.transfer:
        return "传送中"
    if v.can_rest and not v.shield:
        return "恢复 %.1f 秒" % maxf(0,v.rest_at-v.time)
    if v.shield:
        var regen := "  恢复 %.1f 秒" % maxf(0,v.rest_at-v.time) if v.can_rest else ""
        return ("盾 %.0f%%" % v.energy)+regen
    if v.id=="V005" and v.energy<100:
        return "回充 %.0f%%" % v.energy
    if v.active_now:
        return "%s %.1f" % [v.actor.caption,maxf(0,v.active-v.time)]
    if v.shell:
        return "外壳"
    if v.ready>v.time:
        return "冷却 %.1f" % (v.ready-v.time)
    return "终极时刻" if v.late else "戒备"

func _badge_text() -> String:
    var v := shot.enemy
    if not v:
        return "黄金 %d / 4" % shot.gold.pieces if shot.gold and shot.gold.pieces else ZONE[shot.part]
    if v.id=="V008":
        return "射线 %d / %d" % [v.ray_ammo,v.estimates.beamCapacity]
    var fraction := shot.enemy_factor(false,shot.charge)
    if fraction < 1:
        return "减伤 %.1f%%" % ((1.0-fraction)*100.0)
    if v.shield and shot.part==2 and not v.crouched and shot.facing=="front" and not shot.behind and not shot.thrown:
        return "腿部外露"
    if v.shield:
        return "未格挡"
    if v.shell:
        return "免击退"
    if v.id=="V006":
        return "队友 %d" % v.ally.hp
    if shot.slow_until>shot.clock:
        return "移速 ×%s" % shot.speed
    return ZONE[shot.part] if not shot.thrown else "范围"


func _paint(force: bool = false) -> void:
    if not shot or not accessible:
        return
    var hp_ratio := clampf(float(shot.hp)/maxi(1,shot.target_max),0,1)
    if force or _last_serial!=shot.serial:
        _last_serial = shot.serial
        var radius := 8 if shot.part==1 else 16
        dots.update_dots(shot.markers,radius,hp_ratio)
        board.update_dots(shot.markers,radius,hp_ratio)
        board.visible = not shot.enemy
        ammo_display.text = "近战    "+("组合" if shot.combined else "双手分离" if shot.id=="C035" else "手持") if shot.melee else "弹量  %d / %d" % [shot.ammo,shot.reserve]
        if shot.independent_hands:
            ammo_display.text = "左 %d     右 %d     备弹 %d" % [shot.arms[0],shot.arms[1],shot.reserve]
        if shot.thrown:
            ammo_display.text = "可投掷  %d" % shot.ammo
        _fit_band(ammo_band,ammo_display)
        readouts.total.text = str(shot.stats.damage)
        readouts.hits.text = "%d / %d" % ([shot.stats.shots,shot.stats.skills] if _has_gold_skill() else [shot.stats.hits,shot.stats.shots])
        enemy_title.text = shot.enemy.id+"    "+shot.enemy.actor.term if shot.enemy else "基础靶    /    %d 个目标" % shot.targets
        fire_keys.r.text = "R  拆分" if shot.combined else "R  组合" if shot.id=="C035" else "R  换弹"
        fire_keys.e.disabled = not shot.enemy or shot.enemy.id!="V007" or not shot.enemy.late
        if shot.enemy and shot.enemy.id=="V008":
            fire_keys.g.text = "G  切回近战" if shot.enemy.weapon=="beam" else "G  切换射线"
        elif shot.enemy and shot.enemy.id=="V005":
            fire_keys.g.text = "G  收盾" if shot.enemy.shield else "G  开盾"
        else:
            fire_keys.g.text = "G  对手技能"
    _paint_actions()
    # Teleport healing and stationary recovery produce no weapon event.
    hp_meter.size.x = 360.0*hp_ratio
    badge.text = _badge_text()
    enemy_display.text = "生命  %d / %d    %s" % [shot.hp,shot.target_max,_enemy_note()]
    if shot.enemy and shot.enemy.id=="V005":
        fire_keys.g.text = "G  收盾" if shot.enemy.shield else "G  开盾"
    var energy_ratio := shot.energy/100.0 if shot.can_use else (1.0 if shot.melee else float(shot.ammo)/maxi(1,shot.max_ammo))
    if shot.gale_left:
        energy_ratio=float(shot.gale_left)/shot.features.galeUses
    if shot.loading:
        energy_ratio = 1.0-(shot.loading.until-shot.clock)/maxf(0.01,shot.loading.until-shot.loading.at)
    charge_meter.size.x = 610.0*clampf(energy_ratio,0.0,1.0)
    readouts.energy.text = book.data.gold.skills[shot.gold.skill].label if _has_gold_skill() else "%.1f%%" % shot.energy if shot.can_use else "—"
    readouts.time.text = "%.2f 秒" % maxf(0,shot.loading.until-shot.clock) if shot.loading else "—"
    readouts.spread.text = "%.2f" % shot.aim.scatter if not shot.melee and not shot.thrown else "—"
    readouts.effect.text = _state_note()
    time_head.text = ("已暂停    " if paused else "")+"%05.2f 秒" % shot.clock
    var index: int = [0,4,2,3,1,5][normal_view.selected]
    subject.draw_pose(index,force)
    opponent.draw_pose(0,force)
    var frame_text := "%s    /    %03d" % [actor.record.clips[actor.selected].title,actor.frame_number()]
    if fx_title.text != frame_text:
        fx_title.text = frame_text
        _fit_band(motion_band,fx_title)
        motion_band.position.x = 876-motion_band.size.x

func _process(delta: float) -> void:
    if not accessible or paused or not shot or loadout.visible:
        return
    driver.advance(minf(delta,0.15)*user_speed)
    _paint()

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT and accessible:
        _release_all()

func _exit_tree() -> void:
    driver.detach()

func _input(e: InputEvent) -> void:
    if not accessible or not shot or loadout.visible:
        return
    if e is InputEventMouseButton:
        var key := "left" if e.button_index == MOUSE_BUTTON_LEFT else "right" if e.button_index == MOUSE_BUTTON_RIGHT else ""
        if not key.is_empty() and not e.pressed and pressed_state.has(key):
            _release(key)
        if not e.pressed:
            return
        var local: Vector2 = get_global_transform_with_canvas().affine_inverse()*e.position
        var in_main := subject.get_rect().has_point(local) and not normal_view.get_rect().has_point(local)
        var in_target := opponent.get_rect().has_point(local)
        if not in_main and not in_target:
            return
        entry.release_focus()
        if not key.is_empty() and in_main:
            _press(key)
            get_viewport().set_input_as_handled()
        elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
            var frame := subject if in_main else opponent
            frame.zoom = clampf(frame.zoom*(1.14 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.14),0.5,3.8)
            _paint(true)
            get_viewport().set_input_as_handled()
        elif e.double_click and e.button_index==MOUSE_BUTTON_MIDDLE:
            subject.reset_camera()
            opponent.reset_camera()
            _paint(true)
    if e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_MIDDLE):
        var local: Vector2 = get_global_transform_with_canvas().affine_inverse()*e.position
        var frame := subject if subject.get_rect().has_point(local) else opponent
        if frame.get_rect().has_point(local):
            frame.yaw -= e.relative.x*0.008
            frame.pitch += e.relative.y*0.008
            _paint(true)
            get_viewport().set_input_as_handled()

func _unhandled_key_input(e: InputEvent) -> void:
    if not (e is InputEventKey and e.pressed and not e.echo) or not accessible or entry.has_focus():
        return
    if loadout.visible:
        if e.keycode in [KEY_ESCAPE,KEY_K]:
            loadout.hide()
        get_viewport().set_input_as_handled()
        return
    match e.keycode:
        KEY_K: _open_loadout()
        KEY_X: _key_button("x")
        KEY_Y: _key_button("y")
        KEY_U: _key_button("u")
        KEY_SPACE: _pause()
        KEY_R: _key_button("r")
        KEY_Q: _key_button("q")
        KEY_F: _key_button("f")
        KEY_T: _key_button("t")
        KEY_G: _key_button("g")
        KEY_E: _key_button("e")
        KEY_V: _key_button("v")
        KEY_P: _prime()
        KEY_C:
            normal_view.select(0 if normal_view.selected==1 else 1)
            _camera_changed(normal_view.selected)
        KEY_HOME:
            _restart()
        _:
            return
    get_viewport().set_input_as_handled()
