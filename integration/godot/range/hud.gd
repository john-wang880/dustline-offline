## Fixed logical size follows the Live project's 1280×800 canvas.
extends Control

const WHITE := Color("f0f6fa")
const DIM := Color("acbfce")
const MINT := Color("79f4d1")
const AMBER := Color("ffca7a")
const CORAL := Color("ff936f")
const EDGE := Color("3c5365")
const INK := Color("0d1825f4")
const CENTRE := Vector2(640,400)
var page
var actions := {}
var folded := false
var face: Font
var panel: StyleBoxFlat
var rim: StyleBoxFlat

static func box(base: Color, trim: Color, corner: int=6) -> StyleBoxFlat:
    var shape := StyleBoxFlat.new()
    shape.bg_color=base
    shape.set_corner_radius_all(corner)
    shape.set_border_width_all(1)
    shape.border_color=trim
    return shape

static func button(parent: Control, label: String, rect: Rect2, callback: Callable, selected: bool=false) -> Button:
    var b := Button.new()
    b.text=label
    b.focus_mode=Control.FOCUS_NONE
    b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    b.add_theme_font_size_override("font_size",14)
    var bg := Color("153934") if selected else Color("1c2b3a")
    var border := Color("348976") if selected else EDGE
    b.add_theme_stylebox_override("normal",box(bg,border))
    b.add_theme_stylebox_override("hover",box(bg.lightened(0.08),MINT))
    b.add_theme_stylebox_override("pressed",box(Color("17443c"),Color("48ba9b")))
    b.add_theme_stylebox_override("hover_pressed",box(Color("22574f"),MINT))
    b.add_theme_stylebox_override("disabled",box(Color("131d27"),Color("243441")))
    b.add_theme_color_override("font_color",MINT if selected else WHITE)
    b.add_theme_color_override("font_hover_color",MINT)
    b.add_theme_color_override("font_pressed_color",MINT)
    b.add_theme_color_override("font_hover_pressed_color",MINT)
    b.add_theme_color_override("font_disabled_color",Color("647889"))
    b.position=rect.position
    b.size=rect.size
    b.pressed.connect(callback)
    parent.add_child(b)
    return b

func setup(screen) -> void:
    page=screen
    size=Vector2(1280,800)
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    face=page.font
    panel=box(INK,Color("516478b2"),8)
    rim=box(Color("102332df"),Color("5a8d96ab"),6)
    actions.menu=button(self,"Tab    训练配置",Rect2(31,69,142,34),page.settings,true)
    actions.fold=button(self,"H    收起",Rect2(182,69,90,34),fold)
    actions.foe=button(self,"G    铁甲盾",Rect2(32,690,112,34),page.command.bind("g"))
    actions.strike=button(self,"T    攻击",Rect2(152,690,85,34),page.command.bind("t"))
    actions.aim=button(self,"Z    对准",Rect2(245,690,85,34),page.command.bind("focus"))
    actions.reset=button(self,"Home    重开",Rect2(1126,68,119,31),page.command.bind("reset"))
    actions.evolve=button(self,"E    进化",Rect2(32,599,112,34),page.command.bind("e"),true)
    actions.evolve.visible=false
    actions.prime=button(self,"P    预充",Rect2(1000,602,90,33),page.command.bind("p"))
    actions.ability=button(self,"F    技能",Rect2(1099,602,149,33),page.command.bind("ability"),true)

func sync() -> void:
    var v=page.shot.enemy
    var active: bool = not folded and not page.panel.visible
    for b in actions.values():
        b.visible=active
    actions.fold.visible=active or (folded and not page.captured and not page.panel.visible)
    actions.fold.text="H    展开" if folded else "H    收起"
    actions.evolve.visible=active and v.id=="V007" and "V008" in page.enemy_ids
    var out:bool=page.shot.clock<page.shot.spawn_at
    actions.evolve.disabled=out
    actions.foe.disabled=out
    actions.strike.disabled=out
    actions.strike.text="T    射线" if v.weapon=="beam" else "T    攻击"
    var title: String = v.actor.caption
    if v.id=="V005":
        title="收盾" if v.shield else "开盾"
    elif v.id=="V008":
        title="切回近战" if v.weapon=="beam" else "切换射线"
    actions.foe.text="G    "+title
    var s=page.shot
    actions.prime.visible=active and s.can_use
    actions.ability.visible=actions.prime.visible
    if actions.ability.visible:
        var ready:bool=s.energy>=100.0
        var active_skill:bool=s.buff or s.awake>0
        var key:="F" if s.w.fSkill else "右键"
        var label:String=s.SKILLS.get(s.id,"技能")
        if s.id=="A121":
            ready=s.rage>0
            label="常规霰弹" if s.rage_mode else "暴怒弹"
        elif s.id=="C035":
            ready=s.gale_count>0
        elif s.awake_alt:
            key="右键 / F"
        actions.prime.disabled=active_skill or (s.rage>=s.values.maxRage if s.id=="A121" else ready)
        actions.ability.disabled=active_skill or not ready or s.disarmed or not s.loading.is_empty() or s.clock<s.ready_at
        actions.ability.text=key+"    "+label

func fold() -> void:
    folded=not folded
    sync()
    queue_redraw()

func interactive_at(point: Vector2) -> bool:
    for b in actions.values():
        if b.visible and b.get_global_rect().has_point(point):
            return true
    return false

func _txt(text: String,x: float,y: float,px: int=15,hue: Color=WHITE,width: float=-1,align: HorizontalAlignment=HORIZONTAL_ALIGNMENT_LEFT) -> void:
    draw_string(face,Vector2(x,y),text,align,width,px,hue)

func _middle(text: String, y: float, px: int, hue: Color) -> void:
    _txt(text,310,y,px,hue,660,HORIZONTAL_ALIGNMENT_CENTER)

func _text_right(text: String, edge: float, y: float, px: int=15, hue: Color=WHITE, w: float=190.0) -> void:
    _txt(text,edge-w,y,px,hue,w,HORIZONTAL_ALIGNMENT_RIGHT)

func _line(a: Vector2,b: Vector2,hue: Color,width: float=2.0) -> void:
    draw_line(a,b,Color("06121ace"),width+2.0,true)
    draw_line(a,b,hue,width,true)

func _vignette(t: float) -> void:
    var radius:=lerpf(435,333,t)
    draw_arc(CENTRE,radius+257,0,TAU,160,Color(Color("04090f"),t*0.96),510,true)
    draw_arc(CENTRE,radius,0,TAU,160,Color(Color("05151e"),t),7,true)
    draw_arc(CENTRE,radius-10,0,TAU,160,Color(Color("94bebb"),t),0.95,true)

func _scope() -> void:
    if page.shot.single_optic:
        # This reflex sight has a 1× view, not a magnified lens.
        draw_arc(CENTRE,122,0,TAU,96,Color(INK,0.56),5.5,true)
        draw_arc(CENTRE,121,0,TAU,96,Color(MINT,0.5),1.1,true)
        for v in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
            _line(CENTRE+v*123,CENTRE+v*111,MINT,1.5)
        draw_arc(CENTRE,15,0,TAU,48,Color("ff875e"),1.5,true)
        draw_circle(CENTRE,2.8,INK)
        draw_circle(CENTRE,1.7,Color("ff8865"))
        if not folded:_txt("1×",597,546,15,MINT,86,HORIZONTAL_ALIGNMENT_CENTER)
        return
    var reach:=lerpf(429.0,327.0,page.motion.scope)
    var color := Color(Color("111416"),0.15+0.85*page.motion.scope)
    for i in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
        draw_line(CENTRE+i*10,CENTRE+i*reach,color,1.35,true)
        draw_line(CENTRE+i*128,CENTRE+i*reach,color,5.2,true)
        for j in range(1,6):
            var p: Vector2 = CENTRE+i*(j*19)
            var d: Vector2 = i.orthogonal()*(5 if j%2 else 8)
            draw_line(p-d,p+d,color,1.5)
    draw_circle(CENTRE,3.2,Color("490d0d"))
    draw_circle(CENTRE,1.8,Color("fe8355"))
    if not folded:
        _txt("瞄准    /    %d 档" % page.shot.zoom,977,612,14,MINT)

func aim_cue() -> Vector2:
    var aim: Dictionary=page.shot.aim
    var ray: Vector3=page.volume.aim(aim.get("lateral",0.0),-float(aim.get("drift",0.0)))
    return page.camera.unproject_position(page.camera.global_position+ray*1.8)

func _reticle() -> void:
    var shot=page.shot
    if page.motion.scope>0.0 and not shot.single_optic:
        _vignette(page.motion.scope)
    if shot.zoom:
        _scope()
    else:
        var width := 7.0 if shot.melee else clampf(4.0+float(shot.aim.scatter)*0.45+shot.kick,6,28)
        for a in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
            _line(CENTRE+a*width,CENTRE+a*(width+9),MINT,2.0)
        draw_circle(CENTRE,2.9,Color("122238"))
        draw_circle(CENTRE,1.6,WHITE)
    if shot.deployed:
        for offset in [-1,1]:
            var start:=CENTRE+Vector2(offset*14,22)
            _line(start,start+Vector2(offset*8,0),AMBER)
            _line(start,start+Vector2(-offset*4,-6),AMBER)
    if not folded and not shot.melee and not shot.thrown and shot.clock-shot.fired_at<0.52:
        var cue:=aim_cue()
        if cue.distance_squared_to(CENTRE)>12.0:
            _line(cue+Vector2(-3,-3),cue,AMBER,1.4)
            _line(cue+Vector2(3,-3),cue,AMBER,1.4)
    if shot.charge>0 or shot.spool>0:
        var value := maxf(shot.charge,shot.spool)
        draw_arc(CENTRE,33,0,TAU,64,Color("061522c4"),4,true)
        draw_arc(CENTRE,33,-PI/2,TAU*value-PI/2,64,MINT if value<0.999 else AMBER,3,true)
    if shot.loading:
        var total: float = shot.loading.until-shot.loading.at
        var wait := maxf(0,shot.loading.until-shot.clock)
        var progress := 1.0-clampf(wait/maxf(total,0.01),0,1)
        draw_style_box(panel,Rect2(559,460,162,47))
        _middle("装填    %.2f 秒" % wait,485,15,WHITE)
        draw_rect(Rect2(576,493,128,3),EDGE)
        draw_rect(Rect2(576,493,128*progress,3),MINT)
    elif shot.independent_hands:
        for hand in 2:
            var progress:float=page.driver.hand_progress(hand)
            if progress<0.0:continue
            var edge:=662.0 if hand else 490.0
            var wait:float=(1.0-progress)*page.driver.hand_spans[hand]
            draw_style_box(rim,Rect2(edge,475,128,43))
            _txt(("右手" if hand else "左手")+"    %.1f 秒" % wait,edge,498,14,WHITE,128,HORIZONTAL_ALIGNMENT_CENTER)
            draw_rect(Rect2(edge+13,506,102,3),EDGE)
            draw_rect(Rect2(edge+13,506,102*progress,3),MINT)

func _feedback() -> void:
    var t: float=page.shot.clock-page.hit_at
    var s=page.shot
    var age: float=s.clock-s.fired_at
    if not folded and s.volley.size()==1 and s.recent_impacts.size()>1 and age<0.48:
        for mark in s.recent_impacts:
            var dt: float=s.clock-mark.at
            if dt>=0.48 or page.camera.is_position_behind(mark.point):continue
            var pixel: Vector2=page.camera.unproject_position(mark.point)
            if pixel.distance_squared_to(CENTRE)<12.0:continue
            var opacity:=0.84*(1.0-smoothstep(0.10,0.48,dt))
            draw_circle(pixel,2.45,Color(INK,opacity))
            draw_circle(pixel,1.55,Color(MINT if mark.part>=0 else CORAL,opacity))
    if not folded and s.volley.size()>1 and age<0.5:
        var fade := 1.0-smoothstep(0.28,0.5,age)
        for pellet in s.volley:
            if page.camera.is_position_behind(pellet.point):
                continue
            var p: Vector2=page.camera.unproject_position(pellet.point)
            draw_circle(p,3.4,Color(INK,fade))
            draw_circle(p,2.0,Color(MINT if pellet.part>=0 else CORAL,fade))
    if t<0.23:
        var glow := CORAL if page.hit_part==1 else WHITE
        for theta in [PI*0.25,PI*0.75,PI*1.25,PI*1.75]:
            var d := Vector2.from_angle(theta)
            _line(CENTRE+d*(13+36*t),CENTRE+d*(23+36*t),glow,2.4)
    if folded or t>0.73 or page.camera.is_position_behind(page.hit_point):
        return
    var pos: Vector2=page.camera.unproject_position(page.hit_point)
    var u := clampf(t/0.73,0,1)
    pos+=Vector2(47+u*18,-33-44*u)
    var dim := 1.0-smoothstep(0.54,1.0,u)
    var tint := CORAL if page.hit_part==1 else AMBER
    var text := str(page.hit_value)
    var descriptor: String = page.LIMBS[page.hit_part] if page.hit_part>=0 else "范围"
    if page.hit_scale<1.0:
        descriptor="格挡"
        tint=MINT
    if page.shot.clock-page.down_at<0.59:
        descriptor="击破"
    if not Rect2(0,95,1170,637).has_point(pos):
        return
    draw_rect(Rect2(pos+Vector2(-10,-29),Vector2(106,39)),Color(INK,dim*0.83))
    _txt(text,pos.x,pos.y,22,Color(tint,dim))
    _text_right(descriptor,pos.x+85,pos.y-1,14,Color(WHITE,dim),40)

func _top() -> void:
    var s=page.shot
    var enemy=s.enemy
    var stats: Dictionary=s.stats
    draw_style_box(panel,Rect2(16,16,270,99))
    for i in 3:
        draw_rect(Rect2(32+7*i,33+3*i,4,20-3*i),MINT)
    _txt("ARCHIVE   /   16",62,50,17)
    _text_right("训练场",270,50,17,MINT)
    draw_style_box(panel,Rect2(447,16,386,75))
    _txt(enemy.id+"    "+enemy.actor.term,464,44,17,AMBER)
    _text_right("%.1f m" % page.volume.range_m,815,44,16,WHITE)
    var down: bool = s.clock<s.spawn_at
    var hp: int = 0 if down else s.hp
    draw_rect(Rect2(465,53,350,4),EDGE)
    draw_rect(Rect2(465,53,350*float(hp)/s.target_max,4),CORAL if hp<s.target_max*0.2 else AMBER)
    _txt("%d / %d" % [hp,s.target_max],464,78,14,DIM)
    var status := "移动靶" if page.patrol else "固定靶"
    if down:
        status="已击破"
    elif s.effects:
        var kind: String = s.effects.keys()[0]
        status="%s    %.1f 秒" % [kind,maxf(0.0,s.effects[kind]-s.clock)]
    elif enemy.id=="V008":
        status=("射线" if enemy.weapon=="beam" else "近战")+"    %d / %d" % [enemy.ray_ammo,enemy.estimates.beamCapacity]
    elif enemy.shield:
        status="盾    %d%%" % roundi(enemy.energy)
    elif enemy.id=="V005" and enemy.energy<99.5:
        status="回充    %d%%" % roundi(enemy.energy)
    elif enemy.active_now:
        status="%s   %.1f 秒" % [enemy.actor.caption,enemy.active-enemy.time]
    elif enemy.ready>enemy.time:
        status="冷却    %.1f 秒" % (enemy.ready-enemy.time)
    elif enemy.shell:
        status="外壳"
    _text_right(status,815,78,14,MINT)
    if enemy.shield or (enemy.id=="V007" and enemy.active_now):
        var sense: Dictionary=s.sight()
        var face_label: String={"front":"正面","side":"侧面","back":"背面"}[s.facing]
        var test: String = face_label+"    /    "
        if s.thrown:
            test+="范围投掷"
        elif sense.part<0:
            test+="未对准"
        elif sense.ratio<1.0:
            test+="%s    减伤 %.1f%%" % [page.LIMBS[sense.part],100.0*(1.0-sense.ratio)]
        elif s.facing=="front" and sense.part==2:
            test+="腿部外露"
        else:
            test+="未格挡"
        draw_style_box(rim,Rect2(532,98,216,33))
        _middle(test,120,14,MINT)
    draw_style_box(panel,Rect2(986,16,278,94))
    _txt("本轮伤害",1003,49,15,DIM)
    _text_right(str(stats.damage),1245,51,24,AMBER)
    _txt("命中  %d    击破  %d" % [stats.hits,stats.kills],1003,89,14,WHITE)
    if s.volley.size()>1:
        draw_style_box(rim,Rect2(1099,117,165,33))
        _txt("弹丸命中    %d / %d" % [s.pellet_hits,s.volley.size()],1099,139,14,MINT,165,HORIZONTAL_ALIGNMENT_CENTER)
    if not page.exercise.is_empty():
        draw_style_box(panel,Rect2(16,123,285,66))
        _txt(page.exercise,32,149,15,AMBER)
        _txt(page.instruction,32,175,14,WHITE,256)

func _skill_card() -> void:
    if not actions.ability.visible:
        return
    var s=page.shot
    var label:String=s.SKILLS.get(s.id,"技能")
    var meter:float=clampf(s.energy*0.01,0.0,1.0)
    var text:="能量   %d%%" % floori(meter*100)
    var hue:=MINT
    if s.buff:
        var span:float=s.values.duration if s.id=="A118" else s.values.buff if s.challenge else 8.0
        meter=clampf((s.bonus_until-s.clock)/maxf(0.01,span),0.0,1.0)
        text=("移速 +40%" if s.id=="A118" else "免耗弹")+"    %.1f 秒" % (s.bonus_until-s.clock)
        hue=AMBER
    elif s.awake>0:
        text="左键   剩余 %d 次" % s.awake
        meter=clampf(float(s.awake)/(1.0 if s.bio else 6.0),0.0,1.0)
        hue=AMBER
    elif s.id=="A121":
        label="暴怒弹" if s.rage_mode else "常规霰弹"
        text="暴怒弹    %d / %d" % [s.rage,s.values.maxRage]
        if s.rage==s.values.maxRage:
            meter=1.0
        if s.rage_mode:hue=AMBER
    elif s.gale_count>0:
        text="剩余 %d 次" % s.gale_count
        meter=float(s.gale_count)/maxf(1.0,s.w.get("features",{}).get("galeUses",1.0))
        hue=AMBER
    elif meter>=1.0:
        text="技能就绪"
        hue=AMBER
    draw_style_box(panel,Rect2(984,552,280,94))
    _txt(label,1001,578,16,hue)
    _text_right(text,1247,578,15,WHITE)
    draw_rect(Rect2(1001,588,246,4),EDGE)
    draw_rect(Rect2(1001,588,246*meter,4),hue)

func _opponent_card() -> void:
    var s=page.shot
    var v=s.enemy
    if s.clock<s.spawn_at:
        return
    var text:=""
    var hue:=MINT
    if actions.evolve.visible:
        text="进入终极时刻并进化"
    elif v.id=="V008":
        if v.weapon=="beam":
            var refill:="下一发  %.1f 秒" % (v.ray_at-v.time) if v.ray_at>v.time else "弹量已满"
            text="T  发射射线    /    "+refill
        else:
            text="G  切换射线    /    Shift + T  重击"
    elif v.id=="V003" and s.disable_until>s.clock:
        text="主副武器封锁    %.1f 秒" % (s.disable_until-s.clock)
        hue=CORAL
    elif v.id=="V002":
        if s.slow_until>s.clock:
            text="移速降至 %d%%    %.1f 秒" % [roundi(v.estimates.howlSpeed*100.0),s.slow_until-s.clock]
            hue=CORAL
        else:
            text="咆哮范围   %d m    /    " % v.rules.howlRadius+("范围内" if page.volume.range_m<=v.rules.howlRadius else "范围外")
    elif v.id=="V006" and (v.transfer or v.phase):
        text="准备传送" if v.transfer else "相位传送    %.1f 秒" % (v.intangible-v.time)
    elif v.id=="V001" and v.active_now:
        text="移速  × %.2f    /    " % v.movement+("移动靶" if page.patrol else "可开启移动靶")
    elif v.id=="V004" and v.active_now:
        text="隐身中    /    仍可命中"
    if text:
        draw_style_box(rim,Rect2(16,590,330,51))
        _txt(text,157 if actions.evolve.visible else 33,622,15,hue)

func _bottom() -> void:
    var shot=page.shot
    _opponent_card()
    _skill_card()
    draw_style_box(panel,Rect2(16,648,330,136))
    var tip := "单击画面开始操作    /    Esc 释放鼠标" if not page.captured else "鼠标瞄准    /    Esc 释放鼠标"
    _txt(tip,32,676,15,MINT)
    _txt("WASD 走位    Ctrl 奔跑    C 蹲下    空格 跳跃",32,745,14,WHITE)
    _txt("1–4  换栏     滚轮  切换武器     Q  切回",32,769,14,DIM)
    draw_style_box(panel,Rect2(984,653,280,131))
    _txt(shot.id+"   "+shot.w.name,1001,680,16,MINT)
    draw_rect(Rect2(1001,691,246,1),EDGE)
    var action := "就绪"
    var ammo := "近战" if shot.melee else str(shot.ammo)
    if shot.independent_hands:
        ammo="%d + %d" % [shot.arms[0],shot.arms[1]]
    if shot.thrown:
        action="松开投掷" if shot.ammo else "R  补充"
        if shot.bouncing:
            action="第二响   %.2f 秒" % (shot.second_at-shot.clock)
        elif shot.pending_blast:
            action="引爆   %.1f 秒" % (shot.release_at+shot.flight_time-shot.clock)
    elif shot.id=="C032" and shot.get("saw_energy")!=null:
        var available := clampf(float(shot.get("saw_energy")),0.0,1.0)
        var spinning: bool=shot.get("saw_start")!=null and float(shot.get("saw_start"))>=0
        action="持续锯击" if spinning else "能量回复" if available<1.0 else "左键锯击"
        if spinning and shot.clock<shot.get("saw_start")+shot.values.get("sawWarm",0.0):
            action="预热中"
        ammo="%d%%" % roundi(available*100.0)
        draw_rect(Rect2(1000,691,246*available,2),MINT if available>=0.25 else AMBER)
    elif shot.id=="C035" and shot.clock<shot.ready_at and page.avatar.selected=="link":
        action=("组合" if shot.combined else "拆分")+" %.1f 秒" % (shot.ready_at-shot.clock)
    elif shot.melee:
        action="已组合" if shot.combined else "左键轻击"
    elif shot.loading:
        action="装填中"
    elif shot.independent_hands and shot.has_method("hand_loading") and (shot.hand_loading(0) or shot.hand_loading(1)):
        action="双手装填" if shot.hand_loading(0) and shot.hand_loading(1) else "左手装填" if shot.hand_loading(0) else "右手装填"
    elif shot.disarmed:
        action="封锁 %.1f" % (shot.disable_until-shot.clock)
    elif shot.clock<shot.ready_at:
        action="切换中"
    elif shot.timing.load=="singleCycle" and shot.clock<shot.primary_ready:
        action="间隔 %.1f 秒" % (shot.primary_ready-shot.clock)
    elif shot.mount_available:
        action="已架枪" if shot.deployed else "移动射击"
    elif shot.w.secondary=="spin":
        action="预热完成" if shot.spool>=0.9999 else "预热 %d%%" % roundi(shot.spool*100) if shot.spool else "等待预热"
    elif shot.single_optic and shot.zoom:
        action="瞄准  1×"
    elif shot.equal_hip:
        action="开镜瞄准" if shot.zoom else "腰射精度提升"
    elif shot.burst_mode:
        action="三连发"
    elif shot.w.secondary in ["grenade","underbarrel"]:
        action=("榴弹  " if shot.w.secondary=="grenade" else "霰弹  ")+str(shot.extra)
    elif shot.w.secondary=="hold":
        action="已待击" if shot.right_held else "等待右键"
    elif shot.free_ammo:
        action="免耗弹 %.1f" % (shot.bonus_until-shot.clock)
    elif shot.can_use:
        action="觉醒" if shot.awake else "暴怒弹" if shot.rage_mode else "狂热" if shot.buff else "就绪"
    elif shot.zoom:
        action="瞄准 %d 档" % shot.zoom
    elif shot.charge>0.0:
        action="蓄力 %d%%" % roundi(shot.charge*100.0)
    elif shot.spool>0.0:
        action="预热 %d%%" % roundi(shot.spool*100.0)
    elif not shot.ammo:
        action="弹匣已空"
    elif shot.w.secondary!="none":
        action=shot.w.primary
    _txt(action,1001,728,15,DIM)
    if not shot.melee and not shot.thrown:
        _text_right(ammo,1181,732,28,WHITE if shot.ammo else CORAL,115)
        _text_right("/   "+str(shot.reserve),1247,731,17,DIM,63)
    else:
        _text_right(ammo,1247,732,24)
    var hint: String = "右键  "+shot.w.altName if shot.w.secondary!="none" else "左键  "+shot.w.primary
    if shot.thrown:
        hint="R  补充投掷物" if not shot.ammo else "左键  松开投掷    右键  快抛" if shot.fast_throw else "按住左键，松开投掷"
        if shot.id=="D009" and shot.pending_blast:
            hint=("快速投掷" if shot.launched_quick else "常规投掷")+"    半径 %.1f m" % shot.throw_radius
    elif shot.loading:
        hint="逐发装填    左键开火中断" if shot.loading.byOne and shot.ammo else "Q  中断装填并切回"
    elif shot.independent_hands and shot.w.get("features",{}).get("independentReload"):
        hint="左右键  分别开火    R  装填空闲手"
    elif shot.mount_available:
        hint="右键  收起支架    移动锁定" if shot.deployed else "右键  架枪    R  换弹"
    elif shot.w.secondary=="spin":
        hint="左键  保持预热    R  换弹" if shot.w.get("features",{}).get("keepSpin") else "按住右键预热    左键连射"
    elif shot.single_optic:
        hint="右键  一倍镜    R  换弹"
    elif shot.timing.load=="stream":
        hint="左键蓄力后松开    自动补入"
    elif shot.timing.load=="singleCycle":
        hint="左键单发    间隔 %.1f 秒" % (1.0/shot.rate)
    elif shot.w.secondary=="hold":
        hint="按住右键，再按左键    R  换弹"
    elif shot.w.secondary=="tip":
        hint="左键蓄力后松开    R  补箭"
    elif shot.w.secondary=="grenade":
        hint="右键  下挂榴弹    R  换弹"
    elif shot.w.secondary=="underbarrel":
        hint="右键  下挂霰弹    R  换弹"
    elif shot.awake_alt and shot.energy>=100.0 and not shot.awake:
        hint="右键  觉醒    R  换弹"
    elif not shot.melee and not shot.thrown:
        hint+="    R  换弹"
    elif shot.id=="C035":
        hint="右键  烈风" if shot.gale_count else "右键  重击"
        hint+="    R  拆分" if shot.combined else "    R  组合"
    elif shot.id=="C032":
        hint="左键  持续锯击    右键  重击"
    _txt(hint,1001,765,14,WHITE,250)
    if shot.clock<page.notice_until and page.notice and not shot.loading:
        var span := clampf(face.get_string_size(page.notice,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+35,122,570)
        draw_style_box(rim,Rect2(640-span/2,694,span,37))
        _middle(page.notice,719,16,WHITE)
    elif page.motion.running:
        draw_style_box(rim,Rect2(583,694,114,36))
        _middle("Ctrl    奔跑",718,15,MINT)

func _draw() -> void:
    if not page or not page.enabled:
        return
    if page.panel.visible:
        return
    _reticle()
    _feedback()
    if not folded:
        _top()
        _bottom()
    if page.challenge_weapons or page.classic:
        var title: String="2016" if page.classic else "增强"
        var sub: String="挑战武器 / 变异靶" if page.challenge_weapons else "变异武器 / 变异靶"
        draw_style_box(rim,Rect2(297,16,139,68))
        _txt(title,308,42,16,AMBER)
        _txt(sub,308,66,13,WHITE)
