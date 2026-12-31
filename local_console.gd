extends RefCounted

# Offline match controls. Commands are parsed from this fixed vocabulary only.
# Nothing here is evaluated, forwarded to the OS, or saved with the loadout.
const Front=preload("res://front.gd")
const KEYS=["god","ammo","fly"]
const TITLES=["上帝模式","无限弹药","自由飞行"]
const NOTES=["免伤、免感染，不消耗防抓血清","弹匣、枪挂和投掷物不限量，射速不变","角色原地待命，镜头可自由观察全场"]
const SPEED=[3.,7.,14.,28.,48.]
var god=false
var ammo=false
var flying=false
var _previous=""
var _quick=false
var line=""
var result=""
var error=false
var eye=Vector3.ZERO
var azimuth=0.
var elevation=0.
var pace=2
var site=-1

func open(g):
	if g.state not in ["menu","paused","active"] or g.panel not in ["","settings"]: return
	_previous=g.panel
	_quick=g.state=="active"
	if _quick: g.pause()
	if _previous=="settings": g.tuning.end_drag(g)
	g.panel="console"
	g.hud.buttons.clear()
	line=""
	result=""
	error=false

func close(g):
	g.hud.buttons.clear()
	g.panel=_previous
	if _quick: g.resume()
	_quick=false

func refill(g):
	if not ammo: return
	g.full_ammo()
	g.grenades=1
	g.pouch=1
	if g.player:
		g.player.ray_cells=g.player.CELL_LIMIT
		g.player.cell_progress=0.

func _v(key):
	match key:
		"god": return god
		"ammo": return ammo
		"fly": return flying
	return god and ammo and flying

func execute(g,command:String):
	var args=command.strip_edges().to_lower().split(" ",false)
	error=false
	if args.is_empty(): return
	var key=args[0]
	if key=="help" and args.size()==1:
		result="god / ammo / fly / all   ·   加 on 或 off 指定开关，reset 全关"
		return
	if key=="reset" and args.size()==1:
		key="all"
		args.append("off")
	if (not key in KEYS and key!="all") or args.size()>2 or (args.size()==2 and args[1] not in ["on","off","0","1"]):
		error=true
		result="命令无效，输入 help 查看用法"
		return
	var enable=not _v(key) if args.size()==1 else args[1] in ["1","on"]
	var live=g.state!="menu" and g.player!=null
	if key in ["all","god"]: god=enable
	if key in ["all","ammo"]:
		ammo=enable
		if live: refill(g)
	if key in ["all","fly"] and flying!=enable:
		flying=enable
		if live:
			if flying: reset_view(g)
			else: return_view(g)
	var title="全部功能" if key=="all" else TITLES[KEYS.find(key)]
	result=title+("已开启" if enable else "已关闭")
	if flying and not god: result+="    飞行中角色仍会受到攻击"
	if not live and enable: result+="    进入对局生效"

func command(g,key):
	match key:
		"back","back_quick": close(g)
		"submit":
			execute(g,line)
			line=""
		_: execute(g,key)

func handle(g,e):
	var code=0
	if e is InputEventKey and e.pressed:
		code=e.physical_keycode if e.physical_keycode else e.keycode
		if code in [KEY_F3,KEY_QUOTELEFT,KEY_ASCIITILDE]:
			if not e.echo:
				if g.panel=="console": close(g)
				else: open(g)
			return true
	if g.panel=="console":
		if e is InputEventMouseButton: g.hud.menu_input(e)
		if not code or (e.echo and code!=KEY_BACKSPACE): return true
		if code==KEY_ESCAPE:
			close(g)
		elif code==KEY_BACKSPACE:
			line=line.left(-1)
		elif code in [KEY_ENTER,KEY_KP_ENTER]: command(g,"submit")
		elif line=="" and code in [KEY_0,KEY_1,KEY_2,KEY_3,KEY_4]:
			execute(g,["reset","god","ammo","fly","all on"][code-KEY_0])
		elif not (e.ctrl_pressed or e.meta_pressed or e.alt_pressed) and line.length()<28:
			var c=e.unicode
			if not c: c=e.keycode
			if (c>=65 and c<=90) or (c>=97 and c<=122) or (c>=48 and c<=57) or (c==32 and line!=""):
				line+=String.chr(c).to_lower()
		return true
	if not flying or g.state!="active": return false
	if e is InputEventKey and (e.keycode in [KEY_F2,KEY_TAB] or e.physical_keycode in [KEY_F2,KEY_TAB]): return false
	if code==KEY_V and not e.echo:
		site_view(g)
	elif code==KEY_R and not e.echo:
		reset_view(g)
	elif code==KEY_ESCAPE:
		flying=false
		return_view(g)
	elif e is InputEventMouseMotion:
		if Engine.get_process_frames()-g.mouse_capture_frame>2:
			var turn=e.screen_relative*.0022*g.sensitivity
			azimuth-=turn.x
			elevation=clampf(elevation-turn.y,-1.55,1.55)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: pace=mini(pace+1,SPEED.size()-1)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: pace=maxi(pace-1,0)
	return true

func reset_view(g):
	if not flying: return
	site=-1
	# A fixed follow offset can open inside the outer wall. Find an open
	# aerial view first and prefer seeing our own character from behind.
	var focus=g.player.position+Vector3.UP*1.25
	var map_bounds=g.hud.chart.extents-Vector2.ONE
	var best=-INF
	for offset in [0.,.73,-.73,1.55,-1.55,2.42,-2.42,PI]:
		var angle=g.yaw+offset
		var back=Vector3.BACK.rotated(Vector3.UP,angle)
		var candidate=focus+Vector3.UP*11.+back*8.5
		var weight=-absf(offset)
		if absf(candidate.x)>map_bounds.x or absf(candidate.z)>map_bounds.y: weight-=5.
		if g.clear(candidate,focus): weight+=10.
		if not g.clear(candidate+Vector3.UP*22.,candidate-Vector3.UP*.5): weight-=20.
		if weight<=best: continue
		best=weight
		eye=candidate
		azimuth=angle
		elevation=-.72
	g._input_mode(g.state=="active")
	move_camera(g,0.)

func site_view(g):
	site=(site+1)%g.map.strongpoints.size()
	var post=g.map.strongpoints[site]
	# Above the approach, with the entrance visible past the roof.
	var near_cloth=post.id=="city" and site==0
	eye=post.entry()+post.forward*(1.4 if near_cloth else -3.)+Vector3.UP*(7.7 if site==0 else 5.22)+post.side*(4.2 if near_cloth else 2.6)
	var dir=post.center.lerp(post.entry(),.27)-eye
	azimuth=atan2(-dir.x,-dir.z)
	elevation=atan2(dir.y,Vector2(dir.x,dir.z).length())
	move_camera(g,0.)

func return_view(g):
	g.player.local_body(false)
	g._input_mode(g.state=="active")
	g._camera(0.)

func move_camera(g,dt):
	var axis=Vector3(
		float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL)),
		float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
	eye+=axis.normalized().rotated(Vector3.UP,azimuth)*SPEED[pace]*minf(dt,.1)
	var bounds=g.hud.chart.extents+Vector2(5,5)
	eye=eye.clamp(Vector3(-bounds.x,.45,-bounds.y),Vector3(bounds.x,48.,bounds.y))
	g.cam.position=eye
	g.cam.rotation=Vector3(elevation,azimuth,0.)
	g.cam.fov=71.
	g.arms.hide()
	g.hands.hide()
	g.player.local_body(true)
	g.player.draw_actor(g.clock)

func status(h,g):
	if flying:
		Front.clock(h,g,h.center.x)
		var x=h.center.x
		var y=h.height-66
		Front.panel(h,x-375,y-26,750,71,Front.PANEL,Front.DIM)
		if site>=0 and site<g.map.strongpoints.size():
			var b=g.map.strongpoints[site]
			var color=preload("res://field_map.gd").COLORS[site]
			Front.panel(h,x-290,y-75,580,43,Front.PANEL,Front.DIM,color)
			h.txt("%d / 3    %s   ·   %s"%[site+1,b.title,b.hint],x,y-54,17,color,.5)
		h.txt("自由飞行    %d m/s      高度  %.1f m     /     %s"%[SPEED[pace],eye.y,g.player.role()],x,y-7,19,h.GOLD,.5)
		h.txt("WASD  平移    空格 / Ctrl  升降    滚轮  调速    V  下一守点    R  本人    Esc  返回",x,y+22,16,h.TEXT,.5)
	if not (god or ammo or flying): return
	var s="F3"+("   无敌" if god else "")+("   无限弹药" if ammo else "")+("   飞行" if flying else "")
	var w=h.FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+28.
	var x=20. if flying else 110.-w*.5
	var y=20. if flying else 224.
	h.cut(x,y,w,26,Color("081521e8"),7)
	h.txt(s,x+w*.5,y+12,15,h.GOLD,.5)

func draw(h,g):
	var p=h.pane("本地控制台",824,619)
	var x=p.x+40.
	var y=p.y
	h.txt("F3    /    仅限本人",x+248,y+51,16,Front.COOL)
	h.icon("close",x+722,y+50,h.RED if h.button("back",x+701,y+28,44,44) else h.WHITE)
	h.txt("只对当前游戏有效，重启后全部关闭",x,y+120,17,Front.COOL)
	for i in 3:
		var id=KEYS[i]
		var enabled=_v(id)
		var yy=y+148+i*75
		var hover=h.button(id,x,yy,744,66)
		var col=h.CYAN if enabled else Front.COOL
		Front.panel(h,x,yy,744,66,Front.HOT if hover else Front.PANEL,Front.DIM,col if hover or enabled else Front.EDGE,9.)
		h.rect(x+18,yy+18,30,30,Color("0a1725"))
		h.txt(str(i+1),x+33,yy+32,18,col,.5)
		h.txt(TITLES[i],x+66,yy+31,21,h.WHITE)
		h.txt(NOTES[i],x+195,yy+32,16,Front.COOL)
		h.txt(id,x+564,yy+32,16,col,.5)
		h.txt("开启" if enabled else "关闭",x+624,yy+32,16,col)
		h.rect(x+676,yy+23,48,20,Color("103f42") if enabled else Color("354757"))
		h.rect(x+(701 if enabled else 678),yy+25,21,16,col)
	h.txt("命令行",x,y+398,18,h.WHITE)
	h.txt("例   god on     ·     ammo off     ·     fly     ·     help",x+744,y+398,16,Front.COOL,1.)
	Front.panel(h,x,y+421,618,49,Color("030d16"),Front.DIM,Front.EDGE)
	h.txt(">",x+16,y+444,21,h.CYAN)
	h.txt(line+("_" if fmod(g.t,1.)<.6 else ""),x+44,y+444,19,h.WHITE)
	h.action("submit","执行",x+628,y+421,116,49,false)
	h.txt(result if result!="" else "按 1、2、3 单独切换，或输入命令后回车",x,y+494,16,Front.EMBER if error else h.GOLD)
	h.action("all on","4    全开",x,y+531,165,51,false)
	h.action("reset","0    全关",x+178,y+531,165,51,false)
	h.action("back_quick","返回   Esc",x+542,y+531,202,51)
