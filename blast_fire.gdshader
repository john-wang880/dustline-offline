shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, fog_disabled;

// Each plume has its own trajectory, time offset and seed. Eye-facing
// vertices keep the rolled edges soft without obscuring geometry in front.
uniform sampler2D vapor : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color;
uniform float seconds;
uniform float size_factor;
uniform float compact;
uniform float phase;
uniform float electric;
varying float age;
varying vec2 shift;
varying float layer;

void vertex() {
	layer = UV2.y;
	float seed = UV2.x;
	shift = vec2(seed, fract(seed * 11.31) + phase);
	float u = max(0., seconds - seed * .022 * (1.-layer));
	float life = mix(.68,.39,compact);
	age = u / life;
	float spread = 1. - exp(-u*16.);
	float diameter = mix(1.46,2.53,layer) * (.12 + spread * .78 + .34*age) * size_factor;
	vec3 lift = vec3(.056*u, u*u*.73 + .24*spread, 0.);
	vec3 center = VERTEX*(.16 + spread*.76 + .16*age) * size_factor + lift;
	vec4 eye = MODELVIEW_MATRIX * vec4(center,1.);
	eye.xy += (UV-.5)*vec2(1.,-1.)*diameter;
	POSITION = PROJECTION_MATRIX*eye;
}

void fragment() {
	vec2 p = (UV-.5)*2.;
	float r2 = dot(p,p);
	if (r2 > 1.) discard;
	vec2 drift = vec2(.03,-.26)*age;
	vec2 uv = p*.25/(1.+age*.42)+shift;
	float a = texture(vapor,uv+drift).r;
	float b = texture(vapor,uv.yx*2.27-drift*.82+a*.123).r;
	float noise = a*.66+b*.34;
	float density = 1.-r2 + (noise-.54)*1.18;
	float fleck = smoothstep(.04,.34,density);
	float edge = smoothstep(.0,.22,1.-r2) * fleck;
	float smoke = smoothstep(.18,.59,density) * (1.-smoothstep(.14,.98,age));
	float heat = density*.63 + b*.41 - age*2.12 + .3*layer;
	float center = (1.-smoothstep(.0,.103,age))*max(.0,1.-1.38*sqrt(r2));
	heat += center*1.3;
	float burn = smoothstep(.27,.60,heat);
	vec3 dark = mix(vec3(.10,.082,.078),vec3(.455,.39,.315),noise*.94+age*.3);
	dark = mix(dark,tint.rgb*.35,electric);
	vec3 coal = mix(vec3(.57,.096,.012),tint.rgb,electric);
	vec3 flame = mix(coal,tint.rgb*1.32,smoothstep(.26,.66,heat));
	flame = mix(flame,vec3(1.46,1.29,.92)+vec3(.0,.16,.51)*electric,smoothstep(.72,1.18,heat));
	ALBEDO = mix(dark,flame,burn);
	float soot = smoke*mix(.54,.27,compact)*(1.-electric*.8);
	ALPHA = edge * max(soot, burn * (1.-smoothstep(.23,.55,age))) * (.85+.15*layer);
}
