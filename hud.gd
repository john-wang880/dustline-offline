extends Control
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
var hot=""
var buttons={}
var width=1440.
var height=810.
var center=Vector2(720,405)
var pointer=Vector2.ZERO
var grad=GradientTexture2D.new()
var shade=GradientTexture2D.new()

func init(match_game):
	g=match_game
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
	if not event is InputEventMouseButton or not event.pressed or event.button_index!=MOUSE_BUTTON_LEFT: return
	if g.state=="active": return
	for key in buttons:
		if buttons[key].has_point(event.position):
			activate(key)
			buttons.clear()
			return

func activate(key):
	g.sfx.play("select",.6)
	match key:
		"play": g.start()
		"again": g.start()
		"resume": g.resume()
		"menu": g.go_menu()
		"exit": get_tree().quit()
		"close": g.panel=""
		"settings","help": g.panel=key
		"ultimate","classic": g.ultimate=key=="ultimate"
		"sound": g.volume=0. if g.volume>0. else .72
		"full": g.fullscreen=not g.fullscreen
		"quality": g.quality=not g.quality
		"aim": g.reticle=1-g.reticle
		"vol+","vol-": g.volume=clampf(snappedf(g.volume+(.1 if key=="vol+" else -.1),.1),0.,1.)
		"sens+","sens-": g.sensitivity=clampf(snappedf(g.sensitivity+(.1 if key=="sens+" else -.1),.1),.2,2.5)
	if key in ["ultimate","classic","sound","full","quality","aim","vol+","vol-","sens+","sens-"]: g.apply_options()

func action(id,label,x,y,w,h,primary=true):
	var hover=button(id,x,y,w,h)
	cut(x,y,w,h, (Color("ff6c36") if hover else RED) if primary else (Color("3c515e") if hover else Color("203341")),h*.15)
	txt(label,x+w*.5,y+h*.46,30 if h>65 else 22,WHITE,.5)
	if primary:
		for i in 2: icon("next",x+w-61+i*16+(5 if hover else 0),y+h*.5,Color(1,1,1,.5+.5*i),1.04)
		line(x+13,y+1,x+w-1,y+1,Color("ff9d6c"),1.8)

func _draw():
	if g==null: return
	width=size.x
	height=size.y
	center=size*.5
	pointer=get_local_mouse_position()
	buttons.clear()
	if g.state=="menu": _menu()
	else: _game()
	if g.state in ["paused","end"] or g.panel!="":
		buttons.clear()
		rect(0,0,width,height,Color("05101cbe"))
		if g.panel!="": _options()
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
	txt("感染后可使用血清，最后 30 秒进入终极时刻。" if g.ultimate else "人类坚守到最后，变异体需要感染所有人。",x,by+95,17,TEXT)
	action("play","开始战斗",x-5,by+141,432,76)
	var opts=[["help","keys","操作说明",0],["settings","gear","游戏设置",156],["exit","exit","退出游戏",310]]
	for op in opts:
		var xx=x+op[3]
		var yy=by+264
		var color=WHITE if not button(op[0],xx-4,yy-17,121,39) else RED
		icon(op[1],xx+12,yy,color,.88)
		txt(op[2],xx+36,yy-1,17,color)
	var px=width-241
	cut(px,height-79,188,43,Color("091522bd"),7)
	icon("pin",px+29,height-57,RED,.87)
	txt("日灼要塞",px+50,height-59,18,WHITE)
	for i in 3: cut(px+141+i*9,height-64,10,14,Color(1,1,1,.25+i*.27),5)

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
		var rows=[["W A S D","移动"],["鼠标左键","射击或近战"],["Shift","冲刺"],["鼠标右键","瞄准"],["Space","跳跃"],["R","装填弹药"],["1 / 2 / 3","步枪 / 手枪 / 战术刀"],["Q / 滚轮","切换武器"],["F","强化或疾袭"],["E","使用血清"],["Tab","战绩面板"],["Esc","暂停游戏"]]
		for i in rows.size():
			var xx=x+41+(i%2)*352
			var yy=y+131+(i/2)*46
			rect(xx,yy-16,109,33,Color("233748"))
			txt(rows[i][0],xx+54,yy-1,16,WHITE,.5)
			txt(rows[i][1],xx+127,yy-1,17,TEXT)
		line(x+40,y+401,x+706,y+401,SOFT)
		txt("人类",x+44,y+435,17,CYAN)
		txt("守到计时结束。触碰青色补给箱恢复生命和弹药。",x+119,y+435,17)
		txt("变异体",x+44,y+477,17,RED)
		txt("近身挥爪感染人类。被击倒后，等待 4 秒重生。",x+119,y+477,17)
		txt("终极",x+44,y+519,17,GOLD)
		txt("普通变异体感染他人后，有 6 秒可用血清变回人类。",x+119,y+519,17)
		txt("血清每局一次。最后 30 秒双方进化，血清失效。",x+119,y+552,17)
	else:
		var opts=[["鼠标灵敏度","sens","%.1f"%g.sensitivity],["音效音量","vol","%d%%"%roundi(g.volume*100)],["全屏显示    F11","full","开" if g.fullscreen else "关"],["动态阴影与抗锯齿","quality","开" if g.quality else "关"],["准星颜色","aim","青色" if g.reticle else "白色"]]
		for i in opts.size():
			var yy=y+147+i*79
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
			line(x+45,yy+42,x+697,yy+42,SOFT)
		txt("设置自动保存在本机",center.x,y+545,16,TEXT,.5)

func _paused():
	var p=pane("游戏暂停",460,502)
	for i in 5:
		action(["resume","help","settings","again","menu"][i],["继续战斗","操作说明","游戏设置","重新开始","返回主菜单"][i],p.x+44,p.y+117+73*i,372,56,i==0)

func _result():
	var p=pane("本局战报",674,486)
	var x=p.x
	var y=p.y
	txt(("人类" if g.human_win else "变异体")+"胜利",center.x,y+162,58,CYAN if g.human_win else RED,.5)
	txt("日灼要塞   /   "+("终极变异" if g.ultimate else "经典变异")+"   /   "+("已变异" if g.player.infected else "人类幸存"),center.x,y+224,17,TEXT,.5)
	for i in 4:
		var xx=x+107+i*153
		txt(["击杀","感染","总伤害","存活时间"][i],xx,y+281,17,TEXT,.5)
		txt(g.player.stats[i] if i<3 else str(int(g.survival))+" 秒",xx,y+325,29,WHITE,.5)
	action("menu","返回主菜单",x+44,y+385,245,62,false)
	action("again","再来一局",x+307,y+385,323,62)

func _radar():
	var p=Vector2(39,34)
	var k=3.44
	var w=k*48.
	rect(p.x-5,p.y-5,w+10,w+10,Color("061626be"))
	draw_rect(Rect2(p,Vector2.ONE*w),Color("bbddde9c"),false,1.3)
	for j in 3:
		var d=(j+1)*w*.25
		line(p.x+d,p.y,p.x+d,p.y+w,Color("cff5ff21"))
		line(p.x,p.y+d,p.x+w,p.y+d,Color("cff5ff21"))
	p+=Vector2.ONE*k*24
	for foot in g.map.footprints:
		var r=foot.intersection(Rect2(-23,-23,46,46))
		if r.has_area():
			draw_rect(Rect2(r.position*k+p,r.size*k),Color("c0d0d65b"))
	for drop in g.supply:
		if drop.delay<=0:
			var q=p+Vector2(drop.pos.x,drop.pos.z)*k
			icon("cross",q.x,q.y,Color("90e3ae"),.28)
	for f in g.fighters:
		if f.respawn>0 or f==g.player: continue
		var q=p+Vector2(f.position.x,f.position.z)*k
		var c=(RED if f.infected else CYAN)
		draw_circle(q,4.5,INK,true,-1,true)
		draw_circle(q,3.4,c,true,-1,true)
	var me=p+Vector2(g.player.position.x,g.player.position.z)*k
	var d=Vector2.UP.rotated(-g.yaw)
	var ortho=d.rotated(PI*.5)
	poly([me,me+d*23+ortho*16,me+d*23-ortho*16],Color("ffed945b"))
	poly([me+d*8,me-d*6-ortho*6,me-d*3,me-d*6+ortho*6],GOLD)
	var pos=g.player.position
	var loc="南广场" if pos.z>8. else ("北集市" if pos.z< -7. else "拱门长街")
	if abs(pos.x)>8.: loc="西侧高台" if pos.x<0. else "东侧高台"
	if abs(pos.x)>15.: loc="西巷" if pos.x<0. else "东巷"
	txt(loc,p.x,225,16,WHITE,.5,true)

func _scoreboard():
	var p=pane("战绩面板",730,649)
	for i in 5:
		txt(["队员","阵营","击杀","感染","伤害"][i],p.x+[83,245,403,501,615][i],p.y+121,17,TEXT,.5)
	for f in g.fighters:
		var yy=p.y+162+f.id*39
		if f==g.player: rect(p.x+32,yy-17,666,36,Color("ffffff1c"))
		var c=RED if f.infected else CYAN
		txt(f.title,p.x+83,yy,17,WHITE,.5)
		txt("变异体" if f.infected else "人类",p.x+245,yy,17,c,.5)
		for k in 3: txt(f.stats[k],p.x+[403,501,615][k],yy,17,WHITE,.5)

func _game():
	var p=g.player
	if not p: return
	var cx=center.x
	var cy=center.y
	var col=RED if p.infected else CYAN
	var low=p.hp<=p.max_hp*.33
	draw_texture_rect(shade,Rect2(Vector2.ZERO,size),false,Color(1.,.06,.01,.78*g.harm_time+(.32 if low else 0.)))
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
			if g.cam.is_position_behind(pos) or not g.clear(g.cam.position,pos-Vector3.UP*.67): continue
			if g.cam.position.distance_to(pos)>28: continue
			var pix=g.cam.unproject_position(pos)
			if not Rect2(Vector2.ZERO,size).has_point(pix): continue
			var x=pix.x
			var y=pix.y
			var c=RED if f.infected else CYAN
			if f.infected==p.infected:
				txt(f.title,x,y-9,14,WHITE,.5,true)
				poly([Vector2(x-5,y+3),Vector2(x+5,y+3),Vector2(x,y+9)],c)
			elif f.hurt>0. or f.position.distance_to(p.position)<13.:
				rect(x-28,y,56,6,INK)
				rect(x-27,y+1,54*f.hp/f.max_hp,4,c)
	_radar()
	cut(cx-183,24,110,51,Color("0d3746ed"),10)
	cut(cx+73,24,110,51,Color("692c2aed"),10)
	cut(cx-76,24,155,51,PLATE,10)
	icon("shield",cx-148,49,CYAN,.94)
	icon("bio",cx+148,49,RED,.94)
	txt("%02d"%g.humans,cx-109,47,25,WHITE,.5)
	txt("%02d"%g.mutants,cx+108,47,25,WHITE,.5)
	var sec=ceili(maxf(0.,g.remain))
	txt("%02d : %02d"%[sec/60,sec%60],cx,47,27,RED if sec<=10 else WHITE,.5)
	txt(("终极时刻" if g.finale else "终极变异") if g.ultimate else "经典变异",cx,94,16,GOLD if g.finale else WHITE,.5,true)
	for i in g.feed.size():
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
		txt("抢占高台，保护队友",cx,210,17,WHITE,.5,true)
	elif g.announce_time>0:
		cut(cx-208,132,416,48,PLATE)
		txt(g.announcement,cx,154,20,WHITE,.5)
	if p.respawn>0:
		cut(cx-160,cy-38,320,66,PLATE)
		txt("重生倒计时     %d"%ceili(p.respawn),cx,cy-8,28,RED,.5)
	else:
		_crosshair()
	for i in g.toasts.size():
		var msg=g.toasts[i]
		if msg[1]>g.clock: txt(msg[0],cx,cy+119+i*31,21,GOLD,.5,true)
	var h=height-50
	cut(32,h-57,314,77,PLATE,12)
	icon("cross",73,h-26,RED if low else col,1.1)
	txt(int(ceil(p.hp)),97,h-29,33,WHITE)
	var role=("变异母体" if p.alpha else "变异体") if p.infected else ("人类英雄" if p.hero else "人类守卫")
	txt(role,309,h-28,18,col,1)
	for i in 20:
		var xx=60+13*i
		cut(xx,h+1,12,9,Color("ffffff3b"),1.6)
		var pct=clampf(20.*p.hp/p.max_hp-i,0.,1.)
		if pct>0: cut(xx,h+1,12*pct,9,RED if low else col,1.6)
	cut(cx-102,h-30,204,46,PLATE,8)
	rect(cx-83,h-19,25,25,WHITE)
	txt("F",cx-70,h-8,16,INK,.5)
	txt("疾袭" if p.infected else "战斗强化",cx-44,h-9,16)
	var boosted=p.run_time if p.infected else g.boost
	txt("生效" if boosted>0 else ("就绪" if p.special<=0 else "%ds"%ceili(p.special)),cx+76,h-9,16,col if p.special<=0 or boosted>0 else TEXT,1.)
	if g.serum>0 and p.respawn<=0:
		cut(cx-158,h-91,316,48,PLATE)
		txt("[ E ]   血清复原     %.1f s"%g.serum,cx,h-69,20,GOLD,.5)
	cut(width-319,h-57,284,77,PLATE,12)
	txt(["K-07   突击步枪","P-14   手枪","战术短刀","变异利爪"][g.weapon],width-281,h-27,17,WHITE)
	if g.weapon<2:
		var current=g.mag[g.weapon]
		txt(current,width-141,h-27,35,RED if current<8 else WHITE)
		txt("/  %d"%g.reserve[g.weapon],width-58,h-23,16,TEXT,1.)
		rect(width-283,h+1,217,6,SOFT)
		rect(width-283,h+1,217.*current/g.STOCK[g.weapon],6,RED if current<8 else col)
		if g.reload_time>0:
			txt("换弹中",cx,cy+72,16,WHITE,.5,true)
			rect(cx-72,cy+92,144,6,PLATE)
			rect(cx-72,cy+92,144.*(1.-g.reload_time/g.reload_max),6,CYAN)
		elif current<8:
			txt("[ R ]  换弹" if g.reserve[g.weapon]>0 else "寻找青色补给箱",cx,cy+71,16,GOLD,.5,true)
	else: txt("近战",width-68,h-25,20,col,1.)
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
		txt("%d"%g.last_damage,center.x+27,center.y-49+g.hit_time*70,20,c,0,true)
