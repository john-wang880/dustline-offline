extends RefCounted

# The physics ray always comes from the reticle. Draw the brief streak
# from the animated muzzle after posing it for this specific frame. A
# fixed strip width in world space would become enormous near the eye.
static var glow:StandardMaterial3D

static func emit(g,id,side,at,tint,strong):
	if DisplayServer.get_name()=="headless" and not g.arms.is_visible_in_tree() and not g.hands.is_visible_in_tree(): return
	if not glow:
		glow=StandardMaterial3D.new()
		glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.vertex_color_use_as_albedo=true
		glow.cull_mode=BaseMaterial3D.CULL_DISABLED
		glow.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		glow.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	var trail=MeshInstance3D.new()
	trail.mesh=ImmediateMesh.new()
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(trail)
	var life=.068 if strong else .045
	g.FX.append({"node":trail,"trace":id,"side":side,"point":at,"color":tint,"boost":strong,"life":life,"end":g.clock+life})

static func barrel(g,id,side):
	if g.hands.staged: return g.hands.muzzle(id,side)
	if g.arms._current!=id or not g.arms.families.has(id): return null
	var rig=g.arms.families[id]
	if side<0 and rig.has("pair"): rig=rig.pair
	if not rig.has("flash"): return null
	if not rig.flash.get_parent().is_visible_in_tree(): return null
	return rig.flash.global_position

static func paint(g,fx):
	var mesh=fx.node.mesh
	mesh.clear_surfaces()
	var pos=barrel(g,fx.trace,fx.side)
	if pos==null:return
	var eye=g.cam.global_position
	var end=fx.point
	var path=end-pos
	if (end-eye).dot(path)<=.002 or (pos-eye).dot(path)<=0.: return
	var transverse=(pos-eye).cross(path).normalized()
	if transverse.is_zero_approx() or not g.clear(eye,pos):return
	var remaining=clampf((fx.end-g.clock)/fx.life,0.,1.)
	var fade=remaining*(2.-remaining)
	var start=pos.lerp(end,.024*pow(1.-fade,2.))
	var width=.00465 if fx.boost else .00242
	var front=transverse*width*eye.distance_to(start)
	var back=transverse*width*minf(eye.distance_to(end),16.)*.57
	var heart=Color("fff1ac") if fx.boost else Color("fff3d3")
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,glow)
	for s in [-1.,-.24,0.,.24,1.]:
		var color=heart if s==0. else fx.color
		var opacity=(.97 if s==0. else .72 if absf(s)<1. else .0)*fade
		mesh.surface_set_color(Color(color,opacity))
		mesh.surface_add_vertex(start+front*s)
		mesh.surface_set_color(Color(color,opacity*.62))
		mesh.surface_add_vertex(end+back*s)
	mesh.surface_end()
