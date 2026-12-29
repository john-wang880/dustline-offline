shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;

uniform vec4 tint : source_color;
uniform float seconds;
varying float glow;
varying float heat;

// VERTEX stores initial velocity, UV2 is flight time and width. Keep the
// surface in world space, stretching it between two ballistic samples.
void vertex() {
	float life = UV2.x;
	float progress = min(seconds/life, 1.);
	glow = (1.-progress*progress)*(1.-smoothstep(.68,1.,progress));
	heat = fract(life*61.);
	float t = max(.0, min(seconds+.018,life) - UV.y*(.042+.019*heat));
	float damp = 3.3;
	vec3 center = VERTEX * (1. - exp(-t*damp))/damp + vec3(.0,-6.8*t*t,.0);
	vec3 vel = VERTEX * exp(-t*damp) + vec3(.0,-13.6*t,.0);
	vec3 across = (MODELVIEW_MATRIX*vec4(vel,0.)).xyz;
	vec2 side = vec2(-across.y,across.x)/max(.001,length(across.xy));
	vec4 eye = MODELVIEW_MATRIX * vec4(center,1.);
	float width = (.38+.62*glow) * UV2.y * (1.-UV.y*.8);
	eye.xy += side*(UV.x*2.-1.)*width;
	POSITION = PROJECTION_MATRIX*eye;
}

void fragment(){
	float v = 1.-abs(UV.x*2.-1.);
	float core = v*v*v;
	ALBEDO = mix(tint.rgb,vec3(1.,.96,.85),core*heat)*1.4;
	ALPHA = v*glow*(1.-UV.y*.88);
}
