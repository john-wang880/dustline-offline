extends RefCounted

# Probe the same vertical capsule and level surfaces as the bullets. Display
# the distance to the first visible point only. Never follow an occluded actor.
const Tracer=preload("res://tracer.gd")
const LASERS=["A053","B016"]

static func sample(g,view:Transform3D):
	var from=view.origin
	var far=from-view.basis.z*114.
	var wall=g.ray(from,far)
	var at=wall.position if wall else far
	var direct=not wall.is_empty()
	for f in g.fighters:
		if f==g.player or f.respawn>0.: continue
		var k=1.13 if f.alpha else 1.
		var torso=g.torso_hit(from,at,f.position,k,f.tuck_ratio*f.TUCK_HEIGHT)
		var head=Geometry3D.segment_intersects_sphere(from,at,f.upper(1.59*k),.31*k)
		if not torso.is_empty():
			at=torso[0]
			direct=true
		if not head.is_empty() and head[0].distance_squared_to(from)<at.distance_squared_to(from):
			at=head[0]
			direct=true
	return from.distance_to(at) if direct and not g.ordnance.obscured(from,at) else -1.

static func laser(h,g,id):
	if g.reload_time>0. or g.player.respawn>0.: return false
	var distance=sample(g,g.cam.global_transform)
	if distance<=.36: return false
	var socket=Tracer.barrel(g,id,1)
	var origin=g.cam.global_position
	if socket==null or g.cam.is_position_behind(socket) or not g.clear(origin,socket): return false
	var point=g.cam.unproject_position(socket)+Vector2(1.4,3.1)
	var end=h.center
	var dim=clampf(1.-distance*.008,.38,1.)
	var pulse=.96+.04*sin(g.clock*6.)
	var ink=Color("ff2519")
	if point.distance_squared_to(end)>200.:
		var stem=point.lerp(end,.018)
		h.draw_line(stem,end,Color(ink,.19*dim),4.,true)
		h.draw_line(stem,end,Color("ff6452",.77*dim),1.,true)
	for i in range(4,0,-1):
		h.draw_circle(end,(3.8+2.58*i)*pulse,Color(ink,.081*dim),true,-1.,true)
	h.draw_circle(end,3.85,Color("640d0b"),true,-1.,true)
	h.draw_circle(end,3.04,Color("ff3027"),true,-1.,true)
	h.draw_circle(end,1.47,Color("ffe7c6"),true,-1.,true)
	return true

static func mark(h,g):
	# Ring marks change with recoil. The sight never turns into a wallhack.
	if g.reload_time>0. or g.aux.stab>0.: return
	var radius=23.+6.*g.kick
	for index in 4:
		var angle=index*PI*.5+PI*.25
		h.draw_arc(h.center,radius,angle-.34,angle+.34,12,Color("091729ea"),4.,true)
		h.draw_arc(h.center,radius,angle-.34,angle+.34,12,Color("54fff1"),1.8,true)

static func wide(h,g,fade:float):
	var c=h.center
	var r=Vector2(h.width*.395,h.height*.362)
	var contour=PackedVector2Array()
	for k in 4:
		var flip=Vector2(1. if k in [0,3] else -1.,1. if k<2 else -1.)
		var center=c+(r-Vector2.ONE*r.y*.51)*flip
		for i in 25:
			var unit=Vector2.from_angle((k+i/24.)*PI*.5)
			contour.append(center+unit*r.y*.51)
	var ink=Color("0b1821",fade)
	var glint=Color("73ebf1",.89*fade)
	# Fill only the space between the lens and its tight outer rectangle.
	# Four straight bars cover the remaining corners on wide displays.
	for k in contour.size():
		var a=contour[k-1]
		var b=contour[k]
		var p=Vector2(a.x,c.y+signf(a.y-c.y)*r.y)
		var q=Vector2(b.x,c.y+signf(b.y-c.y)*r.y)
		if absf(a.x-b.x)>.01 and (p.distance_to(a)>.01 or q.distance_to(b)>.01):
			h.draw_colored_polygon(PackedVector2Array([a,b,q,p]),ink)
	h.rect(0,0,h.width,c.y-r.y,ink)
	h.rect(0,c.y+r.y,h.width,c.y-r.y+1.,ink)
	h.rect(0,c.y-r.y,c.x-r.x,r.y*2.,ink)
	h.rect(c.x+r.x,c.y-r.y,c.x-r.x+1.,r.y*2.,ink)
	contour.append(contour[0])
	h.draw_polyline(contour,Color("0d2129",fade),14.,true)
	h.draw_polyline(contour,Color("4d7881",fade),2.,true)
	for side in [-1.,1.]:
		var x=Vector2.RIGHT*side
		var y=Vector2.DOWN*side
		h.draw_line(c+x*7.,c+x*r.x,ink,1.4,true)
		h.draw_line(c+y*7.,c+y*r.y,ink,1.6,true)
		for i in range(1,17):
			var mid=c+x*i*(r.y*.082)
			var span=9.4 if i%4==0 else 4.
			h.draw_line(mid+y*span,mid-y*span,ink,1.7,true)
			if i%4==0:
				h.draw_line(mid+y*1.8,mid-y*1.8,glint,1.15,true)
		h.draw_line(c+x*92.,c+x*(r.x-6.),ink,4.,true)
		h.draw_line(c+x*(r.x-109.),c+x*(r.x-24.),glint,1.4,true)
	for i in 6:
		var drop=c+Vector2.DOWN*(i+1)*r.y*.094
		var end=Vector2.RIGHT*(25.-i*3.)
		h.draw_line(drop-end,drop+end,ink,1.75,true)
	h.draw_arc(c,33.,0.,TAU,80,Color("0e272a",.7*fade),1.2,true)
	h.draw_circle(c,4.,ink,true,-1,true)
	h.draw_circle(c,2.8,Color("ff6033",fade),true,-1,true)
	var gap=sample(g,g.cam.global_transform)
	h.rect(c.x+34,c.y+60,94,27,Color("091c23",.78*fade))
	h.txt("%05.1f m"%gap if gap>0. else "--.- m",c.x+81,c.y+72,16,glint,.5)

