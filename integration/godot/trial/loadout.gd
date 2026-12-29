## A paused, editable loadout. Only Apply replaces the current trial.
extends Control

signal applied(code: String, mode: String, choices: Dictionary)

const Gold = preload("../logic/gold_set.gd")
const SHEET := Rect2(214,91,852,618)
const LABELS := ["主武器", "副武器", "近战", "投掷"]
const EXAMPLES := {"aid":"A127", "jump":"A056", "quake":"A057", "roar":"A031"}
const INK := Color("edf4f9")
const SOFT := Color("a1b8ca")
const LINE := Color("314457")
const GOLD := Color("ffc883")
const GREEN := Color("7de8d1")

var data: Dictionary
var available: PackedStringArray
var draft: Dictionary
var held := ""
var mode := ""
var preview: Gold
var tier_buttons := {}
var slot_pickers := {}
var period_buttons := {}
var examples := {}
var labels := {}
var target_count: OptionButton
var full_button: Button
var single_button: Button
var apply_button: Button
var close_button: Button
var ticks: Array[ColorRect] = []

static func defaults() -> Dictionary:
    return {"profile":"strong","slots":{},"temporary":[],"targets":1}

static func complete(settings: Dictionary, book: Dictionary, code: String) -> void:
    settings.slots = {code[0]:code}
    settings.temporary.clear()
    for item in book.defaults:
        if item[0] != code[0]:
            settings.slots[item[0]] = item

# The equipped weapon always owns its slot, even when it does not count.
static func parameters(settings: Dictionary, code: String) -> Dictionary:
    var ids := [code]
    for slot in settings.slots:
        if slot != code[0] and settings.slots[slot]:
            ids.append(settings.slots[slot])
    var temporary := []
    for key in settings.temporary:
        if key in ids:
            temporary.append(key)
    return {"goldIds":ids,"goldProfile":settings.profile,"temporary":temporary,"targets":settings.targets}

func _ready() -> void:
    size = Vector2(1280,800)
    mouse_filter = Control.MOUSE_FILTER_STOP
    hide()
    _text("name","黄金配装",28,15,174,44,24,INK)
    _text("item","",206,20,465,36,16,GREEN)
    close_button = _button("Esc    返回",707,19,117,36,hide)
    _text("profile","规则档",28,92,62,34,15,SOFT)
    for i in 2:
        var value: String = ["strong","2016"][i]
        var b := _button(["增强档","2016 档"][i],92+i*94,90,87,38,_tier.bind(value))
        b.toggle_mode = true
        tier_buttons[value] = b
    _text("count","目标数",310,92,68,34,15,SOFT)
    target_count = _select(373,90,78)
    target_count.item_selected.connect(func(i: int): draft.targets=i+1)
    _text("slots","栏位",28,144,78,28,14,SOFT)
    _text("equipment","装备",115,144,140,28,14,SOFT)
    _text("period","切换期限",349,144,108,28,14,SOFT)
    for n in 4:
        var slot := "ABCD"[n]
        var y := 180+n*53
        _text(slot,LABELS[n],28,y,84,39,15,INK)
        _text("held_"+slot,"",111,y,225,39,15,GOLD)
        var pick := _select(112,y,224)
        pick.item_selected.connect(_choose.bind(slot))
        pick.get_popup().max_size = Vector2i(0,365)
        slot_pickers[slot] = pick
        var period := _button("",346,y,105,39,_temporary.bind(slot))
        period.toggle_mode = true
        period_buttons[slot] = period
    full_button = _button("补齐其他栏",28,404,202,37,_fill.bind(true))
    single_button = _button("只用当前武器",240,404,211,37,_fill.bind(false))
    _text("profile_hint","",28,448,427,32,14,SOFT)

    _text("pieces","",503,98,300,36,19,GOLD)
    for n in 4:
        var bar := ColorRect.new()
        bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _place(bar,503+76*n,142,69,4)
        ticks.append(bar)
    for i in 4:
        var key: String = ["ammo","keep","xp","lives"][i]
        var y := 158+i*34
        _text(key+"_name",["弹药增量","阵亡判定","经验加成","免费复活"][i],503,y,113,32,15,SOFT)
        _text(key,"",608,y,192,32,16,INK).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _text("ability","",503,311,300,36,19,GREEN)
    _text("effect","",503,352,300,30,15,INK)
    _text("duration","",503,382,300,29,15,INK)
    _text("condition","",503,422,300,36,14,SOFT)

    _text("presets","切到挑战示例",28,493,145,38,16,GOLD)
    for n in 4:
        var skill: String = EXAMPLES.keys()[n]
        examples[skill] = _button("",176+n*164,493,154,38,_example.bind(skill))
    _text("reminder","应用后重新开始试算。限期装备不计入套装。",28,558,514,39,14,SOFT)
    apply_button = _button("应用配装",630,555,194,43,_apply)
    for state in ["normal","hover","pressed","focus"]:
        apply_button.add_theme_stylebox_override(state,_box(GREEN if state!="pressed" else Color("51b49e"),GREEN,6))
    for state in ["font_color","font_hover_color","font_pressed_color"]:
        apply_button.add_theme_color_override(state,Color("082625"))

func _box(tint: Color, edge: Color, corner: int) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = tint
    box.border_color = edge
    box.set_border_width_all(1)
    box.set_corner_radius_all(corner)
    return box

func _draw() -> void:
    draw_rect(Rect2(Vector2.ZERO,size),Color("030a12cf"))
    var background := _box(Color("131f2e"),Color("456077"),13)
    background.shadow_color = Color("03070c8f")
    background.shadow_size = 15
    draw_style_box(background,SHEET)
    var origin := SHEET.position
    draw_rect(Rect2(origin+Vector2(1,71),Vector2(850,1)),LINE)
    draw_style_box(_box(Color("0e1825"),LINE,9),Rect2(origin+Vector2(480,90),Vector2(344,382)))
    draw_rect(Rect2(origin+Vector2(503,304),Vector2(297,1)),LINE)
    draw_rect(Rect2(origin+Vector2(28,545),Vector2(796,1)),LINE)

func _place(node: Control, x: int, y: int, w: int, h: int) -> void:
    add_child(node)
    node.position = SHEET.position+Vector2(x,y)
    node.size = Vector2(w,h)

func _text(key: String, content: String, x: int, y: int, w: int, h: int, px: int, tint: Color) -> Label:
    var label := Label.new()
    label.text = content
    label.clip_text = true
    label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_size_override("font_size",px)
    label.add_theme_color_override("font_color",tint)
    labels[key] = label
    _place(label,x,y,w,h)
    return label

func _button(content: String, x: int, y: int, w: int, h: int, action: Callable) -> Button:
    var button := Button.new()
    button.text = content
    button.pressed.connect(action)
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.add_theme_font_size_override("font_size",15)
    _place(button,x,y,w,h)
    return button

func _select(x: int, y: int, w: int) -> OptionButton:
    var pick := OptionButton.new()
    pick.fit_to_longest_item = false
    pick.clip_text = true
    pick.add_theme_color_override("font_disabled_color",GOLD)
    pick.add_theme_font_size_override("font_size",15)
    _place(pick,x,y,w,39)
    return pick

func open(book: Dictionary, library: PackedStringArray, code: String, game: String, settings: Dictionary) -> void:
    data = book
    available = library
    held = code
    mode = game
    draft = settings.duplicate(true)
    draft.slots[held[0]] = held
    target_count.clear()
    for i in int(data.gold.maxTargets):
        target_count.add_item(str(i+1))
    target_count.select(draft.targets-1)
    for key in examples:
        var button: Button = examples[key]
        var uid: String = EXAMPLES[key]
        button.text = data.gold.skills[key].label
        button.disabled = uid not in available
        button.tooltip_text = "此包不含 "+uid if button.disabled else "挑战模式 · "+uid+" "+data.gold.items[uid].name+" · 四件永久"
    _refresh()
    show()

func _tier(value: String) -> void:
    draft.profile = value
    _refresh()

func _choose(index: int, slot: String) -> void:
    var id: String = slot_pickers[slot].get_item_metadata(index)
    draft.slots[slot] = id
    _refresh()

func _temporary(slot: String) -> void:
    var id: String = draft.slots[slot]
    if id in draft.temporary:
        draft.temporary.erase(id)
    else:
        draft.temporary.append(id)
    _refresh()

func _fill(all: bool) -> void:
    if all:
        for item in data.gold.defaults:
            if not draft.slots.get(item[0]):
                draft.slots[item[0]] = item
    else:
        draft.slots = {held[0]:held}
    draft.temporary = parameters(draft,held).temporary
    _refresh()

func _example(skill: String) -> void:
    var code: String = EXAMPLES[skill]
    if code not in available:
        return
    held = code
    mode = "challenge"
    complete(draft,data.gold,held)
    _refresh()

func _apply() -> void:
    hide()
    applied.emit(held,mode,draft.duplicate(true))

func _refresh() -> void:
    var params := parameters(draft,held)
    var profile: String = draft.profile
    var book: Dictionary = data.gold
    preview = Gold.new(book,params.goldIds,mode,{"profile":profile,"temporary":params.temporary})
    var stats := preview.snapshot()
    var bonus := preview.stock(held)
    labels.item.text = "%s   %s    /    %s" % [held,book.items[held].name,data.modes[mode]]
    var rule := "增强档含后续记录。" if profile=="strong" else "2016 档按当年套装规则。"
    labels.reminder.text = rule+"限期装备不计入。应用后重新开始试算。"
    for key in tier_buttons:
        tier_buttons[key].set_pressed_no_signal(profile==key)
    for slot in slot_pickers:
        var pick: OptionButton = slot_pickers[slot]
        var period: Button = period_buttons[slot]
        var id: String = draft.slots.get(slot,"")
        var current := id == held
        pick.clear()
        pick.visible = not current
        labels["held_"+slot].visible = current
        if current:
            labels["held_"+slot].text = id+"   "+book.items[id].name+"    ·    手持"
        pick.tooltip_text = "选择数值搭配，不更换手持模型"
        if not current:
            pick.add_item("空栏")
            pick.set_item_metadata(0,"")
            for code in book.items:
                if code[0] != slot:
                    continue
                if code!=id and not book.items[code].gold and code not in book.profiles[profile].added:
                    continue
                pick.add_item(code+"   "+book.items[code].name)
                pick.set_item_metadata(pick.item_count-1,code)
                if code == id:
                    pick.select(pick.item_count-1)
        var eligible: bool = id!="" and (book.items[id].gold or id in book.profiles[profile].added)
        period.disabled = not eligible
        period.set_pressed_no_signal(eligible and id not in draft.temporary)
        period.text = "空栏" if not id else "不计入" if not eligible else "永久" if period.button_pressed else "限期"
        period.tooltip_text = "点击切换永久或限期" if eligible else "只有永久黄金装备计入套装"
    for i in ticks.size():
        ticks[i].color = GOLD if i<stats.pieces else LINE
    labels.pieces.text = "黄金套装    %d / 4 件生效" % stats.pieces
    labels.ammo.text = "弹池 +%d 发" % bonus.extraPool if bonus.extraPool else "备弹 +%d 发" % bonus.extraReserve
    labels.keep.text = "保留武器" if bonus.noDrop else "武器掉落"
    labels.xp.text = "+%d%%" % stats.xpBonus
    labels.lives.text = "%d 次" % stats.revives if mode=="challenge" else "仅限挑战"
    labels.profile_hint.text = "增强档从两件起增加备弹。" if profile=="strong" else "2016 档从三件起增加一匣。"
    if held == "A127":
        var t: Dictionary = data.weapons[held].timing
        labels.profile_hint.text = "装填 %.3f 秒    /    切换 %.3f 秒" % ([2.44,0.75] if profile=="2016" else [t.reload,t.swap])
    elif held == "D009":
        labels.profile_hint.text = "黄金高爆附带眩晕试算。" if profile=="strong" else "当年黄金高爆不附加眩晕。"
    var valid: bool = stats.skill!="" and held in preview.counted and held.begins_with("A")
    if not valid:
        labels.ability.text = "未启用黄金技能"
        labels.effect.text = "请手持带技能的永久黄金主武器。"
        labels.duration.text = "可用下方示例切到挑战模式。"
        labels.condition.text = "搭配装备只参与数值试算。"
        return
    labels.ability.text = "%s    %d 级" % [stats.label,stats.level]
    var effect := preview.effect
    match stats.skill:
        "aid": labels.effect.text = "治疗 +%d    药包保留 %s 秒" % [effect.heal,effect.lifetime]
        "jump": labels.effect.text = "跳跃倍率 ×%s" % effect.jump
        "quake": labels.effect.text = "单体伤害 %d    击退 %s 单位" % [effect.hit,effect.knockback]
        "roar": labels.effect.text = "伤害 ×%s    移速 ×%s" % [effect.damage,effect.speed]
    var duration := "持续 %s 秒" % effect.duration if effect.duration else "瞬发"
    labels.duration.text = duration+"    冷却 %s 秒" % effect.cooldown
    labels.condition.text = "挑战模式按 F 施放，技能数值为试算。" if mode=="challenge" else "当前模式仅计算套装加成，挑战可用 F。"
