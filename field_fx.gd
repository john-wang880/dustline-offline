extends RefCounted
# Shared, local-space effects for third-person actors. The soft footprint is
# tied to the floor under the capsule rather than the middle of a jump.
static var shade_mesh:PlaneMesh
static var bolt:QuadMesh

static func shadow(parent):
	if not shade_mesh:
		shade_mesh=PlaneMesh.new()
		shade_mesh.size=Vector2(1.56,1.29)
		var material=ShaderMaterial.new()
		material.shader=Shader.new()
		material.shader.code="""
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
uniform float opacity;
void fragment() {
	vec2 p=(UV-.5)*2.;
	float r=dot(p,p);
	float dark=pow(max(0.,1.-r),3.7);
	float soft=pow(max(0.,1.-r),1.44);
	ALBEDO=vec3(.038,.025,.02);
	ALPHA=(.29*dark+.18*soft)*opacity;
}
"""
		shade_mesh.material=material
	var node=MeshInstance3D.new()
	node.mesh=shade_mesh
	node.material_override=shade_mesh.material.duplicate()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.hide()
	parent.add_child(node)
	return node

static func floor_spot(f,node):
	if not f.visible: return
	var pos=f.position
	var hit=f.game.ray(pos+Vector3.UP*.16,pos+Vector3.DOWN*2.62)
	if not hit or hit.normal.y<.72:
		node.hide()
		return
	var off=maxf(0.,pos.y-hit.position.y)
	var w=(1.19 if f.alpha else 1.)+.12*off
	var y=hit.normal
	var z=f.basis.z.slide(y).normalized()
	node.global_transform=Transform3D(Basis(y.cross(z),y,z).scaled(Vector3.ONE*w),hit.position+y*.013)
	node.material_override.set_shader_parameter("opacity",(1.-smoothstep(.04,2.58,off))*(.68 if f.game.quality else 1.))
	node.visible=true

static func flash(parent):
	if not bolt:
		bolt=QuadMesh.new()
		bolt.size=Vector2(.465,.465)
		var shader=Shader.new()
		shader.code="""
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment(){
	vec2 st=(UV-.5)*2.;
	float r=length(st);
	float a=atan(st.y,st.x)+TIME*6.;
	float beam=pow(max(cos(6.*a),0.),14.);
	float fine=pow(max(cos(4.*a+.54),0.),34.);
	float heat=exp(-r*6.4)*1.8;
	float rays=(.79*beam+.53*fine)*pow(max(1.-r,0.),1.69);
	ALBEDO=mix(vec3(1.,.38,.09),vec3(1.,.94,.59),smoothstep(.48,1.,heat));
	ALPHA=clamp(rays+heat,0.,1.);
}
"""
		var material=ShaderMaterial.new()
		material.shader=shader
		bolt.material=material
	var node=MeshInstance3D.new()
	node.mesh=bolt
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.hide()
	return node
