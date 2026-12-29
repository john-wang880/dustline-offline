extends RefCounted

# All timing uses the match clock. A blast is one group with two batched
# meshes, a short point light and a floor ripple when a surface is near.
# The decorative random stream is separate from both damage and the AI.
const FIRE=preload("res://blast_fire.gdshader")
const SPARKS=preload("res://blast_sparks.gdshader")
const UP=Vector3.UP
const QUAD=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
static var vapor:Texture2D
static var wave:Mesh

static func _noise():
	if not vapor:
		var field=FastNoiseLite.new()
		field.seed=41811
		field.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		field.frequency=.058
		field.fractal_octaves=5
		field.fractal_gain=.58
		var sheet=field.get_seamless_image(128,128)
		sheet.generate_mipmaps()
		vapor=ImageTexture.create_from_image(sheet)
	return vapor

static func _layer(parent,shader,vectors,pairs,tint):
	var out=MeshInstance3D.new()
	var vertices=PackedVector3Array()
	var tex=PackedVector2Array()
	var aux=PackedVector2Array()
	var indices=PackedInt32Array()
	for n in vectors.size():
		for p in QUAD:
			vertices.append(vectors[n])
			tex.append(p)
			aux.append(pairs[n])
		for i in [0,1,2,0,2,3]: indices.append(n*4+i)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_TEX_UV]=tex
	data[Mesh.ARRAY_TEX_UV2]=aux
	data[Mesh.ARRAY_INDEX]=indices
	out.mesh=ArrayMesh.new()
	out.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	out.custom_aabb=AABB(Vector3(-6.,-3.,-6.),Vector3(12.,10.,12.))
	out.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=ShaderMaterial.new()
	mat.shader=shader
	mat.set_shader_parameter("tint",tint)
	out.material_override=mat
	parent.add_child(out)
	return mat

static func _halo(parent,floor_at,tint,scale_factor):
	if not wave:
		wave=ImmediateMesh.new()
		wave.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in 49:
			var angle=j*TAU/48.
			var p=Vector3(cos(angle),0,sin(angle))
			var noise=1.+.027*sin(9.*angle+sin(11.*angle))
			wave.surface_set_color(Color(1.,1.,1.,0.))
			wave.surface_add_vertex(p*noise*.81)
			wave.surface_set_color(Color(1.,1.,1.,.38))
			wave.surface_add_vertex(p*noise)
		wave.surface_end()
	var ring=MeshInstance3D.new()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.albedo_color=tint
	ring.mesh=wave
	ring.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.material_override=mat
	parent.add_child(ring)
	ring.position=floor_at.position+floor_at.normal*.027-parent.position
	ring.basis=Basis(Quaternion(UP,floor_at.normal))
	ring.scale=Vector3.ONE*.34*scale_factor
	return ring

static func burst(g,center:Vector3,tint:Color,compact=false,electric=false,scale_factor=1.):
	var root=Node3D.new()
	root.position=center+UP*.047
	g.add_child(root)
	var rng=RandomNumberGenerator.new()
	rng.seed=0xD051+roundi(g.clock*60.)*173+roundi(center.x*27.)+roundi(center.z*11.)
	var power=scale_factor*(.72 if compact else 1.)
	var light=OmniLight3D.new()
	light.position=UP*.24
	light.omni_range=7.6*power
	light.light_color=tint
	light.light_energy=4.2*power
	root.add_child(light)
	var clouds=[]
	var phase=[]
	for i in (5 if compact else 7):
		var angle=TAU*i/6.+rng.randf_range(-.31,.31)
		var plume=Vector3(cos(angle),rng.randf_range(-.17,.83),sin(angle))
		plume*=rng.randf_range(.47,.89)
		var hit=g.ray(root.position,root.position+plume*power)
		if hit: plume*=clampf((root.position.distance_to(hit.position)-.13)/(plume.length()*power),.0,1.)
		clouds.append(plume)
		phase.append(Vector2(rng.randf(),rng.randf_range(.04,.38)))
	clouds.append(UP*.38)
	phase.append(Vector2(.012,1.))
	var fire=_layer(root,FIRE,clouds,phase,tint)
	fire.set_shader_parameter("vapor",_noise())
	fire.set_shader_parameter("phase",rng.randf())
	fire.set_shader_parameter("compact",1. if compact else 0.)
	fire.set_shader_parameter("electric",1. if electric else 0.)
	fire.set_shader_parameter("size_factor",power)
	var rays=[]
	var flights=[]
	for i in (32 if compact else 53):
		var angle=rng.randf_range(0.,TAU)
		var dir=Vector3(cos(angle),rng.randf_range(.08,1.74),sin(angle)).normalized()
		var speed=rng.randf_range(5.,18.)*power*(1.62 if i%4==0 else 1.)
		var life=rng.randf_range(.124,.195) if i%4==0 else rng.randf_range(.16,.43)
		var hit=g.ray(root.position,root.position+dir*(speed*(1.-exp(-life*3.3))/3.3))
		if hit:
			var gap=root.position.distance_to(hit.position)
			life=minf(life,-log(maxf(.001,1.-gap*3.3/speed))/3.3)
		if life<.045: continue
		rays.append(dir*speed)
		flights.append(Vector2(life,rng.randf_range(.007,.025)))
	var sparks=_layer(root,SPARKS,rays,flights,tint) if not rays.is_empty() else null
	var floor_at=g.ray(center+UP*.039,center-UP*.82)
	var halo=_halo(root,floor_at,tint,power) if floor_at and floor_at.normal.y>.78 else null
	var fx={"node":root,"burst_start":g.clock,"fire":fire,"trails":sparks,"halo":halo,"light":light,
		"power":power,"end":g.clock+(.44 if compact else .70)}
	g.FX.append(fx)
	move(fx,g.clock)

static func move(fx,clock):
	var t=maxf(0.,clock-fx.burst_start)
	fx.fire.set_shader_parameter("seconds",t)
	if fx.trails: fx.trails.set_shader_parameter("seconds",t)
	fx.light.visible=t<.19
	if fx.light.visible: fx.light.light_energy=fx.power*4.2*(1.-smoothstep(.026,.19,t))
	if fx.halo:
		fx.halo.visible=t<.23
		if fx.halo.visible:
			fx.halo.scale=Vector3.ONE*fx.power*(.34+1.92*(1.-exp(-12.*t)))
			fx.halo.material_override.albedo_color.a=1.-smoothstep(.017,.23,t)
