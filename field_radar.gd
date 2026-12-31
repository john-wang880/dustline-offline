extends Node2D

# Bake both tactical layers only when the arena changes. In the match the
# moving part is one textured disc, the compass and the visible contacts.
const Chart=preload("res://field_map.gd")
const R=78.
const SCALE=3.18
const CENTER=Vector2(107,103)
const SUN=Color("ffd16c")
const SHADOW=Color("07141f")
const SHEET=864.
var surface:SubViewport
var chart
var arena=""
var scale_map=1.
var ladders=[]

func prepare(h,g):
	if not surface:
		surface=SubViewport.new()
		surface.disable_3d=true
		surface.transparent_bg=true
		surface.size=Vector2i(int(SHEET),int(SHEET)*2)
		h.add_child(surface)
		surface.add_child(self)
	if arena==g.arena: return
	arena=g.arena
	chart=h.chart
	scale_map=(SHEET-10.)/(2.*maxf(chart.extents.x,chart.extents.y))
	ladders.clear()
	for ladder in g.map.ladders:
		ladders.append(Chart.flat(ladder.foot+ladder.normal*.52))
	surface.render_target_update_mode=SubViewport.UPDATE_ONCE
	queue_redraw()

func _draw():
	if not chart: return
	for deck in 2:
		var origin=Vector2(.5,.5+deck)*SHEET
		var bounds=chart.extents*scale_map
		var base=Rect2(origin-bounds,2.*bounds)
		draw_rect(base,Color("354554"))
		for j in range(-8,9):
			var value=j*5.*scale_map
			if absf(value)<bounds.x:
				draw_line(Vector2(origin.x+value,base.position.y),Vector2(origin.x+value,base.end.y),Color("aac9e526"),1.65)
			if absf(value)<bounds.y:
				draw_line(Vector2(base.position.x,origin.y+value),Vector2(base.end.x,origin.y+value),Color("aac9e526"),1.65)
		var transform_map=Transform2D(0.,Vector2.ONE*scale_map,0.,origin)
		for part in chart.layers[deck]:
			var polyline=transform_map*part.poly
			if Geometry2D.triangulate_polygon(polyline).is_empty(): continue
			var ink=Color("9caeb9")
			if part.shade==Chart.WALL: ink=Color("152431")
			elif part.shade==Chart.CRATE: ink=Color("c6a16d")
			elif part.shade==Chart.ROOF: ink=Color("92bac5")
			elif part.shade==Chart.LOFT: ink=Color("628f9b")
			elif part.shade==Chart.HIGH: ink=Color("526d7a")
			elif part.thin: ink=Color("698394")
			draw_colored_polygon(polyline,ink)
			if part.thin: continue
			polyline.append(polyline[0])
			draw_polyline(polyline,Color("102635dd"),3.4,true)
			if part.shade!=Chart.CRATE:
				draw_line(polyline[0],polyline[1],Color("d1e5efaa"),2.,true)
		draw_rect(base,Color("bad1d9"),false,4.)
		for slope in chart.slopes:
			var side=slope[2]*scale_map*.88
			for i in 6:
				var pt=transform_map*(slope[0]+slope[1]*(i-2.5)*.34)
				draw_line(pt-side,pt+side,Color("d1dee4"),2.5,true)
		for ladder in ladders:
			var at=transform_map*ladder
			draw_rect(Rect2(at-Vector2(5.,8.),Vector2(10.,16.)),Color("ffca65"))

static func view_for(offset:Vector2,angle:float,bounds:Vector2)->Transform2D:
	# Look slightly ahead. Near the edge, spend the empty border on playable
	# space and keep the gold player arrow within the inner third of the dial.
	var pad=bounds-Vector2.ONE*10.
	var pivot=(offset+Vector2.UP.rotated(-angle)*4.5).clamp(-pad,pad)
	pivot=offset+(pivot-offset).limit_length(8.)
	var basis_map=Transform2D(angle,Vector2.ZERO).scaled(Vector2.ONE*SCALE)
	basis_map.origin=-(basis_map*pivot)
	return basis_map

static func rim_slot(direction:Vector2,taken:Array)->Vector2:
	# Group nearby bearings along the circumference, never move an in-range
	# contact. At 16 players there are always enough slots on the rim.
	var unit=direction.normalized()
	# A second row keeps grouped contacts close to their true direction.
	for i in 32:
		var angle=ceilf(i*.5)*.169*(1. if i%2 else -1.)
		var bearing=unit.rotated(angle)
		for radius in [71.,60.]:
			var candidate=bearing*radius
			var clear=true
			for other in taken:
				if candidate.distance_squared_to(other)<99.:
					clear=false
					break
			if clear:
				taken.append(candidate)
				return candidate
	return unit*71.

func _map(h,view,upper):
	var back=view.affine_inverse()
	var boundary=Rect2(-chart.extents,chart.extents*2.)
	var polyline=h._radar_footprint(boundary,view,back.origin)
	if polyline.is_empty(): return
	var uv=PackedVector2Array()
	var bias=Vector2(.5,1.5 if upper else .5)
	for corner in polyline:
		uv.append((bias+(back*corner)*scale_map/SHEET)*Vector2(1.,.5))
	h.draw_polygon(polyline,PackedColorArray([Color(1.,1.,1.,.91)]),uv,surface.get_texture())

static func _cone(h,player:Vector2):
	var polyline=PackedVector2Array([player])
	var colors=PackedColorArray([Color("ffdc759a")])
	for j in 17:
		var axis=Vector2.UP.rotated((j-8)*.078)
		var projection=player.dot(axis)
		var reach=sqrt(projection*projection+R*R-player.length_squared())-projection
		polyline.append(player+axis*reach)
		colors.append(Color("ffdb5809"))
	h.draw_polygon(polyline,colors)
	for end in [polyline[1],polyline[-1]]: h.draw_line(player,end,Color("ffe49c62"),1.,true)

static func _marker(h,f,v:Vector2,outside:bool,height:float):
	var color=Color("ff5539") if f.infected else Color("65ffea")
	if f.alpha or f.hero:
		h.draw_circle(v,7.,SHADOW,true,-1,true)
		h.draw_circle(v,6.25,SUN,false,1.35,true)
	if outside:
		var normal=v.normalized()
		var perp=normal.orthogonal()
		for span in [5.8,4.]:
			h.poly([v+normal*span,v+perp*span-normal*span*.69,v-perp*span-normal*span*.69],SHADOW if span>5 else color)
	elif f.infected:
		for span in [6.2,4.75]:
			h.poly([v+Vector2.UP*span,v+Vector2.RIGHT*span,v+Vector2.DOWN*span,v+Vector2.LEFT*span],SHADOW if span>5 else color)
	else:
		h.draw_circle(v,4.9,SHADOW,true,-1,true)
		h.draw_circle(v,3.6,color,true,-1,true)
	if absf(height)>1.7 and not outside:
		var up=Vector2.UP*signf(height)
		var path=PackedVector2Array([v+up*5.8-Vector2(3.,0),v+up*8.5,v+up*5.8+Vector2(3.,0)])
		h.draw_polyline(path,SHADOW,3.,true)
		h.draw_polyline(path,Color.WHITE,1.55,true)

static func _rim(h,angle):
	h.draw_arc(Vector2.ZERO,80.,0,TAU,96,Color("061423fb"),5.,true)
	h.draw_arc(Vector2.ZERO,82.,0,TAU,96,Color("b5cfdad5"),1.35,true)
	h.draw_arc(Vector2.ZERO,78.,0,TAU,96,Color("b5cfdab2"),1.,true)
	for j in 48:
		var u=Vector2.from_angle(j*TAU/48.)
		h.draw_line(u*80.,u*(74. if j%4==0 else 77.),Color("d7e3ebbd"),1.45,true)
	for j in 4:
		var a=j*PI*.5
		h.draw_arc(Vector2.ZERO,84.,a-.18,a+.18,12,SUN if j==3 else Color("99b9ca"),2.35,true)
	var north=Vector2.UP.rotated(angle)*86.
	h.draw_circle(north,10.,SHADOW,true,-1,true)
	h.txt("N",north.x,north.y-1,14,SUN,.5)

func paint(h,g,location:String):
	prepare(h,g)
	var pos=g.player.position
	var view=view_for(Chart.flat(pos),g.yaw,chart.extents)
	var me=view*Chart.flat(pos)
	h.draw_set_transform(CENTER)
	h.draw_circle(Vector2.ZERO,83.,Color("0b1828d4"),true,-1,true)
	_map(h,view,pos.y>Chart.ABOVE)
	_cone(h,me)
	for drop in g.supply:
		if drop.delay>0.: continue
		var at=view*Chart.flat(drop.pos)
		if at.length()>71.: continue
		h.rect(at.x-5,at.y-5,10,10,Color("143a2c"))
		h.rect(at.x-1,at.y-3.6,2,7.2,Color("adff86"))
		h.rect(at.x-3.6,at.y-1,7.2,2,Color("adff86"))
	var taken=[]
	var near=[]
	var distant=[]
	for f in g.fighters:
		if not Chart.known(g,f): continue
		var at=view*Chart.flat(f.position)
		if at.length()>69.:
			distant.append([f,at])
		else:
			near.append([f,at])
			if at.length()>50.: taken.append(at)
	if Chart.show_post(g):
		for b in g.map.strongpoints:
			var post=view*Chart.flat(b.center)
			if post.length()>69.: post=rim_slot(post,taken)
			elif post.length()>50.: taken.append(post)
			if me.distance_to(post)>12.: Chart.shield(h,post,7.2,b.index)
	for pair in distant:
		_marker(h,pair[0],rim_slot(pair[1],taken),true,0.)
	# Paint hostiles last at shared positions.
	for hostile in [false,true]:
		for pair in near:
			var f=pair[0]
			if (f.infected!=g.player.infected)==hostile:
				_marker(h,f,pair[1],false,f.position.y-pos.y)
	if g.cache.available>0. and not g.player.infected:
		g.cache.marker(h,(view*Chart.flat(g.cache.pos)).limit_length(69.),7.9)
	for size in [1.28,1.]:
		h.poly([me+Vector2(0,-10)*size,me+Vector2(7,7)*size,me+Vector2(0,4)*size,me+Vector2(-7,7)*size],SHADOW if size>1. else SUN)
	h.poly([me+Vector2(0,-9),me+Vector2(0,3),me+Vector2(-6,6)],Color("fff8c8"))
	_rim(h,g.yaw)
	h.draw_set_transform(Vector2.ZERO)
	var suffix=" 选路线" if g.practice or g.circuit.active else " 选守点" if g.outpost.active else ""
	var caption=location+suffix
	var length=h.FONT.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	var x=CENTER.x-(length+30.)*.5
	h.cut(x-12,190,length+54,25,Color("071522ca"),7)
	h.txt(caption,x,201,16,SUN,0.,true)
	h.rect(x+length+7,194,21,17,Color("bdd4df39"))
	h.txt("M",x+length+17.5,201,13,h.WHITE,.5)
