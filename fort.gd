extends Node3D

# Terrain coordinates are in metres. The same solids drive cover, collision, radar
# and the navigation mesh. Ornament and the distant skyline are visual only.
const X = Vector3.RIGHT
const Y = Vector3.UP
const Z = Vector3.BACK
const V = Vector3.ZERO
const SAND = 0xDBA56C
const WALL = 0xD78852
const CLAY = 0xB86240
const TRIM = 0xFFD697
const DARK = 0x643C35
const WOOD = 0x885138
const SEA = 0x087E88
const BLUE = 0x15506A
const IVORY = 0xFFEDC5
const RED = 0xD94421

var rng := RandomNumberGenerator.new()
var geometry := SurfaceTool.new()
var body := StaticBody3D.new()
var region := NavigationRegion3D.new()
var footprints := []
var sun := DirectionalLight3D.new()
var rock := FastNoiseLite.new()
var colors := {}

func _ready():
	rng.seed = 1997
	_light()
	geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
	add_child(region)
	region.add_child(body)
	_ground()
	_courtyard()
	_outskirts()
	_decor()
	_finish()
	_nav()

func _light():
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("0474BF")
	sm.sky_horizon_color = Color("9ee3fa")
	sm.sky_curve = 0.63
	sm.ground_horizon_color = Color("ffd7a1")
	sm.ground_bottom_color = Color("e6ad75")
	sm.sun_angle_max = 16.0
	sm.sun_curve = 0.15
	sky.sky_material = sm
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c0d7ff")
	e.ambient_light_energy = 0.50
	e.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	e.fog_enabled = true
	e.fog_light_color = Color("ffddb9")
	e.fog_density = 0.004
	e.fog_sky_affect = 0.0
	var environment := WorldEnvironment.new()
	environment.environment = e
	add_child(environment)
	add_child(sun)
	sun.light_color = Color("ffe9c7")
	sun.light_energy = 1.0
	sun.position = Vector3(43,44,24)
	sun.look_at(V,Y)
	sun.shadow_enabled = true
	sun.shadow_bias = 0.16
	sun.shadow_normal_bias = 0.9
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 53
	sun.directional_shadow_split_1 = 0.32

func _finish():
	var mesh := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var im := Image.create(256,256,false,Image.FORMAT_L8)
	rock.frequency=0.033
	rock.fractal_octaves=4
	for i in 256:
		for j in 256:
			var c = clampf(.938 + rng.randf_range(-.052,.052) + .09*rock.get_noise_2d(i,j),.75,1)
			im.set_pixel(i,j,Color(c,c,c))
	im.generate_mipmaps()
	mat.albedo_texture = ImageTexture.create_from_image(im)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mesh.mesh = geometry.commit()
	mesh.material_override = mat
	add_child(mesh)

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
	NavigationServer3D.bake_from_source_geometry_data(nav,data)
	region.navigation_mesh = nav

func _color(c:int) -> Color:
	if not colors.has(c):
		colors[c] = Color.hex((c << 8) + 255)
	return colors[c]

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:int):
	var normal := (c-a).cross(b-a).normalized()
	var uvx := X if abs(normal.x)<0.7 else Z
	var uvy := Y if abs(normal.y)<0.7 else Z
	geometry.set_normal(normal)
	geometry.set_color(_color(col))
	for p:Vector3 in [a,b,c,c,d,a]:
		geometry.set_uv(Vector2(p.dot(uvx),p.dot(uvy))*.22)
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

func collider(p:Vector3,s:Vector3,basis:Basis=Basis.IDENTITY):
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = s
	shape.transform = Transform3D(basis,p)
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
	for i in 480:
		var p=Vector3(rng.randf_range(-24,24),.002,rng.randf_range(-22,22))
		var s=rng.randf_range(.03,.24)
		if i%6==0:
			ring(p,s,s*.65,s*.65,0xC78F62,5)
		else:
			quad(p+s*Z,p-s*X,p-s*Z*.6,p+s*X*2,0xD39B62 if i%2 else 0xE5B577)
	for i in 64:
		var t=float(i)/63.0
		var p=Vector3(3+sin(t*7)*2,.004,40*t-20)
		for x in [-1.5,1.5]:
			if rng.randf()<.79: box(p+X*x,Vector3(.2,.004,.38),0xCC975D,Basis(Y,cos(t*7)*.31))

func block(x:float,z:float,w:float,d:float,h:float,col:int,solid:bool=true,base:float=0):
	var p=Vector3(x,base,z)
	if solid: slab(x,z,w,d,h,col,base)
	else: box(p+Y*h*.5,Vector3(w,h,d),col)
	box(p+Y*(h-.14),Vector3(w+.28,.28,d+.28),TRIM)
	box(p+Y*(h-.4),Vector3(w+.11,.19,d+.11),CLAY)
	box(p+Y*.26,Vector3(w+.14,.52,d+.14),CLAY)
	for j in [-1,1]:
		for k in [-1,1]:
			var q=p+Vector3(j*w/2,0,k*d/2)
			box(q+Y*(h*.5),Vector3(.25,h,.25),0xD99562)
			for b in [1,2,3]:
				box(q+Y*(b*.28),Vector3(.36,.24,.36),0xBC7651)
	for i in int(w*d*.16)+3:
		var q=p+Vector3(rng.randf_range(-.43*w,.43*w),rng.randf_range(.7,h-.5),d/2+.007)
		box(q,Vector3(rng.randf_range(.12,.45),.13,.03),0xB86543 if i%2 else 0xDB9167)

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
		for i in 7: box(p+Y*.85+b.z*.82+b.x*(i-3)*.3,Vector3(.3,.32,.08),SEA if i%2==0 else IVORY,b)

func dome(p:Vector3,r:float):
	ring(p,r,r,.25,TRIM,16)
	for i in 6:
		var a=PI*.5*i/6
		var b=PI*.5*(i+1)/6
		ring(p+Y*(.25+r*sin(a)),r*cos(a),r*cos(b),r*(sin(b)-sin(a)),[BLUE,SEA,SEA,0x1799A0,0x1799A0,0x30AAB0][i],20)
	ring(p+Y*(r+.22),r*.16,0,.92,0xFFBC45,8)

func tower(p:Vector3,h:float,r:float):
	ring(p,r,r*.85,h,0xEBAC71,8)
	for i in [0.,h*.55,h-.4,h]:
		ring(p+Y*i,r*1.04,r*1.08,.23,TRIM,8)
	for i in 8:
		var b=Basis(Y,PI*(i+.5)/4)
		box(p+Y*(h-1.35)+b.z*r*.795,Vector3(r*.32,1.32,.05),DARK,b)
		box(p+Y*(h-.6)+b.z*r*.8,Vector3(r*.53,.18,.16),TRIM,b)
	ring(p+Y*(h+.23),r*.8,r*.74,.62,0xE4A761,8)
	dome(p+Y*(h+.85),r*.8)

func banner(p:Vector3,w:float,h:float,col:int,rot:float=0.0):
	var b=Basis(Y,rot)
	box(p-Y*h*.5,Vector3(w,h,.05),col,b)
	for i in [-1,1]:
		box(p+b.x*(i*w*.41)-Y*h*.5+b.z*.03,Vector3(.04,h,.02),0xFFD07A,b)
	var q=p-Y*h*.54+b.z*.047
	for i in 2:
		box(q+b.z*i*.023,Vector3.ONE*Vector3(w*(.46-.18*i),w*(.46-.18*i),.02),[0xFFD389,col][i],b*Basis(Z,.7854))
	box(p+Y*.06,Vector3(w+.42,.11,.15),WOOD,b)
	box(p-Y*(h-.15)+b.z*.033,Vector3(w,.08,.025),IVORY,b)

func arch():
	# A rounded sandstone portal with voussoirs and a turquoise watchtower.
	block(-3.65,-3,7.3,4,6.55,WALL)
	block(8.35,-3,4.7,4,6.55,WALL)
	var p=Vector3(3,2.42,-3)
	for i in 18:
		var a=X.rotated(Z,PI*i/18)
		var b=X.rotated(Z,PI*(i+1)/18)
		for side in [-1,1]:
			var q=p+Z*2*side
			var u=q+a*3
			var v=q+b*3
			quad(u,v,Vector3(v.x,6.55,v.z),Vector3(u.x,6.55,u.z),WALL)
			q+=Z*.12*side
			quad(q+a*3.01,q+b*3.01,q+b*3.62,q+a*3.62,TRIM if i%2==0 else 0xE7A966)
		quad(p+a*3+Z*2,p+b*3+Z*2,p+b*3-Z*2,p+a*3-Z*2,0x945438)
	for i in [-1,1]:
		box(p+X*i*3.3-Y*1.21,Vector3(.6,2.42,4.25),TRIM)
		box(p+X*i*3.32,Vector3(.84,.27,4.42),IVORY)
		box(p+X*i*3.32-Y*2.08,Vector3(.84,.67,4.45),CLAY)
	slab(3,-3,6,4,1.17,WALL,5.38)
	box(Vector3(3,6.42,-3),Vector3(7.8,.3,4.5),TRIM)
	for i in 14:
		box(Vector3(i*1.28-6.6,6.9,-1.22),Vector3(.71,.86,.53),0xEEA564)
	banner(Vector3(-1.8,6.26,-.66),1.56,3.95,SEA)
	banner(Vector3(7.72,6.26,-.66),1.56,3.95,SEA)
	window(Vector3(-4.4,4.6,-1),0,true)
	tower(Vector3(8.1,6.55,-3.25),4.45,1.58)
	dome(Vector3(-4.12,6.55,-3.55),2.4)

func ramp(x:float,z:float,w:float,length:float,h:float,dir:float,base:float=0):
	# z is the middle of a ramp. The climb direction is along local -Z.
	var b=Basis(Y,dir)
	var p=Vector3(x,base,z)
	var n=ceili(h/.19)
	for i in n:
		var r=h*(i+1)/n
		var q=p+b.z*length*(.5-(i+.5)/n)
		box(q+Y*(r-.08)*.5,Vector3(w,r+.08,length/n+.008),WALL,b)
		box(q+Y*(r-.045),Vector3(w+.02,.09,length/n+.045),0xF7C18A,b)
	var slope=b*Basis(X,atan(h/length))
	collider(p+Y*h*.5-slope.y*.17,Vector3(w,.34,sqrt(length*length+h*h)),slope)
	collider(p-b.z*length*.26+Y*h*.22,Vector3(w,.44*h,length*.48),b)
	for side in [-1,1]:
		bar(p+b.x*side*w*.5+b.z*length*.5+Y*.08,p+b.x*side*w*.5-b.z*length*.5+Y*(h+.08),.19,CLAY)

func crate(x:float,z:float,s:float=1.6,y:float=0,blue:bool=false):
	var p=Vector3(x,y+s*.5,z)
	var col=0x31727B if blue else 0xA56438
	slab(x,z,s,s,s,col,y)
	for i in 4:
		var b=Basis(Y,PI*i/2.0)
		var q=p+b.z*(s*.5+.015)
		for k in [-1,1]:
			box(q+b.x*k*(s*.5-.08),Vector3(.16,s,.1),0x523D32,b)
			box(q+Y*k*(s*.5-.08),Vector3(s,.16,.12),0x523D32,b)
			box(q+b.x*k*s*.2,Vector3(.02,s-.26,.02),DARK,b)
		box(q,Vector3(.14,s*1.22,.095),0x62A1A1 if blue else 0xDE9B5F,b*Basis(Z,PI/4))
		box(q+Y*s*.21+b.x*.18*s+b.z*.056,Vector3(.31,.19,.014),IVORY,b)
		for k in 3:
			box(q+Y*s*.21+b.x*(.18*s+(k-1)*.06)+b.z*.067,Vector3(.033,.125,.015),DARK,b)
		box(p+Y*s*.5+b.z*s*.42,Vector3(s,.075,.17),0x523D32,b)

func _courtyard():
	arch()
	block(-11.4,2.5,8.2,10.4,3.25,0xCC7342)
	block(-12.2,1.3,6.6,8,7.45,0xE49758)
	ramp(-9.4,10.7,3.8,6,3.25,0)
	ramp(-12.4,-6.2,4.6,7,3.25,PI)
	for i in 3:
		window(Vector3(-8.9,5.63,-1.6+i*2.8),PI/2,true)
	banner(Vector3(-10.4,7.18,5.44),1.64,3.2,RED)
	block(12.9,1.5,6.2,11,2.6,0xDF955C)
	block(14.2,.2,3.6,8.4,7.85,0xCF7646,false,2.6)
	collider(Vector3(14.2,6.5,.2),Vector3(3.6,7.8,8.4))
	ramp(13,9.5,4.5,5,2.6,0)
	ramp(13,-6.6,4.5,5.2,2.6,PI)
	for i in 3:
		window(Vector3(12.4,5.85,-2.25+i*2.65),-PI/2,true)
	window(Vector3(14.2,8.1,4.4),0,true)
	banner(Vector3(14.3,7,4.58),1.45,3.82,SEA)
	# Rear routes link the upper perches around a sunken market.
	block(1,-16,10,4.8,2.35,0xD48951)
	ramp(-6.5,-16,3.5,5,2.35,-PI/2)
	ramp(8.5,-16,3.5,5,2.35,PI/2)
	crate(2.8,-16.4,1.65,2.35,true)
	block(-18.1,-13,4.9,7,5.2,0xF3AF7A)
	block(18,-15.6,4,5,4.85,CLAY)
	block(-18,15,4.5,6,3.1,WALL)
	block(15,16.7,6,3.7,3.65,WALL)
	# Low cover is vaultable, and the stepped cargo stacks can be climbed.
	for a in [[-3,7,1.8],[-4.86,7,1.8],[-4.86,7,1.65,1.8,true],[-3,8.5,1.1],[7.9,5.8,1.75,0,true],[9.35,5.8,1.03],[-5,-7.6,1.48],[-5,-9.1,1.48],[-5,-7.6,1.4,1.48],[5.5,-9.8,1.35,0,true],[6.9,-9.8,1.35],[-15,7,1.7,3.25],[10.9,2.3,1.5,2.6,true],[-17.8,-5.3,1.62],[20.8,8,1.7],[-4,17.6,1.3,0,true],[6.7,18.1,1.4],[8.14,18.1,1.4],[8.14,18.1,1.32,1.4],[-12,-15,1.4],[20,-7,1.64,0,true]]:
		Callable(self,"crate").callv(a)
	for a in [[-15,10,1.3,3.8],[-2,-11,3.4,1.4],[16,-9,3.5,1],[2,19.6,4,1],[-3,0,2.8,1.3],[6,-14.5,1,1]]:
		slab(a[0],a[1],a[2],a[3],1.04,CLAY)
		box(Vector3(a[0],1.04,a[1]),Vector3(a[2]+.1,.16,a[3]+.1),TRIM)

func _outskirts():
	for i in 4:
		var b = Basis(Y,i*PI/2)
		for k in 7:
			var p=b*Vector3((k-3)*7.,0,-25)
			var h=rng.randf_range(4.95,8.4)
			var size=b*Vector3(7,0,4)
			block(p.x,p.z,abs(size.x),abs(size.z),h,[0xEFA566,0xDB8553,0xCB6E4D,0xF9BC7F][rng.randi()%4])
			for j in [-1,1]:
				window(p+b.z*2+b.x*j*1.7+Y*(h-1.72),i*PI/2,(k+j)%3==0)
			if k%3==0:
				banner(p+b.z*2.14+Y*(h-.7),1.36,3.3,RED if k==0 else SEA,i*PI/2)
			else:
				box(p+b.z*2.02+Y*1.54,Vector3(2.45,3.08,.12),DARK,b)
				for j in 8:
					box(p+b.z*2.12+Y*1.44+b.x*(j-3.5)*.26,Vector3(.238,2.88,.12),WOOD,b)
				for j in [1,2]:
					box(p+b.z*2.23+Y*j,Vector3(2.1,.09,.13),0x583838,b)
			if k%3==1:
				tower(p-b.z*3,14,2)
			if k%3==2:
				dome(p+Y*h,2.12)
			var q=p-b.z*7
			box(q,Vector3(7.5,22,7.5),0xF8AC7D)
	# A broken ring of mesas beyond the playable area.
	for i in 52:
		var p = X.rotated(Y,TAU*i/52.)*rng.randf_range(46,78)
		var h=rng.randf_range(9,26)
		var w=rng.randf_range(7,16)
		ring(p,w,w*.46,h,0xBB6F52,7)
		ring(p+Y*h,w*.5,w*.43,.8,0xF0A675,7)
	for i in 22:
		var p = X.rotated(Y,TAU*i/22.)*89.0 + Y*rng.randf_range(9.,25.)
		var width=rng.randf_range(7.0,15.0)
		for t in 5:
			var q=p+Vector3((t-2)*width*.36,0,rng.randf()*5)
			ring(q,width*.62,width*.46,rng.randf_range(.7,2.1),0xE5F7FD,7)

func palm(p:Vector3,h:float,tilt:Vector3):
	collider(p+Y*(h*.5)+tilt*.42,Vector3(.56,h,.56))
	for i in 16:
		var t=i/16.
		var q=p+tilt*t*t+Y*h*t
		ring(q,.34-.12*t,.36-.12*t,h/16+.04,0x985635 if i%2==0 else 0x714330,8)
		ring(q,.38-.14*t,.3-.14*t,.1,0xB6764A,8)
	var crown=p+Y*h+tilt
	for i in 15:
		var dir=X.rotated(Y,2.4*i)
		var side=dir.cross(Y)
		var length=rng.randf_range(.41,.68)*h*(1 if i<10 else .72)
		var up = 1.1 if i<6 else (1.73 if i<10 else 2.85)
		var q=crown
		for j in 9:
			var t=(j+1)/9.
			var d = crown + length*(dir*t+Y*t*(up-1.55*t)*.64)
			bar(q,d,.068,0x6D702E)
			var c=[0x256149,0x39824A,0x5EAD4F,0x528A2E][(i+j/6)%4]
			for s in [-1,1]:
				var v=(side*s-Y*.55+dir*.87)*length*.147
				quad(q,d,d+v*(1.-t*t),q+v*(1.-t*t*.5)-dir*.025,c)
			q=d
	for i in 5:
		var q=crown-Y*.27+X.rotated(Y,1.25*i)*.32
		ring(q,.18,.21,.32,0x784330,7)

func flags(a:Vector3,b:Vector3,drop:float):
	var last=a
	for i in 24:
		var t=(i+1)/24.
		var q=a.lerp(b,t)-Y*sin(t*PI)*drop
		bar(last,q,.033,0x423539)
		if i%2==0:
			var v=(q-last)*.78
			var d=last+v*.5-Y*rng.randf_range(.67,1.05)+Z*.18
			quad(last,last+v,d,d,[RED,IVORY,SEA,0xF4B636][i/2%4])
		last=q

func _decor():
	palm(Vector3(8.63,0,2.8),7.15,Vector3(-.86,0,.42))
	palm(Vector3(-6.56,0,3.65),6.4,Vector3(.35,0,-.65))
	palm(Vector3(6.2,0,-11.8),7.9,Vector3(-.81,0,-.5))
	palm(Vector3(-16.3,0,10.67),8.15,X)
	palm(Vector3(12,0,19.88),6.3,-X)
	palm(Vector3(-11,0,-19.5),7.1,X)
	palm(Vector3(18.4,0,-4.5),8.3,-X)
	flags(Vector3(-8.9,7,3),Vector3(12.4,9.5,4),1.36)
	flags(Vector3(12.4,9.5,4),Vector3(22.9,5.5,10),1.)
	flags(Vector3(-6.7,6.55,-4),Vector3(-14.8,5,-12),1.)
	flags(Vector3(-9,7,4),Vector3(-19,5.7,21),1.8)
	flags(Vector3(16,4.7,-14),Vector3(15.5,9,-4),1.2)
	for i in 34:
		var p=Vector3(rng.randf_range(-22,22),.03,rng.randf_range(-21,21))
		if abs(p.x)<7: continue
		for j in 9:
			var dir=Z.rotated(Y,j*2.4)
			quad(p+dir.cross(Y)*.08,p-dir.cross(Y)*.08,p+dir*.36+Y*rng.randf_range(.16,.54),p+dir*.26+Y*.21,[0xADA441,0x608250][j%2])
	# Wooden beams, load-bearing brackets, shaded stalls.
	for i in 8:
		bar(Vector3(-6.92+i*.84,5.9,-.74),Vector3(-6.92+i*.84,5.9,-1.6),.19,DARK)
	for i in 2:
		var p=Vector3(8+i*4,0,-22)
		for j in [-1,1]:
			bar(p+X*j*1.9+Z*1.9,p+X*j*1.9+Z*1.9+Y*3.1,.12,DARK)
		for j in 8:
			box(p+Y*3.15+X*(j-3.5)*.5+Z*.4,Vector3(.5,.08,3.15),[SEA,IVORY][j%2],Basis(X,.16))
			box(p+Y*2.79+X*(j-3.5)*.5+Z*1.98,Vector3(.5,.31,.08),[SEA,IVORY][j%2])
