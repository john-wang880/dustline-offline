extends Node3D

# Terrain coordinates are in metres. The same solids drive cover, collision, radar
# and the navigation mesh. Ornament and the distant skyline are visual only.
const Cargo=preload("res://cargo.gd")
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const V = Vector3.ZERO
# Keys double as the sRGB tint for each batch of masonry and timber.
const SAND = 0xFFFAE9
const WALL = 0xFFF1DA
const CLAY = 0xBEA083
const TRIM = 0xEFE0C5
const DARK = 0x92786D
const WOOD = 0xFFEAC8
const SEA = 0x719498
const BLUE = 0x4C6770
const IVORY = 0xFFF5E3
const METAL = 0x505052
const CRATE = 0xFDE9CB
const STEEL = 0x83898B
const ROCK = 0xD7C8BD
const IRON = 0xDBD7D5
const ROOF = 0x97C0CF
const LIME = 0xE6E4DF
const PALE = 0xF9FAFF
const PAVING = 0xC8C7C9
const FIELD = 0xFFF1DD
const TEXTURES = [
	null, preload("res://textures/seaworn_stone_tiles.jpg"),
	preload("res://textures/plaster_stone_wall_01.jpg"),
	preload("res://textures/sandstone_blocks_05.jpg"),
	preload("res://textures/weathered_brown_planks.jpg"),
	preload("res://textures/wood_planks_dirt.jpg"),
	preload("res://textures/concrete_wall_007.jpg"),
	preload("res://textures/cliff_side.jpg"),
	preload("res://textures/metal_plate_02.jpg"),
	preload("res://textures/worn_corrugated_iron.jpg"),
	preload("res://textures/white_sandstone_blocks_02.jpg"),
	preload("res://textures/plastered_wall_05.jpg"),
	preload("res://textures/sandstone_blocks_08.jpg"),
	preload("res://textures/stone_tiles_02.jpg")]
const UV_SCALE = [1.0,.174,.136,.31,.36,.47,.23,.046,.49,.19,.23,.135,.14,.18]
const MATERIALS = {
	ROCK:7, IRON:8, ROOF:9, LIME:10, PALE:11, PAVING:12, FIELD:13,
	SAND:1, WALL:2, CLAY:3, TRIM:3, DARK:4, WOOD:4, SEA:5, BLUE:5, CRATE:5,
	0xCED2CA:6, 0xE3D9C9:6, 0xE4BE98:2, 0xEDD4B3:2, 0xE0C5A0:3,
	0x977D62:3, 0x989797:6, 0xCEAA86:5, 0xFFDEAC:4, 0x98A9AD:4}
var strongpoint
var strongpoints=[]
var batches := []
var used := {}
var ladders := []
var rng := RandomNumberGenerator.new()
var body := StaticBody3D.new()
var region := NavigationRegion3D.new()
var _region_live=false
var footprints := []
var sun := DirectionalLight3D.new()
var sky:Sky
var colors := {}

func _ready():
	rng.seed = 1997
	_light()
	_begin_geometry()
	add_child(region)
	region.add_child(body)
	_ground()
	_courtyard()
	_outskirts()
	_decor()
	for post in strongpoints: post.build(self)
	_finish()
	_nav()

func _light():
	if not sky: sky=Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("305575")
	sm.sky_horizon_color = Color("d2d6d1")
	sm.sky_curve = 0.45
	sm.ground_horizon_color = Color("d2c7b8")
	sm.ground_bottom_color = Color("9f8a7a")
	sm.sun_angle_max = 16.0
	sm.sun_curve = 0.15
	sky.sky_material = sm
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("ccdcfa")
	e.ambient_light_energy = 0.63
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = true
	e.fog_light_color = Color("efdfcd")
	e.fog_density = 0.006
	e.fog_sky_affect = 0.0
	var environment := WorldEnvironment.new()
	environment.environment = e
	add_child(environment)
	add_child(sun)
	sun.light_color = Color("fff0d4")
	sun.light_energy = 1.27
	sun.position = Vector3(33,49,27)
	sun.look_at(V,Y)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.16
	sun.shadow_normal_bias = 0.9
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 53
	sun.directional_shadow_split_1 = 0.32
	return e

func _begin_geometry():
	for i in TEXTURES.size():
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		batches.append(st)

func _finish():
	var mesh := MeshInstance3D.new()
	var result := ArrayMesh.new()
	for i in batches.size():
		if not used.has(i): continue
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = .92
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = TEXTURES[i]
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		batches[i].set_material(mat)
		batches[i].index()
		batches[i].commit(result)
	mesh.mesh=result
	add_child(mesh)
	batches.clear()

# The physics world can still expose the preceding level's navigation
# map for a few ticks. Each instance owns one immutable region.
func navigation_ready(point:Vector3)->bool:
	if _region_live:return true
	var nav=get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav)==0:return false
	_region_live=NavigationServer3D.map_get_closest_point_owner(nav,point)==region.get_rid()
	return _region_live

func _nav():
	var nav := NavigationMesh.new()
	nav.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav.cell_size = .2
	nav.cell_height = .1
	nav.agent_height = 1.8
	nav.agent_radius = .4
	nav.agent_max_climb = .3
	nav.agent_max_slope = 47
	nav.region_min_size = 1
	nav.edge_max_error = 1.1
	nav.border_size = 0.0
	var data := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(nav,data,region)
	# Recast sees a hollow shell. Mark only the space under the high
	# part of the steps, leaving both the approach and the walking
	# plane navigable. Otherwise a second path can form inside the hull.
	for part in body.get_children():
		if not part.has_meta("ramp"): continue
		var size:Vector3=part.get_meta("ramp")
		if size.y<nav.agent_height: continue
		var near=size.z*(.5-1.12/size.y)
		var far=-size.z*.5
		var x=size.x*.5
		var footprint=PackedVector3Array()
		for pt in [Vector3(-x,0.,near),Vector3(-x,0.,far),Vector3(x,0.,far),Vector3(x,0.,near)]:
			footprint.append(part.transform*pt)
		data.add_projected_obstruction(footprint,part.position.y-.08,.84,false)
	NavigationServer3D.bake_from_source_geometry_data(nav,data)
	region.navigation_mesh = nav

func _color(c:int) -> Color:
	if not colors.has(c):
		colors[c] = Color.hex((c << 8) + 255)
	return colors[c]

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:int):
	var normal := (c-a).cross(b-a).normalized()
	var uvx := X if abs(normal.x)<0.7 else Z
	var uvy := -Y if abs(normal.y)<0.7 else Z
	var kind:int=MATERIALS.get(col,0)
	used[kind]=true
	var geometry:SurfaceTool=batches[kind]
	var tint=_color(col)
	geometry.set_normal(normal)
	for p:Vector3 in [a,b,c,c,d,a]:
		var dirt=clampf(p.y*.22+.73,.73,1.) if abs(normal.y)<.7 and kind!=0 else 1.
		geometry.set_color(Color(tint.r*dirt,tint.g*dirt,tint.b*dirt))
		geometry.set_uv(Vector2(p.dot(uvx),p.dot(uvy))*UV_SCALE[kind])
		geometry.add_vertex(p)

func box(p:Vector3,s:Vector3,col:int,basis:Basis=Basis.IDENTITY):
	var x=basis.x*s.x*.5
	var y=basis.y*s.y*.5
	var z=basis.z*s.z*.5
	quad(p-x+y+z,p+x+y+z,p+x-y+z,p-x-y+z,col)
	quad(p+x+y-z,p-x+y-z,p-x-y-z,p+x-y-z,col)
	quad(p+x+y+z,p+x+y-z,p+x-y-z,p+x-y+z,col)
	quad(p-x+y-z,p-x+y+z,p-x-y+z,p-x-y-z,col)
	quad(p-x+y-z,p+x+y-z,p+x+y+z,p-x+y+z,col)
	quad(p-x-y+z,p+x-y+z,p+x-y-z,p-x-y-z,col)

func bar(a:Vector3,b:Vector3,w:float,col:int,depth:float=-1):
	var dir := (b-a).normalized()
	var basis := Basis.looking_at(dir, Y if abs(dir.y)<.99 else X)
	box((a+b)*.5,Vector3(w,w if depth<0 else depth,a.distance_to(b)),col,basis)

func collider(p:Vector3,s:Vector3,basis:Basis=Basis.IDENTITY,footfall:String="step"):
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = s
	shape.transform = Transform3D(basis,p)
	if footfall!="step": shape.set_meta("footfall",footfall)
	body.add_child(shape)
	if p.y-s.y*.5 < .5 and p.y+s.y*.5>0.5:
		footprints.append(Rect2(p.x-s.x*.5,p.z-s.z*.5,s.x,s.z))

func slab(x:float,z:float,w:float,d:float,h:float,col:int,y:float=0.0):
	var p=Vector3(x,y+h*.5,z)
	var s=Vector3(w,h,d)
	box(p,s,col)
	collider(p,s)

func ring(p:Vector3, r1:float, r2:float, height:float, col:int,n:int=12):
	for i in n:
		var a = X.rotated(Y,TAU*i/n)
		var b = X.rotated(Y,TAU*(i+1)/n)
		quad(p+b*r1,p+a*r1,p+a*r2+Y*height,p+b*r2+Y*height,col)
		if r2>0.0:
			quad(p+a*r2+Y*height,p+b*r2+Y*height,p+Y*height,p+Y*height,col)

func _ground():
	slab(0,0,60,56,.4,SAND,-.4)
	for i in 140:
		var p=Vector3(rng.randf_range(-23,23),.001,rng.randf_range(-22,22))
		var r=rng.randf_range(.02,.12)
		ring(p,r,r*.75,r*.42,0x877A6A,5)

func block(x:float,z:float,w:float,d:float,h:float,col:int,solid:bool=true,base:float=0):
	var p=Vector3(x,base,z)
	if solid: slab(x,z,w,d,h,col,base)
	else: box(p+Y*h*.5,Vector3(w,h,d),col)
	box(p+Y*(h-.11),Vector3(w+.2,.22,d+.2),TRIM)
	box(p+Y*(h-.31),Vector3(w+.09,.16,d+.09),CLAY)
	box(p+Y*.36,Vector3(w+.08,.72,d+.08),0x977D62)
	for j in [-1,1]:
		for k in [-1,1]:
			var q=p+Vector3(j*w/2,0,k*d/2)
			for b in 4:
				box(q+Y*(b*.35+.175),Vector3(.35 if b%2 else .54,.34,.54 if b%2 else .35),CLAY)

func window(p:Vector3,rot:float=0,awning:bool=false):
	var b=Basis(Y,rot)
	box(p,Vector3(1.08,1.65,.2),CLAY,b)
	box(p+b.z*.12,Vector3(.84,1.42,.09),0x342831,b)
	for i in [-1,1]:
		box(p+b.z*.2+b.x*.63*i,Vector3(.38,1.45,.13),SEA if awning else WOOD,b)
		for k in 3:
			box(p+b.z*.28+b.x*.63*i+Y*(k-1)*.45,Vector3(.34,.06,.05),BLUE if awning else DARK,b)
	box(p+b.z*.15-Y*.83,Vector3(1.85,.16,.5),TRIM,b)
	for i in [-1,0,1]:
		box(p+b.z*.172+b.x*i*.22,Vector3(.035,1.4,.04),0x936451,b)
	if awning:
		box(p+Y*.96+b.z*.38,Vector3(2.1,.1,.95),WOOD,b)
		for i in [-1,1]:
			bar(p+Y*.51+b.z*.12+b.x*i*.75,p+Y*.92+b.z*.68+b.x*i*.75,.09,DARK)

func tower(p:Vector3,h:float,r:float):
	ring(p,r,r*.85,h,0xEDD4B3,8)
	for i in [0.,h*.55,h-.4,h]:
		ring(p+Y*i,r*1.04,r*1.08,.23,TRIM,8)
	for i in 8:
		var b=Basis(Y,PI*(i+.5)/4)
		box(p+Y*(h-1.35)+b.z*r*.795,Vector3(r*.32,1.32,.05),DARK,b)
		box(p+Y*(h-.6)+b.z*r*.8,Vector3(r*.53,.18,.16),TRIM,b)
	ring(p+Y*(h+.23),r*.8,r*.74,.62,CLAY,8)
	ring(p+Y*(h+.85),r*.76,.2,1.75,0x645750,12)
	ring(p+Y*(h+2.6),.08,.052,1.36,METAL)

func ladder(x:float,z:float,h:float,angle:float):
	var b=Basis(Y,angle)
	var p=Vector3(x,0,z)
	ladders.append({"foot":p,"normal":b.z,"top":h})
	for side in [-1,1]:
		var q=p+b.x*.53*side
		box(q+Y*(h*.5+.12),Vector3(.097,h+.24,.105),METAL,b)
		for i in 4:
			box(q+Y*(h*(i+.5)*.25)-b.z*.11,Vector3(.08,.07,.27),STEEL,b)
	for i in ceili(h/.32):
		box(p+Y*(i+.52)*.32,Vector3(1.08,.061,.083),STEEL,b)

func arch():
	# A vaulted bypass. Its roof joins the side stairs and northern gantry.
	block(-3.65,-3,7.3,4,4.65,WALL)
	block(7.9,-3,3.8,4,4.65,0xEDD4B3)
	for i in 16:
		var x1=i*.375
		var x2=x1+.375
		var h1=3.91-.17*(x1-3.)**2
		var h2=3.91-.17*(x2-3.)**2
		var a=Vector3(x1,h1,-3)
		var b=Vector3(x2,h2,-3)
		var h=(h1+h2)*.5
		collider(Vector3(x1+.1875,(h+4.65)*.5,-3),Vector3(.375,4.65-h,4.))
		for side in [-1,1]:
			var u=a+Z*2*side
			var v=b+Z*2*side
			quad(u,v,Vector3(v.x,4.65,v.z),Vector3(u.x,4.65,u.z),WALL)
			u+=Z*.07*side
			v+=Z*.07*side
			quad(u,v,v+Y*.45+X*(v.x-3.)*.14,u+Y*.45+X*(u.x-3.)*.14,TRIM if i%2 else 0xE0C5A0)
		quad(a+Z*2,b+Z*2,b-Z*2,a-Z*2,CLAY)
	box(Vector3(3,4.56,-3),Vector3(6.1,.18,4.2),TRIM)
	for x in [-.24,6.24]:
		box(Vector3(x,1.19,-3),Vector3(.48,2.38,4.14),TRIM)
		box(Vector3(x,2.38,-3),Vector3(.68,.2,4.28),0xE0C5A0)
		box(Vector3(x,.25,-3),Vector3(.63,.5,4.31),CLAY)
	for x in [-5.6,-1.4,3.1,7.8]:
		block(x,-1.3,2.15,.47,.78,0xE0C5A0,true,4.65)
	ladder(-3.55,-.81,4.65,0)
	ladder(7.47,-5.19,4.65,PI)
	window(Vector3(-5.77,2.66,-1),0)
	window(Vector3(8.13,2.63,-1),0,true)
	crate(.36,-3.91,1.42,4.65)
	crate(8.6,-3.85,1.06,4.65)

func ramp(x:float,z:float,w:float,length:float,h:float,dir:float,base:float=0):
	# z is the middle of a ramp. The climb direction is along local -Z.
	var b=Basis(Y,dir)
	var p=Vector3(x,base,z)
	var n=ceili(h/.19)
	for i in n:
		var r=h*(i+1)/n
		var q=p+b.z*length*(.5-(i+.5)/n)
		box(q+Y*(r-.08)*.5,Vector3(w,r+.08,length/n+.008),WALL,b)
		box(q+Y*(r-.045),Vector3(w+.02,.09,length/n+.045),TRIM,b)
	_ramp_body(x,z,w,length,h,dir,base)
	for side in [-1,1]:
		bar(p+b.x*side*w*.5+b.z*length*.5+Y*.08,p+b.x*side*w*.5-b.z*length*.5+Y*(h+.08),.19,CLAY)

func _ramp_body(x:float,z:float,w:float,length:float,h:float,dir:float,base:float=0,footfall:String="step"):
	# z is the middle of a ramp. The climb direction is along local -Z.
	var b=Basis(Y,dir)
	var p=Vector3(x,base,z)
	# A flat-bottomed character can briefly lose floor contact on a
	# convex hull going downhill. A thin oriented box provides a smooth
	# walking surface. The overlapping wedge seals both sides.
	var slope=b*Basis(X,atan(h/length))
	var tread=CollisionShape3D.new()
	tread.shape=BoxShape3D.new()
	tread.shape.size=Vector3(w,.16,sqrt(length*length+h*h))
	tread.transform=Transform3D(slope,p+Y*h*.5-slope.y*.08)
	tread.set_meta("tread",true)
	if footfall!="step": tread.set_meta("footfall",footfall)
	body.add_child(tread)
	var hull=ConvexPolygonShape3D.new()
	var corners=PackedVector3Array()
	for side in [-1.,1.]:
		var edge=X*w*.5*side
		corners.append(edge-Z*length*.5+Y*(h-.104))
		corners.append(edge+Z*length*.5-Y*.104)
		corners.append(edge-Z*length*.5-Y*.16)
		corners.append(edge+Z*length*.5-Y*.16)
	hull.points=corners
	var shape=CollisionShape3D.new()
	shape.shape=hull
	shape.transform=Transform3D(b,p)
	shape.set_meta("ramp",Vector3(w,h,length))
	body.add_child(shape)
	if base<.5 and base+h>.5:
		# All stairs are axis-aligned. Width and length exchange places
		# on the stairs that run east-west.
		var span=b.x.abs()*w+b.z.abs()*length
		footprints.append(Rect2(x-span.x*.5,z-span.z*.5,span.x,span.z))

func crate(x:float,z:float,s:float=1.6,y:float=0,blue:bool=false):
	Cargo.build(self,x,z,s,s,s,y,1 if blue else 0)

func bridge(a:Vector3,b:Vector3,w:float):
	var d=b-a
	var axis=Basis.looking_at(d,Y)
	var n=ceili(d.length()/.3)
	var thickness=.14
	collider((a+b)*.5-axis.y*thickness*.5,Vector3(w,thickness,d.length()),axis,"plank")
	for i in n:
		var p=a+d*(i+.5)/n-axis.y*.07
		box(p,Vector3(w,.14,d.length()/n-.014),WOOD if i%5 else 0xCEAA86,axis)
	for sign_x in [-1,1]:
		var off=axis.x*sign_x*(w*.5-.14)-axis.y*.21
		bar(a+off,b+off,.16,DARK,.25)

func _courtyard():
	arch()
	block(-11.4,2.5,8.2,10.4,3.25,0xE4BE98)
	block(-12.2,1.3,6.6,8,5.95,WALL,true,3.25)
	ramp(-9.4,10.7,3.8,6,3.25,0)
	ramp(-12.4,-6.2,4.6,7,3.25,PI)
	ramp(-8.1,1.05,1.6,4.1,1.4,0,3.25)
	slab(-8.1,-2.55,1.6,3.1,1.4,CLAY,3.25)
	for i in 3:
		window(Vector3(-8.9,6.6,-1.6+i*2.8),PI/2,true)
	window(Vector3(-10.4,6.12,5.3))
	block(12.9,1.5,6.2,11,2.6,0xE3D9C9)
	block(14.2,.2,3.6,8.4,7.85,0xEDD4B3,true,2.6)
	ramp(13,9.5,4.5,5,2.6,0)
	ramp(13,-6.6,4.5,5.2,2.6,PI)
	ramp(11.1,1.3,2.6,4.6,2.05,0,2.6)
	slab(11.1,-2.5,2.6,3,2.05,CLAY,2.6)
	for i in 3:
		window(Vector3(12.4,6.8,-2.25+i*2.65),-PI/2,true)
	window(Vector3(14.2,8.1,4.4),0,true)
	window(Vector3(14.2,5.14,4.4))
	bridge(Vector3(-2.48,4.65,-5),Vector3(-2.48,2.35,-13.6),1.96)
	bridge(Vector3(-14.3,3.25,7.17),Vector3(-17.44,3.1,12.24),1.92)
	bridge(Vector3(-18.,3.1,18.),Vector3(-18.,3.1,21.1),1.82)
	bridge(Vector3(-19,3.1,21.99),Vector3(.5,3.1,21.99),1.94)
	for i in 7:
		var x=-18.+i*3.
		bar(Vector3(x,1.69,23),Vector3(x,2.88,21.27),.17,DARK)
	ladder(-1.7,20.8,3.1,PI)
	crate(-13,22.61,.68,3.1)
	crate(-6.45,22.61,.68,3.1)
	# Rear routes link the upper perches around a sunken market.
	block(1,-16,10,4.8,2.35,0xCED2CA)
	ramp(-6.5,-16,3.5,5,2.35,-PI/2)
	ramp(8.5,-16,3.5,5,2.35,PI/2)
	crate(2.8,-16.4,1.65,2.35,true)
	block(-18.1,-13,4.9,7,5.2,WALL)
	block(18,-15.6,4,5,4.85,CLAY)
	block(-18,15,4.5,6,3.1,WALL)
	block(15,16.7,6,3.7,3.65,WALL)
	# Low cover is vaultable, and the stepped cargo stacks can be climbed.
	for a in [[-3,7,1.8],[-4.86,7,1.8],[-4.86,7,1.65,1.8,true],[-3,8.5,1.1],[7.9,5.8,1.75,0,true],[9.35,5.8,1.03],[-5,-7.6,1.48],[-5,-9.1,1.48],[-5,-7.6,1.4,1.48],[5.5,-9.8,1.35,0,true],[6.9,-9.8,1.35],[-17.8,-5.3,1.62],[20.8,8,1.7],[-4,17.6,1.3,0,true],[6.7,18.1,1.4],[8.14,18.1,1.4],[8.14,18.1,1.32,1.4],[-12,-15,1.4],[20,-7,1.64,0,true]]:
		Callable(self,"crate").callv(a)
	for a in [[-15,10,1.3,3.8],[-2,-11,3.4,1.4],[16,-9,3.5,1],[2,19.6,4,1],[-1.43,-.42,1.4,1.],[6,-14.5,1,1]]:
		slab(a[0],a[1],a[2],a[3],1.04,CLAY)
		box(Vector3(a[0],1.04,a[1]),Vector3(a[2]+.1,.16,a[3]+.1),TRIM)

func _outskirts():
	for i in 4:
		var b = Basis(Y,i*PI/2)
		for k in 7:
			var p=b*Vector3((k-3)*7.,0,-25)
			var h=rng.randf_range(4.95,8.4)
			var size=b*Vector3(7,0,4)
			block(p.x,p.z,abs(size.x),abs(size.z),h,[WALL,0xE3D9C9,0xE4BE98,0xCED2CA][rng.randi()%4])
			for j in [-1,1]:
				window(p+b.z*2+b.x*j*1.7+Y*(h-1.72),i*PI/2,(k+j)%3==0)
			if k%3==0:
				window(p+b.z*2+Y*2.36,i*PI/2,true)
			else:
				box(p+b.z*2.02+Y*1.54,Vector3(2.45,3.08,.12),DARK,b)
				for j in 8:
					box(p+b.z*2.12+Y*1.44+b.x*(j-3.5)*.26,Vector3(.238,2.88,.12),WOOD,b)
				for j in [1,2]:
					box(p+b.z*2.23+Y*j,Vector3(2.1,.09,.13),0x583838,b)
			if k%3==1:
				tower(p-b.z*3,14,2)
			if k%3==2:
				box(p+Y*h,Vector3(4.3,3.3,4.3),0xEDD4B3)
			var q=p-b.z*7
			box(q,Vector3(7.5,rng.randf_range(13,22),7.5),0xE3D9C9)
	# A broken ring of mesas beyond the playable area.
	for i in 52:
		var p = X.rotated(Y,TAU*i/52.)*rng.randf_range(46,78)
		var h=rng.randf_range(9,26)
		var w=rng.randf_range(7,16)
		ring(p,w,w*.46,h,0x977D62,7)
		ring(p+Y*h,w*.5,w*.43,.8,0xCEAA86,7)

func cables(a:Vector3,b:Vector3,drop:float):
	for j in 3:
		var last=a+Y*j*.21
		for i in 24:
			var t=(i+1)/24.
			var q=a.lerp(b,t)+Y*(j*.21-sin(t*PI)*(drop+.065*j))
			bar(last,q,.022,0x302C29)
			last=q

func _decor():
	cables(Vector3(-8.9,8,2.5),Vector3(12.4,9.45,1.9),1.23)
	cables(Vector3(12.4,9.45,1.9),Vector3(22.9,5.5,10),1.)
	cables(Vector3(-9,8,-2),Vector3(-17.2,5,-12),1.)
	cables(Vector3(-9,8,4),Vector3(-19,6,23),1.8)
	cables(Vector3(16,4.7,-14),Vector3(15.5,9,-4),1.2)
	for a in [Vector3(13.1,10.45,2.),Vector3(-12,9.2,3),Vector3(18,4.85,-15.5)]:
		bar(a,a+Y*3.8,.055,METAL)
		bar(a+Y*3.4-X,a+Y*3.4+X,.04,STEEL)
		for j in 5:
			bar(a+Y*3.4+X*(j-2)*.47-Z*.41,a+Y*3.4+X*(j-2)*.47+Z*.41,.032,METAL)
	for i in 2:
		var p=Vector3(8+i*4,0,-22)
		for j in [-1,1]:
			bar(p+X*j*1.9+Z*1.9,p+X*j*1.9+Z*1.9+Y*3.1,.12,DARK)
		for j in 8:
			box(p+Y*3.15+X*(j-3.5)*.5+Z*.4,Vector3(.5,.08,3.15),WOOD,Basis(X,.16))
