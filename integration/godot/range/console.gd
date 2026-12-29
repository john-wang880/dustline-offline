## The drawer pauses time. Weapon and foe selections start a fresh round,
## while distance, rendering and movement controls leave the counters alone.
extends Control

const Hud = preload("hud.gd")
const EDGE := Hud.EDGE
const DIM := Hud.DIM
const MINT := Hud.MINT
const PRACTICE := [
    ["A002","格挡与部位","按 G 开盾，比较胸部和腿部。",1],
    ["A057","霰弹散布","左键开火，观察每粒弹丸的落点。",2],
    ["A031","持续火力","右键预热，再按住左键连续开火。",1],
    ["A117","开镜蓄力","右键开镜，蓄力环满后左键开火。",2],
    ["A113","副攻击","靠近后右键刺刀，按 P 再按 F。",0],
    ["C035","双镰组合","按 R 组合，左键轻击、右键重击。",0],
    ["D004","投掷与补充","按住左键再松开，引爆后按 R。",1]
]
var page
var picker := OptionButton.new()
var search := LineEdit.new()
var items := ItemList.new()
var ids := PackedStringArray()
var filters: Array[Button] = []
var options := {}
var distances: Array[Button] = []
var category := 0
var face: Font
var base: StyleBoxFlat
var close_button: Button
var lessons := {}

func _field(tint: Color,border: Color) -> StyleBoxFlat:
    var fill := Hud.box(tint,border)
    fill.content_margin_left=10
    fill.content_margin_right=8
    fill.content_margin_top=4
    fill.content_margin_bottom=4
    return fill

func setup(screen) -> void:
    page=screen
    face=page.font
    size=Vector2(1280,800)
    hide()
    mouse_filter=Control.MOUSE_FILTER_STOP
    base=Hud.box(Color("0e1926f9"),Color("475967"),11)
    base.shadow_size=10
    base.shadow_color=Color("00050988")
    close_button=Hud.button(self,"Tab    收起",Rect2(276,31,115,38),page.settings,true)
    add_child(picker)
    picker.position=Vector2(34,103)
    picker.size=Vector2(185,37)
    picker.add_theme_stylebox_override("normal",_field(Color("1c2b3a"),EDGE))
    picker.add_theme_stylebox_override("hover",_field(Color("233649"),MINT))
    picker.focus_mode=Control.FOCUS_NONE
    for code in page.enemy_ids:
        picker.add_item(code+"   "+page.book.data.mutation.strains[code].term)
    picker.item_selected.connect(_foe)
    _opt("patrol","移动靶",229,103,76)
    _opt("late","终极",314,103,77)
    _opt("serum","血清 +1000",34,148,117)
    _opt("crouch","蹲下护腿",159,148,115)
    _opt("quality","轻量画质",282,148,109)
    for i in 4:
        var txt: String=["近战","4.5 m","10 m","18 m"][i]
        var b:=Hud.button(self,txt,Rect2(34+i*91,220,84,34),_distance.bind(i))
        b.toggle_mode=true
        distances.append(b)
    for i in 5:
        var label: String=["全部","主武","副武","近战","投掷"][i]
        var b:=Hud.button(self,label,Rect2(34+i*73,304,65,33),_filter.bind(i))
        b.toggle_mode=true
        filters.append(b)
    search.placeholder_text="搜索编号或名称"
    search.clear_button_enabled=true
    search.position=Vector2(34,347)
    search.size=Vector2(357,39)
    search.add_theme_stylebox_override("normal",_field(Color("0b131e"),EDGE))
    search.add_theme_stylebox_override("focus",Hud.box(Color.TRANSPARENT,MINT))
    search.text_changed.connect(func(_text): _refresh())
    search.text_submitted.connect(func(_text):
        for i in ids.size():
            if page.allowed(ids[i]):
                _choose(i)
                page.settings()
                break
    )
    add_child(search)
    items.position=Vector2(34,396)
    items.size=Vector2(357,248)
    items.max_columns=1
    items.allow_reselect=true
    items.focus_mode=Control.FOCUS_NONE
    items.add_theme_stylebox_override("panel",_field(Color("0c1620"),Color("233649")))
    items.add_theme_stylebox_override("selected",Hud.box(Color("19403c"),Color("338e7c"),4))
    items.add_theme_stylebox_override("hovered",Hud.box(Color("1c3043"),EDGE,4))
    items.add_theme_color_override("font_selected_color",MINT)
    items.add_theme_constant_override("v_separation",4)
    items.add_theme_constant_override("line_separation",6)
    items.item_selected.connect(_choose)
    items.item_activated.connect(func(_id): page.settings())
    add_child(items)
    Hud.button(self,"Home   重开本轮",Rect2(34,721,167,43),page.command.bind("reset"))
    Hud.button(self,"进入训练",Rect2(211,721,180,43),_resume,true)
    for i in PRACTICE.size():
        var example: Array=PRACTICE[i]
        var code: String=example[0]
        var title: String=code+"    "+example[1]
        var option:=Hud.button(self,title,Rect2(963,74+i*43,280,36),_example.bind(example))
        option.toggle_mode=true
        option.disabled=code not in page.weapon_ids or "V005" not in page.enemy_ids
        option.tooltip_text="此包不含 "+code if option.disabled else example[2]
        lessons[code]=option
    _opt("strong","增强",963,510,135)
    _opt("classic","2016",1108,510,135)
    _opt("challenge","挑战武器  /  变异训练靶",963,566,280)
    options.challenge.tooltip_text="仅切换武器规则，保留当前变异靶。"

func _spin_hint() -> String:
    var row: Dictionary=page.book.data.weapons.get("A031",{})
    var brace: bool=not page.classic and row.get("features",{}).get("brace",false) and "braced" in page.shot
    return "按住左键连射，右键架枪或收起。" if brace else PRACTICE[2][2]

func _example(row: Array) -> void:
    page.patrol=false
    page.crouched=false
    page.late=false
    page.challenge_weapons=false
    if not page.equip(row[0],"V005"):
        return
    page.relocate(row[3])
    page.exercise=row[1]
    page.instruction=_spin_hint() if row[0]=="A031" else row[2]
    _filter(0)

func _resume() -> void:
    page.resume_capture=true
    page.settings()

func _opt(key: String, label: String, x: int, y: int, width: int) -> void:
    var value := Hud.button(self,label,Rect2(x,y,width,36),_option.bind(key))
    value.toggle_mode=true
    options[key]=value

func _option(key: String) -> void:
    if key=="strong" or key=="classic":
        if page.classic!=(key=="classic"):
            page.toggle("classic",key=="classic")
        else:
            sync()
    else:
        page.toggle(key,options[key].button_pressed)
    if key in ["strong","classic","challenge"]:
        _refresh()

func _distance(i: int) -> void:
    page.relocate(i)
    sync()

func _foe(i: int) -> void:
    page.select_foe(page.enemy_ids[i])

func _choose(i: int) -> void:
    if i>=0 and i<ids.size():
        page.select_weapon(ids[i])
        search.release_focus()
        sync()

func _filter(i: int) -> void:
    category=i
    search.clear()
    _refresh()

func _refresh() -> void:
    ids.clear()
    items.clear()
    var term := search.text.to_lower().strip_edges()
    for i in filters.size():
        filters[i].set_pressed_no_signal(i==category)
    for code in page.weapon_ids:
        if category and code[0]!="ABCD"[category-1]:
            continue
        var row: Dictionary=page.book.data.weapons[code]
        var title: String=code+"    "+row.name
        if term and not (title+"  "+row.group).to_lower().contains(term):
            continue
        var i := items.add_item(title)
        var available: bool=page.allowed(code)
        items.set_item_disabled(i,not available)
        var detail: String=row.group+"   /   "+row.primary+"   /   "+row.altName
        if code=="A031":detail=_spin_hint()
        items.set_item_tooltip(i,detail if available else "挑战不可用")
        ids.append(code)
    sync()

func sync() -> void:
    if not page.enabled:
        return
    picker.select(page.enemy_ids.find(page.target))
    options.patrol.set_pressed_no_signal(page.patrol)
    options.crouch.disabled=page.target!="V005"
    options.crouch.set_pressed_no_signal(page.crouched and not options.crouch.disabled)
    options.serum.disabled=not page.shot.enemy.actor.gearBonus
    options.serum.set_pressed_no_signal(page.serum and not options.serum.disabled)
    options.late.disabled=page.target=="V008"
    options.late.set_pressed_no_signal(page.shot.enemy.late)
    options.quality.set_pressed_no_signal(page.lightweight)
    options.strong.set_pressed_no_signal(not page.classic)
    options.classic.set_pressed_no_signal(page.classic)
    options.challenge.set_pressed_no_signal(page.challenge_weapons)
    options.challenge.disabled=page.weapon in ["D002","D004"]
    if not lessons.A031.disabled:
        lessons.A031.tooltip_text=_spin_hint()
    for i in distances.size():
        var chosen: bool=absf(page.foot.z-page.DISTANCES[i])<0.02 and absf(page.foot.x)<0.02
        distances[i].set_pressed_no_signal(chosen)
        distances[i].disabled=page.shot.deployed
    var now:=ids.find(page.weapon)
    if now>=0:
        items.select(now)
        items.ensure_current_is_visible()
    for code in lessons:
        lessons[code].set_pressed_no_signal(page.weapon==code and not page.exercise.is_empty())
    queue_redraw()

func open() -> void:
    show()
    category=0
    search.clear()
    _refresh()

func close() -> void:
    search.release_focus()
    hide()

func _draw() -> void:
    draw_rect(Rect2(0,0,1280,800),Color("0109125e"))
    draw_style_box(base,Rect2(16,15,393,770))
    draw_string(face,Vector2(34,58),"训练配置",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Hud.WHITE)
    draw_string(face,Vector2(34,93),"变异目标",HORIZONTAL_ALIGNMENT_LEFT,-1,14,DIM)
    draw_string(face,Vector2(34,210),"站位    /    切换距离保留弹量和伤害",HORIZONTAL_ALIGNMENT_LEFT,-1,14,DIM)
    draw_rect(Rect2(34,267,357,1),EDGE)
    draw_string(face,Vector2(34,292),"武器    %d / %d" % [ids.size(),page.weapon_ids.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,15,MINT)
    draw_string(face,Vector2(34,292),"切换装备或目标会重开本轮",HORIZONTAL_ALIGNMENT_RIGHT,357,13,DIM)
    draw_string(face,Vector2(34,675),"P  预充   /   F  技能   /   Shift + T  重击",HORIZONTAL_ALIGNMENT_LEFT,-1,14,DIM)
    draw_string(face,Vector2(34,701),"选择母体后按 E 进化。按 Z 重新对准。",HORIZONTAL_ALIGNMENT_LEFT,-1,14,DIM)
    draw_style_box(base,Rect2(944,15,318,422))
    draw_string(face,Vector2(963,54),"快速练习",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Hud.WHITE)
    draw_string(face,Vector2(963,54),"重开本轮",HORIZONTAL_ALIGNMENT_RIGHT,280,13,Hud.AMBER)
    var tip: String=page.instruction if page.instruction else "选择一个示例，再点「进入训练」。"
    draw_rect(Rect2(963,380,280,1),EDGE)
    draw_string(face,Vector2(963,412),tip,HORIZONTAL_ALIGNMENT_LEFT,280,14,MINT)
    draw_style_box(base,Rect2(944,451,318,255))
    draw_string(face,Vector2(963,490),"武器规则",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Hud.WHITE)
    draw_string(face,Vector2(963,488),"切换重开本轮",HORIZONTAL_ALIGNMENT_RIGHT,280,13,Hud.AMBER)
    var preset: String="2016" if page.classic else "增强"
    var mark: String="挑战武器  /  变异靶" if page.challenge_weapons else "变异武器  /  变异靶"
    draw_string(face,Vector2(963,633),preset+"    ·    "+mark,HORIZONTAL_ALIGNMENT_LEFT,280,15,MINT)
    var note: String="挑战下不能使用 "+page.weapon if options.challenge.disabled else "挑战仅切换武器，目标仍用变异规则。"
    draw_string(face,Vector2(963,661),note,HORIZONTAL_ALIGNMENT_LEFT,280,14,DIM)
    var second: String="右键收起支架后可切换站位。" if page.shot.deployed else "选择快速练习会回到变异模式。"
    draw_string(face,Vector2(963,686),second,HORIZONTAL_ALIGNMENT_LEFT,280,14,DIM)
