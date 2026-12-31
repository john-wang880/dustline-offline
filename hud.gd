extends Control
const Optics=preload("res://optics.gd")
const EquipmentHud=preload("res://equipment_hud.gd")
const Combat=preload("res://combat_hud.gd")
const Front=preload("res://front.gd")
const Slash=preload("res://slash.gd")
const Medal=preload("res://streak_medal.gd")
const Locker=preload("res://locker.gd")
const Kit=preload("res://loadouts.gd")
var locker=Locker.new()
var strains=preload("res://strain_panel.gd").new()
var atlas=preload("res://atlas.gd").new()
var briefing=preload("res://briefing.gd").new()
var chart=preload("res://field_map.gd").new()
var viewer=preload("res://showroom.gd").new()
var demo=preload("res://hand_lab.gd").new()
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
const Mothers=preload("res://mother_tags.gd")
const Radar=preload("res://field_radar.gd")
var radar
const RADAR_RADIUS=Radar.R
const RADAR_SCALE=Radar.SCALE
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
	if g.panel=="settings" and g.tuning.pointer(self,g,event): return
	if g.panel=="locker" and locker.handle(g,event): return
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	if g.state=="active": return
	for key in buttons:
		if buttons[key].has_point(event.position):
			activate(key)
			buttons.clear()
			return

func activate(key):
	if g.panel=="showroom":
		demo.command(g,key)
		return
	g.sfx.play("select",.6)
	if g.panel=="console":
		g.console.command(g,key)
		return
	if g.panel=="settings" and g.tuning.command(g,key): return
	if g.panel=="strain":
		strains.command(g,key)
		return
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
	if g.state=="menu" and key.begins_with("bot_"):
		var tier=g.series.TIERS.find(key.substr(4))
		if tier>=0:
			g.series.arsenal=tier
			g.apply_options()
		return
	if g.state=="menu" and key in ["starters-","starters+"]:
		if not (g.ultimate and g.final_start.selected): g.tuning.command(g,key)
		return
	if g.state=="menu" and key.begins_with("players_"):
		var amount=int(key.substr(8))
		if amount in g.series.SIZES:
			g.series.size=amount
			g.rules.starters=g.rules.opening(amount)
			g.apply_options()
		return
	if g.state=="menu" and key.begins_with("rounds_"):
		var count=int(key.substr(7))
		if count in g.series.LENGTHS and not (g.ultimate and g.final_start.selected):
			g.series.length=count
			g.apply_options()
		return
	match key:
		"personal":
			g.sfx.personal.enabled=not g.sfx.personal.enabled
			g.apply_options()
		"strain": strains.open(g)
		"play": g.start()
		"entry": g.final_start.change_entry(g)
		"intercept": g.intercept.open(g)
		"again":
			if g.state=="end" and g.series.has_next(): g.next_round()
			elif g.strain.trial: g.strain.try_now(g)
			elif g.intercept.active: g.intercept.restart(g,true)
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
		"settings": g.tuning.open(g)
		"help": g.panel=key
		"team": g.initial_team=(g.initial_team+1)%3
		"locker": g.locker()
		"ultimate","classic":
			g.ultimate=key=="ultimate"
			if not g.ultimate: g.final_start.selected=false
		"briefing":
			if g.state=="menu" and g.ultimate and g.final_start.selected: g.panel="briefing"
		"period":
			if g.state=="menu" and g.ultimate: g.final_start.selected=not g.final_start.selected
		"block","learn":
			if g.state!="menu": return
			if key=="block": g.block_enabled=not g.block_enabled
			else: g.pursuit_model.enabled=not g.pursuit_model.enabled
			g.apply_options()
		"claw_rule":
			if g.state!="menu": return
			g.lethal_claws=not g.lethal_claws
		"sound": g.volume=0. if g.volume>0. else .72
		"calls": g.sfx.calls_enabled=not g.sfx.calls_enabled
		"full": g.set_fullscreen(not g.is_fullscreen())
		"quality": g.quality=not g.quality
		"motion": g.motion=not g.motion
		"field_animation": g.field_animation=not g.field_animation
		"aim": g.reticle=1-g.reticle
		"vol+","vol-": g.volume=clampf(snappedf(g.volume+(.1 if key=="vol+" else -.1),.1),0.,1.)
	if key in ["team","ultimate","classic","claw_rule","sound","calls","full","quality","motion","field_animation","aim","vol+","vol-"]: g.apply_options()

func action(id,label,x,y,w,h,primary=true):
	if primary:
		Front.primary(self,id,label,x,y,w,h)
		return
	var hover=button(id,x,y,w,h)
	Front.panel(self,x,y,w,h,Front.HOT if hover else Front.PANEL,Front.DIM,GOLD if hover else Front.EDGE)
	txt(label,x+w*.5,y+h*.46,22,WHITE,.5)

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
	else:
		if not g.console.flying: _game()
		elif g.player: Mothers.paint(self,g)
		if g.state=="active":
			g.console.status(self,g)
			g.tuning.feedback(self,g)
	if g.state=="active" and g.map_open and not g.scores: chart.draw(self,g)
	if g.scores and g.state in ["active","end"] and g.panel=="":
		_scoreboard()
		return
	if g.finishing(): return
	if g.state in ["paused","end"] or g.panel!="":
		buttons.clear()
		rect(0,0,width,height,Color("05101cbe"))
		if g.panel=="locker": locker.draw(self,g)
		elif g.panel=="showroom": demo.draw(self,g)
		elif g.panel=="briefing": briefing.draw(self,g)
		elif g.panel=="atlas": atlas.draw(self,g)
		elif g.panel=="strain": strains.draw(self,g)
		elif g.panel=="console": g.console.draw(self,g)
		elif g.panel!="": _options()
		elif g.state=="paused": _paused()
		else: _result()
	var hover=false
	for key in buttons:
		if buttons[key].has_point(pointer): hover=true
	var shape=Input.CURSOR_POINTING_HAND if hover else Input.CURSOR_ARROW
	if Input.get_current_cursor_shape()!=shape and g.state!="active": Input.set_default_cursor_shape(shape)

func _menu():
	Front.room(self,g)
	if g.ultimate: strains.tag(self,g)
	var short_round=g.ultimate and g.final_start.selected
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
	if g.panel=="help":
		preload("res://field_manual.gd").draw(self,g)
		return
	g.tuning.draw(self,g)

func _paused():
	var p=pane("游戏暂停",460,502)
	for i in 5:
		action(["resume","help","settings","again","menu"][i],["继续练习" if g.practice else "继续战斗","操作说明","对局设置    F2","重新开始","返回主菜单"][i],p.x+44,p.y+117+73*i,372,56,i==0)

func _result():
	var series=g.series
	var more=series.has_next()
	var complete=series.limit>1 and not more
	var label="全场战报" if complete else "第 %d / %d 回合"%[series.number,series.limit] if more else "技能试用" if g.strain.trial else "终局战报"
	var p=pane(label,728,534)
	var x=p.x
	var y=p.y
	var victors=series.winning_side(g)
	txt(g.map_title+"    /    "+("终极变异" if g.ultimate else "经典变异"),x+684,y+51,17,TEXT,1.)
	var ink=CYAN if victors else Front.EMBER
	var pulse=1.-clampf((g.t-g.end_at)/.44,0.,1.)
	txt(("人类" if victors else "变异体")+("赢得比赛" if complete else "胜利"),center.x,y+129,40,ink,.5)
	txt("HUMANS WIN" if victors else "MUTANTS WIN",center.x,y+170,20,WHITE,.5)
	for side in [-1.,1.]:
		var edge=center.x+side*(100.+pulse*pulse*44.)
		line(edge+side*16,y+171,edge+side*96,y+171,Color(ink,.26),1.5)
		for i in 2:
			var a=edge+side*i*7
			line(a,y+165,a+side*4,y+177,Color(ink,.92-i*.49),3.)
	txt("人类   %d"%series.humans,center.x-111,y+212,22,CYAN,.5)
	txt("VS",center.x,y+212,17,Front.COOL,.5)
	txt("%d   变异体"%series.infected,center.x+111,y+212,22,Front.EMBER,.5)
	var summary="个人获胜  %d / %d 回合"%[series.wins,series.limit] if complete else "本局身份     "+g.player.role()
	txt(summary,center.x,y+255,16,TEXT,.5)
	var total=series.score(g.player)
	var stats=total.slice(0,3) if complete else g.player.stats.duplicate()
	stats.append(int(roundf(series.survival if complete else g.survival)))
	stats.append(total[3] if complete else g.player.merit())
	rect(x+44,y+285,640,87,Color("ffffff09"))
	for i in 5:
		var xx=x+108+i*128
		txt(["击杀","感染","伤害","生存秒数","积分"][i],xx,y+307,16,Front.COOL,.5)
		txt(stats[i],xx,y+342,24,GOLD if i==4 else WHITE,.5)
	var count=series.cuts if complete else g.knife_kills
	txt("刀杀   %d 次        额外积分   +%d        最高攻击力   %d%%"%[count,30*count,series.peak if complete else g.attack_percent],center.x,y+398,16,GOLD,.5)
	action("menu","返回主菜单",x+44,y+431,245,62,false)
	action("again","下一回合   %d"%ceili(series.wait) if more else "再来一场",x+307,y+431,377,62)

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
	if not radar: radar=Radar.new()
	var pos=g.player.position
	var loc="南广场" if pos.z>8. else ("北集市" if pos.z< -7. else "拱门长街")
	if abs(pos.x)>8.: loc="西侧高台" if pos.x<0. else "东侧高台"
	if abs(pos.x)>15.: loc="西巷" if pos.x<0. else "东巷"
	if pos.y>2.85:
		if pos.z>16.: loc="南墙栈道"
		elif abs(pos.x)<8 and pos.z< -5: loc="北木桥"
		elif pos.y>4.3 and abs(pos.x)<10: loc="拱门顶"
	if g.has_drills: loc=g.map.location(pos)
	for post in g.map.strongpoints:
		if post.contains(pos):
			loc=post.title
			break
	radar.paint(self,g,loc)

func _scoreboard():
	var roster=g.series.ranking(g.fighters)
	var step=32 if roster.size()>12 else 38
	var depth=181+roster.size()*step
	var x=center.x-460
	var y=center.y-depth*.5
	var mine=0
	for i in roster.size():
		if roster[i][0]==g.player: mine=i
	if roster.is_empty(): return
	rect(0,0,width,height,Color("02081177"))
	Front.panel(self,x,y,920,depth,Color("162c40f9"),Color("071421fa"),Front.EDGE,17.)
	cut(x+20,y,232,4,CYAN,3)
	cut(x+256,y,28,4,Front.EMBER,3)
	cut(x+289,y,10,4,Front.EMBER,3)
	txt("全场积分榜",x+34,y+39,31,WHITE)
	txt("第 %d / %d 回合"%[g.series.number,g.series.limit],x+226,y+41,17,Front.COOL)
	txt("人类  %d 胜"%g.series.humans,x+418,y+40,17,CYAN,.5)
	txt("变异体  %d 胜"%g.series.infected,x+534,y+40,17,Front.EMBER,.5)
	cut(x+619,y+12,269,57,Color("f5bd4920"),14.)
	txt("我的排名",x+661,y+39,15,GOLD,.5)
	txt("#%02d"%(mine+1),x+729,y+37,29,WHITE,.5)
	line(x+773,y+22,x+765,y+58,Color(GOLD,.37),1.5)
	txt("%d 分"%roster[mine][1][3],x+822,y+38,22,GOLD,.5)
	var cols=[61,155,279,369,442,529,628,723,841]
	rect(x+22,y+81,876,36,Color("040e19bb"))
	for i in 9:
		txt(["名次","队员","当前身份","击杀","感染","伤害","连杀","本回合","总分"][i],x+cols[i],y+98,16,GOLD if i==8 else CYAN if i==6 else Front.COOL,.5)
	var end=y+120+roster.size()*step
	rect(x+787,y+117,111,end-y-117,Color("ffcf740b"))
	for index in roster.size():
		var row=roster[index]
		var f=row[0]
		var stats=row[1]
		var yy=y+120+index*step+step*.5
		var top=yy-step*.5
		var c=Front.EMBER if f.infected else CYAN
		if f==g.player:
			rect(x+22,top,876,step-1,Color("43eadc32"))
			rect(x+22,top,4,step-1,CYAN)
			cut(x+199,yy-9,8,18,CYAN,5)
		elif index%2==1: rect(x+22,top,876,step-1,Color("b5dffa0a"))
		var rank=x+cols[0]
		if index<3:
			var medal=[GOLD,Color("d3e9f5"),Color("e89a71")][index]
			poly([Vector2(rank-16,yy-12),Vector2(rank+16,yy-12),Vector2(rank+13,yy+6),Vector2(rank,yy+14),Vector2(rank-13,yy+6)],medal)
			txt(index+1,rank,yy-2,17,INK,.5)
		else: txt("%02d"%(index+1),rank,yy-1,16,Front.COOL,.5)
		txt(f.title,x+cols[1],yy-1,18,WHITE,.5)
		var state="复活  %.1f"%f.respawn if f.respawn>0. and not f.eliminated else f.role()
		if f.injection>0.: state="注射  %.1f"%f.injection
		txt(state,x+cols[2],yy-1,16,Front.COOL if f.eliminated else GOLD if f.hero else c,.5)
		for k in 3: txt(stats[k],x+cols[k+3],yy-1,17,WHITE,.5)
		var chain=g.round_chain(f)
		txt(chain,x+cols[6],yy-1,17,CYAN if chain else Front.COOL,.5)
		txt(row[2],x+cols[7],yy-1,17,Front.COOL,.5)
		txt(stats[3],x+cols[8],yy-1,20,GOLD,.5)
	line(x+22,end+4,x+898,end+4,Front.EDGE)
	txt("击杀 +10     感染 +15     刀杀额外 +30     每 200 伤害 +1",x+35,end+30,16,Front.COOL)
	txt("连杀只在新回合清零",x+616,end+30,16,GOLD,.5)
	txt("松开 TAB 返回",x+882,end+30,16,CYAN,1.)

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
		txt("斩杀 %02d    无伤命中 %02d"%[g.knife_kills,g.cuts_stopped],width-138,203,15,CYAN,.5)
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
	if p.eliminated:
		Mothers.paint(self,g)
		Front.clock(self,g,cx)
		Front.panel(self,cx-211,height-130,422,96,Combat.TOP,Combat.DARK,Combat.BORDER,12.)
		txt("被刀杀   本回合出局",cx,height-108,19,Front.EMBER,.5)
		var label="等待队友复活"
		if g.watching>=0:
			var ally=g.fighters[g.watching]
			label="观战    %s      %d / %d" % [ally.title,ceili(ally.hp),ceili(ally.max_hp)]
		txt(label,cx,height-79,19,WHITE,.5)
		txt("空格 / 鼠标左右键   切换队友",cx,height-52,15,TEXT,.5)
		EquipmentHud.team(self,g)
		return
	var col=RED if p.infected else (GOLD if p.hero else CYAN)
	var low=p.hp<=p.max_hp*.33
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false,Color(1.,.06,.01,.78*g.harm_time+(.32 if low else 0.)))
	var scoped=Kit.is_scope(g.weapon_id()) and g.ads>.83 and p.respawn<=0.
	if scoped:
		var opacity=smoothstep(.83,.964,g.ads)
		if g.weapon_id()=="A106": Optics.wide(self,g,opacity)
		else: _scope(opacity)
		if g.scope_level>0:
			var x=center.x+height*.176
			var y=center.y+height*.227
			cut(x-30,y-14,60,28,Color("061015",.84*opacity),6)
			txt("8×" if g.scope_level==2 else "4×",x,y-1,18,Color(GOLD,opacity),.5)
	var stamp_age=g.stamp_age()
	Medal.stamp(self,g,center,stamp_age,g.sfx.personal.picture(stamp_age,Slash.DURATION))
	if g.harm_time>0 and p.respawn<=0:
		var a=g.harm_angle-PI*.5
		draw_arc(center,111,a-.42,a+.42,24,Color(1.,.16,.05,g.harm_time*1.65),7,true)
		var v=Vector2.from_angle(a)
		poly([center+v*130,center+v.rotated(.092)*112,center+v.rotated(-.092)*112],RED)
	var gate_target=strains.locked(g) if g.strain.active==g.strain.GATE and p.special<=0. else null
	# Teammate and hostile markers stay occluded behind solid cover.
	if p.respawn<=0:
		for f in g.fighters:
			if f==p or f.alpha or f.respawn>0 or f.hidden_from(p): continue
			var pos=f.position+Vector3.UP*2.24
			if g.cam.is_position_behind(pos) or not g.sightline(g.cam.position,f.position+Vector3.UP*1.2): continue
			if g.cam.position.distance_to(pos)>28: continue
			var pix=g.cam.unproject_position(pos)
			if not Rect2(Vector2.ZERO,size).has_point(pix): continue
			if scoped and (absf(pix.y-center.y)>height*.315 or absf(pix.x-center.x)>width*.348 if g.weapon_id()=="A106" else pix.distance_to(center)>height*.408): continue
			var x=pix.x
			var y=pix.y
			var c=RED if f.infected else CYAN
			if f.infected==p.infected:
				if gate_target==f: continue
				txt(f.title,x,y-9,14,WHITE,.5,true)
				poly([Vector2(x-5,y+3),Vector2(x+5,y+3),Vector2(x,y+9)],c)
			elif f.hurt>0. or f.chill>0. or f.snared>0. or f.howled>0. or f.position.distance_to(p.position)<13.:
				rect(x-28,y,56,6,INK)
				rect(x-27,y+1,54*f.hp/f.max_hp,4,c)
				if f.protection>0. and not f.infected:
					rect(x-27,y+1,54*clampf(f.protection/1.2,0.,1.),4,Color("9ce7ff"))
					txt("保护",x,y-16,14,Color("b0ecff"),.5,true)
				elif f.snared>0.: txt("封枪 %.1f"%maxf(f.snared,.1),x,y-16,14,g.strain.COLOR[g.strain.SNARE],.5,true)
				elif f.howled>0.: txt("迟缓 %.1f"%maxf(f.howled,.1),x,y-16,14,g.strain.COLOR[g.strain.HOWL],.5,true)
				elif f.stunned>0: txt("眩晕",x,y-16,14,GOLD,.5,true)
				elif f.chill>0 or f.stagger>.07: txt("减速",x,y-16,14,CYAN,.5,true)
		Mothers.paint(self,g,scoped)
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
		txt("守点对练" if g.outpost.active else ("护盾对练" if g.rush_drill else "刀战特训"),cx-166,31,19,GOLD)
		txt("斩杀  %02d"%g.knife_kills,cx-37,31,18,CYAN)
		txt("失守  %02d"%g.defeats,cx+80,31,18,WHITE)
		var wait=g.fighters[1].respawn
		if g.clock<g.drill_until: txt(g.drill_hint,cx,78,17,GOLD,.5,true)
		elif wait>0: txt("复活    %.1f 秒       T 重来    Y 换刀"%wait,cx,78,17,WHITE,.5,true)
		elif g.rush_drill:
			var enemy=g.fighters[1]
			var gap=p.position.distance_to(enemy.position)
			var state="准备   %.1f 秒"%(1.2-enemy.time_alive) if enemy.time_alive<1.2 else ("母体护盾" if enemy.guard_time>0. else "继续追击")
			txt(state+"    距离 %.2f 米"%gap,cx,78,17,CYAN if enemy.guard_time>0. else WHITE,.5,true)
		else: txt("左键轻击    右键重击    Y 下一把    Shift + Y 上一把    T 重来",cx,78,16,WHITE,.5,true)
		cut(width-249,20,225,41,PLATE,6)
		txt("Z   普通对练" if g.rush_drill else "Z   练习迎击母体",width-138,40,16,GOLD,.5)
		if g.rush_drill:
			txt("无伤命中   %02d"%g.cuts_stopped,width-48,84,17,CYAN,1.,true)
			txt("T 重来    Y 换刀",width-48,113,16,WHITE,1.,true)
		if g.outpost.active:
			var widget=139 if g.rush_drill else 76
			cut(width-249,widget,225,100,PLATE,6)
			txt(g.outpost.station[0]+"   /   "+g.outpost.lane()+"来袭",width-137,widget+23,17,CYAN,.5)
			txt("V   换进攻方向",width-137,widget+53,16,WHITE,.5)
			txt("C   返回跳箱",width-137,widget+78,16,TEXT,.5)
	else:
		Front.clock(self,g,cx)
	EquipmentHud.team(self,g)
	EquipmentHud.streak(self,g)
	if g.countdown>0:
		cut(cx-173,135,346,51,PLATE)
		txt("变异倒计时",cx-23,159,23,WHITE,.5)
		txt(ceili(g.countdown),cx+77,157,32,GOLD,.5)
		txt("开局 %d 名变异体    ·    "%g.outbreak.booked.size()+["抢占高台，保护队友","即将成为母体，靠近人群","随机阵营，留意周围"][g.initial_team],cx,210,17,WHITE,.5,true)
	elif g.announce_time>0 and g.clock-g.slash_time>Slash.DURATION:
		cut(cx-208,132,416,48,PLATE)
		txt(g.announcement,cx,154,20,WHITE,.5)
	if p.infected: strains.battle(self,g)
	if p.respawn>0:
		cut(cx-160,cy-38,320,66,PLATE)
		if g.cure_time>0.:
			txt("恢复人类    %.1f 秒"%g.cure_time,cx,cy-8,25,CYAN,.5)
		else: txt("重生倒计时     %d"%ceili(p.respawn),cx,cy-8,28,RED,.5)
	else:
		_crosshair()
		if g.finale: _danger(p)
	var h=height-34
	Combat.vitals(self,g,h,col,low)
	Combat.personal(self,g,h)
	if p.guard_time>0. and p.respawn<=0.:
		cut(25,h-148,201,27,PLATE,6)
		txt("减伤 50%%   %.1f s"%p.guard_time,43,h-135,15,CYAN)
		rect(34,h-122,181*p.guard_time/(p.RUSH_GUARD if g.duel else p.ward_length),3,CYAN)
	if p.anchored and p.respawn<=0.:
		var armor="金甲 · 减速减弱" if p.fracture<=0. else "金甲   %.1f s"%p.fracture
		cut(25,h-115,201,28,PLATE,6)
		icon("shield",48,h-100,GOLD,.69)
		txt(armor,68,h-100,16,GOLD)
	if p.shield>0:
		var blue=Color("90caff")
		icon("shield",48,h-68,blue,.69)
		txt("护盾  "+str(ceili(p.shield)),68,h-68,16,blue,0,true)
	Combat.ability(self,g,h)
	if p.respawn<=0:
		if g.can_evolve():
			cut(cx-146,h-85,292,39,PLATE)
			txt("[ E ]   "+("狂化为终极母体" if p.infected else "变身为人类英雄"),cx,h-68,18,GOLD,.5)
		elif g.cure_time>0:
			var used=1.-g.cure_time/g.INJECTION_TIME
			Front.panel(self,cx-144,h-91,288,49,Combat.TOP,Combat.DARK,Color(CYAN,.39))
			icon("cross",cx-117,h-71,CYAN,.63)
			txt("正在注射解药",cx-91,h-73,17,WHITE)
			txt("%.1f 秒"%g.cure_time,cx+118,h-73,16,CYAN,1.)
			rect(cx-124,h-53,248,5,SOFT)
			rect(cx-124,h-53,248.*used,5,CYAN)
		elif g.serum>0:
			Combat.antidote(self,g,cx,h)
		elif p.returning:
			Front.panel(self,cx-144,h-91,288,49,Combat.TOP,Combat.DARK,Color(CYAN,.39))
			icon("shield",cx-117,h-71,CYAN,.65)
			txt("无敌   隐身   加速" if p.concealed else "无敌   加速",cx-91,h-73,17,WHITE)
			txt("%.1f 秒"%(ceilf(p.protection*10.)*.1),cx+118,h-73,16,CYAN,1.)
			rect(cx-124,h-53,248,5,SOFT)
			rect(cx-124,h-53,248.*p.protection/p.RETURN_COVER,5,CYAN)
	EquipmentHud.draw(self,g,h)

func _crosshair():
	var gap=6+g.kick*5+g.sprint*4
	var color=WHITE if g.reticle==0 else CYAN
	if g.ads<.8:
		for n in 4:
			var d=Vector2.from_angle(n*PI*.5)
			draw_line(center+d*gap,center+d*(gap+9),INK,3.7,true)
			draw_line(center+d*gap,center+d*(gap+9),color,1.8,true)
	var item=g.weapon_id()
	if item=="A108": Optics.mark(self,g)
	var illuminated=item in Optics.LASERS and Optics.laser(self,g,item)
	if not illuminated and (g.ads<.83 or not Kit.is_scope(item)):
		draw_circle(center,2.35,INK,true,-1,true)
		draw_circle(center,1.5,color,true,-1,true)
	if g.hit_time>0:
		var age=.25-g.hit_time
		var push=1.-smoothstep(.012,.108,age)
		var fade=1.-smoothstep(.156,.25,age)
		var blade=g.hit_fatal and g.clock-g.slash_time<.25
		var tone=Color("ff5038") if g.hit_fatal else GOLD if g.hit_crit else CYAN if g.hit_armor else WHITE
		var inner=7.+push*(8. if g.hit_fatal else 4.)
		var extent=inner+(15. if g.hit_fatal else 10.)+push*5.
		for n in 4:
			var d=Vector2.from_angle(n*PI*.5+PI*.25)
			var side=d.orthogonal()*(2.62 if g.hit_fatal else 1.84)
			var a=center+d*inner
			var b=center+d*extent
			draw_line(a-d,b,Color(INK,.87*fade),5.4,true)
			poly([a-side,a+side,b+d*2],Color(tone,fade))
			draw_line(a,a+d*4.,Color(WHITE,fade),1.4,true)
			if (g.hit_crit or blade) and push>.01:
				draw_line(b+d*5.,b+d*(5.2+push*10.),Color(GOLD,push),2.6,true)
		var rise=smoothstep(0.,.25,age)
		var px=center.x+(53 if blade else 32)+18.*rise
		var py=center.y-33.-(39. if blade else 27.)*rise
		var size_px=(25 if g.hit_fatal else 21)+roundi(5.*push)
		txt(g.last_damage,px,py,size_px,Color(GOLD if blade or g.hit_crit else tone,fade),0,true)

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
