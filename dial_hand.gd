extends MeshInstance3D

# Relative to the palace clock, one full turn is exactly sixty seconds.
# No OS timers. A paused match always leaves the hand at the same mark.
var surface=SurfaceTool.new()
var paint=StandardMaterial3D.new()

func _face(points:Array,tint:Color,depth:float):
	surface.set_color(tint)
	surface.set_normal(Vector3.BACK)
	for i in range(1,points.size()-1):
		for j in [0,i,i+1]:
			surface.add_vertex(Vector3(points[j].x,points[j].y,depth))

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var black=Color("221622")
	var gold=Color("ffb036")
	var ivory=Color("fff2b8")
	_face([Vector2(0,1.24),Vector2(.134,.78),Vector2(.054,-.301),Vector2(0,-.419),Vector2(-.054,-.301),Vector2(-.134,.78)],black,.0)
	_face([Vector2(0,1.218),Vector2(.107,.783),Vector2(.029,-.288),Vector2(0,-.397),Vector2(-.029,-.288),Vector2(-.107,.783)],gold,.011)
	_face([Vector2(0,1.204),Vector2(.069,.762),Vector2(0,.018),Vector2(-.03,.75)],ivory,.02)
	_face([Vector2(0,.964),Vector2(.057,.807),Vector2(0,.608),Vector2(-.057,.807)],Color("ed5328"),.026)
	paint.cull_mode=BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.set_material(paint)
	surface.index()
	mesh=surface.commit()
	cast_shadow=SHADOW_CASTING_SETTING_OFF
	surface=null

func indicate(g):
	var seconds=g.clock if g.duel or g.practice else (g.countdown if not g.phased else g.remain)
	rotation.z=-TAU*fposmod(seconds,60.)/60.
