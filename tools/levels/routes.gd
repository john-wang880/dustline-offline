extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(1920,1200)
	var g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child(g)
	g.hud.visible=false
	g.set_process(false)
	g.set_physics_process(false)
	var args=OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass an existing destination directory after --")
		quit(2)
		return
	root.msaa_3d=Viewport.MSAA_4X
	for k in ["pass","quarry","harbor"]:
		if args.size()>1 and not k in args: continue
		g.select_arena(k)
		for m in g.gallery: m.visible=false
		g.arms.visible=false
		var mine=k=="quarry"
		var height=54.6 if mine else 50.2
		var aim=Vector3((960-636.)*height/1200.,2.,-.6)
		g.map.env.fog_enabled=false
		g.map.sun.directional_shadow_max_distance=110.
		for i in 2: await RenderingServer.frame_post_draw
		for lane in g.frontier.COURSES.size():
			# The south wall would hide the two longest run-ups.
			# A steeper lens for these courses shows the floor at spawn.
			var south=lane==0 or (lane==2 and not mine)
			var span=(58.2 if mine else 53.8) if south else height
			var mid=Vector3((960-636.)*span/1200.,2.,2.9 if mine else 2.45) if south else aim
			if k=="harbor":
				var area=RouteSheet.SECTORS[lane]
				span=area.z
				mid=Vector3(area.x+(960-636.)*span/1200.,2.,area.y)
				south=lane in [0,2,5]
			g.cam.set_orthogonal(span,.25,170.)
			g.cam.position=mid+Vector3(0,52,7.32 if south else 29.)
			g.cam.look_at(mid)
			var sheet=RouteSheet.new(g,lane)
			root.add_child(sheet)
			await RenderingServer.frame_post_draw
			if sheet.defects:
				quit(1)
				return
			var out=args[0].path_join("%s-%02d.jpg"%[k,lane+1])
			if root.get_texture().get_image().save_jpg(out,.93)!=OK:
				printerr("Could not save ",out)
				quit(1)
				return
			print("Saved ",out)
			root.remove_child(sheet)
			sheet.queue_free()
	g.sfx.clear_match()
	quit()

# Draw the same landings used by the player movement checks. No
# screenshots are sampled. A parallel camera keeps north pointing up.
class RouteSheet extends Node2D:
	const Face=preload("res://display.ttf")
	const Traversal=preload("res://traversal.gd")
	const Ink=Color("101c28")
	const Dark=Color("0b1520")
	const White=Color("fff8eb")
	const Mist=Color("abc1cf")
	const Accent=Color("ff663b")
	const Gold=Color("ffd475")
	const Mint=Color("64ebdc")
	const Rule=Color("30404e")
	var cam
	var mine:bool
	var course
	var level
	var lane:int

	const CITY=[
		["关栈南侧","第一层木箱","第二层木箱","关栈屋顶"],
		["西哨南侧","第一层绿箱","第二层绿箱","西哨屋顶"],
		["盐仓南侧","第一层高箱","第二层高箱","盐仓屋顶"],
		["盐仓屋顶","木棚","东哨屋顶","石桥东端"],
		["西哨屋顶","石桥西端","桥面木箱","矮墙之间","东哨屋顶"],
		["关栈屋顶","检货廊","绿色军箱","第一层窄箱","第二层窄箱","西哨屋顶"]]
	const MINE=[
		["锯木厂南侧","第一层木箱","第二层木箱","锯木厂屋顶"],
		["排水房南侧","第一层窄箱","第二层窄箱","排水房屋顶"],
		["东机房南侧","第一层高箱","第二层高箱","东机房屋顶"],
		["七号箱前","第一层七号箱","第二层七号箱","断桥西端","断桥东端"],
		["东机房屋顶","吊盘","破碎站"],
		["排水房屋顶","井架西侧","井架木箱","五号厂房"]]
	const SECTORS=[Vector3(-15.,17.21,49.),Vector3(-21.,-2.,50.),Vector3(18.,16.7,50.),
		Vector3(20.,8.36,50.),Vector3(-19.,-4.25,49.),Vector3(-22.,13.5,50.)]
	const DOCK=[
		["海关仓南侧","第一层木箱","第二层木箱","海关仓顶"],
		["引航站南侧","第一层绿箱","第二层绿箱","引航站顶"],
		["船尾货道","第一层高箱","第二层高箱","后甲板"],
		["后甲板","东吊台","蓝箱","转运台","前甲板"],
		["引航站","信号桥西端","桥上木箱","信号桥东端","栈桥"],
		["海关仓顶","西货台","北侧木箱"]]
	const FIRST=[
		["对准中线，按 W 助跑后起跳","按住空格，落到箱上后连续起跳","上到屋顶后松开空格，停稳再看两侧"],
		["贴着窄箱中线起跳","按住前进和空格，保持方向","落稳后再转身，别从侧面掉下"],
		["助跑起跳，离地后按住 Ctrl 收腿","按住空格与 Ctrl，连续跳上第二层","保持前进，上到屋顶再松开"]]
	var points=[]
	var nodes=[]
	var defects=false
	var names=[]
	const SMALL=18.

	func _init(g,idx):
		level=g.frontier
		cam=g.cam
		mine=level.ID=="quarry"
		lane=idx
		names=DOCK[lane] if level.ID=="harbor" else MINE[lane] if mine else CITY[lane]
		course=level.COURSES[lane]

	func box(x,y,w,h,color):
		draw_rect(Rect2(x,y,w,h),color)

	func txt(x,y,message,pt,color,center=0.):
		var w=Face.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
		for a in message:
			if not Face.has_char(a.unicode_at(0)):
				push_error("Missing glyph "+a)
				defects=true
		var pos=Vector2(x-center*w,y+(Face.get_ascent(pt)-Face.get_descent(pt))/2.)
		draw_string(Face,pos.round(),message,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)

	func slant(x,y,w,h,color):
		draw_colored_polygon(PackedVector2Array([Vector2(x+10,y),Vector2(x+w+10,y),Vector2(x+w,y+h),Vector2(x,y+h)]),color)

	func puck(at,number,r=22.):
		var color=Gold if number>0 else Mint
		draw_circle(at,r+5,Dark,true,-1,true)
		draw_circle(at,r,color,true,-1,true)
		txt(at.x,at.y-1,str(number) if number else "起",23 if r==SMALL else 25,Dark,.5)

	func arrow(a,b,size):
		var u=(b-a).normalized()
		var v=u.orthogonal()
		var tip=b-u*(size+8.)
		for i in 2:
			var shade=Dark if i==0 else Gold
			var width=12. if i==0 else 5.
			var p=tip-u*9.
			draw_line(a,p,shade,width,true)
			var r=13. if i==0 else 8.
			var end=tip if i==0 else tip-u*3.
			var tail=p-u*(9. if i==0 else 5.)
			draw_colored_polygon(PackedVector2Array([end,tail+v*r,tail-v*r]),shade)

	func blocked(r):
		var region=r.grow(13.)
		if r.position.x<9 or r.end.x>1263 or r.position.y<127 or r.end.y>1078: return true
		for node in nodes:
			if node.intersects(region):return true
		for p in points:
			if region.grow(21.).has_point(p):return true
		for j in points.size()-1:
			var segment=Rect2(points[j],Vector2.ZERO).expand(points[j+1])
			if region.intersects(segment.grow(7.)): return true
		return false

	func label(x,y,name):
		var tint=White
		for l in names:
			if name in l or l in name: tint=Mint
		var w=Face.get_string_size(name,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+33
		for shift in [Vector2.ZERO,Vector2(0,-69),Vector2(0,71),Vector2(-91,0),Vector2(107,0),Vector2(0,-116)]:
			var at=Vector2(x,y)+shift
			if level.ID!="harbor" and (lane==0 or (lane==2 and not mine)):
				var zoom=(54.6/58.2 if mine else 50.2/53.8)
				at=Vector2(636+(x-636)*zoom,600+(y-600)*1.055-60.)+shift
			var r=Rect2(at-Vector2(w*.5,21),Vector2(w,42))
			if blocked(r):continue
			nodes.append(r)
			draw_rect(r,Color("081420df"))
			txt(at.x,at.y-2,name,24,tint,.5)
			return

	func _draw():
		points=[cam.unproject_position(course.start)]
		nodes=[]
		var count=course.heights.size()
		assert(count+1==names.size())
		var short=lane<3 or (not mine and lane==5) or (mine and lane==3)
		var rad=SMALL if short else 22.
		for j in count:
			points.append(cam.unproject_position(Traversal.checkpoint(course,j)))
		for i in points.size():
			var p=points[i]
			assert(p.x>26 and p.x<1246 and p.y>148 and p.y<1059,"Course leaves the picture")
			if i==0:continue
			var prev=points[i-1]
			if "moves" in course and course.moves[i-1].size()>2:
				var corner=Vector2(p.x,prev.y) if absf(course.moves[i-1][0])<.1 else Vector2(prev.x,p.y)
				if corner.distance_to(prev)>rad:
					draw_line(prev,corner,Dark,12,true)
					draw_line(prev,corner,Gold,5,true)
					prev=corner
			arrow(prev,p,rad)
		for j in points.size(): puck(points[j],j,rad)
		if level.ID=="harbor":
			for mark in level.LABELS:
				var at=cam.unproject_position(Vector3(mark[1],3.4,mark[2]))
				if at.x>39. and at.x<1233. and at.y>149. and at.y<1052.:
					label(at.x,at.y,mark[0])
		elif mine:
			label(355,330,"排水房")
			label(552,320,"井架")
			label(968,515,"吊盘")
			label(1171,484,"东机房")
			label(767,563,"破碎站")
			label(301,809,"锯木厂")
			label(898,803,"车库")
			label(440,921,"七号箱")
			label(550,706,"断桥西端")
			label(746,709,"断桥东端")
			label(765,335,"五号厂房")
			label(139,517,"西库")
		else:
			label(103,302,"西哨")
			label(345,294,"石桥")
			label(541,306,"木箱")
			label(1021,292,"东哨")
			label(1058,604,"木棚")
			label(973,827,"盐仓")
			label(355,823,"关栈")
			label(109,797,"检货廊")
			label(456,614,"矮洞")
			label(659,594,"中庭")

		box(0,0,1272,119,Dark)
		for i in 3: slant(48+i*16,39,10,40,Accent)
		txt(127,55,level.TITLE,48,White)
		txt(366,61,"地图   /   "+("06" if level.ID=="harbor" else "02" if mine else "01"),27,Mist)
		txt(1155,56,"北",25,White)
		draw_colored_polygon(PackedVector2Array([Vector2(1199,35),Vector2(1217,82),Vector2(1199,69),Vector2(1181,82)]),White)
		box(0,1085,1272,115,Dark)
		txt(53,1141,"选图",24,Mist)
		txt(139,1141,"N  →  "+("6" if level.ID=="harbor" else "2" if mine else "1"),28,White)
		txt(365,1141,"跳箱练习",24,Mist)
		txt(512,1141,"M  +  "+str(lane+1),28,White)
		txt(780,1141,"看示范",24,Mist)
		txt(896,1141,"J",28,White)
		txt(1008,1141,"分段重练",24,Mist)
		txt(1180,1141,"K",28,White)

		box(1272,0,648,1200,Ink)
		box(1272,0,1,1200,Rule)
		slant(1330,57,96,40,Accent)
		txt(1382,75,"0"+str(lane+1)+"/06",22,White,.5)
		txt(1464,76,"跳箱路线",25,Mist)
		txt(1328,173,course.title,65,White)
		txt(1333,253,"起点",24,Mint)
		txt(1430,251,names[0],28,White)
		txt(1859,251,"%.2f m"%maxf(0.,course.start.y-.04),27,Mist,1.)
		var size=mini(188,640/count)
		for j in count:
			var y=313+size*j
			box(1332,y,528,2,Rule)
			puck(Vector2(1358,y+57),j+1)
			txt(1407,y+55,names[j+1],31,White)
			txt(1859,y+55,"%.2f m"%course.heights[j],26,Gold,1.)
			var desc=course.directions[j] if "directions" in course else FIRST[lane][j]
			if level.ID=="harbor" and lane==2: desc=desc.replace("屋顶","甲板")
			var f=26
			while Face.get_string_size(desc,HORIZONTAL_ALIGNMENT_LEFT,-1,f).x>525: f-=1
			txt(1334,y+108,desc,f,Mist)
		if count<4:
			box(1332,313+count*size,528,2,Rule)
			if count==2:
				txt(1333,756,"落点练习",25,Mint)
				txt(1333,814,"落空后按 K，回到本段起点",25,White)
				txt(1333,872,"按 J 看分段示范，按 T 从头开始",25,Mist)
			else:
				txt(1333,915,"落空后按 K，再按 J 看分段示范",23,Mint)
		box(1273,960,647,240,Dark)
		box(1331,1008,5,33,Mint)
		txt(1357,1021,"C   守点对练",29,Mint)
		var st=level.STATIONS[lane]
		txt(1332,1084,"在"+st[0]+"迎击，按 V 换进攻方向",25,White)
		txt(1332,1141,st[2]+"   /   "+st[4]+"       Z   疾袭母体",24,Mist)
