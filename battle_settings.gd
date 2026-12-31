extends RefCounted

# All settings except the arena apply in place. Map preview cannot tear
# down a match. Only the explicit switch button starts another round.
const Front=preload("res://front.gd")
const LEVELS=["反应较慢，出爪间隔长","预判走位，抓住时机加速","反应快，加速更早，出爪间隔短"]
const Rules=preload("res://battle_rules.gd")
var battle_page=false
var post_index=0
const MIN_SPEED=.10
const MAX_SPEED=4.
const SLIDERS=["sens","scope","vol","duration","cooldown","infection_bonus","starters","squad_size"]
const LABELS=["鼠标灵敏度","开镜灵敏度","音效音量","护盾持续","开启间隔","每次感染","开局变异体","人类小队"]
var preview=""
var quick=false
var drag=""
var track=Rect2()
var notice=""
var until=-1.

static func read_speed(options,key):
	var v=options.get_value("aim",key,1.)
	if not (v is float or v is int) or not is_finite(float(v)): return 1.
	return clampf(float(v),MIN_SPEED,MAX_SPEED)

func open(g,direct=false):
	quick=direct and g.state=="active"
	if quick: g.pause()
	preview=g.arena
	battle_page=false
	post_index=0
	drag=""
	until=-1.
	g.panel="settings"

func end_drag(g):
	if drag=="": return
	drag=""
	g.apply_options()

func close(g,confirm:bool):
	end_drag(g)
	g.panel=""
	var live=g.state=="paused"
	var swap=confirm and preview in g.MAPS and preview!=g.arena
	if swap:
		var practice=g.practice
		var duel=g.duel
		g.select_arena(preview)
		g.apply_options()
		if live:
			# A field without training routes explicitly starts a normal
			# battle. Never silently substitute a different field.
			g.start(practice and g.has_drills,0,duel and g.has_drills)
	elif live and (quick or confirm):
		g.resume()
	quick=false
	preview=""

static func _value(g,id):
	if id=="starters": return g.rules.opening(g.series.size)
	if id in Rules.KEYS: return g.rules.get(id)
	match id:
		"sens": return g.sensitivity
		"scope": return g.scope_sensitivity
		_: return g.volume

static func _range(id,g):
	if id=="starters": return Vector2(1.,g.series.size-1)
	if id in Rules.KEYS: return Vector2(Rules.LIMITS[Rules.KEYS.find(id)])
	return Vector2(0.,1.) if id=="vol" else Vector2(MIN_SPEED,MAX_SPEED)

static func _set_value(g,id,v):
	var limits=_range(id,g)
	if id in Rules.KEYS:
		g.rules.set(id,roundi(clampf(v,limits.x,limits.y)))
		return
	var amount=clampf(snappedf(v,.01),limits.x,limits.y)
	match id:
		"sens": g.sensitivity=amount
		"scope": g.scope_sensitivity=amount
		"vol": g.volume=amount

func _adjust(g,id,direction):
	_set_value(g,id,_value(g,id)+direction*(1. if id in Rules.KEYS else .05))
	g.apply_options()

func _slide(g,x):
	var limits=_range(drag,g)
	var u=clampf((x-track.position.x)/track.size.x,0.,1.)
	_set_value(g,drag,lerpf(limits.x,limits.y,u))

func pointer(h,g,event):
	if drag!="":
		if event is InputEventMouseMotion:
			_slide(g,event.position.x)
			return true
		if event is InputEventMouseButton:
			if not event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
				_slide(g,event.position.x)
				end_drag(g)
			return true
	if not event is InputEventMouseButton or not event.pressed: return false
	for id in SLIDERS:
		var key="track_"+id
		if not h.buttons.has(key) or not h.buttons[key].has_point(event.position): continue
		match event.button_index:
			MOUSE_BUTTON_LEFT:
				track=h.buttons[key]
				drag=id
				_slide(g,event.position.x)
			MOUSE_BUTTON_WHEEL_UP: _adjust(g,id,1.)
			MOUSE_BUTTON_WHEEL_DOWN: _adjust(g,id,-1.)
		return true
	return false

func command(g,key):
	if key=="console": g.console.open(g)
	elif key=="page_rules" or key=="page_general":
		end_drag(g)
		battle_page=key=="page_rules"
	elif key=="rule_reset":
		g.rules.reset(g)
		g.apply_options()
	elif key=="post_next": post_index=(post_index+1)%g.Strongpoint.POSTS.size()
	elif key.begins_with("cooperate_"):
		var level=Rules.TEAMS.find(key.trim_prefix("cooperate_"))
		if level>=0:
			g.rules.coordinate(g,level)
			g.apply_options()
	elif key.begins_with("field_"):
		var name=key.trim_prefix("field_")
		if name in g.MAPS: preview=name
	elif key.begins_with("hunter_"):
		var index=g.series.HUNTERS.find(key.trim_prefix("hunter_"))
		if index>=0:
			g.series.mutant_ai=index
			for f in g.fighters:
				if f!=g.player and f.infected: f.think=0.
			g.apply_options()
	elif key=="aim_reset":
		g.sensitivity=1.
		g.scope_sensitivity=1.
		g.apply_options()
	elif key in ["close","close_panel"]: close(g,false)
	elif key=="apply_battle": close(g,true)
	elif key.left(-1) in SLIDERS and key.right(1) in ["-","+"]:
		_adjust(g,key.left(-1),1. if key.ends_with("+") else -1.)
	else: return false
	return true

func key_input(g,event):
	if not event is InputEventKey or not event.pressed: return false
	var code=event.physical_keycode if event.physical_keycode else event.keycode
	if g.panel=="settings":
		if event.echo: return true
		if code in [KEY_ESCAPE,KEY_F2]: close(g,false)
		elif code in [KEY_ENTER,KEY_KP_ENTER]: close(g,true)
		elif code==KEY_TAB: command(g,"page_general" if battle_page else "page_rules")
		elif code>=KEY_1 and code<KEY_1+g.MAPS.size(): preview=g.MAPS[code-KEY_1]
		return true
	if g.panel!="" or g.state not in ["active","menu","paused"]: return false
	if code==KEY_F2:
		if not event.echo: open(g,true)
		return true
	if g.state!="active" or g.scores or g.map_open: return false
	if event.ctrl_pressed or event.alt_pressed or event.meta_pressed: return false
	if code not in [KEY_MINUS,KEY_EQUAL,KEY_PLUS,KEY_KP_ADD,KEY_KP_SUBTRACT]: return false
	if event.echo: return true
	var scoped=g.weapon<2 and (g.ads>.5 or g.zoom)
	var id="scope" if scoped else "sens"
	_adjust(g,id,-1. if code in [KEY_MINUS,KEY_KP_SUBTRACT] else 1.)
	notice=("开镜灵敏度" if scoped else "鼠标灵敏度")+"   %.2f ×"%_value(g,id)
	until=g.t+1.55
	return true

func feedback(h,g):
	if g.t>=until: return
	var y=h.center.y-88.
	Front.panel(h,h.center.x-114,y-18,228,36,Front.PANEL,Front.DIM,Front.FROST,6.)
	h.txt(notice,h.center.x,y-1,18,Front.FROST,.5)

func _bar(h,g,i,x,y):
	var id=SLIDERS[i]
	var v=_value(g,id)
	var limits=_range(id,g)
	var amount=inverse_lerp(limits.x,limits.y,v)
	var left=x+156.
	var w=300.
	var hover=h.button("track_"+id,left,y-20,w,40)
	var color=Front.GOLD if hover or drag==id else Front.FROST
	h.txt(LABELS[i],x,y,18,h.WHITE)
	h.rect(left,y-3,w,6,Color("324957"))
	h.rect(left,y-3,w*amount,6,color)
	if id!="vol":
		var standard=Rules.DEFAULTS[i-3] if i>=3 else 1.
		var anchor=left+w*inverse_lerp(limits.x,limits.y,standard)
		h.line(anchor,y-8,anchor,y+8,Color(h.WHITE,.62),1.5)
	var knob=Vector2(left+w*amount,y)
	h.draw_circle(knob,10.,h.INK)
	h.draw_circle(knob,7.5,color)
	h.draw_circle(knob,3.,h.INK)
	for j in 2:
		var sign="-" if j==0 else "+"
		var sx=left-47 if j==0 else left+w+13
		var lit=h.button(id+sign,sx,y-17,34,34)
		Front.panel(h,sx,y-17,34,34,Front.HOT if lit else Front.PANEL,Front.DIM,Front.GOLD if lit else Front.EDGE,4)
		h.txt(sign,sx+17,y-2,23,Front.GOLD if lit else h.WHITE,.5)
	var text="%d%%"%roundi(v*100.) if id=="vol" else "%.2f"%v
	if id in Rules.KEYS: text="+%d%%"%v if id=="infection_bonus" else "%d 秒"%v
	if id in ["starters","squad_size"]: text="%d 人"%v
	h.txt(text,x+567.,y-1,19,color,1.)

func _toggle(h,key,x,y,label,value,enabled):
	var hot=h.button(key,x,y,277,43)
	Front.panel(h,x,y,277,43,Front.HOT if hot else Front.PANEL,Front.DIM,Front.GOLD if hot else Front.EDGE,6)
	h.txt(label,x+13,y+20,16,Front.COOL)
	h.txt(value,x+258,y+20,17,Front.GOLD if hot else Front.FROST if enabled else h.WHITE,1.)
	h.rect(x+266,y+13,3,17,Front.FROST if enabled else Front.COOL)

func draw(h,g):
	if preview not in g.MAPS: preview=g.arena
	var p=h.pane("对局设置",1140,704)
	var x=p.x+40.
	var y=p.y
	var right=x+490.
	var map_change=preview!=g.arena
	var live=g.state=="paused"
	var scene=h.atlas.INDEX[preview]
	h.txt("F2     /     快捷面板",x+244,y+51,16,Front.COOL)
	for i in 2:
		var selected=(i==int(battle_page))
		var tx=x+492+i*162
		var hover=h.button("page_rules" if i else "page_general",tx,y+29,154,43)
		Front.panel(h,tx,y+29,154,43,Color("224852") if selected else Front.HOT if hover else Front.PANEL,Front.DIM,Front.FROST if selected else Front.EDGE)
		h.txt("变异规则" if i else "常规设置",tx+77,y+49,18,Front.FROST if selected else h.WHITE,.5)
		if selected: h.rect(tx+28,y+69,98,3,Front.FROST)
	var hot_console=h.button("console",x+830,y+29,158,43)
	Front.panel(h,x+830,y+29,158,43,Front.HOT if hot_console else Front.PANEL,Front.DIM,h.GOLD if hot_console else Front.EDGE)
	h.txt("控制台    F3",x+909,y+49,18,h.GOLD,.5)
	h.icon("close",x+1039,y+50,h.RED if h.button("close",x+1017,y+28,45,45) else h.WHITE)
	h.line(x+467,y+111,x+467,y+598,h.SOFT)
	h.txt("选择地图",x,y+125,22)
	h.txt("数字键  1 - 6",x+442,y+125,15,Front.COOL,1.)
	h.atlas._photo(h,preview,x,y+151,442.,248.)
	h.rect(x,y+347,442,52,Color("061420dc"))
	h.icon("pin",x+24,y+372,Front.GOLD,.85)
	h.txt(scene[0],x+44,y+371,23)
	h.txt(scene[1],x+424,y+372,15,Front.COOL,1.)
	for i in g.MAPS.size():
		var id=g.MAPS[i]
		var xx=x+(i%2)*226
		var yy=y+411+54*(i/2)
		var active=id==preview
		var hot=h.button("field_"+id,xx,yy,216,46)
		var tint=Front.GOLD if active else Front.LITE
		Front.panel(h,xx,yy,216,46,Color("5d422a") if active else Front.HOT if hot else Front.PANEL,Front.DIM,Front.GOLD if active or hot else Front.EDGE,6.)
		h.txt("0"+str(i+1),xx+15,yy+22,15,tint)
		h.txt(h.atlas.INDEX[id][0],xx+48,yy+21,19,tint)
		if g.arena==id: h.txt("当前",xx+197,yy+22,14,Front.FROST,1.)
		elif active: h.icon("next",xx+186,yy+23,Front.GOLD,.65)
	var post=g.Strongpoint.POSTS[post_index][preview]
	var post_tint=preload("res://field_map.gd").COLORS[post_index]
	var next_post=h.button("post_next",x,y+567,442,43)
	if next_post: Front.panel(h,x,y+567,442,43,Front.HOT,Front.DIM,post_tint,4)
	h.txt("%d / 3"%(post_index+1),x+4,y+589,15,post_tint)
	h.txt(post[0],x+51,y+589,17,post_tint)
	Front.fit(h,post[1],x+408,y+589,16,248,Front.COOL,1.)
	h.icon("next",x+424,y+589,post_tint,.66)
	h.txt("变异体 AI 难度",right,y+125,22)
	h.txt("经典变异  /  终极变异",right+567,y+125,15,Front.COOL,1.)
	for j in 3:
		var title=g.series.HUNTERS[j]
		var xj=right+j*192
		var hot=h.button("hunter_"+title,xj,y+153,183,47)
		var chosen=j==g.series.mutant_ai
		Front.panel(h,xj,y+153,183,47,Color("ffcf88") if chosen else Front.HOT if hot else Front.PANEL,Color("f58c3e") if chosen else Front.DIM,Front.GOLD if hot or chosen else Front.EDGE,7)
		h.txt(title,xj+91,y+175,21,h.INK if chosen else h.WHITE,.5)
	h.txt(LEVELS[g.series.mutant_ai],right,y+222,16,Front.COOL)
	h.line(right,y+245,right+567,y+245,Front.EDGE)
	if battle_page:
		_rule_panel(h,g,right,y)
	else:
		for i in 3: _bar(h,g,i,right,y+277+i*47)
		var reset=h.button("aim_reset",right+451,y+397,118,32)
		h.txt("恢复灵敏度",right+567,y+411,16,Front.GOLD if reset else h.WHITE,1.)
		h.txt("局内按 - / + 微调，开镜时调整开镜灵敏度",right,y+411,15,Front.COOL)
		_toggle(h,"calls",right,y+451,"英文击杀播报","开" if g.sfx.calls_enabled else "关",g.sfx.calls_enabled)
		_toggle(h,"full",right+290,y+451,"全屏显示    F11","开" if g.is_fullscreen() else "关",g.is_fullscreen())
		_toggle(h,"quality",right,y+502,"动态阴影与抗锯齿","开" if g.quality else "关",g.quality)
		_toggle(h,"motion",right+290,y+502,"镜头动效","开" if g.motion else "关",g.motion)
		_toggle(h,"aim",right,y+553,"准星颜色","青色" if g.reticle else "白色",g.reticle==1)
		_toggle(h,"field_animation",right+290,y+553,"第一人称动作","精细持握" if g.field_animation else "经典持握",g.field_animation)
	h.line(x,y+613,x+1060,y+613,h.SOFT)
	var hint="人类小队含你本人，1 人各自守点    ·    母体护盾只减伤 50%" if battle_page else "Tab  切换规则页    ·    点击左侧守点名称查看路线"
	if map_change and live:
		hint="确认换图将重新开始比赛，本场积分清零"
		if (g.duel or g.practice) and preview=="fort": hint="日灼要塞没有练习路线，确认后开启变异战"
	h.txt(hint,x,y+657,17,Front.GOLD if map_change and live else Front.COOL)
	h.action("close_panel","取消换图" if map_change else "返回  Esc",x+658,y+632,158,52,false)
	var label=("换图并重开" if live else "确认换图") if map_change else ("继续战斗" if live else "完成")
	Front.primary(h,"apply_battle",label,x+829,y+632,231,52)

func _rule_panel(h,g,x,y):
	var rules=g.rules
	h.txt("变异体配合",x,y+270,19)
	h.txt("与个人难度分开设置",x+567,y+270,15,Front.COOL,1.)
	for i in 3:
		var left=x+192*i
		var title=Rules.TEAMS[i]
		var selected=i==rules.teamwork
		var lit=h.button("cooperate_"+title,left,y+291,183,42)
		Front.panel(h,left,y+291,183,42,Color("224852") if selected else Front.HOT if lit else Front.PANEL,Front.DIM,Front.FROST if selected else Front.EDGE,6.)
		h.txt(title,left+91,y+311,18,Front.FROST if selected else h.WHITE,.5)
	h.txt(Rules.TEAM_HELP[rules.teamwork],x,y+353,15,Front.COOL)
	h.line(x,y+375,x+567,y+375,Front.EDGE)
	h.txt("开局阵容与战斗规则",x,y+401,19)
	var hover=h.button("rule_reset",x+427,y+382,140,36)
	h.txt("恢复规则默认值",x+566,y+401,16,Front.GOLD if hover else Front.FROST,1.)
	for i in 5: _bar(h,g,[6,7,3,4,5][i],x,y+432+i*35)
	var n=rules.opening(g.series.size)
	var when="下个完整回合" if g.state=="paused" or (g.ultimate and g.final_start.selected) else "第 15 秒"
	h.txt("%s    ·    %d 名人类 对 %d 名变异体（含 1 名母体）"%[when,g.series.size-n,n],x,y+593,16,Front.GOLD)
