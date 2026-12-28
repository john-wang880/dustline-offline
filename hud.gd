extends Control
const Slash=preload("res://slash.gd")
const Locker=preload("res://locker.gd")
const Kit=preload("res://loadouts.gd")
var locker=Locker.new()
var atlas=preload("res://atlas.gd").new()
var briefing=preload("res://briefing.gd").new()
var chart=preload("res://field_map.gd").new()
var viewer=preload("res://showroom.gd").new()
const WHITE=Color("fffaf1")
const TEXT=Color("c9d5d8")
const RED=Color("ff4927")
const CYAN=Color("57f3e4")
const GOLD=Color("ffd381")
const INK=Color("081421")
const PLATE=Color("0a1724d8")
const SOFT=Color("eefaff40")
const FONT=preload("res://display.ttf")
var g
const RADAR_RADIUS=78.
const RADAR_SCALE=3.74
const RADAR_RANGE=RADAR_RADIUS/RADAR_SCALE
var rim:=PackedVector2Array()
var buttons={}
var width=1440.
var height=810.
var center=Vector2(720,405)
var pointer=Vector2.ZERO
var grad=GradientTexture2D.new()
var shade=GradientTexture2D.new()
var media_notice=-1.

func init(match_game):
	g=match_game
	add_child(viewer)
	locker.setup(self,g)
	for i in 48: rim.append(Vector2.from_angle(i*TAU/48.)*RADAR_RADIUS)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	grad.width=512
	grad.height=8
	grad.fill_to=Vector2(1,0)
	grad.gradient=Gradient.new()
	grad.gradient.offsets=PackedFloat32Array([0,.22,.43,.65,1])
	grad.gradient.colors=PackedColorArray([Color("071120fc"),Color("091422ec"),Color("0a1724c4"),Color("09142560"),Color("08101e00")])
	shade.fill=GradientTexture2D.FILL_RADIAL
	shade.fill_from=Vector2(.5,.5)
	shade.fill_to=Vector2(1,1)
	shade.gradient=Gradient.new()
	shade.gradient.offsets=PackedFloat32Array([0,.56,1])
	shade.gradient.colors=PackedColorArray([Color(0,0,0,0),Color(0,0,0,0),Color.WHITE])

func txt(s,x,y,n,c=WHITE,anchor=0.,shadow=false):
	var st=str(s)
	var w=FONT.get_string_size(st,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	var p=Vector2(x-w*anchor,y+n*.38).round()
	if shadow: draw_string_outline(FONT,p,st,HORIZONTAL_ALIGNMENT_LEFT,-1,n,5,Color("0a1824af"))
	draw_string(FONT,p,st,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func rect(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),c)

func line(x,y,x2,y2,c=WHITE,sz=1.):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,sz,true)

func poly(points,c):
	draw_colored_polygon(PackedVector2Array(points),c)

func cut(x,y,w,h,color,skew=10.):
	poly([Vector2(x+skew,y),Vector2(x+w,y),Vector2(x+w-skew,y+h),Vector2(x,y+h)],color)

func corner(x,y,sx,sy,c=WHITE):
	line(x,y,x+sx*14,y,c,2)
	line(x,y,x,y+sy*14,c,2)

func icon(name,x,y,c=WHITE,k=1.):
	draw_set_transform(Vector2(x,y),0,Vector2(k,k))
	match name:
		"logo":
			poly([Vector2(-22,9),Vector2(-1,-21),Vector2(10,-21),Vector2(-11,9)],RED)
			poly([Vector2(-7,9),Vector2(10,-15),Vector2(15,-6),Vector2(5,9)],RED)
			poly([Vector2(-17,13),Vector2(8,13),Vector2(17,-2),Vector2(21,6),Vector2(12,19),Vector2(-21,19)],WHITE)
		"pin":
			draw_arc(Vector2(0,-3),8,2.55,6.87,36,c,2.5,true)
			line(-6.8,1,0,11,c,2.45)
			line(6.8,1,0,11,c,2.45)
			draw_circle(Vector2(0,-3),2.7,c)
		"sound","mute":
			poly([Vector2(-11,-4),Vector2(-6,-4),Vector2(0,-10),Vector2(0,10),Vector2(-6,4),Vector2(-11,4)],c)
			if name=="sound":
				for r in [6.,10.]: draw_arc(Vector2.ZERO,r,-.88,.88,22,c,2,true)
			else:
				line(4,-4,12,4,c,2)
				line(4,4,12,-4,c,2)
		"full":
			for a in [-1,1]:
				for b in [-1,1]:
					line(10*a,9*b,10*a,3*b,c,2.3)
					line(10*a,9*b,4*a,9*b,c,2.3)
		"gear":
			draw_arc(Vector2.ZERO,8,0,TAU,30,c,3,true)
			for i in 8: draw_line(Vector2.RIGHT.rotated(i*PI/4)*9,Vector2.RIGHT.rotated(i*PI/4)*12,c,3.4,true)
			draw_circle(Vector2.ZERO,3.3,c)
		"keys":
			draw_rect(Rect2(-13,-9,26,18),c,false,2.2)
			for i in 5:
				for j in 2: rect(i*4-9,j*4-5,2.35,2.25,c)
			rect(-6,3,12,2,c)
		"exit":
			line(1,-10,-10,-10,c,2)
			line(-10,-10,-10,10,c,2)
			line(-10,10,1,10,c,2)
			line(-3,0,12,0,c,2)
			line(6,-6,12,0,c,2)
			line(6,6,12,0,c,2)
		"bio":
			for i in 3:
				var a=i*TAU/3.-PI*.5
				var p=Vector2.from_angle(a)*7.1
				draw_arc(p,5.9,a+.56,a+TAU-.56,32,c,3.3,true)
			draw_circle(Vector2.ZERO,3.1,c)
			draw_arc(Vector2.ZERO,8.4,0.,TAU,32,c,1.5,true)
		"shield":
			draw_polyline(PackedVector2Array([Vector2(0,-13),Vector2(10,-9),Vector2(9,4),Vector2(6,9),Vector2(0,13),Vector2(-6,9),Vector2(-9,4),Vector2(-10,-9),Vector2(0,-13)]),c,2.4,true)
			line(0,-6,0,7,c,2.4)
			line(-5,-1,5,-1,c,2.4)
		"cross":
			rect(-3,-10,6,20,c)
			rect(-10,-3,20,6,c)
		"close":
			line(-8,-8,8,8,c,2.6)
			line(8,-8,-8,8,c,2.6)
		"next":
			poly([Vector2(-6,-10),Vector2(0,-10),Vector2(8,0),Vector2(0,10),Vector2(-6,10),Vector2(1,0)],c)
		"target":
			draw_arc(Vector2.ZERO,9,0,TAU,28,c,2,true)
			for i in 4: draw_line(Vector2.from_angle(i*PI/2)*6,Vector2.from_angle(i*PI/2)*13,c,2,true)
		"clock":
			draw_arc(Vector2.ZERO,10,0,TAU,32,c,2.1,true)
			line(0,-6,0,0,c,2)
			line(0,0,5,3,c,2)
	draw_set_transform(Vector2.ZERO)

func button(id,x,y,w,h):
	buttons[id]=Rect2(x,y,w,h)
	return buttons[id].has_point(pointer)

func menu_input(event):
	if g.panel=="locker" and locker.handle(g,event): return
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	if g.state=="active": return
	for key in buttons:
		if buttons[key].has_point(event.position):
			activate(key)
			buttons.clear()
			return

func activate(key):
	g.sfx.play("select",.6)
	if g.panel=="atlas":
		if key.begins_with("pick_"): atlas.choose(g,key.substr(5))
		elif key=="select_map": atlas.choose(g,g.MAPS[atlas.current])
		elif key in ["close","map"]: g.panel=""
		return
	if g.panel=="briefing" and key.begins_with("post_"):
		g.final_start.choose(g,int(key.substr(5))-1)
		return
	if g.panel=="locker":
		locker.command(g,key)
		return
	match key:
		"personal":
			g.sfx.personal.enabled=not g.sfx.personal.enabled
			g.apply_options()
		"play": g.start()
		"entry": g.final_start.change_entry(g)
		"intercept": g.intercept.open(g)
		"again":
			if g.intercept.active: g.intercept.restart(g,true)
			else: g.start(g.practice,g.drill,g.duel,false,g.outpost.active)
		"train": g.start(true)
		"duel": g.start(false,0,true)
		"sky": g.cycle_light()
		"map": atlas.open(self,g)
		"resume": g.resume()
		"menu": g.go_menu()
		"exit":
			g.sfx.clear_match()
			get_tree().quit()
		"close": g.panel=""
		"settings","help": g.panel=key
		"team": g.initial_team=(g.initial_team+1)%3
		"locker": g.locker()
		"ultimate","classic":
			g.ultimate=key=="ultimate"
			if not g.ultimate: g.final_start.selected=false
		"briefing":
			if g.state=="menu" and g.ultimate and g.final_start.selected: g.panel="briefing"
		"period":
			if g.state=="menu" and g.ultimate: g.final_start.selected=not g.final_start.selected
		"claw_rule":
			if g.state!="menu": return
			g.lethal_claws=not g.lethal_claws
		"sound": g.volume=0. if g.volume>0. else .72
		"full": g.fullscreen=not g.fullscreen
		"quality": g.quality=not g.quality
		"motion": g.motion=not g.motion
		"aim": g.reticle=1-g.reticle
		"vol+","vol-": g.volume=clampf(snappedf(g.volume+(.1 if key=="vol+" else -.1),.1),0.,1.)
		"sens+","sens-": g.sensitivity=clampf(snappedf(g.sensitivity+(.1 if key=="sens+" else -.1),.1),.2,2.5)
	if key in ["team","ultimate","classic","claw_rule","sound","full","quality","motion","aim","vol+","vol-","sens+","sens-"]: g.apply_options()

func action(id,label,x,y,w,h,primary=true):
	var hover=button(id,x,y,w,h)
	cut(x,y,w,h, (Color("ff6c36") if hover else RED) if primary else (Color("3c515e") if hover else Color("203341")),h*.15)
	txt(label,x+w*.5,y+h*.46,(24 if w<220 else 30) if h>65 else 22,WHITE,.5)
	if primary:
		for i in 2: icon("next",x+w-(43 if w<220 else 61)+i*16+(5 if hover else 0),y+h*.5,Color(1,1,1,.5+.5*i),1.04)
		line(x+13,y+1,x+w-1,y+1,Color("ff9d6c"),1.8)

func _draw():
	if g==null: return
	width=size.x
	height=size.y
	center=size*.5
	pointer=get_local_mouse_position()
	buttons.clear()
	if g.panel!="locker":
		viewer.render_target_update_mode=SubViewport.UPDATE_DISABLED
		locker.index.field.visible=false
	if g.state=="menu": _menu()
	else: _game()
	if g.state=="active" and g.map_open and not g.scores: chart.draw(self,g)
	if g.state in ["paused","end"] or g.panel!="":
		buttons.clear()
		rect(0,0,width,height,Color("05101cbe"))
		if g.panel=="locker": locker.draw(self,g)
		elif g.panel=="briefing": briefing.draw(self,g)
		elif g.panel=="atlas": atlas.draw(self,g)
		elif g.panel!="": _options()
		elif g.state=="paused": _paused()
		else: _result()
	var hover=false
	for key in buttons:
		if buttons[key].has_point(pointer): hover=true
	var shape=Input.CURSOR_POINTING_HAND if hover else Input.CURSOR_ARROW
	if Input.get_current_cursor_shape()!=shape and g.state!="active": Input.set_default_cursor_shape(shape)

func _menu():
	draw_texture_rect(grad,Rect2(0,0,maxf(800.,width*.60),height),false)
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false,Color("080e1c6b"))
	var x=width*.064
	var y=center.y-72
	icon("logo",x+17,62,WHITE,.98)
	txt("D U S T L I N E",x+54,61,19)
	var local=g.sfx.personal
	if local.active() or media_notice>g.t or not local.problems.is_empty():
		var hover=button("personal",width-390,38,224,45)
		rect(width-390,38,224,45,RED if hover else Color("0a1824eb"))
		var state="本地素材"+("开" if local.enabled else "关") if local.active() else "无本地素材"
		if not local.problems.is_empty(): state="%d 项未载入"%local.problems.size()
		txt(state,width-377,59,16,CYAN if local.enabled and local.problems.is_empty() and not hover else WHITE)
		txt("F8  刷新",width-180,59,15,TEXT,1.)
	for i in 2:
		var id=["sound","full"][i]
		var xx=width-152+i*60
		var hover=button(id,xx,38,46,45)
		rect(xx,38,46,45,RED if hover else Color("0a1824ab"))
		icon("mute" if i==0 and g.volume==0 else id,xx+23,60)
	# A stencilled wordmark and slashed baseline.
	var logo_transform=Transform2D(Vector2(1,0),Vector2(-.175,1),Vector2(x-16,y-47))
	draw_set_transform_matrix(logo_transform)
	for i in 4:
		var p=Vector2(i*114.,0)
		draw_string_outline(FONT,p,"赤砂防线"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,116,3,WHITE)
		draw_string(FONT,p,"赤砂防线"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,116,WHITE)
	draw_set_transform(Vector2.ZERO)
	for i in 3: cut(x+i*15,y-19,17,14,RED,7)
	line(x+52,y-12,x+425,y-12,Color("ffffff55"),1.3)
	var label="变 异 生 存"
	rect(x+295,y-24,131,23,Color("162127"))
	txt(label,x+363,y-14,16,TEXT,.5)
	var by=y+32
	for i in 2:
		var xx=x+217*i
		var active=g.ultimate==(i==0)
		var hover=button(["ultimate","classic"][i],xx,by,204,61)
		var tint=WHITE if active or hover else Color("afbdc7")
		rect(xx,by,204,61,Color("f8502535") if active else Color("253541b9") if hover else Color("182632df"))
		draw_rect(Rect2(xx,by,204,61),RED if active else SOFT,false,2 if active else 1)
		icon(["bio","shield"][i],xx+36,by+30,RED if active else tint,.96)
		txt(["终极变异","经典变异"][i],xx+64,by+29,22,tint)
		if active:
			poly([Vector2(xx+181,by+61),Vector2(xx+204,by+38),Vector2(xx+204,by+61)],RED)
			line(xx+192,by+54,xx+195,by+57,WHITE,1.5)
			line(xx+195,by+57,xx+201,by+50,WHITE,1.5)
	var short_round=g.ultimate and g.final_start.selected
	var note="最后 45 秒，人类和母体按 E 变身，变异体自动强化。" if g.ultimate else "人类坚守到最后，变异体需要感染所有人。"
	if short_round: note="直接进入终局。4 人防守，8 人进攻，按 E 变身。"
	for j in 2:
		var left=x+j*217
		var yy=by+111
		var over=button("team" if j==0 else "locker",left,yy,204,40)
		rect(left,yy,204,40,Color("345063df") if over else Color("192a38eb"))
		txt("阵营" if j==0 else ("背包 0"+str(g.bag+1)),left+13,yy+19,15,TEXT)
		var label_text=["人类","母体","随机"][g.initial_team] if j==0 else Kit.LABELS[g.primary]
		txt(label_text,left+77,yy+18,17,GOLD if over else WHITE)
		icon("next",left+182,yy+20,TEXT,.58)
	var rule_y=by+161
	var rule_w=204 if g.ultimate else 421
	var over_rule=button("claw_rule",x,rule_y,rule_w,40)
	rect(x,rule_y,rule_w,40,Color("345063df") if over_rule else Color("192a38eb"))
	txt("感染",x+13,rule_y+19,15,TEXT)
	txt("一爪感染" if g.lethal_claws else "常规",x+77,rule_y+18,17,GOLD if g.lethal_claws or over_rule else WHITE)
	icon("next",x+rule_w-22,rule_y+20,TEXT,.58)
	if g.ultimate:
		var hot_time=button("period",x+217,rule_y,204,40)
		rect(x+217,rule_y,204,40,Color("345063df") if hot_time else Color("192a38eb"))
		txt("时段",x+230,rule_y+19,15,TEXT)
		txt("最后 45 秒" if short_round else "完整回合",x+294,rule_y+18,17,GOLD if hot_time or short_round else WHITE)
		icon("next",x+399,rule_y+20,TEXT,.58)
		if hot_time: note="点击切换时段，可以直接练习最后 45 秒的攻防。"
		if over_rule: note="一爪感染下，普通人类被有效爪击命中就变异。"
	else:
		txt("普通人类中爪即变异" if g.lethal_claws else "生命耗尽后变异",x+223,rule_y+19,15,TEXT)
	txt(note,x,by+85,16,TEXT)
	by+=50
	var play_w=216 if g.has_drills else 278
	action("play","开始战斗",x-5,by+173,play_w,70)
	var left_play=x+play_w+3
	var sub_w=103 if g.has_drills else 146
	for id in (["train","duel"] if g.has_drills else ["duel"]):
		var hot=button(id,left_play,by+173,sub_w,70)
		cut(left_play,by+173,sub_w,70,Color("3e5363") if hot else Color("1c3143"),8)
		txt("跳箱练习" if id=="train" else "刀战特训",left_play+sub_w*.5,by+195,20,WHITE,.5)
		var subtitle="重刀迎击" if id=="duel" else ("%d 条路线"%g.courses().size())
		txt(subtitle,left_play+sub_w*.5,by+220,14,GOLD if hot else TEXT,.5)
		left_play+=sub_w+5
	var opts=[["help","keys","操作说明",0],["settings","gear","游戏设置",156],["exit","exit","退出游戏",310]]
	for op in opts:
		var xx=x+op[3]
		var yy=by+282
		var color=WHITE if not button(op[0],xx-4,yy-17,121,39) else RED
		icon(op[1],xx+12,yy,color,.88)
		txt(op[2],xx+36,yy-1,17,color)
	var px=width-306
	if short_round: briefing.prompt(self,g,px-144,height-136)
	if g.high_routes:
		var hot=button("sky",px-144,height-79,138,43)
		cut(px-144,height-79,138,43,Color("35475c") if hot else Color("091522df"),7)
		var c=Vector2(px-116,height-58)
		if g.daylight:
			draw_circle(c,6.,GOLD,true,-1.,true)
			for k in 8:
				var dir=Vector2.from_angle(TAU*k/8.)
				draw_line(c+dir*8.,c+dir*12.,GOLD,2.,true)
		else:
			draw_arc(c,9.,-.47,PI*1.47,24,Color("99d5ff"),3.,true)
			draw_arc(c+Vector2(5,-4),8.,.4,PI*1.224,24,Color("99d5ff"),3.,true)
		txt("白昼" if g.daylight else "月夜",px-93,height-59,17,WHITE)
		icon("next",px-29,height-58,GOLD if hot else TEXT,.62)
	var over_map=button("map",px,height-79,253,43)
	cut(px,height-79,253,43,Color("35475c") if over_map else Color("091522df"),7)
	icon("pin",px+29,height-57,RED,.87)
	txt(g.map_title,px+50,height-59,18,WHITE)
	line(px+141,height-70,px+141,height-46,SOFT)
	txt("N  选地图",px+155,height-59,15,GOLD if over_map else TEXT)
	icon("next",px+230,height-58,TEXT,.62)

func pane(title,w,h):
	var x=center.x-w*.5
	var y=center.y-h*.5
	rect(x,y,w,h,Color("0c1a27fc"))
	rect(x,y,w,4,RED)
	for i in 3: cut(x+39+i*13,y+42,15,21,RED,7)
	txt(title,x+93,y+49,30)
	line(x+40,y+92,x+w-40,y+92,SOFT)
	return Vector2(x,y)

func _options():
	var help=g.panel=="help"
	var p=pane("操作说明" if help else "游戏设置",746,596)
	var x=p.x
	var y=p.y
	icon("close",x+692,y+52,RED if button("close",x+670,y+31,44,44) else WHITE)
	if help:
		var rows=[["W A S D","移动"],["鼠标左键","射击或近战"],["Shift","冲刺"],["鼠标右键","瞄准 / 特技 / 重击"],["空格 / Ctrl","连跳 / 蹲下、收腿"],["R","装填弹药"],["1 / 2 / 3","主武器 / 副武器 / 近战"],["Q / 滚轮","切回上把 / 轮换"],["F","强化或疾袭"],["E","血清 / 终局变身"],["Tab / Esc","战绩面板 / 暂停游戏"],["B","切换与配置背包"],["4 / 5 / G","投掷，左远投右近投"],["M / 滚轮","战术地图 / 换层"]]
		for i in rows.size():
			var xx=x+41+(i%2)*352
			var yy=y+120+(i/2)*41
			rect(xx,yy-16,109,33,Color("233748"))
			txt(rows[i][0],xx+54,yy-1,16,WHITE,.5)
			txt(rows[i][1],xx+127,yy-1,17,TEXT)
		line(x+40,y+401,x+706,y+401,SOFT)
		txt("人类",x+44,y+435,17,CYAN)
		txt("绿箱补血补弹，到金箱旁按 H 领枪。英雄按 V 切换装备。",x+119,y+435,17)
		txt("变异体",x+44,y+477,17,RED)
		txt("倒下 4 秒后重生。终极变异中感染 3 人可按 X 进化为母体。",x+119,y+477,17)
		txt("终极",x+44,y+519,17,GOLD)
		txt("普通变异体感染他人后 15 秒内按 E 注射血清，耗时 2 秒。",x+119,y+519,17)
		txt("血清每局一次。最后 45 秒血清失效，按 E 变身。",x+119,y+552,17)
	else:
		var opts=[["鼠标灵敏度","sens","%.1f"%g.sensitivity],["音效音量","vol","%d%%"%roundi(g.volume*100)],["全屏显示    F11","full","开" if g.fullscreen else "关"],["动态阴影与抗锯齿","quality","开" if g.quality else "关"],["镜头动效","motion","开" if g.motion else "关"],["准星颜色","aim","青色" if g.reticle else "白色"]]
		for i in opts.size():
			var yy=y+135+i*66
			txt(opts[i][0],x+48,yy,21)
			if i<2:
				for j in 2:
					var xx=x+468+j*177
					var hover=button(opts[i][1]+["-","+"][j],xx,yy-19,47,42)
					rect(xx,yy-19,47,42,RED if hover else Color("243644"))
					txt(["-","+"][j],xx+23,yy-1,26,WHITE,.5)
			else:
				var hover=button(opts[i][1],x+469,yy-19,222,42)
				rect(x+469,yy-19,222,42,RED if hover else Color("243644"))
			txt(opts[i][2],x+580,yy,20,WHITE,.5)
			line(x+45,yy+33,x+697,yy+33,SOFT)
		txt("设置自动保存在本机",center.x,y+545,16,TEXT,.5)

func _paused():
	var p=pane("游戏暂停",460,502)
	for i in 5:
		action(["resume","help","settings","again","menu"][i],["继续练习" if g.practice else "继续战斗","操作说明","游戏设置","重新开始","返回主菜单"][i],p.x+44,p.y+117+73*i,372,56,i==0)

func _result():
	var p=pane("本局战报",674,486)
	var x=p.x
	var y=p.y
	txt(("人类" if g.human_win else "变异体")+"胜利",center.x,y+162,58,CYAN if g.human_win else RED,.5)
	txt(g.map_title+"   /   "+("终极变异" if g.ultimate else "经典变异")+"   /   "+("已变异" if g.player.infected else "人类幸存"),center.x,y+224,17,TEXT,.5)
	var totals=g.player.stats+[str(int(g.survival))+" 秒",g.player.merit()]
	for i in 5:
		var xx=x+91+i*123
		txt(["击杀","感染","总伤害","存活时间","积分"][i],xx,y+268,17,TEXT,.5)
		txt(totals[i],xx,y+309,27,GOLD if i==4 else WHITE,.5)
	txt("持刀斩杀   %d 次        额外积分   +%d        最高攻击力   %d%%"%[g.knife_kills,30*g.knife_kills,g.attack_percent],center.x,y+355,16,GOLD,.5)
	action("menu","返回主菜单",x+44,y+385,245,62,false)
	action("again","再来一局",x+307,y+385,323,62)

func _radar_footprint(r:Rect2,view:Transform2D,offset:Vector2):
	# The 78 px dial has 48 sides. Inside the inscribed circle there is
	# no need to run polygon clipping. Discard subpixel tangencies on
	# the rim that would otherwise produce degenerate, undrawable slivers.
	var point=offset.clamp(r.position,r.end)
	if point.distance_squared_to(offset)>RADAR_RANGE*RADAR_RANGE: return PackedVector2Array()
	var quad=view*PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	for corner_point in quad:
		if corner_point.length_squared()<=(RADAR_RADIUS-.2)*(RADAR_RADIUS-.2): continue
		for part in Geometry2D.intersect_polygons(quad,rim):
			if part.size()>=3 and not Geometry2D.triangulate_polygon(part).is_empty():
				return part
		return PackedVector2Array()
	return quad

func _radar():
	var p=Vector2(101,100)
	var k=RADAR_SCALE
	var pos=g.player.position
	var offset=Vector2(pos.x,pos.z)
	draw_circle(p,81,Color("081319bd"),true,-1,true)
	draw_arc(p,79,0,TAU,80,Color("b1cacdcb"),1.5,true)
	draw_arc(p,39,0,TAU,64,Color("9ebfc334"),1,true)
	for j in 16:
		var u=Vector2.from_angle(j*PI*.125)
		draw_line(p+u*78,p+u*(71 if j%4==0 else 75),Color("b1cacd95"),1.2,true)
	# Clip the world footprint polygons to the rotating, player-centred disc.
	var view=Transform2D(g.yaw,Vector2.ZERO).scaled(Vector2.ONE*k)
	view.origin=-(view*offset)
	draw_set_transform(p)
	for r in g.map.footprints:
		var footprint=_radar_footprint(r,view,offset)
		if not footprint.is_empty(): draw_colored_polygon(footprint,Color("d2cfbf61"))
	draw_set_transform(Vector2.ZERO)
	for drop in g.supply:
		if drop.delay>0: continue
		var rel=view*Vector2(drop.pos.x,drop.pos.z)
		if rel.length()<74: icon("cross",p.x+rel.x,p.y+rel.y,Color("abf69b"),.29)
	if g.cache.available>0. and not g.player.infected:
		var beacon=view*Vector2(g.cache.pos.x,g.cache.pos.z)
		g.cache.marker(self,p+beacon.limit_length(70),7.9)
	for f in g.fighters:
		if not chart.known(g,f): continue
		var q=p+(view*Vector2(f.position.x,f.position.z)).limit_length(74)
		if f.alpha or f.hero: draw_circle(q,6.1,GOLD,false,1.45,true)
		draw_circle(q,4.4,INK,true,-1,true)
		draw_circle(q,3.4,RED if f.infected else CYAN,true,-1,true)
		if f.position.y>pos.y+1.7: line(q.x-2,q.y-6,q.x+2,q.y-6,WHITE,1.35)
	poly([p,p+Vector2(-35,-49),p+Vector2(35,-49)],Color("ffe08f30"))
	poly([p+Vector2(0,-9),p+Vector2(6,6),p+Vector2(0,3),p+Vector2(-6,6)],GOLD)
	var loc="南广场" if pos.z>8. else ("北集市" if pos.z< -7. else "拱门长街")
	if abs(pos.x)>8.: loc="西侧高台" if pos.x<0. else "东侧高台"
	if abs(pos.x)>15.: loc="西巷" if pos.x<0. else "东巷"
	if pos.y>2.85:
		if pos.z>16.: loc="南墙栈道"
		elif abs(pos.x)<8 and pos.z< -5: loc="北木桥"
		elif pos.y>4.3 and abs(pos.x)<10: loc="拱门顶"
	if g.has_drills: loc=g.map.location(pos)
	txt(loc+("    M 选路线" if g.practice or g.circuit.active else ("    M 选守点" if g.outpost.active else "   M")),p.x,197,15,WHITE,.5,true)

func _scoreboard():
	var p=pane("战绩面板",814,649)
	for i in 6:
		txt(["队员","身份","击杀","感染","伤害","积分"][i],p.x+[104,258,393,484,594,719][i],p.y+121,17,TEXT,.5)
	for f in g.fighters:
		var yy=p.y+162+f.id*39
		if f==g.player: rect(p.x+32,yy-17,750,36,Color("ffffff1c"))
		var c=RED if f.infected else CYAN
		txt(f.title,p.x+104,yy,17,WHITE,.5)
		txt(f.role(),p.x+258,yy,17,GOLD if f.hero else c,.5)
		for k in 3: txt(f.stats[k],p.x+[393,484,594][k],yy,17,WHITE,.5)
		txt(f.merit(),p.x+719,yy,17,GOLD,.5)

func _drill_hud():
	var data=g.courses()[g.drill]
	var total=data.heights.size()
	var done=g.progress==total
	var cx=center.x
	var end=height-30
	_crosshair()
	cut(cx-165,15,330,47,PLATE,8)
	txt("%02d  /  %02d"%[g.drill+1,g.courses().size()],cx-139,37,16,TEXT)
	txt(data.title,cx,36,22,WHITE,.5)
	txt("%d  /  %d"%[g.progress,total],cx+135,36,19,GOLD if done else CYAN,1)
	for i in total:
		var w=312./total
		rect(cx-156+i*w,61,w-4,4,(GOLD if done else CYAN) if i<g.progress else SOFT)
	cut(cx-226,end-52,452,64,PLATE,8)
	var lap=g.trial
	if lap.practice_from>=0:
		cut(cx-112,77,224,31,PLATE,6)
		txt("从第 %d 跳练习   不计纪录"%(lap.practice_from+1),cx,92,15,GOLD,.5)
	elif g.city and lap.began<0. and not g.coach.running:
		cut(19,218,166,32,PLATE,5)
		txt("M + 8",35,233,15,GOLD)
		txt("城顶环线",101,233,15,WHITE)
	txt(lap.hint(g),cx,end-34,17,GOLD if done else (RED if lap.failed else WHITE),.5)
	var keys="J   退出示范     T   回到起点     Y   换路线     C   守点对练" if g.coach.running else "J   看示范      T   重来      Y   换路线      C   守点对练"
	if lap.can_retry(g):
		keys="K   重练第 %d 跳      T   从头跑      J   看示范      Y   换路线"%(lap.retry_index+1)
		if g.frontier and lap.practice_from>=0: keys=keys.replace("看示范","单跳示范")
	txt(keys,cx,end-8,15,CYAN if lap.can_retry(g) else TEXT,.5)
	if lap.failed and not g.coach.running: lap.trace.draw(self,cx,end-223)
	if g.coach.running: g.coach.overlay(self)
	if not "xs" in data and lap.max_rise>.01:
		cut(29,end-84,195,32,PLATE,6)
		txt("起跳高度",49,end-69,15,TEXT)
		txt("%.2f m"%lap.max_rise,199,end-70,17,CYAN if lap.max_rise+.014>=lap.last_gap else GOLD,1)
	cut(29,end-49,195,60,PLATE,8)
	txt("落脚高度",49,end-32,15,TEXT)
	txt("%.2f m"%g.landed,199,end-33,18,CYAN,1)
	txt("移动速度",49,end-8,15,TEXT)
	txt("%.1f m/s"%Vector2(g.player.velocity.x,g.player.velocity.z).length(),199,end-9,17,WHITE,1)
	cut(width-224,end-49,195,60,PLATE,8)
	txt("分段" if lap.practice_from>=0 else "用时",width-202,end-32,15,TEXT)
	txt("%.2f 秒"%lap.seconds,width-52,end-33,18,GOLD if done else WHITE,1)
	txt("最佳",width-202,end-8,15,TEXT)
	txt("%.2f 秒"%lap.record.back() if lap.record else "—",width-52,end-9,17,GOLD,1)
	if not lap.failed and g.clock<lap.message_end:
		var note=lap.message
		if absf(lap.delta)>.005: note+="    %+.2f"%lap.delta
		var half=154 if lap.advice else 126
		var y=114 if lap.practice_from>=0 else 78
		cut(cx-half,y,half*2,33,PLATE,6)
		txt(note,cx,y+16,16,GOLD if done or lap.advice else WHITE,.5)
	if not done and not lap.failed: _goal_pin(lap)

func _goal_pin(lap):
	var target=lap.target+Vector3.UP*.26
	var rel=g.cam.to_local(target)
	var pin=g.cam.unproject_position(target) if rel.z<-.04 else Vector2(0 if rel.x<0. else width,center.y)
	var bottom=height-(184 if g.coach.running or (g.circuit.active and g.duel) else 148)
	pin=pin.clamp(Vector2(53,152),Vector2(width-53,bottom))
	if pin.x<205.: pin.y=maxf(pin.y,272.)
	if g.circuit.active and g.duel and pin.x>width-268.: pin.y=maxf(pin.y,247.)
	if pin.distance_to(center)<66: pin.y=center.y-75
	draw_circle(pin,15,Color("0a1c29ca"),true,-1,true)
	draw_arc(pin,15,0,TAU,24,GOLD,1.7,true)
	txt(g.progress+1,pin.x,pin.y,16,WHITE,.5)
	if pin.x==53. or pin.x==width-53.:
		var d=Vector2.RIGHT*(-1 if pin.x==53. else 1)
		poly([pin+d*19-Vector2.UP*6,pin+d*26,pin+d*19+Vector2.UP*6],GOLD)
	else:
		poly([pin+Vector2(-6,18),pin+Vector2(6,18),pin+Vector2(0,25)],GOLD)

func _lap_hud():
	var c=g.circuit
	var lap=g.trial
	var total=c.NAMES.size()
	var done=g.progress==total
	var cx=center.x
	var cy=center.y
	var practice=g.practice
	var end=height-30 if practice else height-86
	var title="城顶环线" if practice else "环线追逐"
	var name="完成" if done else c.NAMES[g.progress]
	cut(cx-214,13,428,50,PLATE,8)
	txt(title,cx-194,36,20,GOLD)
	line(cx-95,26,cx-95,49,SOFT)
	txt("%d / %d   %s"%[mini(total,g.progress+1),total,name],cx-76,37,17,WHITE)
	txt("%.2f 秒"%lap.seconds,cx+196,36,20,CYAN,1.)
	for i in total: rect(cx-208+i*60,62,56,4,CYAN if i<g.progress else (GOLD if g.progress==i else SOFT))
	var best="%.2f 秒"%lap.record[-1] if lap.record else "—"
	cut(width-250,18,228,77,PLATE,6)
	txt("完成圈数",width-231,40,16,TEXT)
	txt("%02d"%c.laps,width-44,39,19,WHITE,1.)
	txt("最快单圈",width-231,71,16,TEXT)
	txt(best,width-44,71,18,GOLD,1.)
	if not practice:
		var f=g.fighters[1]
		var dist=f.position.distance_to(g.player.position)
		var cue=("母体" if f.alpha else "变异体")+"    %.1f 米"%dist
		if f.respawn>0.: cue="复活    %.1f 秒"%f.respawn
		elif lap.began<0.: cue=g.outpost.lane()+("截路" if g.outpost.alternate else "追击")
		cut(width-250,103,228,119,PLATE,6)
		txt(cue,width-138,124,17,RED if dist<5. and f.respawn<=0. else CYAN,.5)
		txt("V   换来路    Z   换对手",width-138,151,15,TEXT,.5)
		txt("一爪感染" if g.lethal_claws else "常规感染",width-138,176,15,GOLD,.5)
		txt("斩杀 %02d    无伤破防 %02d"%[g.knife_kills,g.cuts_stopped],width-138,203,15,CYAN,.5)
	if c.stopped:
		rect(0,0,width,height,Color("06131f6c"))
		cut(cx-226,cy-98,452,196,Color("091924f1"),12.)
		txt(c.summary,cx,cy-62,26,RED,.5)
		txt("完成 %d 圈    本圈 %d / %d    %.2f 秒"%[c.laps,g.progress,total,lap.seconds],cx,cy-13,19,WHITE,.5)
		line(cx-182,cy+17,cx+182,cy+17,SOFT)
		txt("T    再跑一次        M    查看路线",cx,cy+55,19,CYAN,.5)
		if c.summary=="掉下屋顶" and not lap.trace.tip.is_empty():
			cut(cx-226,cy+107,452,41,PLATE,6)
			txt(lap.trace.tip,cx,cy+126,18,GOLD,.5)
		return
	if not practice and g.clock<g.drill_until:
		txt(g.drill_hint,cx,93,17,GOLD,.5,true)
	elif g.clock<c.until or g.clock<lap.message_end:
		var note=c.summary if g.clock<c.until else lap.message
		if g.clock>=c.until and absf(lap.delta)>.005: note+="    %+.2f"%lap.delta
		cut(cx-139,81,278,34,PLATE,6)
		txt(note,cx,98,17,GOLD if g.clock<c.until else WHITE,.5)
	if not done: _goal_pin(lap)
	var hint=lap.hint(g)
	if not practice and lap.began<0.: hint="移动即开始追逐    3 持刀    右键重击"
	cut(cx-212,end-46,424,58,PLATE,8)
	txt(hint,cx,end-30,16,WHITE,.5)
	var controls="J   看示范     C   开启追逐     T   重来"
	if g.coach.running: controls="J   退出示范     C   开启追逐     T   重来"
	elif not practice: controls="C   单人练习     Y   换刀     T   重来"
	txt(controls,cx,end-7,15,CYAN,.5)
	if practice:
		_crosshair()
		if g.coach.running: g.coach.overlay(self)

# Cue the most urgent visible wind-up. A head-height label alone can go
# past the top of the window as a leaping mother lands next to a defender.
func incoming(p,viewport:Vector2):
	if not g.finale or p.respawn>0.: return []
	var urgent=INF
	var result=[]
	for f in g.fighters:
		if not (f.hero if p.infected else f.alpha): continue
		var stage=f.tactics.threat(f,p) if p.infected else f.pounce.warning(f,p)
		if stage<0.: continue
		var blade=f.tactics.mode==f.tactics.SWORD
		var seconds=f.tactics.CUT_HIT if blade else f.tactics.AIM_TIME
		if not p.infected: seconds=f.pounce.windup+f.pounce.RUN_TICKS/60.+f.pounce.duration
		var left=(1.-stage)*seconds
		if left>=urgent: continue
		var chest=f.position+Vector3.UP*1.2
		if g.cam.is_position_behind(chest) or not g.sightline(g.cam.position,chest): continue
		var on_screen=g.cam.unproject_position(chest)
		if not Rect2(Vector2.ZERO,viewport).has_point(on_screen): continue
		urgent=left
		result=[blade,stage,on_screen]
	return result

func _danger(p):
	var cue=incoming(p,size)
	if cue.is_empty(): return
	var side=-1 if cue[2].x<center.x-35. else 1
	var aim=clampf(cue[2].y,center.y-104.,center.y-56.)
	var x=clampf(cue[2].x+side*91.,66.,width-66.)
	x=maxf(x,center.x+98.) if side==1 else minf(x,center.x-98.)
	var y=aim
	var radius=51.
	cut(x-radius-4,y-18,radius*2+8,36,Color("250f16ed"),6)
	var at=Vector2(x-side*(radius+7),y)
	poly([at+Vector2(-side*7,0),at+Vector2(0,-5),at+Vector2(0,5)],GOLD)
	txt(("巨剑横扫" if cue[0] else "榴弹瞄准") if p.infected else "母体飞扑",x,y-4,18,GOLD,.5)
	rect(x-46,y+11,92,4,INK)
	rect(x-46,y+11,92*cue[1],4,RED)

func _game():
	var p=g.player
	if not p: return
	var cx=center.x
	var cy=center.y
	var col=RED if p.infected else (GOLD if p.hero else CYAN)
	var low=p.hp<=p.max_hp*.33
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false,Color(1.,.06,.01,.78*g.harm_time+(.32 if low else 0.)))
	var scoped=Kit.is_scope(g.weapon_id()) and g.ads>.83 and p.respawn<=0.
	if scoped: _scope(smoothstep(.83,.964,g.ads))
	var stamp_age=g.stamp_age()
	Slash.draw(self,center,stamp_age,g.blade_streak,g.sfx.personal.picture(stamp_age,Slash.DURATION))
	if g.harm_time>0 and p.respawn<=0:
		var a=g.harm_angle-PI*.5
		draw_arc(center,111,a-.42,a+.42,24,Color(1.,.16,.05,g.harm_time*1.65),7,true)
		var v=Vector2.from_angle(a)
		poly([center+v*130,center+v.rotated(.092)*112,center+v.rotated(-.092)*112],RED)
	# Teammate and hostile markers stay occluded behind solid cover.
	if p.respawn<=0:
		for f in g.fighters:
			if f==p or f.respawn>0: continue
			var pos=f.position+Vector3.UP*(2.54 if f.alpha else 2.24)
			if g.cam.is_position_behind(pos) or not g.sightline(g.cam.position,f.position+Vector3.UP*1.2): continue
			if g.cam.position.distance_to(pos)>28: continue
			var pix=g.cam.unproject_position(pos)
			if not Rect2(Vector2.ZERO,size).has_point(pix): continue
			if scoped and pix.distance_to(center)>height*.408: continue
			var x=pix.x
			var y=pix.y
			var c=RED if f.infected else CYAN
			if f.infected==p.infected:
				txt(f.title,x,y-9,14,WHITE,.5,true)
				poly([Vector2(x-5,y+3),Vector2(x+5,y+3),Vector2(x,y+9)],c)
			elif f.hurt>0. or f.chill>0. or f.position.distance_to(p.position)<13.:
				rect(x-28,y,56,6,INK)
				rect(x-27,y+1,54*f.hp/f.max_hp,4,c)
				if f.protection>0. and f.infected:
					rect(x-27,y+1,54*clampf(f.protection/1.2,0.,1.),4,Color("9ce7ff"))
					txt("保护",x,y-16,14,Color("b0ecff"),.5,true)
				elif f.stunned>0: txt("眩晕",x,y-16,14,GOLD,.5,true)
				elif f.guard_time>0.: txt("重刀破防",x,y-16,14,CYAN,.5,true)
				elif f.anchored: txt("金甲" if f.fracture<=0. else "碎甲 %.1f"%f.fracture,x,y-16,14,GOLD,.5,true)
				elif f.chill>0: txt("减速",x,y-16,14,CYAN,.5,true)
				if f.shield>0: rect(x-27,y-4,54*f.shield/180.,3,Color("83bbff"))
	_radar()
	if not scoped: g.cache.status(self,g)
	if g.circuit.active:
		_lap_hud()
		if g.practice or g.circuit.stopped: return
	elif g.practice:
		_drill_hud()
		return
	elif g.intercept.active:
		g.intercept.draw(self,g)
	elif g.duel:
		cut(cx-194,10,388,44,PLATE,7)
		txt("守点对练" if g.outpost.active else ("疾袭反制" if g.rush_drill else "刀战特训"),cx-166,31,19,GOLD)
		txt("斩杀  %02d"%g.knife_kills,cx-37,31,18,CYAN)
		txt("失守  %02d"%g.defeats,cx+80,31,18,WHITE)
		var wait=g.fighters[1].respawn
		if g.clock<g.drill_until: txt(g.drill_hint,cx,78,17,GOLD,.5,true)
		elif wait>0: txt("复活    %.1f 秒       T 重来    Y 换刀"%wait,cx,78,17,WHITE,.5,true)
		elif g.rush_drill:
			var enemy=g.fighters[1]
			var gap=p.position.distance_to(enemy.position)
			var state="准备   %.1f 秒"%enemy.protection if enemy.protection>0. else ("重刀打断疾袭" if enemy.guard_time>0. else "继续追击")
			txt(state+"    距离 %.2f 米"%gap,cx,78,17,CYAN if enemy.guard_time>0. else WHITE,.5,true)
		else: txt("左键轻击    右键重击    Y 下一把    Shift + Y 上一把    T 重来",cx,78,16,WHITE,.5,true)
		cut(width-249,20,225,41,PLATE,6)
		txt("Z   普通对练" if g.rush_drill else "Z   练习反制母体疾袭",width-138,40,16,GOLD,.5)
		if g.rush_drill:
			txt("无伤破防   %02d"%g.cuts_stopped,width-48,84,17,CYAN,1.,true)
			txt("T 重来    Y 换刀",width-48,113,16,WHITE,1.,true)
		if g.outpost.active:
			var widget=139 if g.rush_drill else 76
			cut(width-249,widget,225,100,PLATE,6)
			txt(g.outpost.station[0]+"   /   "+g.outpost.lane()+"来袭",width-137,widget+23,17,CYAN,.5)
			txt("V   换进攻方向",width-137,widget+53,16,WHITE,.5)
			txt("C   返回跳箱",width-137,widget+78,16,TEXT,.5)
	else:
		cut(cx-149,9,93,39,Color("0c3145d1"),8)
		cut(cx+56,9,93,39,Color("621c18c9"),8)
		cut(cx-62,9,125,39,Color("0d131adb"),8)
		icon("shield",cx-122,28,CYAN,.73)
		icon("bio",cx+122,28,RED,.73)
		txt("%02d"%g.humans,cx-88,27,21,WHITE,.5)
		txt("%02d"%g.mutants,cx+88,27,21,WHITE,.5)
		var sec=g.seconds_left()
		txt("%02d:%02d"%[sec/60,sec%60],cx,26,24,RED if sec<=10 else WHITE,.5)
		var mode=("终极时刻" if g.finale else "终极变异") if g.ultimate else "经典变异"
		txt(mode+("   /   一爪感染" if g.lethal_claws else ""),cx,64,14,GOLD if g.finale or g.lethal_claws else WHITE,.5,true)
	for i in (0 if g.duel else g.feed.size()):
		var f=g.feed[i]
		if f[3]<g.clock: continue
		var yy=46+i*35
		var xx=width-149
		cut(xx-112,yy-14,231,31,Color("06111eba"),5)
		txt(f[0],xx-31,yy,15,RED if f[2] else CYAN,1.)
		icon("bio" if f[2] else "target",xx,yy,WHITE,.69)
		txt(f[1],xx+31,yy,15,CYAN if f[2] else RED)
	if g.countdown>0:
		cut(cx-173,135,346,51,PLATE)
		txt("变异倒计时",cx-23,159,23,WHITE,.5)
		txt(ceili(g.countdown),cx+77,157,32,GOLD,.5)
		txt(["抢占高台，保护队友","即将成为母体，靠近人群","随机阵营，留意身边的队友"][g.initial_team],cx,210,17,WHITE,.5,true)
	elif g.announce_time>0 and g.clock-g.slash_time>1.1:
		cut(cx-208,132,416,48,PLATE)
		txt(g.announcement,cx,154,20,WHITE,.5)
	if p.respawn>0:
		cut(cx-160,cy-38,320,66,PLATE)
		txt("重生倒计时     %d"%ceili(p.respawn),cx,cy-8,28,RED,.5)
	else:
		_crosshair()
		if g.finale: _danger(p)
	# Keep the strike clear. The feed already names the defeated target.
	for i in g.toasts.size():
		var msg=g.toasts[i]
		if msg[1]>g.clock and stamp_age>=Slash.DURATION:
			txt(msg[0],cx,cy+119+i*31,21,GOLD,.5,true)
	var h=height-34
	cut(21,h-46,255,62,Color("0a1420c9"),8)
	icon("cross",52,h-21,RED if low else col,.88)
	txt(ceili(p.hp),77,h-25,29,WHITE)
	txt(p.role(),251,h-23,16,col,1)
	rect(40,h+1,211,6,SOFT)
	rect(40,h+1,211*p.hp/p.max_hp,6,RED if low else col)
	if p.guard_time>0. and p.respawn<=0.:
		cut(25,h-148,201,27,PLATE,6)
		txt("疾袭护盾   %.1f s"%p.guard_time,43,h-135,15,CYAN)
		rect(34,h-122,181*p.guard_time/p.RUSH_GUARD,3,CYAN)
	if p.anchored and p.respawn<=0.:
		var armor="金甲 · 免疫击退" if p.fracture<=0. else "金甲   %.1f s"%p.fracture
		cut(25,h-115,201,28,PLATE,6)
		icon("shield",48,h-100,GOLD,.69)
		txt(armor,68,h-100,16,GOLD)
	if p.shield>0:
		var blue=Color("90caff")
		icon("shield",48,h-68,blue,.69)
		txt("护盾  "+str(ceili(p.shield)),68,h-68,16,blue,0,true)
	if not p.infected:
		cut(25,h-85,223,34,PLATE,6)
		txt("攻击力",42,h-70,16,TEXT)
		txt("%d%%"%g.attack_percent,108,h-70,19,GOLD)
		for k in 5:
			cut(172+k*12,h-75,11,13,GOLD if g.attack_percent>=130+k*30 else SOFT,3)
		cut(width-407,h-85,380,34,PLATE,6)
		txt("B  英雄" if g.hero_kit else ("B  补给" if g.cache.equipped else "B  背包 0%d"%(g.bag+1)),width-390,h-69,15,TEXT)
		txt("4  %s × %d"%[Kit.LABELS[g.payload],g.grenades],width-290,h-69,15,GOLD if g.grenades>0 else TEXT)
		txt("5  %s × %d"%[Kit.LABELS[g.backup_throw()],g.pouch],width-46,h-69,15,CYAN if g.pouch>0 else TEXT,1.)
		if g.weapon==4: rect(width-155 if g.belt_active else width-290,h-55,105,2,CYAN if g.belt_active else GOLD)
	cut(cx-96,h-27,192,40,Color("0a1420ba"),6)
	rect(cx-80,h-19,23,23,WHITE)
	txt("F",cx-68,h-8,16,INK,.5)
	txt(("护盾疾袭" if p.alpha else "疾袭") if p.infected else "战斗强化",cx-45,h-9,15)
	var boosted=p.run_time if p.infected else g.boost
	txt("生效" if boosted>0 else ("就绪" if p.special<=0 else "%ds"%ceili(p.special)),cx+74,h-9,15,col if p.special<=0 or boosted>0 else TEXT,1.)
	if p.respawn<=0:
		if g.finale and not p.ascended and (not p.infected or p.alpha):
			cut(cx-146,h-85,292,39,PLATE)
			txt("[ E ]   "+("狂化为终极母体" if p.infected else "变身为人类英雄"),cx,h-68,18,GOLD,.5)
		elif g.cure_time>0:
			txt("注射中   %.1f s"%g.cure_time,cx,h-76,18,GOLD,.5,true)
			rect(cx-98,h-54,196,6,PLATE)
			rect(cx-98,h-54,196.*(1.-g.cure_time/2.),6,CYAN)
		elif g.serum>0:
			cut(cx-145,h-85,290,39,PLATE)
			txt("[ E ]   血清复原     %.1f s"%g.serum,cx,h-68,18,GOLD,.5)
		elif p.hero and g.ultimate:
			cut(cx-147,h-73,294,33,PLATE,6)
			txt("V    切回作战背包" if g.hero_kit else "V    领用榴弹炮与巨剑",cx,h-58,16,GOLD,.5)
	cut(width-290,h-46,265,62,Color("0a1420c9"),8)
	var id=g.weapon_id()
	txt(Kit.nameplate(id),width-263,h-22,16,GOLD if id in Kit.HERO else WHITE)
	if g.weapon<2:
		var spec=Kit.GUNS[id]
		var mode=Kit.ALT.get(id,"")
		if mode!="":
			cut(width-272,h-119,237,28,PLATE,6)
			var detail=""
			var tone=GOLD
			match mode:
				"scatter","launcher":
					var count=g.aux.amount(id)
					detail="右键    %s    × %d"%["榴弹" if mode=="launcher" else "霰弹",count]
					if count==0: tone=RED
				"selector": detail="右键切换     "+("三连发" if g.aux.selected.get(id,false) else "连射")
				"draw":
					detail="右键    松开发射" if g.aux.trigger else "按住右键    蓄力"
					if g.aux.trigger: draw_arc(center,27.,-PI*.5,-PI*.5+TAU*g.aux.tension,40,GOLD,3.,true)
				"bayonet": detail="右键    刺刀突刺"
			txt(detail,width-154,h-106,14,tone,.5)
		elif spec.effect=="cell":
			cut(width-240,h-119,199,28,PLATE,6)
			txt("整盘供弹    拾取补给装填",width-141,h-106,14,CYAN,.5)
		elif spec.effect=="split":
			cut(width-274,h-119,239,28,PLATE,6)
			txt("左键 / 右键  独立开火    双键齐射",width-153,h-106,14,Color("ffbe9b"),.5)
		elif spec.effect in ["ripple","arc"]:
			cut(width-220,h-119,186,28,PLATE,6)
			var count=6 if spec.effect=="ripple" else 4
			var charge=g.ballistics.actions.get(id,0)%count
			txt("贯穿" if count==6 else "电弧",width-204,h-106,14,CYAN)
			for k in count: cut(width-150+k*100./count,h-111,100./count-3,11,CYAN if k<charge else SOFT,2)
		if id in ["ember","frost"] or spec.effect=="spin":
			var n=5 if id=="ember" else 8
			var heat=g.ember_shots%5 if id=="ember" else roundi(g.spin*8)
			var tone=Color("ff934f") if id=="ember" else CYAN
			cut(width-220,h-119,186,28,PLATE,6)
			txt(("燃爆就绪" if heat==4 else "燃爆弹") if id=="ember" else "预热",width-207,h-106,14,tone)
			for i in n:
				var on=i<heat or (heat==4 and id=="ember")
				cut(width-136+float(i)*87./n,h-111,87./n-1,11,tone if on else SOFT,2)
		var current=g.mag[g.weapon]
		var low_ammo=current<maxi(1,mini(8,ceili(g.stock[g.weapon]*.22)))
		txt(current,width-111,h-25,31,RED if low_ammo else WHITE,1.)
		txt("/  %d"%g.reserve[g.weapon] if spec.effect!="cell" else "余量",width-54,h-21,16,TEXT,1.)
		rect(width-265,h+1,211,5,SOFT)
		rect(width-265,h+1,211.*current/g.stock[g.weapon],5,RED if low_ammo else col)
		if g.reload_time>0:
			txt("换弹中",cx,cy+72,16,WHITE,.5,true)
			rect(cx-72,cy+92,144,6,PLATE)
			rect(cx-72,cy+92,144.*(1.-g.reload_time/g.reload_max),6,CYAN)
		elif low_ammo:
			txt("[ R ]  换弹" if g.reserve[g.weapon]>0 else "寻找绿色补给箱",cx,cy+71,16,GOLD,.5,true)
	elif g.weapon==5:
		var ready=g.missiles.cooldown<=0.
		var progress=1.-g.missiles.cooldown/g.missiles.LOCKOUT
		if g.windup>0.: progress=1.-g.windup/g.missiles.CHARGE
		var color=Color("e291ff")
		rect(width-265,h+1,211,5,SOFT)
		rect(width-265,h+1,211*progress,5,color)
		txt(("蓄力" if g.windup>0. else "左键发射") if ready else "%.1f 秒"%g.missiles.cooldown,width-55,h-23,16,color,1.)
		txt("3    切回利爪",width-55,h-69,16,WHITE,1.,true)
		if g.windup>0.:
			draw_arc(center,23.,-PI*.5,-PI*.5+TAU*progress,36,color,2.8,true)
	elif g.weapon==3 and p.alpha and p.ascended:
		txt("2   蚀星",width-55,h-23,16,Color("e291ff"),1.)
	elif g.weapon==3 and not p.alpha and g.ultimate:
		txt("X  进化母体" if p.can_promote() else "感染  %d / %d"%[p.infections,p.PROMOTION_TARGET],width-55,h-23,16,GOLD if p.can_promote() else WHITE,1.)
		cut(width-278,h-85,244,31,PLATE,6)
		txt("进化后无法使用血清" if p.can_promote() else "感染三人可进化为母体",width-156,h-70,15,TEXT,.5)
	elif g.weapon==4: txt("左远投   右近投",width-55,h-23,15,GOLD,1.)
	else: txt("右键突刺" if Kit.gesture(id)=="knife" else "右键重击",width-55,h-23,16,col,1.)
	if g.scores and g.state=="active": _scoreboard()

func _crosshair():
	var gap=6+g.kick*5+g.sprint*4
	var color=WHITE if g.reticle==0 else CYAN
	if g.ads<.8:
		for n in 4:
			var d=Vector2.from_angle(n*PI*.5)
			draw_line(center+d*gap,center+d*(gap+9),INK,3.7,true)
			draw_line(center+d*gap,center+d*(gap+9),color,1.8,true)
	draw_circle(center,2.35,INK,true,-1,true)
	draw_circle(center,1.5,color,true,-1,true)
	if g.hit_time>0:
		var c=RED if g.hit_fatal else (GOLD if g.hit_crit else WHITE)
		for n in 4:
			var d=Vector2.from_angle(n*PI*.5+PI*.25)
			draw_line(center+d*10,center+d*21,c,3,true)
		if g.hit_fatal and g.clock-g.slash_time<.25:
			# Slide clear of the head and the green contact flash, without
			# moving the crosshair. Draw just one number for an axe sweep.
			var rise=smoothstep(0.,.25,.25-g.hit_time)
			var x=center.x+56+21*rise
			var y=center.y-28-38*rise
			var size_px=24+roundi(4.*sin(PI*rise))
			txt("%d"%g.last_damage,x,y,size_px,Color("ffdf83"),0,true)
		else:
			txt("%d"%g.last_damage,center.x+27,center.y-49+g.hit_time*70,20,c,0,true)

func _scope(opacity:float):
	var radius=height*.446
	var cx=center.x
	var cy=center.y
	var black=Color(.003,.006,.008,.995*opacity)
	# A ring wider than the diagonal masks the corners at any aspect ratio.
	var thickness=size.length()*.56
	draw_arc(center,radius+thickness*.5,0.,TAU,192,black,thickness,true)
	for j in 10:
		draw_arc(center,radius-2.6-j*2.4,0.,TAU,144,Color(.007,.044,.047,.61*opacity*(1.-j/10.)),3.6,true)
	draw_arc(center,radius+5.,0.,TAU,142,Color(.28,.34,.315,.47*opacity),1.14,true)
	for j in 4:
		var d=Vector2.from_angle(j*PI*.5)
		var t=d.orthogonal()
		draw_line(center+d*radius*.355,center+d*radius,black,4.7,true)
		draw_line(center+d*5.,center+d*radius*.392,black,1.21,true)
		for k in range(1,7):
			var p=center+d*radius*.053*k
			var span=6.4 if k%2==0 else 3.4
			draw_line(p+t*span,p-t*span,black,1.54,true)
		if j==1:
			for k in range(1,4):
				txt(str(k*2),cx+14,cy+radius*.106*k,12,black)
	for k in 36:
		var d=Vector2.from_angle(k*TAU/36)
		draw_line(center+d*(radius+9.),center+d*(radius+14.),Color(.41,.55,.52,opacity*.62),1.45,true)
	draw_circle(center,3.1,Color(1.,.156,.044,opacity))
