extends "res://fort.gd"

# Shared traversal rules for arenas with elevated routes and physical jumps.
var connections={}
var env:Environment
var sky_material:ShaderMaterial
var daylight=true
var lamps=[]

func freight_routes():
	return []

func assault_goal(p:Vector3,goal:Vector3):
	# A defender standing on an intermediate crate can be closer to the
	# ground underneath than to a connected polygon on the upper platform.
	if p.y<goal.y-.72 and goal.y>1.05:
		for d in freight_routes():
			if absf(goal.x-d.start.x)>1.48: continue
			for j in 2:
				if absf(goal.z-d.centers[j])<1.45 and absf(goal.y-d.heights[j])<.15:
					return Vector3(d.start.x,0,d.centers[0]+2.44)
	return goal

func jump_lane(p:Vector3,goal:Vector3) -> Vector3:
	if goal.y<1.1: return V
	for route in freight_routes():
		var dx=route.start.x-p.x
		if absf(dx)>1.51 or absf(goal.x-route.start.x)>3.01: continue
		if p.z>route.start.z+1.7 or p.z<route.centers.back()+.26: continue
		if goal.z>route.centers.front()+1.2 or goal.z>p.z-.41: continue
		if goal.z<route.centers.back()-3.4: continue
		if p.y>=goal.y-.24 and p.z<goal.z+2.65: continue
		return Vector3(clampf(dx,-.9,.9),0,-1.).normalized()
	return V

const SKY_SHADER="""
shader_type sky;
uniform bool day=false;
uniform bool coast=false;
float hash(vec2 p) {
	vec3 p3=fract(vec3(p.xyx)*vec3(.1031,.11369,.13787));
	p3+=dot(p3,p3.yzx+19.19);
	return fract((p3.x+p3.y)*p3.z);
}
float value_noise(vec2 p) {
	vec2 f=fract(p);
	vec2 a=f*f*(3.-2.*f);
	vec2 cell=floor(p);
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),a.x),
		mix(hash(cell+vec2(0,1)),hash(cell+1.),a.x),a.y);
}
void sky() {
	vec3 d=normalize(EYEDIR);
	float h=clamp(d.y,0.,1.);
	vec3 sun=normalize(vec3(.557,.59,-1.));
	float dist=length(sun-d);
	vec3 horizon=vec3(.641,.449,.438);
	vec3 zenith=vec3(.035,.067,.162);
	vec3 blue=vec3(.156,.306,.495);
	vec3 col=mix(horizon,blue,smoothstep(.0,.345,h));
	col=mix(col,zenith,smoothstep(.23,.91,h));
	vec2 p=vec2(atan(d.z,d.x),asin(h))*159.;
	float stars=hash(floor(p));
	float glint=1.-smoothstep(.015,.183,length(fract(p)-.5));
	col+=glint*step(.974,stars)*.88*smoothstep(.12,.537,h);
	col+=vec3(.26,.47,.614)*exp(-dist*4.55);
	col+=vec3(.419,.462,.482)*exp(-dist*15.);
	float disc=1.-smoothstep(.067,.0687,dist);
	float powder=value_noise(d.xy*74.)*.083+value_noise(d.xy*167.)*.061;
	col=mix(col,vec3(1.03,1.03,1.012)-powder*vec3(.93,.88,.79),disc);
	vec2 uv=d.xz/sqrt(.017+d.y*d.y)*vec2(2.,3.42);
	float bank=value_noise(uv)*.526+value_noise(uv*2.08)*.269+value_noise(uv*4.13)*.141+value_noise(uv*8.27)*.064;
	float vapour=smoothstep(.479,.81,bank)*(.13+.45*(1.-h))*smoothstep(.011,.156,h);
	col=mix(col,mix(vec3(.773,.627,.596),vec3(.265,.362,.52),h*1.644),vapour);
	if (day) {
		vec3 light=normalize(coast?vec3(-.671,1.,.886):vec3(1.015,1.241,.646));
		float theta=length(light-d);
		float dust=pow(1.-h,6.5);
		float corona=.616*exp(-theta*6.)+1.32*exp(-theta*39.);
		vec3 sky_color=mix(vec3(.27,.643,.874),vec3(.044,.292,.622),smoothstep(.18,.953,h));
		vec2 w=d.xz/sqrt(.0039+h*h)*vec2(.556,1.527);
		float body=value_noise(w)*.532+value_noise(w*2.2)*.232+value_noise(w*3.94)*.146;
		body+=value_noise(w*8.43)*.084+value_noise(w*15.89)*.054+value_noise(w*35.03)*.031;
		float band=smoothstep(.468,.79,body);
		float feather=smoothstep(.28,.77,value_noise(w*vec2(.34,3.218)+2.43))*smoothstep(.3,.75,bank);
		vec3 c=mix(vec3(.828,.846,.892),vec3(1.,.998,.974),smoothstep(.592,.681,body));
		sky_color=mix(sky_color,c,clamp(.838*band+.24*feather,0.,1.)*smoothstep(.036,.169,h));
		sky_color+=corona*vec3(1.,.838,.568);
		col=mix(sky_color,coast?vec3(.705,.858,.916):vec3(.997,.879,.69),dust);
	}
	COLOR=col;
}
"""

func _nav():
	super._nav()
	# Ground, mutant links and human ladders. The lower human jump
	# impulse is insufficient for several gaps when carrying a rifle.
	region.navigation_layers=7
	for r in ladders:
		_connect_path(r.foot+r.normal*.86,r.foot-r.normal*.86+Y*r.top,"ladder")

func _connect_path(a:Vector3,b:Vector3,kind:String,rifle_jump:bool=false):
	var link=NavigationLink3D.new()
	link.start_position=a
	link.end_position=b
	link.navigation_layers=6 if kind=="ladder" or rifle_jump else 2
	link.enter_cost=.51
	connections[link.get_instance_id()]={"a":a,"b":b,"kind":kind}
	add_child(link)
