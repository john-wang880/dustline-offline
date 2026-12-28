extends SceneTree

func _initialize(): call_deferred("run")

func run():
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	root.size=Vector2i(2160,1440)
	var g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child(g)
	g.hud.visible=false
	g.set_process(false)
	g.set_physics_process(false)
	var args=OS.get_cmdline_user_args()
	var directory=args[0] if args.size() else ProjectSettings.globalize_path("res://docs/tactics")
	if DirAccess.make_dir_recursive_absolute(directory)!=OK:
		printerr("Invalid destination ",directory)
		quit(1)
		return
	root.msaa_3d=Viewport.MSAA_4X
	for name in ["pass","quarry","harbor"]:
		if args.size()>1 and not name in args: continue
		g.select_arena(name)
		for m in g.gallery: m.visible=false
		g.arms.visible=false
		var mine=name=="quarry"
		var span=95.4 if name=="harbor" else 61.3 if mine else 56.2
		var center=Vector3(360*span/1440.,1.85,.731)
		g.map.env.fog_enabled=false
		g.map.sun.directional_shadow_max_distance=120.
		g.cam.set_orthogonal(span,.25,170.)
		g.cam.position=center+Vector3(0,64,5.32)
		g.cam.look_at(center)
		for i in 3: await RenderingServer.frame_post_draw
		for high in [false,true]:
			g.final_start.rooftop[name]=high
			var plate=Tactical.new(g)
			root.add_child(plate)
			await RenderingServer.frame_post_draw
			if plate.defects:
				quit(1)
				return
			var out=directory.path_join(name+("-flight" if high else "-street")+".jpg")
			if root.get_texture().get_image().save_jpg(out,.955)!=OK:
				printerr("Failed ",out)
				quit(1)
				return
			print("Saved ",out)
			root.remove_child(plate)
			plate.queue_free()
	g.sfx.clear_match()
	quit()

class Tactical extends Node2D:
	const Face=preload("res://display.ttf")
	const Ink=Color("101c28")
	const Dark=Color("0b1520")
	const White=Color("fff8eb")
	const Mist=Color("abc1cf")
	const Accent=Color("ff6531")
	const Attack=Color("ff715a")
	const Gold=Color("ffd475")
	const Mint=Color("65e9d5")
	const Rule=Color("30404e")
	const DEF=[
		["盯住木箱上沿，失守向西跳到检货廊。","从东梯绕上屋顶，正面也能跳木箱。"],
		["注意两头的跳点，躲在矮墙后换弹。","由北坡上桥，或绕到桥柱下爬梯。"],
		["守南侧高箱，踩着木棚向北撤到东哨。","趁守卫换弹跳高箱，也可从东梯进攻。"],
		["看住绿箱，听背后石坡上的脚步。","从绿箱往上跳，或从北坡绕后。"]]
	const IND=[
		["守住断桥缺口，遇袭向西退到锯木厂。","走西坡，也可从车库跳过断桥。"],
		["绕着支柱移动，留意排水房和输送线。","沿东坡进井架，或绕到北墙爬梯。"],
		["守高箱和北梯，踩吊盘退到破碎站。","从北梯包抄，或连跳两层高箱。"],
		["守南梯和吊盘，失守沿输送线向北撤。","从梯口进攻，或走井架上方的输送线。"]]
	const PORT=[
		["西侧可跳到货台，北阶失守就往西撤。","踩南边的箱子冲正面，或绕去北阶。"],
		["注意东侧桥头，北阶受压时跳下码头。","借窄箱登顶，或利用北边的台阶。"],
		["留意船尾高箱，向北能退上指挥室。","从船尾连跳，或走西侧舷梯。"],
		["别贴着箱沿站，听到脚步就看东梯。","爬东梯，或从转运台跳上蓝箱。"]]
	const PORT_TIPS=[
		"盯住西侧货台，母体会掠过仓顶边缘。",
		"母体从东边扑下，出刀后向侧面撤。",
		"留意东吊台，绕船楼能躲开这一扑。",
		"盯紧北侧的转运台，躲避时注意脚下。"]
	const PORT_LABELS=[
		["海关仓",-13.,13.,3.65],["西货台",-28.6,12.3,4.2],["引航站",-33.,-10.6,3.56],
		["信号桥",-16.6,-9.25,4.92],["检修道",-13.,3.93,2.43],["候船厅",-1.6,-19.6,4.22],
		["船楼",17.56,5.65,8.13],["后甲板",16.,12.4,4.85],["船首",17.56,-13.23,4.85],
		["东吊台",30.21,12.48,4.52],["转运台",30.21,-10.39,4.92],["装卸道",.23,13.1,0.],
		["海堤",16.31,-28.52,0.],["中场",.76,-1.61,0.],["北货区",-24.98,-18.45,0.]]
	const PASS_TIPS=[
		"飞扑从西边来，瞄准檐口上方。",
		"对手从低处扑上桥，顺桥侧移能避开。",
		"盯住北侧木棚，贴近仓边时小心滑落。",
		"面向东侧石桥，防止母体从上方压下。"]
	const MINE_TIPS=[
		"看住缺口，留出往锯木厂后撤的空间。",
		"守卫比母体高，出刀时看准上升方向。",
		"母体横穿吊盘，别把准星压到箱子上。",
		"留意北侧厂房，躲避时先看脚下边缘。"]
	const PASS_LABELS=[
		["西哨",-21.6,-11.97,3.56],["东哨",16.45,-9.6,4.22],["木棚",15.56,0.,4.52],
		["关栈",-10.93,7.58,3.65],["盐仓",15.64,8.2,4.85],["石桥",-8.5,-9.94,4.92],
		["检货廊",-21.84,7.44,4.2],["矮洞",-7.45,-.81,1.47],["北关",-.8,-18.79,0.],
		["中庭",1.,.39,0.],["北坡",-20.85,-17.31,1.3]]
	const MINE_LABELS=[
		["锯木厂",-15.59,11.36,3.65],["车库",12.31,10.79,4.11],["排水房",-13.1,-16.78,3.56],
		["井架",-3.32,-18.84,4.72],["破碎站",6.42,-8.19,4.72],["吊盘",15.2,-5.92,4.29],
		["东机房",23.46,-7.08,4.85],["输送线",6.335,-11.8,4.72],["七号箱",-6.28,16.51,1.6],
		["水渠",-5.3,1.84,1.4],["西库",-22.37,-7.84,0.],["断桥",2.91,9.6,4.11]]
	var cam
	var level
	var sides=[]
	var high=false
	var desc=[]
	var mine=false
	var port=false
	var defects=false
	var areas=[]
	var font:Font
	func _init(g):
		level=g.frontier
		cam=g.cam
		mine=level.ID=="quarry"
		port=level.ID=="harbor"
		font=Face
		var finals=g.final_start
		high=finals.from_above(g)
		for j in 4:
			var team=finals.formations(g)[j]
			var pos=finals.entries(g,team,j)[0]
			sides.append([cam.unproject_position(team[0]),cam.unproject_position(pos)])
			var delta=team[0]-pos
			var climb="同高" if absf(delta.y)<.01 else ("上升" if delta.y>0 else "下降")+" %.2f 米"%absf(delta.y)
			desc.append("水平 %.2f 米    /    "%Vector2(delta.x,delta.z).length()+climb)
	func box(x,y,w,h,color):
		draw_rect(Rect2(x,y,w,h),color)
	func txt(x,y,message,pt,color,center=0.,maxwidth=0.):
		var w=font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
		for a in message:
			if not font.has_char(a.unicode_at(0)):
				push_error("Missing glyph "+a)
				defects=true
		if maxwidth>0. and w>maxwidth:
			push_error("Too wide %s %.1f"%[message,w])
			defects=true
		var pos=Vector2(x-center*w,y+(font.get_ascent(pt)-font.get_descent(pt))/2.)
		draw_string(font,pos.round(),message,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,color)
	func slant(x,y,w,h,color):
		draw_colored_polygon(PackedVector2Array([Vector2(x+10,y),Vector2(x+w+10,y),Vector2(x+w,y+h),Vector2(x,y+h)]),color)
	func marker(at,i,attack,rad,sz):
		for k in 2:
			var c=Dark if k==0 else (Attack if attack else Gold)
			var r=rad+(5. if k==0 else 0.)
			if attack:
				r*=1.23
				draw_colored_polygon(PackedVector2Array([at+Vector2.UP*r,at+Vector2.RIGHT*r,at+Vector2.DOWN*r,at+Vector2.LEFT*r]),c)
			else:draw_circle(at,r,c,true,-1,true)
		txt(at.x,at.y-1,str(i+1),sz,Dark,.5)
	func region(r,what):
		for other in areas:
			if r.intersects(other):
				push_error("Overlap %s %s %s"%[what,r,other])
				defects=true
		if r.position.y<117 or r.end.y>1310 or r.position.x<5 or r.end.x>1435:
			push_error("Outside %s %s"%[what,r])
			defects=true
		areas.append(r)
	func blocked(area:Rect2,arc:Array)->bool:
		var corners=[area.position,Vector2(area.end.x,area.position.y),area.end,Vector2(area.position.x,area.end.y)]
		for i in 4:
			if Geometry2D.segment_intersects_segment(arc[0],arc[1],corners[i-1],corners[i])!=null: return true
		return false
	func plaque(row):
		var at=cam.unproject_position(Vector3(row[1],row[3],row[2]))
		var w=font.get_string_size(row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,26).x+32
		var r=Rect2(at-Vector2(w*.5,22),Vector2(w,44))
		region(r.grow(4),row[0])
		if high:
			for arc in sides:
				if blocked(r.grow(13),arc):
					push_error("Label obstructs flight path "+row[0])
					defects=true
		draw_rect(r,Color("081420e4"))
		txt(at.x,at.y-2,row[0],26,Mint if row[0] in ["矮洞","水渠","检修道"] else White,.5)
	func arrow(origin:Vector2,target:Vector2):
		var forward=origin.direction_to(target)
		var side=forward.orthogonal()
		var start=origin+forward*39.
		var tip=target-forward*41.
		var end=tip-forward*21.
		for n in 2:
			var color=Dark if n==0 else Gold
			var pad=4. if n==0 else 0.
			draw_line(start,end,color,6.+2.*pad,true)
			var back=end-forward*pad
			var wing=side*(13.+1.65*pad)
			draw_colored_polygon(PackedVector2Array([back+wing,tip+forward*pad*1.85,back-wing]),color)
	func _draw():
		areas=[]
		if high:
			for pair in sides: arrow(pair[1],pair[0])
		for i in 4:
			for j in 2:
				var at=sides[i][j]
				var r=39. if j==0 else 43.
				region(Rect2(at-Vector2.ONE*r,Vector2.ONE*2.*r),"marker "+str(i))
				marker(at,i,j==1,29.,33)
		for item in (PORT_LABELS if port else MINE_LABELS if mine else PASS_LABELS):
			if high and item[0] in ["木棚","石桥","矮洞","排水房","吊盘","断桥","输送线"]: continue
			if high and item[0]=="检货廊":
				plaque(["检货廊",-21.98,6.91,4.2])
			elif high and item[0]=="车库":
				plaque(["车库",13.48,12.78,4.11])
			elif high and item[0]=="盐仓":
				plaque(["盐仓",13.9,8.62,4.85])
			elif high and item[0]=="破碎站":
				plaque(["破碎站",5.71,-1.18,4.72])
			else:
				plaque(item)
		if port:
			plaque(["蓝箱",23.9,6.3,4.22])
		elif high and mine:
			plaque(["五号厂房",6.98,-21.7,4.72])
			plaque(["排水房",-13.1,-21.49,3.56])
			plaque(["吊盘",13.32,-10.84,4.29])
			plaque(["断桥",2.91,6.31,4.11])
		elif high:
			plaque(["矮洞",-7.9,3.36,1.47])
			plaque(["石桥",-8.42,-14.15,4.92])
			plaque(["木棚",11.38,-1.44,4.52])
		box(0,97,52,1223,Dark)
		box(1388,97,52,1223,Dark)
		box(0,0,1440,112,Dark)
		for i in 3: slant(48+i*17,36,10,40,Accent)
		txt(130,54,level.TITLE,51,White)
		txt(413,57,"主菜单",26,Mist)
		txt(535,55,"N  →  "+("6" if port else "2" if mine else "1"),30,White)
		txt(1306,54,"北",25,White)
		draw_colored_polygon(PackedVector2Array([Vector2(1369,31),Vector2(1388,79),Vector2(1369,66),Vector2(1350,79)]),White)
		box(0,1319,1440,121,Dark)
		marker(Vector2(79,1379),0,false,23,26)
		txt(127,1377,"人类起点",29,Gold)
		marker(Vector2(358,1379),0,true,23,26)
		txt(408,1377,"母体起点",29,Attack)
		txt(617,1377,"从红色菱形扑向同号金色圆点，箭头指示进攻方向" if high else "同一数字为一组，金色守点，红色进攻",27,White)
		box(1440,0,720,1440,Ink)
		box(1440,0,1,1440,Rule)
		for j in 3: slant(1497+j*14,53,7,25,Accent)
		txt(1560,63,"终极变异    /    4 名人类对 8 或 12 名变异体",26,Mist)
		txt(1495,154,"高台飞扑" if high else "地面进攻",63,White)
		txt(2101,170,"最后 45 秒",30,Gold,1.)
		txt(1498,231,"按 M 选点，V 切换来路，按 1 至 4 选位置。",25,Mist,0.,615.)
		for i in 4:
			var y=290+245*i
			box(1498,y,606,2,Rule)
			var pair=level.LANES[i]
			var hints=PORT[i] if port else IND[i] if mine else DEF[i]
			marker(Vector2(1529,y+59),i,false,24,26)
			txt(1575,y+57,pair[0],38,White)
			marker(Vector2(1848,y+59),i,true,24,26)
			txt(1899,y+57,level.LEAPS[i].name if high else pair[1],38,White,0.,200.)
			if high: hints=[PORT_TIPS[i] if port else MINE_TIPS[i] if mine else PASS_TIPS[i],desc[i]]
			for j in 2:
				var yy=y+132+j*52
				txt(1514,yy,"攻" if j else "守",26,Attack if j else Gold)
				txt(1573,yy,hints[j],27,White,0.,540.)
		box(1498,1270,606,2,Rule)
		for key in [["Tab","切阵营",1503,1574],["J","对练",1725,1767] if high else ["0","轮换",1725,1767],["Enter","开战",1906,2005]]:
			txt(key[2],1351,key[0],29,Gold)
			txt(key[3],1351,key[1],28,White)
