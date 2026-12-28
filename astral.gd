extends "res://fort.gd"

# Three open courtyards around a working observatory. A wooden skywalk runs
# north above the market lane. Its east side is a ground-level flanking route.
const Sundial=preload("res://sundial.gd")
const START=[
	Vector3(.3,.04,20.84),Vector3(-4.16,0,20.84),Vector3(-17.6,0,15.1),Vector3(17.22,0,21.46),
	Vector3(20.1,0,-8.97),Vector3(-9.1,0,-20.76),Vector3(7.7,0,13.98),Vector3(-21.14,0,-15.31),
	Vector3(9.51,0,18.26),Vector3(7.492,0,-18.59),Vector3(.9,0,-4.86),Vector3(-9.32,0,.39)]
const POSTS=[
	Vector3(.3,0,20.84),Vector3(-5.72,3.65,10.96),Vector3(-8.68,3.65,10.41),Vector3(14.37,4.85,10.23),
	Vector3(16.23,4.85,5.5),Vector3(-9.73,3.65,-8.34),Vector3(5.78,3.65,-7.3),Vector3(-21.28,2.41,-.08),
	Vector3(4.41,0,9.48),Vector3(10.09,3.65,-8.46),Vector3(1.,0,-4.76),Vector3(-14.6,0,-4.39)]
# Keep the people at their usual street entrances. Only the positions they
# run to change. Every assignment is reachable during the seven-second start.
const WIND_POST=Vector3(-16.18,4.42,-20.107)
const PALACE_POST=Vector3(-6.53,5.5,-20.19)
const LOADING_POST=Vector3(22.66,4.454,-9.437)
const SHOP_POST=Vector3(24.16,5.5,-2.33)
const DYER_POST=Vector3(-16.73,4.66,-7.16)
const OPENINGS=[
	{7:WIND_POST,4:LOADING_POST},
	{5:PALACE_POST,4:SHOP_POST},
	{11:DYER_POST,7:WIND_POST},
	{5:PALACE_POST,4:LOADING_POST,6:Vector3(10.3,0,4.3)},
	{11:DYER_POST,4:SHOP_POST,7:WIND_POST},
	{9:Sundial.POST,4:SHOP_POST,5:PALACE_POST,7:WIND_POST}]
const RESERVES=[
	Vector3(-22.6,0,-18.61),Vector3(22.46,0,-12.77),Vector3(1.7,0,-18.49),Vector3(-12.24,0,21.3),
	Vector3(-3.87,0,2.8),Vector3(-16.2,0,-6.71),Vector3(21.4,0,19.78),Vector3(10.3,0,-1.97)]
const AMMO=[
	Vector3(-7.25,3.65,8.62),Vector3(17.,4.85,6.05),Vector3(.6,3.65,-7.72),Vector3(9.,0,4.5),
	Vector3(-20.413,2.41,-.783),Vector3(-3.34,0,-17.87),Vector3(5.18,0,17.35)]
const DRILLS=[
	{"title":"织坊货梯","start":Vector3(-6.4,.04,22.03),"heights":[1.22,2.44,3.65],"centers":[17.63,14.78,10.44],
	 "hint":"沿橙色布帘方向，连续跳上织坊和长桥"},
	{"title":"西风窄箱","start":Vector3(-21.46,.04,11.61),"heights":[1.19,2.41,3.56],"centers":[7.31,4.55,1.62],
	 "hint":"向前接连跳三次，落在蓝色木箱上松开方向键"},
	{"title":"钟楼高箱","start":Vector3(15.,.04,21.26),"heights":[1.72,3.44,4.85],"centers":[16.61,13.7,10.59],
	 "hint":"起跳后按住 Ctrl 收腿，越过两层高箱到钟楼"}]
const COURSES=DRILLS+[
	{"title":"屋脊折跳","start":Vector3(16.768,4.89,6.37),"yaw":-PI*.5,"heights":[5.50,4.454,3.65],
	 "xs":[23.481,21.763,14.346],"centers":[5.456,-10.03,-8.687],
	 "bounds":[Vector2(1.86,2.44),Vector2(3.497,1.647),Vector2(2.44,1.6)],
	 "directions":["从钟楼向东起跳，落在铜匠铺木板上","左转沿铺顶右侧跑，跳到北吊台","再次左转，越过缺口落上星廊"]},
	{"title":"染坊斜跳","start":Vector3(-21.46,3.6,1.62),"yaw":-1.,"heights":[4.02,4.66,3.65],
	 "xs":[-17.01,-17.03,-11.24],"centers":[-1.22,-7.345,-7.386],
	 "bounds":[Vector2(1.43,1.85),Vector2(1.44,1.61),Vector2(2.37,1.943)],
	 "directions":["沿准星方向跑出半步，斜跳到青毯上","向左转，踩着青毯边缘起跳到红毯","向右转，越过巷口落上星廊西端"]},
	{"title":"风楼挑梁","start":Vector3(-17.39,.04,-7.25),"heights":[1.396,2.994,4.42,5.50],
	 "xs":[-17.921,-16.,-15.66,-5.954],"centers":[-11.168,-13.883,-20.085,-21.025],
	 "bounds":[Vector2(1.54,1.57),Vector2(1.4,1.49),Vector2(2.38,2.62),Vector2(2.09,2.66)],
	 "directions":["从木架下助跑，跳上带铜条的矮箱","稍向右转，起跳后按 Ctrl 收腿上双层箱","正对右拱门，从箱子边缘跳上风楼","右转沿木梁助跑，跨过巷口到观星台"]},
	{"title":"吊台飞渡","start":Vector3(-5.23,3.69,7.414),"yaw":-PI*.5,"heights":[4.24,4.85,6.171],
	 "xs":[2.8,9.64,12.852],"centers":[7.414,7.414,5.951],
	 "bounds":[Vector2(2.61,1.56),Vector2(1.94,1.26),Vector2(1.24,1.24)],
	 "directions":["从织坊靠近边沿起跳，落在铜索吊台","向前跑到金色压条前，跳上钟楼挑板","落地稍向左转，斜跳到钟楼北箱"]},
	preload("res://skyline.gd").COURSE,Sundial.COURSE]
const INDIGO=0x283e63
const TEAL=0x19747c
const TURQUOISE=0x2b9597
const AZURE=0x356b97
const CERAMIC=0x8dc9c0
const RUSSET=0x9d362e
const ORANGE=0xd95733
const BRASS=0xe4a54c
const COPPER=0xa95a32
const INK=0x30202b
const SHADE=0x1b1928
const TILE=0xe7c98f
const INLAY=0x81503d
const LANTERN=0xffdf99
const OBSIDIAN=0x384354
const SAPPHIRE=0x4377a0
var connections={}
var gold_glass=SurfaceTool.new()
var glass_material:StandardMaterial3D
var env:Environment
var sky_material:ShaderMaterial
var daylight=true
var lamps=[]
var halos=[]
var windwheel=preload("res://windwheel.gd").new()
var hand=preload("res://dial_hand.gd").new()
var last_opening=-1

func opening():
	var n=randi_range(0,OPENINGS.size()-1 if last_opening<0 else OPENINGS.size()-2)
	if last_opening>=0 and n>=last_opening: n+=1
	last_opening=n
	var result=POSTS.duplicate()
	for index in OPENINGS[n]: result[index]=OPENINGS[n][index]
	return result

func location(p:Vector3):
	var north=Sundial.location(p)
	if north!="": return north
	if p.x>.17 and p.x<5.48 and p.z>5.96 and p.z<8.88 and p.y>3.8: return "铜索吊台"
	if p.x>11.65 and p.x<14.05 and p.z>4.73 and p.z<7.23 and p.y>5.96: return "钟楼北箱"
	if p.z< -17.52 and p.x< -10.33 and p.x> -21.54:
		if p.y>3.88: return "风楼挑梁" if p.x> -13.46 else "双拱风楼"
		return "风楼下巷"
	if p.z< -18.5 and p.x> -7.88 and p.x< -4.05 and p.y>4.97: return "观星台"
	if -18.55<p.x and p.x< -15.55 and -9.01<p.z and p.z<.61:
		if p.y>3.64: return "染坊红架" if p.z< -4. else "染坊青架"
		return "染坊底巷"
	if p.x>21.74 and -5.86<p.z and p.z<3.47:
		return "铜匠铺顶" if p.y>5.14 else "铜匠内廊"
	if p.x>17.26 and p.y>4. and -11.74<p.z and p.z< -8.31: return "北吊台"
	if p.x>21.74 and p.y>5.14 and 3.47<=p.z and p.z<7.85: return "铜匠跳板"
	if p.x < -17: return "西风台" if p.y>1.2 else "染坊外街"
	if p.z < -12: return "天文院"
	if p.z < -5: return "星廊" if p.y>3.2 else "月门暗道"
	if p.x>12.: return "东钟楼" if p.z<12.3 and p.z>4.2 else "铜匠巷"
	if p.x < -2.4 and p.z>6 and p.z<13.46: return "织坊"
	if p.x < -4. and p.x> -8.1 and p.y>3.2: return "凌空栈桥"
	if p.z>12.: return "南市集"
	return "星井广场"

func assault_goal(p:Vector3,goal:Vector3):
	# A defender standing on an intermediate crate can be closer to the
	# ground underneath than to a connected polygon on the upper platform.
	if p.y<goal.y-.72 and goal.y>1.05:
		for d in DRILLS:
			if absf(goal.x-d.start.x)>1.48: continue
			for j in 2:
				if absf(goal.z-d.centers[j])<1.45 and absf(goal.y-d.heights[j])<.15:
					return Vector3(d.start.x,0,d.centers[0]+2.44)
	return goal

func jump_lane(p:Vector3,goal:Vector3) -> Vector3:
	if goal.y<1.1: return V
	for route in DRILLS:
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
	vec2 uv=d.xz/max(.17,d.y)*vec2(2.,3.42);
	float bank=value_noise(uv)*.526+value_noise(uv*2.08)*.269+value_noise(uv*4.13)*.141+value_noise(uv*8.27)*.064;
	float vapour=smoothstep(.479,.81,bank)*(.13+.45*(1.-h));
	col=mix(col,mix(vec3(.773,.627,.596),vec3(.265,.362,.52),h*1.644),vapour);
	if (day) {
		vec3 light=normalize(vec3(1.015,1.241,.646));
		float theta=length(light-d);
		float dust=pow(1.-h,6.5);
		float corona=.616*exp(-theta*6.)+1.32*exp(-theta*39.);
		vec3 sky_color=mix(vec3(.27,.643,.874),vec3(.044,.292,.622),smoothstep(.18,.953,h));
		vec2 w=d.xz/max(.082,d.y)*vec2(.556,1.527);
		float body=value_noise(w)*.532+value_noise(w*2.2)*.232+value_noise(w*3.94)*.146;
		body+=value_noise(w*8.43)*.084+value_noise(w*15.89)*.054+value_noise(w*35.03)*.031;
		float band=smoothstep(.468,.79,body);
		float feather=smoothstep(.28,.77,value_noise(w*vec2(.34,3.218)+2.43))*smoothstep(.3,.75,bank);
		vec3 c=mix(vec3(.828,.846,.892),vec3(1.,.998,.974),smoothstep(.592,.681,body));
		sky_color=mix(sky_color,c,clamp(.838*band+.24*feather,0.,1.));
		sky_color+=corona*vec3(1.,.838,.568);
		col=mix(sky_color,vec3(.997,.879,.69),dust);
	}
	COLOR=col;
}
"""

func _light():
	gold_glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	env=super._light()
	var sh=Shader.new()
	sh.code=SKY_SHADER
	sky_material=ShaderMaterial.new()
	sky_material.shader=sh
	env.sky.sky_material=sky_material
	illuminate(daylight)
	sun.shadow_bias=.097
	sun.directional_shadow_max_distance=68.
	env.fog_sky_affect=.0

func illuminate(day:bool):
	daylight=day
	sky_material.set_shader_parameter("day",day)
	for light in lamps: light.visible=not day
	for halo in halos: halo.visible=not day
	if glass_material: glass_material.albedo_color=Color("5d7a8e") if day else Color("f9b866")
	if day:
		sun.position=Vector3(33.,40.35,21.)
		sun.look_at(V,Y)
		sun.light_color=Color("fff0cd")
		sun.light_energy=1.23
		env.ambient_light_color=Color("d3ddf7")
		env.ambient_light_energy=.63
		env.fog_light_color=Color("f6ceaa")
		env.fog_density=.00525
		return
	sun.position=Vector3(25.,38.,-38.)
	sun.look_at(V,Y)
	sun.light_color=Color("a6ceff")
	sun.light_energy=.875
	env.ambient_light_color=Color("a9bff6")
	env.ambient_light_energy=.565
	env.fog_light_color=Color("868bbc")
	env.fog_density=.00543

func _nav():
	super._nav()
	# Ground, mutant links and human ladders. The lower human jump
	# impulse is insufficient for several gaps when carrying a rifle.
	region.navigation_layers=7
	for r in ladders:
		_connect_path(r.foot+r.normal*.86,r.foot-r.normal*.86+Y*r.top,"ladder")
	_connect_path(Vector3(-2.986,3.65,7.414),Vector3(1.174,4.24,7.414),"gap")
	_connect_path(Vector3(4.439,4.24,7.414),Vector3(8.647,4.85,7.414),"gap")
	_connect_path(Vector3(18.856,4.85,6.328),Vector3(22.67,5.50,6.328),"gap")
	_connect_path(Vector3(24.15,5.50,-5.01),Vector3(24.15,4.454,-9.49),"gap")
	_connect_path(Vector3(19.406,4.454,-9.317),Vector3(14.967,3.65,-9.317),"gap")

	_connect_path(Vector3(-19.445,2.41,-.464),Vector3(-16.858,4.02,-.464),"gap")
	_connect_path(Vector3(-17.01,4.02,-2.275),Vector3(-17.01,4.66,-6.562),"gap")
	_connect_path(Vector3(-16.457,4.66,-7.235),Vector3(-12.692,3.65,-7.235),"gap")
	_connect_path(Vector3(-11.146,4.42,-20.21),Vector3(-7.068,5.5,-20.21),"gap")
	for pair in Sundial.PATHS: _connect_path(pair[0],pair[1],"gap")

func _connect_path(a:Vector3,b:Vector3,kind:String):
	var link=NavigationLink3D.new()
	link.start_position=a
	link.end_position=b
	link.navigation_layers=6 if kind=="ladder" else 2
	link.enter_cost=.51
	connections[link.get_instance_id()]={"a":a,"b":b,"kind":kind}
	add_child(link)

func _ground():
	slab(0,0,58.,53.,.43,FIELD,-.43)
	# Alternating bands define running lanes without changing the collision plane.
	for x in [-18.1,-2.76,5.15,18.2]:
		for j in 30:
			box(Vector3(x,.003,-23.93+j*1.644),Vector3(.212,.014,1.613),CLAY)
	for z in [-13.4,12.05]:
		for j in 25:
			box(Vector3(-23.79+1.982*j,.004,z),Vector3(1.962,.014,.187),CLAY)
	for j in 6:
		var p=[Vector3(1,.013,15),Vector3(-19,.013,-7),Vector3(13,.013,-14),Vector3(6,.013,4),Vector3(-3,.013,-16),Vector3(-10,.013,19)][j]
		for k in 8:
			var b=Basis(Y,TAU*k/8.)
			box(p+b.z*.607,Vector3(.496,.019,.151),DARK,b)
		ring(p,.573,.562,.012,IRON,8)
		for k in 7: box(p+X*(k-3)*.112+Y*.016,Vector3(.056,.018,.736),INK)
	for i in 256:
		var point=Vector3(rng.randf_range(-26.,26.),.002,rng.randf_range(-24.,24.))
		if absf(point.x)<12. and absf(point.z)<14.: continue
		var r=rng.randf_range(.013,.079)
		ring(point,r,r*.55,r*.49,[0x977D62,0xe4be98,0xceb296][i%3],5)

func _tile(x,z,w,d,h,shade=PLASTER,base=0.):
	slab(x,z,w,d,h,shade,base)
	box(Vector3(x,base+h-.148,z),Vector3(w+.104,.268,d+.104),TRIM)
	box(Vector3(x,base+h-.329,z),Vector3(w+.036,.089,d+.036),0x977d62)
	if h>1.77:
		box(Vector3(x,base+.339,z),Vector3(w+.075,.666,d+.073),CLAY)
		box(Vector3(x,base+.674,z),Vector3(w+.091,.102,d+.091),TRIM)

const PLASTER=0xEDD4B3

func _stack(x,z,w,d,h,count=1,style=0,base=0.):
	for i in count: Cargo.build(self,x,z,w,d,h,base+h*i,(style+i*2)%3)

func _courtyard():
	_weavers()
	_bell()
	preload("res://sky_ferry.gd").build(self)
	_west()
	_dyeworks()
	_aqueduct()
	_astrolabe()
	_stack(4.89,11.44,2.44,2.03,1.43,1,2)
	_stack(7.31,11.44,2.34,2.04,1.37,2,0)
	_stack(6.3,9.441,2.,1.87,1.09,1,1)
	_stack(-11.52,-.63,2.83,2.31,1.56,2,1)
	_stack(-13.829,-.586,1.76,2.35,1.27,1)
	_stack(-2.62,-13.061,2.58,2.29,1.39,2,0)
	_stack(-4.77,-12.93,1.66,2.,1.28,1,2)
	_stack(19.95,-16.23,2.22,2.5,1.417,2,1)
	_stack(-24.,16.612,2.668,2.461,1.56,2)
	_stack(20.871,15.,2.824,2.61,1.38,1,2)
	_stack(-17.921,-11.168,2.616,2.68,1.396,1,2)
	_stack(-16.,-13.883,2.344,2.52,1.497,2)
	_coppersmith()
	_tile(-24.544,-10.863,5.798,7.34,7.272,LIME)
	_tile(-16.013,18.998,6.59,4.19,6.827,PLASTER)
	_tile(11.451,21.977,2.492,5.717,3.81,LIME)
	Sundial.build(self)
	_windcourt()

# The two arches shelter the flanking lane. A cantilever over the north
# stair leaves a real 2.6 m leap to the palace overlook. Both ends have
# their own way up from the street, including a ladder facing the court.
func _windcourt():
	var z=-20.085
	var d=4.824
	var h=4.42
	for x in [-21.06,-13.84]:
		_tile(x,z,.78,d,h,PLASTER)
	_tile(-17.45,z,.72,d,h,CLAY)
	for x in [-19.24,-15.66]: _vault(x,z,2.86,d,h)
	ladder(-21.534,-20.17,h,-PI*.5)
	bridge(Vector3(-13.45,h,-20.21),Vector3(-10.415,h,-20.21),2.398)
	for sign_z in [-1.,1.]:
		var end=Vector3(-10.44,h-.28,-20.21+sign_z*.92)
		bar(end-X*3.16,end,.209,DARK,.28)
		bar(end-X*.41-Y*.07,end-X*3.09-Y*1.68,.152,WOOD)
		box(end+X*.014,Vector3(.113,.311,.238),BRASS)
	# Recess the west wall at street level. The stairs on the opposite
	# side leave 2.13 m here for a pair of players moving in opposite directions.
	_tile(-5.254,-21.025,2.32,4.94,3.402,PALE)
	_tile(-5.954,-21.025,3.72,4.94,2.098,PALE,3.402)
	for depth in [-19.02,-21.06,-22.991]:
		bar(Vector3(-6.42,2.751,depth),Vector3(-7.784,3.315,depth),.169,DARK)
		bar(Vector3(-6.42,3.294,depth),Vector3(-7.83,3.294,depth),.185,WOOD)
	ladder(-4.01,-21.034,5.50,PI*.5)
	_windhouse()

func _windhouse():
	# Raised rear pier gives the roof one piece of hard cover. Ground arches,
	# ladder exits and the line along the cantilever remain unobstructed.
	var foot=Vector3(-18.94,4.42,-21.735)
	_tile(foot.x,foot.z,3.062,1.493,4.04,PALE,foot.y)
	var face=foot+Z*.755
	for h in [.81,3.646,4.016]:
		box(foot+Y*h,Vector3(3.269,.196,1.741),TEAL)
		box(foot+Y*(h-.115),Vector3(3.29,.052,1.783),BRASS)
	for s in [-1.,1.]:
		var jamb=face+X*s*1.394
		box(jamb+Y*2.169,Vector3(.163,2.654,.13),CLAY)
		for j in 5:
			box(jamb+Y*(1.184+j*.49)+Z*.08,Vector3(.163,.163,.063),BRASS,Basis(Z,PI*.25))
		for i in 3:
			var col=foot+X*1.546*s+Z*(i-1)*.4+Y*2.24
			box(col,Vector3(.04,2.345,.329),INDIGO)
			for j in 10:
				box(col+Y*(j-4.5)*.215+X*.024*s,Vector3(.115,.13,.309),WOOD,Basis(Z,-s*.43))
	var center=face+Y*2.193
	for i in 32:
		var axis=Basis(Z,i*PI/16.)
		var a=axis.y
		var b=axis.y.rotated(Z,PI/16.)
		quad(center+Z*.018,center+a*1.144+Z*.018,center+b*1.144+Z*.018,center+Z*.018,INK)
		box(center+a*1.161+Z*.047,Vector3(.248,.15,.147),COPPER if i%2 else BRASS,axis)
	windwheel.position=center+Z*.049
	add_child(windwheel)
	for side in [-1.,1.]:
		var e=foot+X*side*1.64
		bar(e+Y*4.064,foot+Y*4.89,.138,DARK)
		for i in 11:
			var s=(i+.5)/11.
			box(e.lerp(foot,s)+Y*(4.148+.817*s),Vector3(.211,.108,1.889),TEAL if i%3 else TURQUOISE,Basis(Z,-side*.451))
		bar(foot+Y*4.986+Z*side*.986,foot+Y*4.986,.136,BRASS)
	# Marker colours are also visible when the player is looking down from
	# the approach. They are inset under the feet and have no collision.
	_stripe(-17.921,-11.168,1.396,2.616,2.68,BRASS)
	_stripe(-16.,-13.883,2.994,2.344,2.52,BRASS)
	_compass(Vector3(-5.95,5.521,-20.83))
	_rug(Vector3(-15.676,4.42,-19.72),2.187,3.491,TEAL,BRASS)
	for x in [-20.963,-17.45,-13.937]:
		_emblem(Vector3(x,3.472,-17.532),0.,.395,INDIGO)
		for height in [.912,1.162,4.166]:
			box(Vector3(x,height,-17.635),Vector3(.695,.109,.099),TEAL)
	for i in 36:
		box(Vector3(-21.334+i*.222,4.247,-17.642),Vector3(.216,.088,.072),BRASS if i%3 else INDIGO)
	for x in [-19.24,-15.66]:
		_lantern(Vector3(x,3.884,-20.09),.722,x> -17.)
		for n in [-1.,1.]:
			box(Vector3(x+n*.94,.012,-20.085),Vector3(.084,.012,4.812),TILE)
	for z in [-21.239,-19.181]:
		bar(Vector3(-13.467,4.44,z),Vector3(-10.42,4.44,z),.064,BRASS)
	for x in [-10.75,-7.52]:
		for k in 3:
			box(Vector3(x,4.435 if x< -10. else 5.516,-20.21+(k-1)*.559),Vector3(.135,.033,.43),BRASS)
	_emblem(Vector3(-5.254,2.263,-18.493),0.,.826,INDIGO)
	for side in [-1.,1.]:
		var x=-5.254+side*.947
		box(Vector3(x,2.136,-18.54),Vector3(.161,2.378,.134),TEAL)
		for i in 7:
			box(Vector3(x,1.14+i*.333,-18.459),Vector3(.102,.102,.057),BRASS,Basis(Z,PI*.25))

func _weavers():
	# Three-storey ascent. The top can be attacked from a stair, ladder, the
	# opposing arch and the same stack the player uses.
	_tile(-6.4,9.84,8.22,7.096,3.65,LIME)
	_stack(-6.4,17.63,2.92,2.854,1.22)
	_stack(-6.4,14.78,2.92,2.833,1.22,2,1)
	ramp(-14.443,9.941,3.426,7.921,3.65,-PI*.5)
	ladder(-2.166,9.267,3.65,PI*.5)
	bridge(Vector3(-6.53,3.65,6.381),Vector3(-6.53,3.65,-5.446),2.71)
	for i in [-1.,1.]:
		bar(Vector3(-6.53+i*1.243,3.361,6.424),Vector3(-6.53+i*1.243,3.361,-5.452),.189,DARK,.39)
	for z in [4.716,-3.606]:
		for s in [-1.,1.]:
			var pos=Vector3(-6.53+s*1.088,0,z)
			slab(pos.x,z,.277,.34,3.52,DARK)
			box(pos+Y*.343,Vector3(.411,.686,.471),CLAY)
			for i in [-1.,1.]: bar(pos+Y*2.039,pos+Y*3.383+Z*i*1.185,.175,DARK)
			for h in [.72,2.611,3.163]: box(pos+Y*h,Vector3(.296,.143,.359),METAL)
	_stack(-9.281,7.642,1.925,1.842,1.165,1,2,3.65)
	_stack(-3.64,12.125,1.859,1.823,1.34,1,0,3.65)
	_canopy(Vector3(-6.532,6.951,10.61),7.525,4.593,ORANGE,RUSSET)
	_emblem(Vector3(-6.41,2.276,13.425),0,1.,ORANGE)
	_emblem(Vector3(-2.236,2.037,7.52),PI/2.,.71,ORANGE)

func _bell():
	_tile(15.42,8.425,8.31,7.751,4.85,PLASTER)
	_stack(15.,16.61,2.692,2.832,1.72)
	_stack(15.,13.7,2.693,2.791,1.72,2,1)
	ramp(16.43,-.49,3.693,10.182,4.85,PI)
	ladder(11.139,9.819,4.85,-PI*.5)
	bridge(Vector3(11.434,4.85,7.414),Vector3(7.895,4.85,7.414),2.21)
	for s in [-1.,1.]:
		bar(Vector3(11.369,2.407,7.414+s*.796),Vector3(8.285,4.657,7.414+s*.796),.214,DARK)
	_stack(18.241,10.886,1.836,2.127,1.326,1,2,4.85)
	_stack(12.852,5.951,1.978,1.985,1.321,1,1,4.85)
	_canopy(Vector3(15.475,8.591,7.272),7.789,4.583,TEAL,INDIGO)
	_emblem(Vector3(13.338,3.341,12.381),0,.966,TEAL)
	_emblem(Vector3(11.174,3.475,7.379),-PI*.5,.892,TEAL)

# The copper arcade opens onto the east lane through two doorways. The
# half-closed south shutter admits a crouching player from either side.
func _coppersmith():
	# A bent corridor with a full-height north exit and side entrance.
	_tile(26.391,-1.17,.924,9.10,3.43,PALE)
	_tile(22.50,1.525,1.04,3.71,3.43,PALE)
	_tile(22.50,-4.322,1.04,2.796,3.43,PALE)
	_tile(24.43,-1.17,4.84,9.10,2.07,LIME,3.43)
	slab(24.476,3.112,2.915,.344,1.878,DARK,1.552)
	for j in 8:
		var p=Vector3(24.476,1.677+j*.232,3.112)
		box(p,Vector3(2.91,.214,.371),DARK if j%3 else WOOD)
	for side in [-1.,1.]:
		box(Vector3(24.476+side*1.177,2.508,3.112),Vector3(.103,1.79,.403),METAL)
		for j in 5:
			var p=Vector3(24.476+side*1.177,1.78+j*.35,3.112)
			box(p,Vector3(.051,.051,.43),BRASS)
		for j in 2:
			var p=Vector3(24.476,2.51+j*.334,3.112)
			bar(p+Z*.209,p+Z*.209+X*side*.39+Y*.226,.101,BRASS)
			bar(p-Z*.209,p-Z*.209+X*side*.39+Y*.226,.101,BRASS)
	box(Vector3(24.476,1.608,3.112),Vector3(2.91,.109,.397),COPPER)
	for j in 12:
		box(Vector3(23.147+j*.242,1.608,3.112),Vector3(.16,.112,.411),BRASS)
	# Copper rails and hooks give the interior scale and draw the eye to the exits.
	for j in 5:
		var p=Vector3(25.811,0,-4.986+j*1.739)
		box(p+Y*1.616,Vector3(.163,3.232,.164),COPPER)
		for y in [.265,1.133,2.342,3.02]:
			box(p+Y*y,Vector3(.212,.121,.227),BRASS)
		if j<4:
			_emblem(p+Y*1.956+Z*.87,-PI/2.,.696,TEAL if j%2 else RUSSET)
	for k in [-4.254,-.089,2.743]:
		box(Vector3(24.473,3.26,k),Vector3(3.11,.238,.226),DARK)
	_rug(Vector3(24.387,0,-1.767),1.647,5.58,RUSSET,BRASS)
	_lantern(Vector3(24.542,3.359,-.077),.549,true)
	_lantern(Vector3(24.542,3.359,-4.229),.581)
	# The roof forms a second route with three genuine gaps, a turn and
	# two escape ladders. None of the braces interfere with ground movement.
	bridge(Vector3(23.481,5.50,3.349),Vector3(23.481,5.50,7.583),3.10)
	for x in [22.164,24.798]:
		bar(Vector3(x,2.511,3.214),Vector3(x,5.248,7.419),.154,DARK,.183)
	ladder(21.849,1.546,5.50,-PI*.5)
	_stack(26.038,.265,1.35,2.11,1.357,1,0,5.50)
	_stack(22.82,-3.193,1.29,1.692,1.115,1,2,5.50)
	bridge(Vector3(18.60,4.454,-10.03),Vector3(24.925,4.454,-10.03),2.66)
	for x in [18.998,24.527]:
		for z in [-9.029,-11.031]:
			slab(x,z,.216,.232,4.323,DARK)
			box(Vector3(x,.286,z),Vector3(.378,.577,.366),CLAY)
			for side in [-1.,1.]:
				bar(Vector3(x,3.21,z),Vector3(x+side*.807,4.306,z),.121,DARK)
			for h in [.582,2.719,4.145]:
				box(Vector3(x,h,z),Vector3(.232,.117,.259),BRASS)
	slab(21.315,-11.25,1.362,.303,4.37,DARK)
	ladder(21.315,-11.497,4.454,PI)
	bridge(Vector3(12.972,3.65,-8.687),Vector3(15.72,3.65,-8.687),2.69)
	for z in [-7.661,-9.713]:
		bar(Vector3(13.00,1.823,z),Vector3(15.56,3.413,z),.169,DARK,.193)
	for pos in [Vector3(22.21,5.50,6.086),Vector3(24.536,5.50,-5.418),
			Vector3(21.51,4.454,-8.993),Vector3(18.887,4.454,-10.01),Vector3(15.408,3.65,-8.66)]:
		var along_x=pos.z< -4. and pos.x>21.
		var b=Basis(Y,0. if along_x else PI*.5)
		for j in 3:
			box(pos+b.x*(j-1)*.554+Y*.019,Vector3(.453,.042,.141),BRASS,b)
	_rug(Vector3(23.59,5.5,4.43),1.565,3.114,TEAL,BRASS)
	_lantern(Vector3(21.472,4.295,-10.031),.926,true)
	_emblem(Vector3(24.449,4.449,3.454),0,.763,TEAL)

func _west():
	_tile(-21.46,.821,5.39,4.713,2.41,PALE)
	_stack(-21.46,7.31,1.482,2.751,1.19,1,1)
	_stack(-21.46,4.55,1.462,2.742,1.205,2,0)
	_stack(-21.46,1.62,1.452,2.651,1.15,1,1,2.41)
	ladder(-18.645,1.028,2.41,PI*.5)
	ramp(-21.46,-4.067,3.446,5.147,2.41,PI)

# Two timber frames carry the drying rugs. The first diagonal leap starts
# on a narrow crate. A second approach from the street uses the rear ladder.
func _dyeworks():
	_rack(Vector3(-17.01,4.02,-1.22),2.64,3.50,TEAL,INDIGO)
	_rack(Vector3(-17.03,4.66,-7.345),2.68,3.01,RUSSET,ORANGE)
	# Solid slats provide a backstop up to the underside of the deck.
	slab(-18.262,-7.36,.216,1.466,4.52,WOOD)
	for i in 13:
		box(Vector3(-18.379,.17+.347*i,-7.36),Vector3(.026,.326,1.461),WOOD if i%4 else DARK)
	ladder(-18.497,-7.36,4.66,-PI*.5)

func _rack(at:Vector3,w:float,d:float,cloth:int,trim:int):
	bridge(at+Z*d*.5,at-Z*d*.5,w)
	_rug(at,w-.37,d-.38,cloth,trim)
	for dx in [-1.,1.]:
		for dz in [-1.,1.]:
			var joint=at+X*dx*(w*.5-.172)+Z*dz*(d*.5-.175)
			var post=Vector3(joint.x,(at.y-.15)*.5,joint.z)
			var size=Vector3(.184,at.y-.15,.184)
			box(post,size,DARK)
			collider(post,size)
			for y in [.12,at.y-.45]:
				box(Vector3(joint.x,y,joint.z),Vector3(.219,.135,.219),BRASS)
			bar(joint-Y*1.016,joint-X*dx*.726-Y*.27,.102,WOOD)
			bar(joint-Y*1.016,joint-Z*dz*.811-Y*.27,.102,WOOD)
		# Folded ends hang below the landing, clear of the ladder in the west.
		var edge=at+X*dx*(w*.5+.006)
		for j in [-1.,1.]:
			var fall=.694+.221*j*dx
			var p=edge+Z*j*(d*.5-.522)
			box(p-Y*fall*.5,Vector3(.023,fall,.862),cloth)
			for row in [.081,.219]:
				box(p-Y*(fall-row)+X*dx*.015,Vector3(.014,.044,.869),TILE)
			box(p-Y*(fall-.153)+X*dx*.015,Vector3(.014,.071,.869),trim)
			for n in 11:
				box(p-Y*(fall+.041)+Z*(n-5)*.076,Vector3(.012,.088,.028),TILE)
	_lantern(at-Y*.16,.588,true)

func _aqueduct():
	# An arcade with three full-height routes. The narrow arch leaves
	# enough clearance along its centre for a defender to counterattack.
	_tile(-9.125,-8.157,8.61,5.827,3.65,PALE)
	_tile(10.993,-7.637,4.14,4.78,3.65,PALE)
	var left=-4.82
	for span in [3.221,4.8,4.106]:
		_vault(left+span*.5,-7.636,span,4.787,3.65)
		left+=span
		if left>=8.91: break
		_tile(left+.404,-7.636,.808,4.787,3.65,CLAY)
		left+=.808
	ramp(-10.287,-15.039,3.482,8.08,3.65,PI)
	ramp(10.054,-14.028,3.328,8.106,3.65,PI)
	ladder(11.703,-5.11,3.65,0.)
	ladder(-11.752,-5.124,3.65,0.)
	_stack(3.381,-8.394,1.96,1.767,1.32,1,1,3.65)
	_stack(-3.597,-6.517,1.966,1.91,1.29,1,2,3.65)
	_stack(-12.064,-9.801,1.957,1.952,1.429,1,0,3.65)
	_stack(1.48,-14.907,1.785,1.961,1.34,1,1)
	for j in 8:
		var x=-8.71+j*2.582
		box(Vector3(x,3.527,-5.199),Vector3(2.562,.19,.164),TRIM)
		box(Vector3(x,3.293,-5.182),Vector3(2.576,.156,.167),TEAL)

	_arcade_inlay()

# Inlaid tile strips point along the playable arcade. Everything is flush
# with the walkable surface, without any extra collision at jump takeoffs.
func _arcade_inlay():
	for i in 21:
		var x=-12.73+1.258*i
		var p=Vector3(x,3.653,-7.64)
		for j in 4:
			var center=p+Z*(j-1.5)*1.167
			quad(center-X*.626-Z*.58,center+X*.626-Z*.58,center+X*.626+Z*.58,center-X*.626+Z*.58,FIELD if (j+i)%7 else SAND)
		for side in [-1.,1.]:
			var edge=p+Z*side*2.134+Y*.007
			box(edge,Vector3(1.255,.009,.214),TEAL if i%2==0 else INDIGO)
			box(edge-Z*side*.179,Vector3(1.255,.009,.04),BRASS)
			box(edge+Y*.006,Vector3(.102,.006,.102),TILE,Basis(Y,PI*.25))
		if i%8==1:
			_compass(p+Y*.009)
		elif i%4==1:
			box(p+Y*.009,Vector3(.267,.008,.267),TEAL,Basis(Y,PI*.25))
			box(p+Y*.016,Vector3(.145,.008,.145),BRASS,Basis(Y,PI*.25))
	for j in 3:
		box(Vector3(-13.245,3.668,-7.23+(j-1)*.532),Vector3(.138,.036,.411),BRASS)

func _compass(p:Vector3):
	for k in 8:
		var b=Basis(Y,k*PI*.25)
		var q=p+b.z*.875
		var left=p+b.z*.315-b.x*.146
		var right=p+b.z*.315+b.x*.146
		quad(p,left,q,right,TEAL if k%2 else INDIGO)
		quad(p+Y*.005,left.lerp(p,.35)+Y*.005,q.lerp(p,.27)+Y*.005,right.lerp(p,.35)+Y*.005,BRASS)
		var o=p+b.z*1.012
		box(o,Vector3(.793,.01,.048),TEAL,b)
		box(o+b.x*.413,Vector3(.097,.014,.097),BRASS,b)
	box(p+Y*.014,Vector3(.34,.008,.34),TILE,Basis(Y,PI*.25))
	box(p+Y*.022,Vector3(.216,.008,.216),RUSSET,Basis(Y,PI*.25))

func _vault(x,z,w,d,h):
	var radius=w*.5
	var shoulder=2.081
	var rise=h-shoulder-.46
	var steps=16
	for j in steps:
		var a=PI*j/steps
		var b=PI*(j+1)/steps
		var p=Vector3(x+radius*cos(a),shoulder+rise*sin(a),z)
		var q=Vector3(x+radius*cos(b),shoulder+rise*sin(b),z)
		var o=p+Vector3(.211*cos(a),.251*sin(a),0)
		var u=q+Vector3(.211*cos(b),.251*sin(b),0)
		var blocktop=Vector3(p.x,h,z)
		var neighbor=Vector3(q.x,h,z)
		var depth=Z*d*.5
		var tint=0xE0C5A0 if j%2 else TRIM
		quad(p-depth,q-depth,q+depth,p+depth,tint)
		quad(blocktop-depth,blocktop+depth,neighbor+depth,neighbor-depth,PALE)
		for s in [-1.,1.]:
			var face=depth*s
			var offset=face+Z*s*.061
			quad(p+face,blocktop+face,neighbor+face,q+face,PLASTER)
			quad(p+offset,o+offset,u+offset,q+offset,tint)
			quad(p+face,p+offset,q+offset,q+face,tint)
			quad(o+face,u+face,u+offset,o+offset,tint)
		var height=h-minf(p.y,q.y)
		collider(Vector3((p.x+q.x)*.5,h-height*.5,z),Vector3(absf(q.x-p.x)+.002,height,d))

# An astronomical instrument catches moonlight above a tiled cistern.
# Its pedestal has a broad horizontal ledge, and a slim core blocks shooting.
func _astrolabe():
	var p=Vector3(5.866,0,.352)
	for j in 16:
		var b=Basis(Y,TAU*j/16)
		var a=b.z*2.437
		box(p+a+Y*.022,Vector3(.959,.039,.427),TEAL if j%2 else 0x977D62,b)
		box(p+a*1.113+Y*.027,Vector3(1.088,.039,.109),TILE,b)
		box(p+a*.867+Y*1.17,Vector3(.854,.196,.311),TRIM,b)
		box(p+a*.795+Y*.731,Vector3(.744,.276,.144),TURQUOISE if j%2 else AZURE,b)
		box(p+a*.805+Y*.736,Vector3(.193,.196,.21),TILE,b*Basis(Z,PI*.25))
	ring(p,2.1,2.14,.24,CLAY,16)
	ring(p+Y*.24,1.926,1.926,.776,LIME,16)
	ring(p+Y*.98,1.933,2.154,.173,CLAY,16)
	ring(p+Y*1.15,2.155,2.154,.052,TURQUOISE,16)
	ring(p+Y*1.214,1.897,1.897,.025,TEAL,32)
	_cylinder_hit(p,2.16,1.235)
	ring(p+Y*1.222,.697,.396,.328,TRIM,12)
	ring(p+Y*1.55,.39,.29,.82,COPPER,12)
	ring(p+Y*2.21,.423,.43,.155,BRASS,12)
	_cylinder_hit(p+Y*1.235,.465,2.841)
	var center=p+Y*3.095
	for j in 4:
		var basis=Basis(Y,-.37+j*.749)*Basis(Z,.217*j-.26)
		var r=1.097-j*.138
		for i in 36:
			var a=basis.y.rotated(basis.z,i*TAU/36.)
			var b=basis.y.rotated(basis.z,(i+1)*TAU/36.)
			bar(center+a*r,center+b*r,.053 if j>0 else .079,BRASS if j%2==0 else TILE,.067)
			if j==0:
				var tick=.199 if i%3==0 else .078
				bar(center+a*(r-.019),center+a*(r+tick),.032,TILE)
				if i%9==0: box(center+a*(r+.229),Vector3.ONE*.141,TURQUOISE,basis)
	_orb(center,.217,Color("81ffff"),1.54)
	_halo(center,1.986,Color(.19,1.,.954,.668))
	_lamp(p+Y*2.814,Color("4bfff4"),4.923,2.288)

func _cylinder_hit(p,r,h):
	var shape=CollisionShape3D.new()
	shape.shape=CylinderShape3D.new()
	shape.shape.radius=r
	shape.shape.height=h
	shape.position=p+Y*h*.5
	body.add_child(shape)
	if p.y<.41: footprints.append(Rect2(p.x-r,p.z-r,r*2.,r*2.))

func _emblem(p:Vector3,rot:float,scale:float,color:int):
	var b=Basis(Y,rot)
	var d=b.z*.015
	box(p,Vector3(1.436,1.436,.018)*scale,color,b*Basis(Z,PI*.25))
	for n in 4:
		var q=b*Basis(Z,n*PI/2+PI*.25)
		box(p+q.x*.647*scale+d,Vector3(.048,1.319,.018)*scale,TILE,q)
	for j in 8:
		var q=b*Basis(Z,j*PI/4)
		box(p+q.y*.365*scale+d,Vector3(.09,.194,.019)*scale,IVORY,q)
	box(p+d,Vector3(.319,.319,.022)*scale,BRASS,b*Basis(Z,PI*.25))

func _canopy(center:Vector3,w,d,a,b):
	for side in [-1.,1.]:
		bar(center+X*side*w*.5-Z*d*.55,center+X*side*w*.5+Z*d*.55,.138,DARK)
		for s in [-1.,1.]:
			var p=center+X*side*w*.5+Z*d*.486*s
			var floor_height=3.65 if center.x<0 else 4.85
			bar(Vector3(p.x,floor_height,p.z),p+Y*.395,.139,WOOD)
			box(Vector3(p.x,floor_height+.152,p.z),Vector3(.24,.322,.238),COPPER)
			bar(p-Y*.793,p-X*side*.725,.095,DARK)
			for h in [-.221,.161]: box(p+Y*h,Vector3(.169,.092,.167),BRASS)
		bar(center+Z*side*d*.5-X*w*.518,center+Z*side*d*.5+X*w*.518,.126,DARK)
	# Striped awning with a taut ridge, sagging side fabric and pennants.
	var n=17
	for i in n:
		var rx=w*(float(i)/n-.5)
		var lx=w*(float(i+1)/n-.5)
		var color=TILE if i%8==0 else (a if i%2 else b)
		for j in 12:
			var t=float(j)/12.
			var u=float(j+1)/12.
			var p=center+Z*d*(t-.5)+Y*(.319*absf(t-.5)*2.+.194*sin(t*PI*2.))
			var q=center+Z*d*(u-.5)+Y*(.319*absf(u-.5)*2.+.194*sin(u*PI*2.))
			quad(p+X*rx,p+X*lx,q+X*lx,q+X*rx,color)
			if j==0 or j==11:
				var f=p if j==0 else q
				quad(f+X*rx,f+X*lx,f+X*lx-Y*.494,f+X*rx-Y*.494,color)
				quad(f+X*rx-Y*.49,f+X*lx-Y*.49,f+X*(lx-.12)-Y*.654,f+X*(rx+.12)-Y*.654,color)
				box(f+X*(rx+lx)*.5-Y*.46,Vector3(lx-rx,.046,.029),TILE)
	for j in 5:
		var p=center+X*w*(.249*j-.497)+Z*(d*.516)
		bar(p+Y*.337,p-Y*.517,.035,DARK)
		box(p-Y*.52,Vector3(.113,.132,.107),BRASS)

func _outskirts():
	# Offset streets and distinct landmarks keep all four exits readable.
	for side in [-1.,1.]:
		# Keep leaping mutants inside the outer parapet.
		collider(Vector3(side*27.486,12.,0),Vector3(1.0,10.3,53.))
		collider(Vector3(0,12.,side*25.12),Vector3(56.,10.3,1.05))
		_tile(side*28.176,0,2.55,53.,7.68,PLASTER)
		_tile(0,side*25.619,56.1,2.476,7.27,PLASTER)
		for j in 11:
			var x=(j-5)*4.763
			var z=(j-5)*4.411
			var pos=Vector3(x,0,24.328*side)
			var wall=Vector3(26.793*side,0,z)
			if j%2==0:
				_pillar(pos,7.19,0.)
				_pillar(wall,7.72,PI*.5)
			if side>0 or absf(x)>6.:
				if j in [2,5,9]: _door(pos,PI if side>0 else 0.,2.089)
				_window(pos+Y*4.83,PI if side>0 else 0.,j%3!=0)
			if j in [1,5,9]: _door(wall,-PI*side*.5,1.85)
			_window(wall+Y*4.96,-PI*side*.5,j%4!=1)
		for j in 9:
			var x=(j-4)*7.362
			var z=(j-4)*6.691
			var w=rng.randf_range(6.,9.264)
			var h=rng.randf_range(7.09,13.198)
			if side>0 or absf(x)>8.:
				_house(Vector3(x,0,side*29.23),w,4.46,h,PI if side>0 else 0.)
			_house(Vector3(side*31.279,0,z),w,5.21,rng.randf_range(7.6,13.2),-side*PI*.5)
		for j in 28:
			var px=Vector3((j-13.5)*1.921,7.367,side*24.921)
			var pz=Vector3(side*27.451,7.882,(j-13.5)*1.804)
			_merlon(px,0.)
			_merlon(pz,PI*.5)
	for signx in [-1.,1.]:
		for signz in [-1.,1.]:
			var p=Vector3(26.822*signx,0.,24.851*signz)
			_minaret(p,13.51+signx*signz*1.48,1.813)
	_palace()
	_minaret(Vector3(18.44,0,27.54),17.,1.69)
	_minaret(Vector3(-27.21,0,-2.448),16.83,1.618)
	_minaret(Vector3(28.94,0,-8.393),15.03,1.51)
	for n in 33:
		var angle=TAU*n/33.
		var p=Vector3(cos(angle),0,sin(angle))*(65.+rng.randf_range(-8.,9.))
		var h=rng.randf_range(9.,23.)
		var r=rng.randf_range(9.6,15.)
		ring(p-Y*1.3,r*1.348,r*.689,h*.814,ROCK,8)
		ring(p+Y*(h*.814-1.4),r*.719,r*.46,h*.25,ROCK,8)

func _merlon(p:Vector3,yaw):
	var b=Basis(Y,yaw)
	box(p,Vector3(1.123,.48,1.27),CLAY,b)
	box(p+Y*.315,Vector3(.85,.24,1.143),TRIM,b)

func _pillar(p,h,yaw):
	var b=Basis(Y,yaw)
	box(p+Y*h*.5,Vector3(.736,h,.425),LIME,b)
	for extent in [[.36,.71,1.074],[.832,.177,.965],[h-.775,.15,.959],[h-.439,.537,1.098],[h-.11,.248,1.269]]:
		box(p+Y*extent[0],Vector3(extent[2],extent[1],.53),CLAY if extent[1]>.36 else TRIM,b)

func _house(p,w,d,h,yaw):
	var b=Basis(Y,yaw)
	box(p+Y*h*.5,Vector3(w,h,d),PLASTER if rng.randf()<.5 else WALL,b)
	for j in 2:
		box(p+Y*(h-.16-j*.293),Vector3(w+.387-j*.197,.181,d+.36-j*.135),TRIM if not j else CLAY,b)
	for k in 3:
		_window(p+b.x*(k-1)*w*.32+b.z*(d*.5+.024)+Y*(h-1.756),yaw,rng.randf()<.54)
	if h>10.2 and rng.randf()<.512:
		var peak=p+Y*h+X*.61
		_dome(peak,minf(w,d)*.388,TEAL if rng.randf()<.49 else INDIGO)
	else:
		for k in 3: _merlon(p+Y*(h+.177)+b.z*(d*.5-.64)+b.x*(k-1)*w*.342,yaw)

func _dome(p,r,tint):
	ring(p,r,r,.43,CLAY,28)
	ring(p+Y*.37,r*1.01,r*1.011,.13,BRASS,28)
	var center=p+Y*.49
	for j in 11:
		var t=PI*.5*j/11.
		var u=PI*.5*(j+1)/11.
		for k in 32:
			var v=X.rotated(Y,k*TAU/32.)
			var w=X.rotated(Y,(k+1)*TAU/32.)
			var a=center+(v*cos(t)+Y*sin(t)*1.051)*r
			var b=center+(w*cos(t)+Y*sin(t)*1.051)*r
			var c=center+(w*cos(u)+Y*sin(u)*1.051)*r
			var d=center+(v*cos(u)+Y*sin(u)*1.051)*r
			var col=tint if k%2==0 else (TURQUOISE if tint==TEAL else AZURE)
			quad(a,d,c,b,col)
			if k%4==0: bar(a,d,.042 if r<2. else .076,BRASS)
	ring(center+Y*r, .091,.048,r*.438,BRASS,8)
	ring(center+Y*r*1.086,.187,.104,.271,BRASS,8)

func _minaret(p,h,r):
	if absf(p.x)-r<26.91 and absf(p.z)-r<24.38: _cylinder_hit(p,r,h*.78)
	ring(p,r,r*.827,h*.78,PALE,12)
	for k in 12:
		var b=Basis(Y,TAU*k/12.)
		box(p+b.z*r*.843+Y*h*.593,Vector3(r*.271,h*.161,.095),INK,b)
		box(p+b.z*r*.885+Y*h*.593,Vector3(r*.167,h*.136,.064),BRASS if k%3 else INK,b)
	ring(p+Y*h*.725,r*.822,r*1.222,.676,CLAY,12)
	ring(p+Y*(h*.725+.586),r*1.29,r*1.29,.218,TRIM,12)
	ring(p+Y*h*.78,r*.691,r*.673,h*.223,PLASTER,12)
	for k in 12:
		var b=Basis(Y,TAU*k/12.)
		box(p+b.z*r*.658+Y*h*.883,Vector3(r*.181,h*.115,.133),INK,b)
		box(p+b.z*r*.717+Y*h*.883,Vector3(r*.11,h*.099,.064),LANTERN,b)
		box(p+b.z*r*1.143+Y*(h*.725+1.),Vector3(r*.286,.67,.25),TRIM,b)
	_dome(p+Y*h,r*.801,INDIGO)

func _palace():
	# A monumental northern skyline helps orientation even from the roofs.
	for i in [-1.,1.]:
		_minaret(Vector3(8.865*i,0,-26.352),17.382,1.534)
	var p=Vector3(.96,0,-26.42)
	box(p+Y*5.893,Vector3(13.266,11.786,6.102),LIME)
	collider(p+Y*5.893,Vector3(13.266,11.786,6.102))
	for h in [6.99,10.873,11.56]:
		box(p+Y*h,Vector3(13.589,.299,6.647),TRIM)
		box(p+Y*(h-.267),Vector3(13.278,.176,6.412),TEAL)
	for k in 5:
		var q=p+X*(k-2)*2.173+Z*3.097+Y*8.879
		if k<4: _window(q-X*(.351+.136*k),0,true)
		_window(q-Y*4.583,0,false)
	_dome(p+Y*11.714,4.311,TEAL)
	_door(p+Z*3.162,0,3.32)
	for k in [-1.,1.]:
		_pillar(p+X*k*5.919+Z*3.119,11.668,0)
	_emblem(p+Z*3.186+Y*5.219,0.,.865,INDIGO)

func _window(p,yaw,lit=false):
	var b=Basis(Y,yaw)
	var face=b.z
	var pane=LANTERN if lit else SHADE
	box(p,Vector3(1.119,1.736,.114),CLAY,b)
	box(p+face*.076,Vector3(.875,1.468,.071),INK,b)
	box(p+face*.123,Vector3(.754,1.312,.033),pane,b)
	for k in 3:
		box(p+face*.161+b.x*(k-1)*.204,Vector3(.036,1.371,.042),DARK,b)
		box(p+face*.162+Y*(k-1)*.362,Vector3(.839,.039,.049),DARK,b)
	for side in [-1.,1.]:
		box(p+face*.118+b.x*.641*side,Vector3(.217,1.488,.14),TEAL if lit else DARK,b)

	box(p+face*.162+Y*.685,Vector3(.867,.093,.109),DARK,b)
	for j in 12:
		var theta=PI*j/12.
		var u=PI*(j+1)/12.
		var origin=p+face*.14+Y*.669
		var s=b.x*cos(theta)+Y*sin(theta)
		var e=b.x*cos(u)+Y*sin(u)
		quad(origin,origin+s*.438,origin+e*.438,origin,pane)
		quad(origin+s*.438,origin+s*.632,origin+e*.632,origin+e*.438,TRIM if j%2 else CLAY)
	box(p+face*.144-Y*.833,Vector3(1.697,.164,.617),TRIM,b)

func _door(p,yaw,w):
	var b=Basis(Y,yaw)
	var d=b.z
	var h=w*1.406
	box(p+Y*h*.5,Vector3(w+.514,h+.414,.118),CLAY,b)
	box(p+Y*h*.5+d*.076,Vector3(w+.108,h+.142,.083),INK,b)
	for j in 12:
		var point=p+Y*h*.5+d*.131+b.x*(j-5.5)*w/12.
		box(point,Vector3(w/12.-.012,h,.074),DARK if j%4 else 0xCEAA86,b)
	for m in [-1.,1.]:
		for k in 3:
			var line=p+d*.161+b.x*m*w*.251+Y*h*(.196+k*.326)
			box(line,Vector3(w*.466,.145,.124),METAL,b)
			for j in 4: box(line+d*.068+b.x*(j-1.5)*w*.121,Vector3(.044,.044,.053),COPPER,b)
		box(p+Y*h*.5+d*.252+b.x*m*w*.091,Vector3(.086,.346,.113),BRASS,b)
	box(p+Y*(h+.28)+d*.14,Vector3(w+.812,.204,.72),TRIM,b)

func _orb(p:Vector3,r:float,color:Color,power:float):
	var node=MeshInstance3D.new()
	var mesh=SphereMesh.new()
	mesh.radius=r
	mesh.height=r*2.
	mesh.radial_segments=12
	mesh.rings=6
	node.mesh=mesh
	node.position=p
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=color
	mat.emission_enabled=true
	mat.emission=color
	mat.emission_energy_multiplier=power
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

var haze:GradientTexture2D
func _halo(p:Vector3,r:float,color:Color):
	if not haze:
		var g=Gradient.new()
		g.offsets=PackedFloat32Array([0.,.196,.55,1.])
		g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.42),Color(1,1,1,.119),Color(1,1,1,0.)])
		haze=GradientTexture2D.new()
		haze.width=96
		haze.height=96
		haze.gradient=g
		haze.fill=GradientTexture2D.FILL_RADIAL
		haze.fill_from=Vector2(.5,.5)
		haze.fill_to=Vector2(1.,.5)
	var sprite=Sprite3D.new()
	sprite.texture=haze
	sprite.position=p
	sprite.pixel_size=r/96.
	sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sprite.shaded=false
	sprite.modulate=color
	sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sprite)
	if color.r>.6:
		halos.append(sprite)
		sprite.visible=not daylight

func _lamp(p:Vector3,color:Color,reach:float,energy:float):
	var light=OmniLight3D.new()
	light.position=p
	light.omni_range=reach
	light.omni_attenuation=.83
	light.light_color=color
	light.light_energy=energy
	light.light_specular=.217
	add_child(light)
	if color.r>.6:
		lamps.append(light)
		light.visible=not daylight


func _lantern(p:Vector3,drop:float,bright=false):
	var at=p-Y*drop
	bar(at+Y*.131,p,.021,INK)
	ring(at+Y*.211,.209,.09,.197,COPPER,8)
	ring(at-Y*.29,.139,.204,.071,INK,8)
	ring(at-Y*.213,.152,.151,.421,LANTERN,8)
	for i in 6:
		var axis=X.rotated(Y,i*TAU/6)
		bar(at+axis*.158-Y*.231,at+axis*.159+Y*.239,.028,INK)
	_orb(at,.177,Color("ffca76"),1.38)
	_halo(at,2.146,Color(1.,.471,.134,.543))
	if bright: _lamp(at-Y*.397,Color("ffb265"),8.369,1.845)

func _bunting(a:Vector3,b:Vector3,sag:float,lit=false):
	var n=ceili(a.distance_to(b)/.414)
	var prior=a
	for i in range(1,n+1):
		var t=float(i)/n
		var p=a.lerp(b,t)-Y*sag*4.*t*(1.-t)
		bar(prior,p,.027,INK)
		if i%2==0:
			var offset=Vector3(sin(i*2.7),.0,cos(i*1.581))*.141
			var point=(p+prior)*.5-Y*(.377+.275*absf(sin(i*6.14)))+offset
			quad(prior,p,point+X*.018,point,[RUSSET,TILE,TURQUOISE,ORANGE,BRASS][i%5])
		elif lit and i%4==1:
			_orb(p-Y*.068,.069,Color("ffd299"),1.337)
			_halo(p-Y*.074,.669,Color(1.,.577,.181,.42))
		prior=p

# Luminous glass shares one static draw call, independent of the light budget.
func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:int):
	if col!=LANTERN:
		super.quad(a,b,c,d,col)
		return
	for v in [a,b,c,c,d,a]:
		gold_glass.add_vertex(v)

func _finish():
	super._finish()
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	glass_material=mat
	mat.albedo_color=Color("5d7a8e") if daylight else Color("f9b866")
	gold_glass.set_material(mat)
	gold_glass.index()
	var mesh=MeshInstance3D.new()
	mesh.mesh=gold_glass.commit()
	mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	gold_glass=null

# Cloth rolled over each lip makes jumps readable from the bottom of the stack.
func _stripe(x:float,z:float,top:float,w:float,d:float,col:int):
	for sign_x in [-1.,1.]:
		var edge=Vector3(x+sign_x*(w*.5-.258),top+.005,z+d*.5+.01)
		box(edge-Z*(d*.5),Vector3(.15,.008,d-.014),col)
		box(edge-Y*.14,Vector3(.15,.28,.008),col)
		for h in [.165,.204]:
			box(edge-Y*h+Z*.01,Vector3(.155,.02,.01),TILE)

func _rug(p:Vector3,w:float,d:float,a:int,b:int):
	# Centre stripe, alternating diamonds, bound sides and woven fringe.
	box(p+Y*.008,Vector3(w,.014,d),a)
	for side in [-1.,1.]:
		box(p+X*side*(w*.5-.128)+Y*.016,Vector3(.145,.006,d),b)
		box(p+X*side*(w*.5-.172)+Y*.019,Vector3(.027,.004,d),TILE)
		box(p+Z*side*(d*.5-.136)+Y*.016,Vector3(w-.38,.006,.128),b)
		for j in 26:
			box(p+Z*side*(d*.5+.059)+X*(j-12.5)*w/26.+Y*.011,Vector3(w/39.,.015,.119),TILE)
	for j in 3:
		var center=p+Y*.017+Z*(j-1)*d*.293
		var axis=Basis(Y,PI*.25)
		var r=d*.148
		box(center,Vector3(r,.007,r),b,axis)
		box(center+Y*.005,Vector3(.752*r,.005,.752*r),TILE,axis)
		box(center+Y*.009,Vector3(.54*r,.005,.54*r),b,axis)
		box(center+Y*.014,Vector3(.31*r,.004,.31*r),a)

func _mast(p:Vector3,base:float):
	var q=Vector3(p.x,base,p.z)
	bar(q,p+Y*.269,.154,DARK)
	for h in [-.27,.191]: box(p+Y*h,Vector3(.18,.094,.18),BRASS)
	box(q+Y*.29,Vector3(.28,.585,.28),DARK)
	return p

func _chime(p:Vector3):
	bar(p+Y*.25,p-Y*.739,.069,INK)
	ring(p-Y*.601,.22,.217,.144,BRASS,16)
	ring(p-Y*.924,.31,.19,.339,COPPER,16)
	ring(p-Y*1.167,.43,.31,.25,BRASS,16)
	ring(p-Y*1.183,.482,.474,.088,BRASS,16)
	ring(p-Y*1.29,.072,.06,.118,INK,8)
	ring(p-Y*1.399,.113,.124,.118,COPPER,10)

func _decor():
	_stripe(-6.4,17.63,1.22,2.92,2.854,ORANGE)
	_stripe(-6.4,14.78,2.44,2.92,2.833,ORANGE)
	_stripe(-21.46,7.31,1.19,1.482,2.751,TURQUOISE)
	_stripe(-21.46,4.55,2.41,1.462,2.742,TURQUOISE)
	_stripe(-21.46,1.62,3.56,1.452,2.651,TURQUOISE)
	_stripe(15.,16.61,1.72,2.692,2.832,BRASS)
	_stripe(15.,13.7,3.44,2.693,2.791,BRASS)
	_rug(Vector3(-6.473,3.65,10.237),2.791,4.529,RUSSET,ORANGE)
	_rug(Vector3(15.263,4.85,7.81),2.46,4.99,INDIGO,TEAL)
	_bunting(_mast(Vector3(-13.184,10.816,-10.866),3.65),_mast(Vector3(12.822,11.864,-9.711),3.65),1.51,true)
	_bunting(_mast(Vector3(-27.194,9.627,5.498),7.62),Vector3(-10.294,7.196,8.378),1.535)
	_bunting(Vector3(-2.77,7.233,12.842),Vector3(11.58,8.916,9.499),1.45,true)
	_bunting(Vector3(8.696,11.133,-25.265),_mast(Vector3(27.26,9.592,-17.2),7.62),2.839)
	_bunting(_mast(Vector3(-27.182,9.63,14.116),7.62),_mast(Vector3(-4.851,8.719,24.783),7.21),2.053,true)
	_bunting(Vector3(19.37,8.867,9.499),_mast(Vector3(27.28,8.739,16.24),7.62),1.417)
	_bunting(_mast(Vector3(-22.017,8.996,-24.7),7.26),_mast(Vector3(-22.521,7.824,-7.968),7.26),1.761,true)
	# Pool lights sit well above a standing player. Arches retain silhouettes
	# through the warm side illumination and a cool moonlit key.
	_lantern(Vector3(-6.443,7.34,9.493),.968,true)
	_lantern(Vector3(15.296,8.82,6.772),1.142,true)
	_lantern(Vector3(1.574,3.185,-7.617),.471,true)
	_lantern(Vector3(6.764,3.176,-7.738),.421)
	_lantern(Vector3(-3.131,3.212,-7.513),.411)
	_lantern(Vector3(-6.44,3.491,1.106),.634,true)
	bar(Vector3(-22.87,5.898,-7.376),Vector3(-22.87,5.898,-3.251),.153,DARK)
	bar(Vector3(-22.87,4.168,-7.376),Vector3(-22.87,5.866,-4.376),.156,DARK)
	_lantern(Vector3(-22.87,5.895,-3.491),1.19,true)
	_chime(Vector3(15.74,8.593,9.459))
	_lantern(Vector3(-8.599,6.956,12.893),.843)
	_lamp(Vector3(3.418,3.693,15.671),Color("ffb368"),9.58,2.123)
	_lamp(Vector3(2.229,4.1,-18.882),Color("f5a563"),10.741,1.915)
	for j in 3:
		_window(Vector3(-14.1-j*1.951,4.518,16.78),PI,j!=1)
		_window(Vector3(-21.61,4.889,-13.356+2.315*j),PI/2.,j%2==0)
		_window(Vector3(21.913,4.362,-4.218+j*2.133),-PI/2.,j==1)
	_door(Vector3(-12.658,0,18.932),PI/2.,1.831)
	_door(Vector3(-16.,0,16.816),PI,1.918)
	_door(Vector3(-21.559,0,-10.5),PI/2.,1.79)
	_door(Vector3(4.77,0,-15.95),0.,2.041)
	_emblem(Vector3(-14.561,2.481,16.799),PI,.619,TEAL)
	_emblem(Vector3(11.58,2.218,19.079),PI,.811,ORANGE)
