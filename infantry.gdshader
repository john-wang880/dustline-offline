shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float hit = 0.;
uniform float captain = 0.;
varying vec3 loc;

void vertex(){
	loc = VERTEX;
}

void fragment(){
	vec3 dye=COLOR.rgb;
	float metal=COLOR.a;
	float glow=UV.y;
	float cloth=smoothstep(.39,.71,UV.x)*(1.-metal);
	float weave=sin(loc.y*405.)*sin((loc.x+loc.z)*375.);
	float shade=smoothstep(-.13,1.88,loc.y);
	vec3 v=normalize(VIEW);
	float edge=pow(1.-clamp(dot(v,NORMAL),0.,1.),3.);
	dye*=.89+.19*shade+.032*weave*cloth;
	// Warm suit trim distinguishes a melee hero in peripheral vision.
	dye=mix(dye,vec3(.94,.57,.17),captain*metal*.33);
	ALBEDO=OUTPUT_IS_SRGB ? dye : pow(max(dye,vec3(.001)),vec3(2.2));
	METALLIC=metal*.62;
	ROUGHNESS=clamp(UV.x,.16,.94);
	SPECULAR=.36;
	EMISSION=dye*(glow*1.32+.082+.14*edge)+edge*mix(vec3(.042,.19,.27),vec3(.92,.45,.076),captain)*(.59+captain*.24);
	EMISSION+=vec3(1.,.51,.27)*hit*hit*.64;
}
