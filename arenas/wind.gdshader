shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform float breeze=0.0;

void vertex() {
	// The leading edge is sewn to the pole. The travelling wave grows
	// towards the free edge, with a smaller ripple along the lower hem.
	float along=UV.x;
	float seed=VERTEX.x-2.66*along+VERTEX.z*.416;
	float t=breeze*2.28+seed;
	float wave=sin(t-6.7*along+UV.y*.52);
	VERTEX.z+=along*(.194*wave+.082*sin(t*1.53-along*9.17-UV.y));
	VERTEX.y+=along*.075*sin(t*.84-along*4.9+UV.y*.67);
	VERTEX.x-=along*(.049+.047*wave*wave);
}
void fragment() {
	ALBEDO=COLOR.rgb;
	ROUGHNESS=.956;
}
