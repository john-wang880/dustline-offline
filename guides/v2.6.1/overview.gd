extends "res://tests/trials.gd"
# Generate both guides from the shipped maps. Record the default loadout at
# the game's physics frequency, using the J coach and the C defender spawn.
const SIZE=Vector2i(2560,1740)
const BOARD=1838.
const BOARDS=["pass","quarry"]
func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.hud.visible=false
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(480,327)
	root.msaa_3d=Viewport.MSAA_4X
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or not DirAccess.dir_exists_absolute(args[0]):
		printerr("Supply an existing absolute output directory after --")
		quit(2)
		return
	var dir=args[0]
	var total=0
	for k in BOARDS:
		root.size=Vector2i(480,327)
		g.select_arena(k)
		await _sync_navigation()
		var tracks=[]
		for j in g.frontier.COURSES.size():
			g.start(true,j)
			tap(KEY_J)
			await physics_frame
			var route=g.frontier.COURSES[j]
			var xyz=PackedVector3Array()
			var land=PackedInt32Array()
			var takeoff=PackedInt32Array()
			for tick in 750:
				var n=g.progress
				if g.coach.rest>0: break
				step()
				if g.player.launched: takeoff.append(xyz.size())
				if g.progress>n: land.append(xyz.size())
				xyz.append(g.player.position)
			check(g.progress==route.heights.size() and not g.trial.failed and land.size()==takeoff.size(),k+" "+route.title+" "+str(land.size()))
			total+=land.size()
			tap(KEY_C)
			check(g.outpost.active and g.outpost.station==g.frontier.STATIONS[j] and g.outpost.perch().distance_to(g.player.position)<.1, "C "+g.outpost.station[0])
			tracks.append({"rule":route,"xyz":xyz,"takeoff":takeoff,"land":land,"post":g.player.position,"station":g.outpost.station})
			g.go_menu()
		if failures:quit(1);return
		for m in g.gallery: m.visible=false
		g.hud.visible=false
		g.arms.visible=false
		var mine=k=="quarry"
		var height=58.52 if mine else 53.88
		var mid=Vector3((SIZE.x-BOARD)*.5*height/SIZE.y,1.55,.35)
		g.map.env.fog_enabled=false
		g.map.sun.directional_shadow_max_distance=125.
		g.map.illuminate(not mine)
		for lamp in g.map.lamps:
			lamp.distance_fade_enabled=false
		# A cutaway of the south boundary prevents the wall hiding the first jump.
		# This applies to this render only. No changes to collision or source assets.
		var cut=Shader.new()
		var edge="25.42" if mine else "23.28"
		cut.code=g.map.Patina.code.replace("void fragment() {","void fragment() {\n\tif(metres.z>"+edge+" && metres.y>0.11) discard;")
		for mat in g.map.material_cache.values():
			if mat is ShaderMaterial:
				var properties={}
				for item in mat.shader.get_shader_uniform_list():
					properties[item.name]=mat.get_shader_parameter(item.name)
				mat.shader=cut
				for p in properties: mat.set_shader_parameter(p,properties[p])
		root.size=SIZE
		g.cam.set_orthogonal(height,.2,198.)
		g.cam.position=mid+Vector3(0,52,36)
		g.cam.look_at(mid)
		for i in 2: await RenderingServer.frame_post_draw
		var sheet=Overview.new(g,tracks)
		root.add_child(sheet)
		await RenderingServer.frame_post_draw
		var out=dir.path_join("Dustline-"+k+"-Guide.jpg")
		var im=root.get_texture().get_image()
		check(im.get_size()==SIZE and im.save_jpg(out,.965)==OK, "output "+out)
		if sheet.defects: failures+=1
		root.remove_child(sheet)
		sheet.queue_free()
		g.sfx.clear_match()
	print("TRACKS ",total," jumps ",checks," checks ",failures," failures")
	quit(1 if failures>0 or total!=39 else 0)

class Overview extends Node2D:
	const Aqua=Color("73ecdf")
	const Dark=Color("0a1622")
	const Ice=Color("e3f0f5")
	const F=preload("res://display.ttf")
	const Amber=Color("ffce68")
	const Hot=Color("ff603a")
	const Gar=Color("263847")
	const White=Color("fffcf6")
	const Hint=Color("a9bbc8")
	var defects=false
	var cam
	var tracks
	var mine
	var level
	func _init(g,trace):
		level=g.frontier
		cam=g.cam
		mine=g.arena=="quarry"
		tracks=trace
	func proj(v):
		return cam.unproject_position(v)
	func box(x,y,w,h,c):
		draw_rect(Rect2(x,y,w,h),c)
	func label(v,text,size,col=White,center=.5):
		text=str(text)
		var w=F.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
		for ch in text:
			if not F.has_char(ch.unicode_at(0)):
				print("GLYPH ",ch)
				defects=true
		var p=Vector2(v.x-center*w,v.y+(F.get_ascent(size)-F.get_descent(size))*.5)
		draw_string(F,p.round(),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,col)
		return w
	const POST_CITY=[Vector2(430,1164),Vector2(346,698),Vector2(1260,993),Vector2(1485,457),Vector2(557,432),Vector2(205,1160)]
	const POST_MINE=[Vector2(356,1061),Vector2(365,465),Vector2(1644,555),Vector2(1106,1168),Vector2(1371,783),Vector2(833,509)]
	const START_CITY=[Vector2(-90,0),Vector2(83,0),Vector2(0,0),Vector2(81,0),Vector2(-50,-62),Vector2(-47,-74)]
	const START_MINE=[Vector2(91,-4),Vector2(0,0),Vector2(0,0),Vector2(0,0),Vector2(-41,-61),Vector2(-44,-73)]
	const TAGS_CITY=[["北关",895,304],["双拱石桥",965,418],["中庭",952,794],["木棚",1318,834],["矮洞   Ctrl",675,810],["南货道",917,1334],["盐巷",1625,1147]]
	const TAGS_MINE=[["五号厂房",1149,266],["东坡",1436,447],["西库",254,692],["破碎站",1113,760],["水渠   Ctrl",738,903],["车库",1306,1087],["七号箱",678,1275],["断桥西端",799,963],["东仓",1470,1363],["南货场",1072,1412]]
	func diamond(p,r,color):
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-r),p+Vector2(r,0),p+Vector2(0,r),p+Vector2(-r,0)]),color)
	func pin(p,i,r=33):
		draw_circle(p,r+6,Dark,true,-1,true)
		draw_circle(p,r,Aqua,true,-1,true)
		label(p+Vector2(0,-1),str(i+1),int(r*1.29),Dark)
	func mark(p,compact=false):
		draw_circle(p,9.3 if compact else 12.5,Dark,true,-1,true)
		draw_circle(p,6.0 if compact else 8.2,White,true,-1,true)
	func thread(p,q,tone):
		draw_line(p,q,Dark,9,true)
		draw_line(p,q,tone,4,true)
	func beacon(p,q,i):
		if p.distance_to(q)>1.:
			thread(p,q,Aqua)
			draw_circle(p,9,Dark,true,-1,true)
			draw_circle(p,5.7,Aqua,true,-1,true)
		pin(q,i)
	func post(p,q,name,i):
		var w=F.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,30).x+83
		thread(p,q,Color("ff946e"))
		diamond(p,24,Dark)
		diamond(p,18,Hot)
		var x=q.x-.5*w
		box(x,q.y-28,w,56,Color("071320f5"))
		box(x+5,q.y-23,45,46,Hot)
		label(Vector2(x+27,q.y-1),i+1,29,Dark)
		label(Vector2(x+65,q.y-1),name,30,White,0.)
	func arrow(p,u):
		var top=p+u*17.
		var base=p-u*11.
		var ort=u.orthogonal()*14.
		var tri=PackedVector2Array([base-ort,top,base+ort,p-u*4.,base-ort])
		draw_polyline(tri,Dark,6,true)
		draw_colored_polygon(tri,Amber)
	func draw_route(r,idx):
		var points=PackedVector2Array()
		for pos in r.xyz: points.append(proj(pos))
		for p in points:
			if not Rect2(91,160,1656,1350).has_point(p): defects=true
		draw_polyline(points,Dark,13,true)
		draw_polyline(points,Amber,5,true)
		for j in r.land.size():
			var first=r.takeoff[j]
			var last=r.land[j]
			# Route 2 and the end of 6 share the western stack. Keep both
			# actual landing points and use one arrow for each shared jump.
			var fraction=.48
			if not mine:
				if idx==1: continue
				if idx==5 and j>2:
					var a=points[r.land[j-1]]
					var b=points[last]
					var other=tracks[1]
					var alt=proj(other.xyz[other.land[j-2]])
					arrow(Vector2((a.x+alt.x)*.5,(a.y+b.y)*.5),Vector2.UP)
					continue
				if idx==5 and j==2:
					var start=proj(tracks[1].xyz[0])
					var join=points[r.land[1]].lerp(points[last],.49)
					arrow(Vector2((join.x+start.x)*.5,join.y),Vector2.UP)
					continue
				if idx==3 and j==2: fraction=.53
				if idx==4 and j==3: fraction=.55
			var t=roundi(lerpf(first,last,fraction))
			var delta=points[t+3]-points[t-3]
			if delta.length()>=1.: arrow(points[t],delta.normalized())
	func tag(name,x,y):
		var w=F.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,31).x+35
		box(x-w*.5,y-25,w,50,Color("091725dd"))
		label(Vector2(x,y-1),name,31,Ice)
	func routes():
		for i in tracks.size(): draw_route(tracks[i],i)
		for entry in TAGS_MINE if mine else TAGS_CITY: tag(entry[0],entry[1],entry[2])
		for i in tracks.size():
			var r=tracks[i]
			post(proj(r.post),POST_MINE[i] if mine else POST_CITY[i],r.station[0],i)
		for r in tracks:
			for j in r.land:
				var p=proj(r.xyz[j])
				mark(p,not mine and p.x<218. and p.y<850.)
		for i in tracks.size():
			var first=proj(tracks[i].xyz[0])
			var offset=START_MINE[i] if mine else START_CITY[i]
			beacon(first,first+offset,i)
	func key(x,y,t,word,w):
		box(x,y-29,w,58,Gar)
		label(Vector2(x+w*.5,y-2),t,32,Aqua)
		label(Vector2(x+w+20,y-2),word,32,White,0.)
	func plate():
		box(BOARD,0,2560-BOARD,1740,Dark)
		box(0,0,BOARD,163,Dark)
		box(0,1517,BOARD,223,Dark)
		box(0,0,86,1740,Dark)
		box(1752,0,BOARD-1752,1740,Dark)
		var vec=Vector2(1730.,86.)
		draw_colored_polygon(PackedVector2Array([vec+Vector2(0,-28),vec+Vector2(22,28),vec+Vector2(0,16),vec+Vector2(-22,28)]),White)
		label(Vector2(1668,86),"北",32,White)
		for i in 3:
			var x=86+i*24
			draw_colored_polygon(PackedVector2Array([Vector2(x,111),Vector2(x+18,111),Vector2(x+36,53),Vector2(x+18,53)]),Hot)
		label(Vector2(212,77),level.TITLE,68,White,0.)
		label(Vector2(548,86),"N  →  "+("2" if mine else "1"),36,Aqua,0.)
		pin(Vector2(849,86),0,22)
		label(Vector2(890,83),"起点",32,Ice,0.)
		draw_line(Vector2(1054,86),Vector2(1145,86),Amber,5,true)
		arrow(Vector2(1093,86),Vector2.RIGHT)
		mark(Vector2(1153,86))
		label(Vector2(1183,83),"落点",32,Ice,0.)
		diamond(Vector2(1363,86),18,Hot)
		label(Vector2(1398,83),"守点",32,Ice,0.)
		for i in 5:
			var x=86+i*416.5
			box(x,145,2,10,Gar)
			box(x,1525,2,10,Gar)
		key(86,1612,"M + 1–6","选路线",173)
		key(551,1612,"J","看示范",67)
		key(867,1612,"K","分段练习",67)
		key(1231,1612,"C","切到守点",67)
		label(Vector2(86,1694),"按住 M 选择，松开 M 后按 J。起跳后再按住 Ctrl 收腿。",28,Hint,0.)
		# Metres along the ground, east to west, with the same orthographic projection.
		var length=proj(Vector3(5,0,0)).x-proj(Vector3.ZERO).x
		box(1750-length,1616,length,5,Hint)
		box(1750-length,1606,4,15,Hint)
		box(1746,1606,4,15,Hint)
		label(Vector2(1750-.5*length,1587),"5 m",26,Hint)
		label(Vector2(1750,1694),"DUSTLINE    /    2.6.1",25,Hint,1.)
	func index():
		box(1816,69,2,1604,Gar)
		var x=1885.
		label(Vector2(x,91),"跳箱练习",53,White,0.)
		label(Vector2(2480,98),"路线总览",31,Hint,1.)
		box(x,162,596,3,Hot)
		label(Vector2(x,214),"每次落地的高度",30,Hint,0.)
		label(Vector2(2480,214),"米",29,Hint,1.)
		for i in tracks.size():
			var r=tracks[i]
			var y=302.+i*223
			pin(Vector2(x+30,y+1),i,28)
			label(Vector2(x+92,y-2),r.rule.title,43,White,0.)
			var left=x+1.
			for j in r.rule.heights.size():
				var mx=left+123.*j
				if j>0:label(Vector2(mx-19,y+69),"→",24,Hint)
				label(Vector2(mx,y+69),"%.2f"%r.rule.heights[j],34,Amber,0.)
			diamond(Vector2(x+15,y+140),13,Hot)
			label(Vector2(x+51,y+137),"守点",30,Hint,0.)
			label(Vector2(x+145,y+137),r.station[0],31,Ice,0.)
			label(Vector2(2480,y+139),"%.2f  米"%r.station[1].y,31,Ice,1.)
			box(x,y+189,596,2,Gar)
		label(Vector2(x,1646),"守点对练中按 V 切换进攻方向",31,Aqua,0.)
	func _draw():
		plate()
		routes()
		index()
