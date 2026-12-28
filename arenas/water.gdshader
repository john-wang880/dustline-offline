shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float dock_time=0.0;
uniform bool daylight=true;
varying vec3 world_point;

// World-space short waves slide across one another. Attenuate wave bands
// before they fall below a pixel at the far end of the perspective plane.
float hash(vec2 uv) {
	vec3 p=fract(vec3(uv.xyx)*vec3(.1031,.11369,.13787));
	p+=dot(p,p.yzx+19.19);
	return fract((p.x+p.y)*p.z);
}
float noise2d(vec2 uv) {
	vec2 local=fract(uv);
	vec2 grid=floor(uv);
	local=local*local*(3.0-2.0*local);
	return mix(mix(hash(grid),hash(grid+vec2(1.,0.)),local.x),
		mix(hash(grid+vec2(0.,1.)),hash(grid+vec2(1.)),local.x),local.y);
}
void vertex() {
	world_point=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment() {
	vec2 p=world_point.xz;
	vec3 eye=normalize(CAMERA_POSITION_WORLD-world_point);
	float dist=distance(CAMERA_POSITION_WORLD,world_point);
	float fade=1.-smoothstep(35.,187.,dist);
	float t=dock_time;
	vec2 uv=p*vec2(.72,2.82);
	float a=noise2d(uv*.464+vec2(.18,-.739)*t);
	float b=noise2d(uv.yx*1.73+vec2(.86,-.48)*t);
	float c=noise2d(p*vec2(1.292,.267)-vec2(.513,.036)*t);
	float pixel=length(fwidth(uv));
	float ripple=mix(.5,b,1.-smoothstep(.136,1.26,pixel));
	float wave=mix(.51,mix(a,ripple,.35),1.-smoothstep(.87,5.,pixel));
	float tide=sin(p.y*3.+t+a*9.)*.5+.5;
	float depth=noise2d(p*vec2(.061,.16)+vec2(.029,.05)*t);
	float wavelet=.516*(wave-.5)+.223*(c-.5)+.1*(tide-.5);
	vec3 deep=daylight?vec3(.018,.21,.335):vec3(.006,.024,.078);
	vec3 shallow=daylight?vec3(.027,.624,.682):vec3(.036,.157,.262);
	float fresnel=pow(1.-abs(eye.y),5.);
	vec3 sea=mix(deep,shallow,clamp(.53*depth+wavelet,.019,.95));
	vec3 light=normalize(daylight?vec3(.819,.256,.593):vec3(.566,.19,-1.));
	vec3 n=normalize(vec3(fade*.34*(c-.52),1.,fade*wavelet));
	float shine=max(0.,dot(reflect(-eye,n),light));
	vec3 sky=daylight?vec3(.42,.835,1.):vec3(.211,.341,.641);
	sea=mix(sea,sky,clamp(fresnel*(.334+.32*wavelet),.02,.6));
	float shore=length((p-vec2(-19.,-49.))*vec2(.832,1.16));
	float foam=(1.-smoothstep(7.,11.,shore+wavelet*5.))
		+(1.-smoothstep(.12,1.21,min(abs(p.y+32.8),abs(p.x-42.8))+wavelet*2.));
	float crest=smoothstep(.78,.86,wave*.77+ripple*.23+foam*.32)*fade;
	vec3 glare=(daylight?vec3(1.,.958,.817):vec3(.36,.655,1.))
		*(.91*pow(shine,209.)+.29*pow(shine,36.)+.64*crest);
	vec3 horizon=daylight?vec3(.712,.877,.923):vec3(.196,.241,.414);
	ALBEDO=mix(sea+glare,horizon,smoothstep(68.,225.,dist)*.89);
}
