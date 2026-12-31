extends RefCounted
static var gem:QuadMesh
static var needle:BoxMesh
static var glints=[]

static func gleam(parent,point,size):
	if not gem:
		gem=QuadMesh.new()
		gem.size=Vector2.ONE
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://gilding.gdshader")
		gem.material=mat
	var obj=MeshInstance3D.new()
	obj.mesh=gem
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(obj)
	obj.position=point
	obj.scale=Vector3.ONE*size
	return obj

static func accent(g,at,kill=false,power=1.):
	# Use a deterministic fan so adding embellishment cannot change the
	# next shot pattern, bot decision or respawn draw.
	var gap=g._eye().distance_to(at)
	var radius=clampf(gap*.094,.088,2.37)*power
	var spread=clampf(gap*.21,.081,1.)
	var back=at.direction_to(g._eye())
	if back.is_zero_approx(): back=Vector3.BACK
	var right=back.cross(Vector3.UP).normalized()
	if right.is_zero_approx(): right=Vector3.RIGHT
	var up=right.cross(back)
	var pulse=gleam(g,at+back*.058,radius)
	var life=.23 if kill else .137
	g.FX.append({"node":pulse,"shine":radius,"life":life,"end":g.clock+life})
	if not needle:
		needle=BoxMesh.new()
		needle.size=Vector3(.008,.007,.127)
		for ink in [0xff932aff,0xffdf62ff,0xfff4caff]:
			var glow=StandardMaterial3D.new()
			glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
			glow.albedo_color=Color.hex(ink)
			glints.append(glow)
	var count=9 if kill else 5
	for n in count:
		var angle=n*2.39996+g.clock*4.7
		var normal=right*cos(angle)+up*sin(angle)
		var dir=(normal+back*(.32+.47*sin(5.7*n))+.21*up).normalized()
		var spark=MeshInstance3D.new()
		spark.mesh=needle
		spark.material_override=glints[n%3]
		spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(spark)
		spark.position=at+.045*back+normal*(.053+.024*(n%5))*spread
		spark.look_at(spark.position+dir,Vector3.RIGHT if absf(dir.y)>.97 else Vector3.UP)
		spark.scale=Vector3(1.,1.,.53+.24*(n%5))*power*clampf(radius,.077,1.32)
		var stay=(.093 if not kill else .162)+.013*(n%6)
		g.FX.append({"node":spark,"vel":dir*(3.53+float(n%5)*.76)*power*spread,"end":g.clock+stay,"foil":spark.scale,"life":stay})

# Short double-chevron marks on real footfalls. Fade in world space;
# don't tint the camera or give the infected a trail to track.
static var track_mesh:ImmediateMesh
static func footstep(g,actor):
	var side=1. if actor.left_foot else -1.
	var foot=actor.position+Vector3.RIGHT.rotated(Vector3.UP,g.yaw)*side*.145
	var hit=g.ray(foot+Vector3.UP*.16,foot-Vector3.UP*.29)
	if not hit or hit.normal.y<.9: return
	if not track_mesh:
		track_mesh=ImmediateMesh.new()
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo=true
		mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		track_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
		for i in 3:
			var z=-.156+i*.108
			for sign_x in [-1.,1.]:
				var tip=Vector3(0,0,z)
				var edge=tip+Vector3(sign_x*(.121-i*.012),0,.095)
				var tail=tip+Vector3(0,0,.053)
				track_mesh.surface_set_color(Color("fff2b5"))
				track_mesh.surface_add_vertex(tip)
				track_mesh.surface_set_color(Color("ff920932"))
				track_mesh.surface_add_vertex(edge)
				track_mesh.surface_set_color(Color("ffca42"))
				track_mesh.surface_add_vertex(tail)
		track_mesh.surface_end()
	var trace=MeshInstance3D.new()
	trace.mesh=track_mesh
	trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(trace)
	trace.position=hit.position+Vector3.UP*.012
	trace.rotation.y=g.yaw
	g.FX.append({"node":trace,"boot":true,"end":g.clock+.78})

static func move(fx,now,dt):
	var ratio=clampf((fx.end-now)/fx.life,0.,1.)
	if fx.has("shine"):
		fx.node.scale=Vector3.ONE*(maxf(.001,fx.shine*ratio*(1.+.36*sin(ratio*PI))))
	else:
		fx.vel.y-=dt*9.8
		fx.node.position+=fx.vel*dt
		fx.node.scale=fx.foil*maxf(.001,ratio)
