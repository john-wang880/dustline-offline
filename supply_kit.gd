extends RefCounted

const Bank=preload("res://model_bank.gd")
const MINT=Color("68ffe0")
static var field:PlaneMesh

# An unlit floor locator and the original raised ammunition symbol share
# a colour, even at dusk. A punched ring leaves the floor texture visible.
static func locator():
	if field: return field
	field=PlaneMesh.new()
	field.size=Vector2(1.47,1.47)
	var mat=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	vec2 d=abs(p);
	float edge=abs(r-.827);
	float ring=(1.-smoothstep(.012,.028,edge));
	float notch=1.-smoothstep(.782,.855,abs(d.x-d.y));
	float recess=(1.-smoothstep(.0,.15,edge))*.45;
	float core=(1.-smoothstep(.41,.92,r))*.34;
	float pip=step(.849,r)*step(r,.96)*step(min(d.x,d.y),.023);
	vec3 lit=vec3(.24,1.,.73);
	ALBEDO=mix(vec3(.025,.238,.211),lit,clamp(pip+ring*notch+core,0.,1.));
	ALPHA=clamp(core+recess+ring*.63*notch+pip,0.,1.);
}"""
	field.material=mat
	return field

static func create(g,pos):
	var root=Node3D.new()
	g.add_child(root)
	root.position=pos
	var floor_mark=MeshInstance3D.new()
	floor_mark.mesh=locator()
	floor_mark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(floor_mark)
	var ground=g.ray(pos+Vector3.UP*.21,pos-Vector3.UP*.77)
	floor_mark.position.y=.016+(ground.position.y-pos.y if ground else 0.)
	var pod=Bank.instance(root,Bank.get_model("E042").parts.r_body,Bank.finish(2,false,MINT,true),true)
	pod.scale=Vector3.ONE*1.94
	pod.position.y=.42
	return {"node":root,"pod":pod,"pos":pos,"delay":0.}

static func tick(g,item,dt):
	item.delay=maxf(0.,item.delay-dt)
	item.node.visible=item.delay<=0.
	if not item.node.visible:return false
	item.pod.position.y=.423+.054*sin(g.clock*2.9+item.pos.x*.831)
	item.pod.rotate_y(dt*.73)
	if g.player.infected or g.player.position.distance_squared_to(item.pos)>=2.1025: return false
	# No reaching through a thin wall, below a ledge, or around a crate.
	return g.clear(g.player.upper(1.11),item.pos+Vector3.UP*.46)


# Keep the bottle locked inside the right fingers. The left forearm rolls
# inward toward the injector. Both elbows are solved by the usual claw rig.
const LEFT=Vector3(-3.216,-2.149,-1.593)
const GRIP=Vector3(2.023,-1.283,-3.389)
const START=Vector3(1.59,-.76,-3.29)
const DOSE=Vector3(.17,-1.514,-1.871)
const STICK=.49

static func injector(hand):
	var bottle=Bank.instance(hand,Bank.get_model("F014").parts.r_body,Bank.finish(0,false,MINT,true))
	bottle.position=GRIP
	bottle.rotation=Vector3(.11,-.12,.098)
	bottle.scale=Vector3.ONE*12.92
	bottle.visible=false
	return bottle

static func inject(hand,side,phase):
	var roll=smoothstep(.056,.39,phase)*(1.-smoothstep(.794,1.,phase))
	var push=smoothstep(.305,.464,phase)*(1.-smoothstep(.77,.944,phase))
	var contact=smoothstep(.432,STICK,phase)*(1.-smoothstep(.769,.87,phase))
	var tremor=sin(phase*68.)*contact
	if side<0.:
		var end=Vector3(-1.42,-1.9,-1.761)+Vector3(-.06,-.062,.077)*contact
		var twist=Basis.from_euler(Vector3(-.126,-.396,.68)*roll)
		hand.transform=Transform3D(twist,(hand.transform*LEFT).lerp(end,roll)-twist*LEFT)
	else:
		var fetch=smoothstep(0.,.082,phase)
		var lift=smoothstep(.104,.258,phase)
		var drift=sin(phase*TAU*2.)
		var rest=hand.transform*GRIP
		var at=rest.lerp(START,lift)
		at=at.lerp(DOSE,push)+Vector3(-.49,-.311,.183)*contact
		at+=Vector3(.056*drift,.056*drift+.014*tremor,-.021*tremor)
		at.y-=4.96*(fetch-lift+smoothstep(.861,1.,phase))
		at.x+=.81*(fetch-lift+smoothstep(.807,1.,phase))
		var turn=Basis.from_euler(Vector3(.053-.19*push,-.18+.12*contact,.12+.824*push+.01*tremor))
		hand.transform=Transform3D(turn,at-turn*GRIP)
