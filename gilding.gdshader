shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

void vertex() {
	// Rotate the two-plane sparkle in screen space. Its depth stays on
	// the real metal and occludes behind walls or the support hand.
	float scale = length(MODEL_MATRIX[0].xyz);
	vec3 foot = MODELVIEW_MATRIX[3].xyz;
	MODELVIEW_MATRIX = mat4(vec4(scale,0.,0.,0.),vec4(0.,scale,0.,0.),
		vec4(0.,0.,scale,0.),vec4(foot,1.));
}

void fragment() {
	vec2 p = (UV-.5)*2.;
	vec2 a = abs(mat2(vec2(.978,.208),vec2(-.208,.978))*p);
	float halo = max(0.,1.-length(p));
	vec2 r = max(vec2(0.),vec2(1.)-a);
	float streak = pow(r.x,2.)*pow(r.y,81.)+pow(r.y,3.7)*pow(r.x,52.);
	vec2 b = max(vec2(0.),vec2(1.)-abs(vec2(a.x+a.y,a.x-a.y)*.707));
	float kite = pow(b.x,6.)*pow(b.y,120.);
	float core = pow(halo,24.);
	ALBEDO = vec3(1.,.43,.05)*pow(halo,4.)*.59
		+vec3(1.,.82,.35)*(streak*1.19+kite*.79)
		+vec3(1.,1.,.92)*core;
	ALPHA = .94;
}
