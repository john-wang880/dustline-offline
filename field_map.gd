extends RefCounted

const COLORS=[Color("ffcc72"),Color("61e3de"),Color("ff8769")]

# A north-up view of the same shapes as collision, including the actual rotated
# stair runs. Each layer omits overhead geometry that would hide the road below.
const STONE=Color("576b74")
const LOFT=Color("427f8a")
const ROOF=Color("54939a")
const HIGH=Color("254652")
const CRATE=Color("a17c54")
const WALL=Color("11212b")
const GROUND=Color("213742")
const MINT=Color("91ec95")
const LIGHT=Color("c7d8d9")
const AMBER=Color("ffca65")
const ABOVE=2.18
const LABELS=[
	[["天文院",.5,-16.45],["日晷台",4.71,-20.42],["双拱风楼",-17.34,-20.13],["观星台",-5.95,-20.95],["西风台",-21.4,-1.2],["染坊",-16.8,-4.32],["铜匠铺",23.12,-3.05],["星井",5.9,-2.96],
	["织坊",-6.62,10.31],["东钟楼",15.39,8.17],["铜索吊台",2.8,7.414],["南市集",1.6,17.9],["北吊台",21.37,-9.94],["星廊",.94,-7.51]],
	[["北站台",.6,-20.12],["过街廊桥",3.8,-11.6],["一号仓库",-15.,-1.7],["转运广场",3.3,3.27],["卸货台",2.,10.19],["水泵房",19.95,5.02],["南货场",9.45,20.17]],
	[["北集市",3.,-14.85],["西侧高台",-10.5,6.03],["拱门长街",1.52,-2.91],["东侧高台",13.55,.74],["南广场",.46,12.31]]]
var layers=[[],[]]
var slopes=[]
var labels=[]
var extents=Vector2.ZERO
var origin=Vector2.ZERO
var scale=1.

static func flat(v):
	return Vector2(v.x,v.z)

static func known(g,actor):
	var p=g.player
	if actor==p or actor.respawn>0. or actor.hidden_from(p): return false
	if p.infected==actor.infected or actor.alpha or p.alpha: return true
	if p.respawn>0. or p.position.distance_squared_to(actor.position)>18.*18.: return false
	var target=actor.upper()
	return g.sightline(g._eye(),target)

func build(g):
	layers=[[],[]]
	slopes=[]
	var id=0 if g.city else (1 if g.depot else 2)
	labels=g.frontier.LABELS if g.frontier else LABELS[id]
	extents=g.frontier.EXTENTS if g.frontier else [Vector2(26.9,24.38),Vector2(29.,26.),Vector2(23.,23.)][id]
	for shape in g.map.body.get_children():
		if not shape is CollisionShape3D or shape.has_meta("tread"): continue
		var middle=flat(shape.position)
		if absf(middle.x)>extents.x or absf(middle.y)>extents.y: continue
		var points=PackedVector2Array()
		var bottom=INF
		var top=-INF
		var ramp=false
		var slice=false
		if shape.shape is BoxShape3D:
			var half=shape.shape.size*.5
			slice=minf(half.x,half.z)<.292
			for x in [-half.x,half.x]:
				for z in [-half.z,half.z]:
					for y in [-half.y,half.y]:
						var v=shape.transform*Vector3(x,y,z)
						top=maxf(top,v.y)
						bottom=minf(bottom,v.y)
						points.append(flat(v))
		elif shape.shape is ConvexPolygonShape3D and shape.has_meta("ramp"):
			var size:Vector3=shape.get_meta("ramp")
			ramp=true
			top=shape.position.y+size.y
			bottom=shape.position.y
			slopes.append([middle,flat(shape.basis.z)*size.z*.5,flat(shape.basis.x)*size.x*.5])
			for point in shape.shape.points:
				points.append(flat(shape.transform*point))
		elif shape.shape is CylinderShape3D:
			var h=shape.shape.height*.5
			bottom=shape.position.y-h
			top=shape.position.y+h
			for j in 16: points.append(middle+Vector2.from_angle(TAU*j/16.)*shape.shape.radius)
		else: continue
		if top<.05 or bottom>7.15: continue
		var poly=Geometry2D.convex_hull(points)
		if poly.size()<4: continue
		poly.resize(poly.size()-1)
		for i in poly.size(): poly[i]=poly[i].clamp(-extents,extents)
		var roof_slice=slice and bottom>1.78 and top>3.1
		var small=top-bottom<=1.91 and not ramp
		var elevated=bottom>1.78
		for layer in 2:
			if layer==0 and elevated: continue
			var tint=STONE
			if roof_slice: tint=ROOF if top>4.02 else LOFT
			elif top>6.42 and not small:
				tint=ROOF if g.city and layer and is_equal_approx(top,g.Astral.Sundial.DIAL.y) else WALL
			elif ramp: tint=Color("6b8b90") if layer else Color("617a82")
			elif small and (not elevated or top-bottom>1.0):
				tint=CRATE if not layer or elevated else Color("5e574b")
			elif layer: tint=ROOF if top>4.02 else (LOFT if top>ABOVE else HIGH)
			layers[layer].append({"poly":poly,"shade":tint,"y":top,"thin":roof_slice or (small and top-bottom<.59)})
	for section in layers: section.sort_custom(func(a,b):return a.y<b.y)

func pos(v:Vector3):
	return origin+flat(v)*scale

func _ground(h,g,upper,visible,preview:Array=[]):
	var area=Rect2(origin-extents*scale,extents*(scale*2))
	h.draw_rect(area,GROUND)
	for j in range(-2,3):
		var p=origin+Vector2.ONE*scale*(j*10)
		h.line(p.x,area.position.y,p.x,area.end.y,h.SOFT,1.)
		h.line(area.position.x,p.y,area.end.x,p.y,h.SOFT,1.)
	for part in layers[1 if upper else 0]:
		var polyline=Transform2D(0.,Vector2.ONE*scale,0.,origin)*part.poly
		h.draw_colored_polygon(polyline,part.shade)
		if part.thin: continue
		polyline.append(polyline[0])
		h.draw_polyline(polyline,Color("0d202995"),1.1,true)
	h.draw_rect(area,Color("91adb8"),false,1.5)
	for slope in slopes:
		var mid=origin+slope[0]*scale
		var dir=slope[1]*scale
		var side=slope[2]*scale*.73
		for k in 7:
			var at=mid+dir*(k-3)*.23
			h.draw_line(at-side,at+side,Color("d4e6ea85"),1.1,true)
		var n=dir.normalized()
		var a=side.normalized()
		h.poly([mid-n*9,mid+n*5+a*6,mid+n*3,mid+n*5-a*6],h.WHITE)
	for r in g.map.ladders: _rungs(h,pos(r.foot+r.normal*.52),flat(r.normal))
	if g.high_routes and upper:
		for r in g.map.connections.values():
			if r.kind=="gap": _leap(h,pos(r.a),pos(r.b))
	var reserved=[]
	if preview.is_empty() and show_post(g):
		for post in g.map.strongpoints: reserved.append(Rect2(pos(post.center)-Vector2(14,14),Vector2(28,28)))
	if preview.is_empty():
		reserved.append(Rect2(pos(g.player.position)-Vector2(12,12),Vector2(24,24)))
	else:
		for point in preview:
			reserved.append(Rect2(pos(point)-Vector2(14,14),Vector2(28,28)))
	for f in visible:
		reserved.append(Rect2(pos(f.position)-Vector2(9,9),Vector2(18,18)))
	for drop in g.supply:
		if drop.delay<=0. and (drop.pos.y>=ABOVE)==upper:
			reserved.append(Rect2(pos(drop.pos)-Vector2(9,9),Vector2(18,18)))
	if preview.is_empty(): _training_reservations(g,reserved)
	for item in labels:
		var label=item[0]
		if not upper:
			if label in ["北吊台","观星台","铜索吊台"]: continue
			if label=="双拱风楼": label="风楼下巷"
			label={"染坊":"底巷","星廊":"月门暗道","过街廊桥":"桥下通道","卸货台":"装卸通道","铜匠铺":"铜匠内廊"}.get(label,label)
		var q=origin+Vector2(item[1],item[2])*scale
		var half=Vector2(label.length()*8.2,10.)
		var at=q
		var hit=false
		for offset in [Vector2.ZERO,Vector2(0,-18),Vector2(0,18),Vector2(-24,0),Vector2(24,0),Vector2(0,-31),Vector2(0,31),Vector2(-43,0),Vector2(43,0),Vector2(-32,26),Vector2(32,26)]:
			at=(q+offset).clamp(area.position+half,area.end-half)
			hit=false
			for other in reserved:
				if Rect2(at-half,half*2.).intersects(other):
					hit=true
					break
			if not hit: break
		if hit: continue
		reserved.append(Rect2(at-half,half*2.))
		h.txt(label,at.x,at.y,15,h.WHITE,.5,true)

func _rungs(h,p,n):
	var side=Vector2(n.y,-n.x)
	for k in [-1.,1.]: h.draw_line(p+n*7+side*k*4.2,p-n*7+side*k*4.2,AMBER,1.7,true)
	for k in 3: h.draw_line(p+n*(k-1)*4.-side*4.5,p+n*(k-1)*4.+side*4.5,AMBER,1.6,true)

func _leap(h,a,b):
	h.draw_dashed_line(a,b,AMBER,2.3,4.1)
	for p in [a,b]: h.draw_circle(p,3.1,AMBER,true,-1,true)

func _dot(h,p,color,ring=false,dim=false):
	if ring: h.draw_circle(p,9,AMBER,false,2.,true)
	h.draw_circle(p,6,h.INK,true,-1,true)
	h.draw_circle(p,4.6,color,not dim,1.8 if dim else -1.,true)

func _player(h,p,yaw):
	var d=Vector2(0,-1).rotated(-yaw)
	var side=d.orthogonal()
	h.draw_circle(p,11,h.INK,true,-1,true)
	h.poly([p+d*14,p-d*7+side*7,p-d*4,p-d*7-side*7],AMBER)

func _route_marks(g):
	# Use the same world-space points as the timed checkpoints.
	var data=g.courses()[g.drill]
	var points=[pos(data.start)]
	for i in data.heights.size():
		points.append(pos(g.trial.checkpoint(data,i)))
	return points

func _track_leg(g,points,i):
	var vertices=[points[i-1]]
	if g.frontier:
		# Trace the coach's turn-in point. A diagonal drawn straight from
		# one centre to the next can lead off the corner of the roof.
		var data=g.courses()[g.drill]
		if i>=2 and "moves" in data and data.moves[i-1].size()>2:
			var bend:Vector3=g.trial.checkpoint(data,i-2)
			if absf(data.moves[i-2][0])<.1: bend.z=data.moves[i-1][2]
			else: bend.x=data.moves[i-1][2]
			vertices.append(pos(bend))
	if g.circuit.active:
		if i==3: vertices.append(pos(Vector3(18.86,4.85,7.414)))
		if i==4: vertices.append(pos(Vector3(24.3,5.5,-4.85)))
		if i==6:
			for j in 5: vertices.append(origin+g.circuit.BENDS[j]*scale)
	vertices.append(points[i])
	return vertices

func _training_reservations(g,reserved):
	var marks=[]
	if g.practice or g.circuit.active:
		marks=_route_marks(g)
		for i in range(1,marks.size()):
			var path=_track_leg(g,marks,i)
			for k in range(1,path.size()):
				var a=path[k-1]
				var b=path[k]
				var steps=ceili(a.distance_to(b)/14.)
				for j in range(1,steps):
					reserved.append(Rect2(a.lerp(b,float(j)/steps)-Vector2(5,5),Vector2(10,10)))
	elif g.outpost.active:
		for i in [1,3,5]: marks.append(pos(g.outpost.station[i]))
		for j in [1,2]: marks.append(_flag_position(marks[j]))
	for mark in marks: reserved.append(Rect2(mark-Vector2(14,14),Vector2(28,28)))

func _pin(h,at,label,color,active):
	var r=12. if active else 10.
	h.draw_circle(at,r+2,h.INK,true,-1,true)
	h.draw_circle(at,r,color,active,-1. if active else 1.8,true)
	h.txt(label,at.x,at.y,15,h.INK if active else color,.5)

func _track(h,g):
	var points=_route_marks(g)
	for i in range(1,points.size()):
		var color=h.CYAN if i<=g.progress else (AMBER if i==g.progress+1 else LIGHT)
		var path=_track_leg(g,points,i)
		for k in range(1,path.size()):
			h.draw_line(path[k-1],path[k],h.INK,5.,true)
			if i<=g.progress+1: h.draw_line(path[k-1],path[k],color,2.6,true)
			else: h.draw_dashed_line(path[k-1],path[k],color,2.,5.)
	for i in points.size():
		if i==0 and g.circuit.active: continue
		if g.circuit.active and points[i].distance_to(pos(g.player.position))<19.: continue
		var active=i==g.progress+1 and not g.trial.failed
		var color=h.CYAN if i<=g.progress else (AMBER if active else LIGHT)
		if i<=g.progress and points[i].distance_to(pos(g.player.position))<19.: continue
		_pin(h,points[i],i if i>0 else "起",color,active)

func _flag_position(p):
	# Offset the letter so the live enemy dot can occupy the exact spawn.
	return p+Vector2(30. if p.x<=origin.x else -30.,0.)

func _station(h,g):
	var post=g.outpost
	for side in 2:
		var current=int(post.alternate)==side
		var color=h.RED if current else LIGHT
		var entrance=pos(post.station[3+side*2])
		var badge=_flag_position(entrance)
		h.draw_line(entrance,badge,h.INK,4.,true)
		h.draw_line(entrance,badge,color,2.,true)
		h.draw_circle(entrance,4.,color,true,-1,true)
		_pin(h,badge,"AB"[side],color,current)
	var home=pos(post.station[1])
	if home.distance_to(pos(g.player.position))>20.: _pin(h,home,"守",h.CYAN,false)

func _training_key(h,g,x,y):
	var routes=g.courses()
	var post=g.outpost
	h.txt("按数字键换路线" if g.practice else "按数字键换守点",x,y+12,18,h.WHITE)
	for i in routes.size():
		var selected=i==g.drill
		var at=y+44+i*(23 if routes.size()>8 else (26 if routes.size()>7 else 30))
		var color=AMBER if selected else LIGHT
		if selected: h.rect(x-4,at-11,216,22,Color("ffcc601e"))
		h.rect(x,at-10,23,20,AMBER if selected else HIGH)
		h.txt(i+1,x+11.5,at,15,h.INK if selected else h.WHITE,.5)
		h.txt(routes[i].title if g.practice else post.at(g,i)[0],x+35,at,16,color)
		h.txt(("追逐" if g.duel else "计圈") if "loop" in routes[i] else "%.2f m"%routes[i].heights[-1],x+205,at,15,color,1.)
	h.line(x,y+247,x+205,y+247,h.SOFT)
	if g.circuit.active:
		for i in g.circuit.NAMES.size():
			var at=y+269+i*26
			var active=i==g.progress and not g.trial.failed
			var color=h.CYAN if i<g.progress else (AMBER if active else LIGHT)
			_pin(h,Vector2(x+12,at),i+1,color,active)
			h.txt(g.circuit.NAMES[i],x+34,at,15,color)
			h.txt("%.2f 秒"%g.trial.splits[i] if i<g.trial.splits.size() else "%.2f m"%g.circuit.COURSE.heights[i],x+205,at,15,color,1.)
		h.line(x,y+446,x+205,y+446,h.SOFT)
		var mode="C    返回单人计圈" if g.duel else "C    加入变异体追逐"
		h.txt(mode,x,y+471,16,h.CYAN)
		h.txt("滚轮换层    松开 M 继续",x,y+516,15,h.WHITE)
		return
	if g.practice:
		h.txt("落点",x,y+273,15,LIGHT)
		h.txt("高度",x+110,y+273,15,LIGHT,1.)
		h.txt("用时",x+205,y+273,15,LIGHT,1.)
		for i in routes[g.drill].heights.size():
			var at=y+305+i*(26 if routes[g.drill].heights.size()>4 else 32)
			var elapsed=g.trial.splits
			var active=i==g.progress and not g.trial.failed
			var color=h.CYAN if i<g.progress else (AMBER if active else LIGHT)
			_pin(h,Vector2(x+13,at),i+1,color,active)
			h.txt("%.2f m"%routes[g.drill].heights[i],x+110,at,16,color,1.)
			var split=i-maxi(0,g.trial.practice_from)
			h.txt("%.2f 秒"%elapsed[split] if split>=0 and split<elapsed.size() else "—",x+205,at,16,color,1.)
		h.txt("C    转到"+post.at(g,g.drill)[0]+"守点",x,y+453,17,h.CYAN)
	else:
		h.txt("变异体出发位置",x,y+274,16,LIGHT)
		for side in 2:
			var at=y+309+37*side
			var current=int(post.alternate)==side
			_pin(h,Vector2(x+13,at),"AB"[side],h.RED if current else LIGHT,current)
			h.txt(post.station[2+side*2],x+36,at,17,h.WHITE)
			if current: h.txt("当前来路",x+205,at,15,h.RED,1.)
		h.txt("V    换进攻方向",x,y+389,16,h.WHITE)
		var place="第 %d 跳"%(post.route_step+1) if post.route_step>=0 else routes[g.drill].title
		h.txt("C    返回"+place,x,y+453,17,h.CYAN)
	h.line(x,y+425,x+205,y+425,h.SOFT)
	h.txt("滚轮切换地图层",x,y+489,16,LIGHT)
	h.txt("松开 M 继续练习",x,y+523,17,h.WHITE)

static func show_post(g):
	return not (g.practice or g.duel or g.outpost.active or g.circuit.active)

static func shield(h,at:Vector2,r:float,index:int=0,number:bool=false):
	var shape=PackedVector2Array([Vector2(-.92,-.85),Vector2(.92,-.85),Vector2(.82,.3),Vector2(0,1.),Vector2(-.82,.3)])
	var tint=COLORS[index]
	for size in [1.22,1.,.75]:
		h.draw_colored_polygon(Transform2D(0.,Vector2.ONE*r*size,0.,at)*shape,tint if size==1. else Color("0b1826"))
	if number: h.txt(str(index+1),at.x,at.y-1.,roundi(r*1.32),tint,.5)
	else:
		h.draw_line(at+Vector2(-.38,-.23)*r,at+Vector2(.38,-.23)*r,tint,r*.23,true)
		h.draw_line(at+Vector2(0,-.23)*r,at+Vector2(0,.38)*r,tint,r*.23,true)

func draw(h,g):
	var upper=g.map_upper
	var window=h.center-Vector2(466,355)
	var left=window.x+30.
	var x=window.x+692.
	var y=window.y+105.
	scale=minf(612./(extents.x*2.),551./(extents.y*2.))
	origin=window+Vector2(339,372)
	h.rect(0,0,h.width,h.height,Color("020a10ac"))
	h.cut(window.x,window.y,932.,710.,Color("0b1925fa"),16.)
	h.txt(g.map_title,left,window.y+46,27,h.WHITE)
	h.line(left+127,window.y+34,left+127,window.y+60,h.SOFT)
	h.txt("高台与屋顶" if upper else "街道与暗道",left+149,window.y+46,19,AMBER)
	h.txt("北   ↑",left+596,window.y+46,17,LIGHT,1.)
	h.line(left,window.y+78,window.x+901,window.y+78,h.SOFT)
	h.line(x-26,y-4,x-26,y+538,h.SOFT)
	var visible=[]
	for f in g.fighters:
		if known(g,f): visible.append(f)
	_ground(h,g,upper,visible)
	if show_post(g):
		for b in g.map.strongpoints:
			var deck=pos(b.center)
			var entry=pos(b.entry())
			var tint=COLORS[b.index]
			var dir=(deck-entry).normalized()
			var side=dir.orthogonal()
			h.draw_line(entry,deck,h.INK,6.,true)
			h.draw_line(entry,deck,tint,3.,true)
			h.draw_circle(entry,4.,tint,true,-1,true)
			if entry.distance_to(deck)>35.:
				var point=entry.lerp(deck,.54)
				h.poly([point+dir*6.,point-dir*5.+side*6.,point-dir*5.-side*6.],tint)
			shield(h,deck,12.,b.index,true)
	for drop in g.supply:
		if drop.delay>0. or (drop.pos.y>=ABOVE)!=upper: continue
		var q=pos(drop.pos)
		h.draw_circle(q,8,h.INK,true,-1,true)
		h.icon("cross",q.x,q.y,MINT,.46)
	if g.cache.available>0. and not g.player.infected:
		g.cache.marker(h,pos(g.cache.pos),11.)
		g.cache.marker(h,Vector2(x+13,y+421),10.)
		h.txt(g.Kit.LABELS[g.cache.gear]+"   %d 秒"%ceili(g.cache.available),x+42,y+421,15,AMBER)
	if g.practice or g.circuit.active: _track(h,g)
	elif g.outpost.active: _station(h,g)
	for f in visible:
		_dot(h,pos(f.position),h.RED if f.infected else h.CYAN,f.alpha or f.hero,(f.position.y>=ABOVE)!=upper)
	_player(h,pos(g.player.position),g.yaw)
	h.txt("所在高度",x,window.y+47,19,LIGHT)
	h.txt("%.1f m"%g.player.position.y,x+206,window.y+47,19,h.WHITE,1.)
	if g.practice or g.outpost.active: _training_key(h,g,x,y)
	else: _legend(h,g,x,y)
	h.line(left,window.y+663,window.x+901,window.y+663,h.SOFT)
	h.txt("每格 10 m",left,window.y+683,14,LIGHT)
	var seconds=g.seconds_left()
	var status="刀战特训" if g.duel else "剩余 %02d:%02d"%[seconds/60,seconds%60]
	if g.circuit.active: status="环线追逐" if g.duel else "城顶环线"
	elif g.practice: status="跳箱练习    "+g.courses()[g.drill].title
	elif g.outpost.active: status="守点对练    "+g.outpost.station[0]
	h.txt(status,window.x+900,window.y+683,16,h.WHITE,1.)

func _legend(h,g,x,y):
	var at=Vector2(x+13,y+15)
	_player(h,at,0.)
	_dot(h,at+Vector2.DOWN*39,h.CYAN)
	_dot(h,at+Vector2.DOWN*78,h.RED)
	_dot(h,at+Vector2.DOWN*117,h.RED,true)
	h.icon("cross",at.x,at.y+156,MINT,.55)
	_rungs(h,at+Vector2.DOWN*195,Vector2.UP)
	if g.high_routes: _leap(h,at+Vector2(-11,234),at+Vector2(11,234))
	var list=["你的位置","人类","变异体","母体或英雄","补给箱","爬梯"]
	if g.high_routes: list.append("屋顶跳点")
	for j in list.size(): h.txt(list[j],x+42,at.y+j*39,17,h.WHITE)
	h.line(x,y+278,x+205,y+278,h.SOFT)
	if show_post(g):
		h.txt("高台守点    ·    顺箭头进入",x,y+299,16,h.WHITE)
		for b in g.map.strongpoints:
			var row=y+[328,375,448][b.index]
			var tint=COLORS[b.index]
			shield(h,Vector2(x+12,row),10.,b.index,true)
			h.txt(b.title,x+34,row,17,tint)
			h.txt("单入口" if b.index else "露台",x+208,row,14,LIGHT,1.)
			preload("res://front.gd").fit(h,b.hint,x,row+21,15,208,LIGHT)
		h.txt("空心标记在另一层",x,y+499,14,LIGHT)
		h.txt("滚轮换层    松开 M 关闭",x,y+524,16,h.WHITE)
		return
	h.txt("空心标记在另一层",x,y+308,16,LIGHT)
	h.txt("母体能定位所有人类" if g.player.alpha else ("同阵营位置共享" if g.player.infected else "人类能定位所有母体"),x,y+343,16,LIGHT)
	h.txt("附近对手需在视线内",x,y+372,16,LIGHT)
	h.txt("滚轮切换地图层",x,y+451,18,AMBER)
	h.txt("松开 M 关闭",x,y+490,17,h.WHITE)
	h.txt("对局继续进行",x,y+522,16,LIGHT)
