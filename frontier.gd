extends "res://raised.gd"

# Blender exports the artwork and the exact solid dimensions together.
# Combat, the map overlay and navigation use the latter, including the
# clearance below the galleries. Never collide against decorative trim.
var layout
var is_mine=false
var port=false
var beacon:MeshInstance3D
var pilot:MeshInstance3D
var sea:ShaderMaterial
var scenery:Node3D
var material_cache={}
const Patina=preload("res://arenas/patina.gdshader")
var last_opening=-1
var routes:Array
var wheels=[]
var cloth:ShaderMaterial

func _init(spec):
	layout=spec
	is_mine=spec.ID=="quarry"
	port=spec.ID=="harbor"
	routes=layout.DRILLS.duplicate()
	if is_mine:
		# The extra pair of crates stops just short of the bridge.
		# Approach from the apron, not from beneath the low deck.
		var run=layout.COURSES[3]
		routes.append({"start":run.start,"heights":run.heights.slice(0,3),"centers":run.centers.slice(0,3)})

func _ready():
	_light()
	add_child(region)
	region.add_child(body)
	for a in layout.Shape.SOLIDS:
		collider(a[0],a[1],Basis.IDENTITY,a[2])
	for t in layout.Shape.STAIRS:
		_ramp_body(t[0],t[1],t[2],t[3],t[4],t[5],t[6],t[7])
	for r in layout.Shape.LADDERS:
		ladders.append({"foot":r[0],"normal":r[1],"top":r[2]})
	if strongpoint:
		_begin_geometry()
		for post in strongpoints: post.build(self)
		_finish()
	_nav()
	for pair in layout.GAPS: _connect_path(pair[0],pair[1],"gap")
	if DisplayServer.get_name()!="headless":
		scenery=load("res://arenas/"+layout.ID+".glb").instantiate()
		_dress(scenery)
		add_child(scenery)
		for l in layout.Shape.LAMPS: _lamp(l[0],l[1],l[2])

func freight_routes():
	return routes

func landing_pace(p:Vector3,rise:float,gravity:float)->float:
	# With the longer airtime after evolution it is easy to overshoot a
	# narrow crate and fall into the slit between the stack and the roof.
	for run in routes:
		if absf(p.x-run.start.x)>1.55: continue
		for j in 2:
			var height:float=run.heights[j]-p.y
			var ahead:float=p.z-run.centers[j]
			if height<.21 or ahead<.24: continue
			var duration=(rise+sqrt(maxf(0.,rise*rise-2.*gravity*height)))/gravity
			# Leave room for accelerating on the way up against a crate.
			return clampf((ahead+.52)/duration,2.7,4.2)
	return 4.2

func _dress(node:Node):
	if node is MeshInstance3D:
		if node.name=="Ocean":
			sea=ShaderMaterial.new()
			sea.shader=preload("res://arenas/water.gdshader")
			sea.set_shader_parameter("daylight",daylight)
			node.set_surface_override_material(0,sea)
			return
		if node.name=="Beacon": beacon=node
		if node.name=="Pilot": pilot=node
		if node.name.begins_with("Hoist_"): wheels.append(node)
		if node.name=="Pennants":
			cloth=ShaderMaterial.new()
			cloth.shader=preload("res://arenas/wind.gdshader")
			node.extra_cull_margin=.34
			node.set_surface_override_material(0,cloth)
			return
		for i in node.mesh.get_surface_count():
			var src=node.mesh.surface_get_material(i)
			var code=src.resource_name.substr(2,2).to_int()
			assert(src.resource_name.begins_with("DL") and code<=14,"Unexpected Blender material")
			if not material_cache.has(code):
				var m
				if code==14:
					m=StandardMaterial3D.new()
					m.vertex_color_use_as_albedo=true
					m.vertex_color_is_srgb=true
					m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
				else:
					m=ShaderMaterial.new()
					m.shader=Patina
					if code>0: m.set_shader_parameter("pattern",TEXTURES[code])
					var power=Vector3.ONE
					if code in [4,5]: power=Vector3(1.48,1.46,1.44)
					if code==8: power=Vector3(1.57,1.57,1.57)
					if code==9: power=Vector3(2.06,2.25,2.58) if is_mine else Vector3(1.48,1.46,1.4)
					if code==7 and is_mine: power=Vector3(1.18,1.19,1.21)
					if code==10 and not is_mine: power=Vector3(.89,.895,.91)
					if code==13: power=Vector3(1.19,1.21,1.23)
					if port and code in [6,8,9,11]:
						power*=1.15 if code==8 else 1.26 if code==9 else 1.09
					m.set_shader_parameter("gain",power)
					m.set_shader_parameter("rough",.76 if code in [8,9] else .94)
					m.set_shader_parameter("weather",is_mine)
					m.set_shader_parameter("granite",code==7)
					m.set_shader_parameter("pavement",code in [1,13])
					m.set_shader_parameter("iron",code==9)
					m.set_shader_parameter("lit",_power())
				material_cache[code]=m
			node.set_surface_override_material(i,material_cache[code])
	for child in node.get_children(): _dress(child)

func animate(t:float):
	if sea: sea.set_shader_parameter("dock_time",t)
	if beacon: beacon.rotation.y=.564*t
	if pilot:
		pilot.position.y=-1.08+.058*sin(2.32*t)+.038*sin(1.19*t)
		pilot.rotation.x=.026*sin(1.3*t)
		pilot.rotation.z=.018*sin(1.91*t+.87)
	if cloth: cloth.set_shader_parameter("breeze",t)
	# Two drums on the same drive, taking up opposite ends of a rope.
	# A counterweight rises as the other descends. The stroke eases at
	# both limits, so a paused game never snaps the pulleys into motion.
	if not wheels.is_empty():
		var drive=2.84*sin(t*.252)
		for wheel in wheels:
			wheel.rotation.z=drive if wheel.name=="Hoist_L" else -drive

func _power():
	return (.29 if daylight else 1.36) if is_mine else (.0 if daylight else 1.04)

func _lamp(p:Vector3,c:int,r:float):
	var glow=OmniLight3D.new()
	glow.position=p
	glow.light_color=Color.hex((c<<8)+255)
	glow.omni_range=r
	glow.omni_attenuation=1.36
	glow.light_energy=.54
	glow.visible=not daylight
	glow.distance_fade_enabled=true
	glow.distance_fade_begin=18.
	glow.distance_fade_length=7.
	add_child(glow)
	lamps.append(glow)

func _light():
	env=super._light()
	var shader=Shader.new()
	shader.code=SKY_SHADER
	sky_material=ShaderMaterial.new()
	sky_material.shader=shader
	env.sky.sky_material=sky_material
	sun.shadow_bias=.096
	sun.directional_shadow_max_distance=72.
	env.fog_sky_affect=0.
	env.fog_sun_scatter=.015
	illuminate(daylight)

func illuminate(day:bool):
	daylight=day
	sky_material.set_shader_parameter("day",day)
	for light in lamps: light.visible=not day
	if sea: sea.set_shader_parameter("daylight",day)
	for m in material_cache.values():
		if m is ShaderMaterial: m.set_shader_parameter("lit",_power())
	if day:
		sun.position=Vector3(33,40.35,21)
		sun.light_color=Color("fff6e6") if not is_mine else Color("ffebd1")
		sun.light_energy=1.164 if not is_mine else 1.07
		env.ambient_light_color=Color("dae4ff")
		env.ambient_light_energy=.71 if not is_mine else .82
		env.fog_light_color=Color("f2dcca") if not is_mine else Color("a3bbda")
		env.fog_density=.0031 if not is_mine else .00405
	else:
		sun.position=Vector3(25.,38.,-38.)
		sun.light_color=Color("a6ceff")
		sun.light_energy=1.06
		env.ambient_light_color=Color("a9bff6")
		env.ambient_light_energy=.69 if not is_mine else .875
		env.fog_light_color=Color("868bbc") if not is_mine else Color("647898")
		env.fog_density=.00543 if not is_mine else .00475
	if port:
		sun.directional_shadow_max_distance=91.
		sky_material.set_shader_parameter("coast",true)
		if day:
			sun.position=Vector3(-23.5,35.,31.)
			sun.light_energy=1.071
			env.ambient_light_color=Color("e1eeff")
			env.ambient_light_energy=.677
			env.fog_light_color=Color("a9becb")
			env.fog_density=.00217
		else:
			env.fog_light_color=Color("7080a4")
			env.fog_density=.00358
	sun.look_at(V,Y)

func location(p:Vector3):
	return layout.location(p)

func opening():
	var i=randi_range(0,layout.OPENINGS.size()-1 if last_opening<0 else layout.OPENINGS.size()-2)
	if last_opening>=0 and i>=last_opening: i+=1
	last_opening=i
	var posts=layout.POSTS.duplicate()
	for id in layout.OPENINGS[i]: posts[id]=layout.OPENINGS[i][id]
	return posts

# The crawlspace is intentionally absent from the 1.8 m navmesh. Path to a
# mouth first. Crossing the lintel still requires an actual crouched capsule.
func _inside(p:Vector3)->bool:
	var t=layout.CRAWL
	var offset=p-t[0]
	return p.y<.38 and absf(offset.dot(t[1]))<t[2]+.38 and absf(offset.dot(t[1].cross(Y)))<t[3]-.19

func assault_goal(p:Vector3,goal:Vector3):
	if not _inside(goal): return super.assault_goal(p,goal)
	var t=layout.CRAWL
	var length=t[2]+.96
	var side=1. if (p-t[0]).dot(t[1])>=0. else -1.
	return t[0]+t[1]*length*side

func crawl_step(f,dt:float,speed:float)->bool:
	if f.position.y>.38 or not f.has_footing(): return false
	var target:Vector3=f.destination
	var here:Vector3=f.position
	var t=layout.CRAWL
	var u:Vector3=t[1]
	var side=u.cross(Y)
	var center:Vector3=t[0]
	var along=(here-center).dot(u)
	var across=(here-center).dot(side)
	var length:float=t[2]
	if absf(along)>length+1.58 or absf(across)>t[3]+.51: return false
	var inside=_inside(here)
	var chase=_inside(target)
	if not inside and not chase: return false
	var dir=Vector3.ZERO
	if not inside:
		if absf(along)<length+.32: return false
		if absf(across)>t[3]-.49:
			# Line up in front of the opening, outside the sidewall.
			var mouth=center+u*(length+.86)*signf(along)
			dir=(mouth-here)*Vector3(1,0,1)
		else:
			dir= -u*signf(along)-side*across*.52
	elif chase:
		dir=(target-here)*Vector3(1,0,1)
		if dir.length()<1.08: dir=Vector3.ZERO
	else:
		# Once the opponent leaves, emerge at the nearer end of their route.
		var end=(target-center).dot(u)
		var toward=signf(end) if absf(end)>.35 else (1. if along>=0. else -1.)
		dir=u*toward-side*across*.57
	dir=dir.normalized()
	if not dir.is_zero_approx(): f.rotation.y=lerp_angle(f.rotation.y,atan2(-dir.x,-dir.z),dt*14.)
	f.pursuit.clear()
	f.stuck=0.
	f.simulate(dt,dir,speed,false,true)
	return true
