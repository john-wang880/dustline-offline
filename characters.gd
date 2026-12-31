extends Node3D

# The rig uses joint-local vertices and identity binds. All clothing, flesh
# and equipment render on one shared surface with indexed, smooth normals.
enum Joint {
	HIPS, CHEST, HEAD, L_THIGH, L_SHIN, L_FOOT, R_THIGH, R_SHIN, R_FOOT,
	L_ARM, L_FOREARM, L_HAND, R_ARM, R_FOREARM, R_HAND, JAW, RIG, FLASH, DRUM, CUE
}
const Tactics=preload("res://hero_tactics.gd")
const GILT=0xe8ae46
const RED_STEEL=0x8f251e
const EDGE_GLOW=0xcaff6923
const BLUE_STEEL=0x23324c

# Packed colors store a material class above the emissive intensity and RGB.
const FLESH := 0x100000000
const FABRIC := 0x200000000
const GLASS := 0x300000000
const CHAR := FLESH | 0x432626
const SCAR := FLESH | 0x984d41
const TENDON := FLESH | 0xcda78c
const SINEW := FLESH | 0x873337
const HIDE := FLESH | 0x663734
const BURN := FLESH | 0x322627
const COAL := 0x190e10
const BONE := 0xecdbad
const CRACK := 0x50ea2709
const FIRE := 0xd5ff5107
const SPARK := 0xffffcb4a
const BLUE := 0x1e67b1
const STEEL := 0x656963
const RUST := 0x705239
const INK := 0x17181a
const DARK := 0x272a2b
const RIG := 0x393f40
const CLOTH := FABRIC | 0x555c60
const DRAB := FABRIC | 0x534a3f
const SIDES := [-1, 1]
const KNEE_LENGTH := .44

const BODY_SHADER := """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
uniform float hit = 0.0;
uniform float protection = 0.0;
uniform float anchor = 0.0;
uniform float rush = 0.0;
uniform float tint = 1.0;
uniform float variation = 0.0;

void fragment() {
	// Bind-space UVs keep large stains and small scratches anchored as arms swing.
	vec2 p = UV + vec2(0.63, -0.41)*UV2.x + variation;
	float large = texture(grime,p*.79).r;
	float fleck = texture(grime,vec2(p.y*2.9,-p.x*4.8)).r;
	float grain = texture(grime, p*15.9).r;
	float density = large*.59 + fleck*.31 + grain*.10;
	vec3 base = COLOR.rgb;
	float rough = .76;
	if (UV2.y > 2.5) {
		rough = .15;
		base *= .79 + .35*max(NORMAL.y,0.);
	} else if (UV2.y > 1.5) {
		// Faded irregular camouflage and embedded dust on canvas.
		float band = large*.69 + fleck*.31;
		base = mix(base*.68,base*.97,smoothstep(.437,.478,band));
		base = mix(base,vec3(.43,.43,.39),smoothstep(.588,.635,band)*.49);
		rough = .93;
	} else if (UV2.y > .5) {
		// Thin ridges of light scar tissue along the breaks in the dark skin.
		base = mix(base*vec3(1.,.68,.61),base*1.29,smoothstep(.34,.57,density));
		base = mix(base,vec3(.093,.069,.068),smoothstep(.46,.64,density)*.9);
		base += vec3(.134,.093,.074)*(1.-smoothstep(.0,.027,abs(density-.519)))*fleck;
		rough = .32 + grain*.45;
	} else {
		base = mix(base,vec3(.52,.44,.35),.18*smoothstep(.56,.73,density));
	}
	base *= .55 + .46*grain + .46*fleck;
	if (!OUTPUT_IS_SRGB) {
		base = pow(base, vec3(2.2));
	}
	ALBEDO = base * tint;
	EMISSION = base*COLOR.a*1.8 + vec3(.97,.58,.37)*hit*hit;
	if (protection > 0.) {
		// A cool rim follows the silhouette. The physics countdown keeps
		// the pulse and the immunity window in step across pauses.
		float rim = pow(1. - clamp(dot(normalize(NORMAL), VIEW),0.,1.), 2.0);
		float pulse = .84 + .16*cos(protection * 14.);
		EMISSION += vec3(.11,.56,1.) * pulse * (.09+rim*1.22) * smoothstep(0.,.12,protection);
	}
	if (anchor > 0. && protection <= 0.) {
		float rim = pow(1. - clamp(dot(normalize(NORMAL),VIEW),0.,1.),2.1);
		EMISSION += vec3(1.,.421,.067)*anchor*(rim+.084);
	}
	if (rush > 0. && protection <= 0.) {
		float ring = pow(1. - clamp(dot(normalize(NORMAL),VIEW),0.,1.),1.4);
		float wave = .66 + .31*cos(VERTEX.y*17. + rush*24.);
		EMISSION += vec3(.13,1.12,.81)*wave*(ring+.16)*smoothstep(.0,.09,rush);
	}
	ROUGHNESS = rough;
	SPECULAR = .27;
}
"""

static var _grime: ImageTexture
static var _sole := {}
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _indices := PackedInt32Array()
var _strike_pose: Array[Quaternion] = []
var _strike_origin := Vector3.ZERO
var _air := 0.0
var _last_time := 0.0
static var _surfaces := {}
static var _shader: Shader
var _skeleton: Skeleton3D
var _renderer: MeshInstance3D
var _order
var _carried:=Tactics.RIFLE
var _material: ShaderMaterial
var _infected: bool
var _leader: bool
var _phase: float
var _side: int
var _joint: int
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _bones := PackedInt32Array()
var _weights := PackedFloat32Array()


func setup(type: String, variant: int = 0) -> void:
	if is_instance_valid(_skeleton):
		_skeleton.queue_free()
	_infected = type == "mutant" or type == "alpha"
	_carried=Tactics.RIFLE
	_order=null
	_leader = type == "alpha" or type == "hero"
	_strike_pose.clear()
	_phase = variant * 2.41
	if _infected: gait=Gait.new(_phase)
	_air = 0.0
	_last_time = 0.0
	gather=0.
	vault=-1.
	landing=0.
	tucked=0.
	ground_speed=0.
	_extra_cycle=0.
	_side = 1 if variant % 2 == 0 else -1
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	if type == "alpha":
		_skeleton.scale = Vector3(1.19, 1.15, 1.19)
	elif type == "mutant":
		_skeleton.scale = Vector3(1, 1.025, 1)
	elif type == "hero":
		_skeleton.scale = Vector3(1.055, 1.03, 1.055)
	var shoulder := (.284 if _leader else .239) if _infected else .216
	_bone(Joint.HIPS, -1, Vector3.ZERO)
	_bone(Joint.CHEST, Joint.HIPS, Vector3.ZERO)
	_bone(Joint.HEAD, Joint.CHEST, Vector3(0,.666,-.075) if _infected else Vector3(.044,.613,-.086))
	for s in SIDES:
		var leg := Joint.L_THIGH if s < 0 else Joint.R_THIGH
		_bone(leg, Joint.HIPS, Vector3(s*.096,0,0))
		_bone(leg+1, leg, Vector3.DOWN * KNEE_LENGTH)
		_bone(leg+2, leg+1, Vector3.DOWN * KNEE_LENGTH)
	for s in SIDES:
		var arm := Joint.L_ARM if s < 0 else Joint.R_ARM
		_bone(arm, Joint.CHEST, Vector3(s*shoulder,.51,0))
		_bone(arm+1, arm, Vector3.DOWN * .373)
		_bone(arm+2, arm+1, Vector3.DOWN * .374)
	_bone(Joint.JAW, Joint.HEAD, Vector3(0,.099,-.03))
	_bone(Joint.RIG, Joint.CHEST, Vector3.ZERO)
	_bone(Joint.FLASH, Joint.RIG, Vector3(.105,.527,-.952))
	if type=="hero":
		_bone(Joint.DRUM, Joint.RIG, Vector3(.105,.442,-.402))
		_bone(Joint.CUE, Joint.RIG, Vector3(.105,.527,-.962))
	_skeleton.reset_bone_poses()
	var model := MeshInstance3D.new()
	_renderer=model
	_skeleton.add_child(model)
	model.skeleton = NodePath("..")
	model.skin = Skin.new()
	for i in _skeleton.get_bone_count():
		model.skin.add_bind(i, Transform3D.IDENTITY)
	if not _surfaces.has(type):
		_surfaces[type] = _make_mesh()
	model.mesh = _surfaces[type]
	model.custom_aabb = AABB(Vector3(-1.5,-.5,-1.65), Vector3(3,3.2,3.3))
	if not _shader:
		_shader = Shader.new()
		_shader.code = BODY_SHADER
		var noise := FastNoiseLite.new()
		noise.frequency = .081
		noise.seed = 966
		noise.fractal_octaves = 5
		var texture := noise.get_seamless_image(384,384)
		texture.generate_mipmaps()
		_grime = ImageTexture.create_from_image(texture)
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter("grime", _grime)
	_material.set_shader_parameter("variation", variant*.322)
	_material.set_shader_parameter("tint", 1.0 - (variant % 4) * .045)
	model.material_override = _material
	animate(0,0,0,0,0)

func carry(tactics):
	if _infected or not _leader: return
	_order=tactics
	if _carried==tactics.mode: return
	_carried=tactics.mode
	var key=["hero","hero_mortar","hero_sword"][_carried]
	if not _surfaces.has(key): _surfaces[key]=_make_mesh()
	_renderer.mesh=_surfaces[key]
	_renderer.custom_aabb=AABB(Vector3(-2.42,-.67,-2.64),Vector3(4.84,4.16,4.02))

func _bone(i: int, parent: int, offset: Vector3) -> void:
	_skeleton.add_bone(Joint.keys()[i])
	if parent >= 0:
		_skeleton.set_bone_parent(i, parent)
	_skeleton.set_bone_rest(i, Transform3D(Basis.IDENTITY, offset))


func _make_mesh() -> ArrayMesh:
	for s in SIDES:
		_leg(s)
	if _infected:
		_mutant()
	else:
		_soldier()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _vertices
	data[Mesh.ARRAY_TEX_UV] = _uv
	data[Mesh.ARRAY_TEX_UV2] = _uv2
	data[Mesh.ARRAY_INDEX] = _indices
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_BONES] = _bones
	data[Mesh.ARRAY_WEIGHTS] = _weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	_uv = PackedVector2Array()
	_uv2 = PackedVector2Array()
	_indices = PackedInt32Array()
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_bones = PackedInt32Array()
	_weights = PackedFloat32Array()
	return mesh


func _vertex(p: Vector3, normal: Vector3, tint: int) -> void:
	_vertices.append(p)
	_normals.append(normal)
	_colors.append(Color8((tint>>16)&255, (tint>>8)&255, tint&255, (tint>>24)&255))
	_uv.append(Vector2(p.x,p.y))
	_uv2.append(Vector2(p.z,float(tint>>32)))
	_bones.append(_joint)
	_weights.append(1.0)
	for j in 3:
		_bones.append(0)
		_weights.append(0.0)


func _tri(a: int,b: int,c: int) -> void:
	_indices.append(a)
	_indices.append(c)
	_indices.append(b)


func _quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,color: int) -> void:
	var idx := _vertices.size()
	var normal := (b-a).cross(c-a).normalized()
	for p in [a,b,c,d]:
		_vertex(p,normal,color)
	_tri(idx,idx+1,idx+2)
	_tri(idx,idx+2,idx+3)


func _box(center: Vector3, size: Vector3, color: int, rot := Vector3.ZERO) -> void:
	var axis := Basis.from_euler(rot)
	var x := axis.x * size.x*.5
	var y := axis.y * size.y*.5
	var z := axis.z * size.z*.5
	for s in SIDES:
		var side: Vector3 = center+x*s
		_quad(side-y-z*s,side+y-z*s,side+y+z*s,side-y+z*s,color)
		side = center+y*s
		_quad(side-x-z*s,side-x+z*s,side+x+z*s,side+x-z*s,color)
		side = center+z*s
		_quad(side-x-y*s,side+x-y*s,side+x+y*s,side-x+y*s,color)


# Each ring specifies height, half-width, half-depth and forward offset.
# Normals come from the longitudinal tangent and the local ellipse tangent.
func _profile(pos: Vector3, axis: Basis, rings: Array, color: int, sides: int = 10, caps := true) -> void:
	var start := _vertices.size()
	for j in rings.size():
		var r: Vector4 = rings[j]
		var tangent: Vector4 = rings[mini(j+1,rings.size()-1)] - rings[maxi(j-1,0)]
		for i in sides:
			var angle := i*TAU/sides
			var x := cos(angle)
			var z := sin(angle)
			var p := Vector3(x*r.y,r.x,z*r.z+r.w)
			var n := Vector3(x*tangent.y,tangent.x,z*tangent.z+tangent.w).cross(Vector3(-z*r.y,0,x*r.z))
			_vertex(pos+axis*p,(axis*n).normalized(),color)
			if j>0:
				var prev := start+(j-1)*sides
				var a := prev+i
				var b := prev+(i+1)%sides
				_tri(a,a+sides,b+sides)
				_tri(a,b+sides,b)
	if not caps:
		return
	for i in [0,rings.size()-1]:
		var idx := _vertices.size()
		var up: Vector3 = axis.y if i else -axis.y
		for j in sides:
			_vertex(_vertices[start+i*sides+j],up,color)
		for j in range(1,sides-1):
			if i:
				_tri(idx,idx+j+1,idx+j)
			else:
				_tri(idx,idx+j,idx+j+1)


func _tube(a: Vector3,b: Vector3,r0: float,r1: float,color: int,depth := 1.0,n := 7) -> void:
	var dir := b-a
	_profile(a,Basis(Quaternion(Vector3.UP,dir.normalized())),[
		Vector4(0,r0,r0*depth,0),Vector4(dir.length(),r1,r1*depth,0)],color,n)


func _mass(pos: Vector3,r: Vector3,color: int,rot := Vector3.ZERO,n := 9) -> void:
	var rings := []
	var segments := maxi(4,roundi(n*.57))
	for i in segments+1:
		var t := (i/float(segments)-.5)*3.10
		rings.append(Vector4(sin(t)*r.y,cos(t)*r.x,cos(t)*r.z,0))
	_profile(pos,Basis.from_euler(rot),rings,color,n,false)


func _fiber(a: Vector3,b: Vector3,width: float,depth: float,color: int,n := 8) -> void:
	var d := b-a
	var basis := Basis(Quaternion(Vector3.UP,d.normalized()))
	var mid := d.length()*.5
	_profile((a+b)*.5,basis,[
		Vector4(-mid,width*.17,depth*.17,0),
		Vector4(-mid*.53,width*.78,depth*.78,0),
		Vector4(mid*.13,width,depth,0),
		Vector4(mid*.68,width*.74,depth*.74,0),
		Vector4(mid,width*.19,depth*.19,0)],color,n,false)


func _spike(a: Vector3,b: Vector3,r: float,color: int) -> void:
	_tube(a,b,r,.0008,color,.72,5)


func _belt() -> void:
	_joint = Joint.HIPS
	_mass(Vector3(0,.031,.016),Vector3(.188,.146,.146),DRAB if _infected else CLOTH,Vector3.ZERO,12)
	_tube(Vector3(0,.044,0),Vector3(0,.101,0),.192,.179,DARK,.796,16)
	_box(Vector3(0,.072,-.151),Vector3(.075,.049,.019),RUST if _infected else STEEL)
	_box(Vector3(0,.074,-.162),Vector3(.049,.030,.012),INK)
	for s in SIDES:
		_box(Vector3(s*.117,.08,.118),Vector3(.094,.094,.063),RIG,Vector3(0,s*.57,.03))
		_box(Vector3(s*.11,.079,-.121),Vector3(.049,.088,.034),RIG,Vector3(0,s*.57,.06))
		_box(Vector3(s*.112,.075,-.136),Vector3(.024,.066,.031),INK,Vector3(0,s*.57,.02))
		_box(Vector3(s*.181,.046,.022),Vector3(.049,.122,.085),INK)
		_box(Vector3(s*.191,.068,.024),Vector3(.047,.041,.089),RIG)


func _leg(s: int) -> void:
	var thigh := Joint.L_THIGH if s<0 else Joint.R_THIGH
	var exposed := _infected and s < 0
	var cloth := DRAB if _infected else CLOTH
	_joint = thigh
	_profile(Vector3.ZERO,Basis.IDENTITY,[
		Vector4(-.436,.069,.068,0),Vector4(-.337,.078,.081,.002),
		Vector4(-.253,.089,.102,-.013),Vector4(-.134,.099,.104,-.009),
		Vector4(-.037,.099,.105,.011),Vector4(.072,.08,.091,.031)
	],HIDE if exposed else cloth,10)
	if exposed:
		_fiber(Vector3(.06*s,-.29,-.023),Vector3(.009,-.114,-.092),.043,.039,SINEW)
		_fiber(Vector3(.022,-.386,-.051),Vector3(.021,-.119,-.073),.045,.045,SCAR)
		_tube(Vector3(0,-.172,-.007),Vector3(0,.029,.004),.111,.103,cloth,1.09,11)
		for i in 11:
			var a := i*TAU/11
			var cut := Vector3(.093*cos(a),-.158,.091*sin(a))
			_spike(cut,cut+Vector3(cos(a)*.023,-.041-.075*absf(cos(a*7)),.029*sin(a)),.033,cloth)
	else:
		_tube(Vector3(0,-.275,-.006),Vector3(0,-.239,-.006),.097,.099,INK,1.14,10)
		_box(Vector3(s*.091,-.171,.01),Vector3(.058,.156,.139),cloth,Vector3(0,0,.037*s))
		_box(Vector3(s*.105,-.123,.01),Vector3(.056,.062,.136),RIG)
		_box(Vector3(s*.134,-.148,.01),Vector3(.009,.084,.058),DARK)
		for i in 3:
			_mass(Vector3(0,-.349+i*.027,-.012),Vector3(.087,.029,.088),cloth,Vector3(.129*(-1 if i==1 else 1),0,-.11*s))

	_joint = thigh+1
	_mass(Vector3.ZERO,Vector3(.077,.087,.077),HIDE if exposed else DARK)
	_tube(Vector3(0,-.036,0),Vector3(0,-.435,0),.068,.046,CHAR if exposed else cloth,1.06,10)
	_mass(Vector3(0,-.151,.022),Vector3(.076,.162,.078),HIDE if exposed else cloth)
	if exposed:
		_mass(Vector3(0,-.016,-.062),Vector3(.054,.067,.036),SCAR)
		_fiber(Vector3(0,-.049,-.061),Vector3(0,-.427,-.039),.022,.023,TENDON)
		_fiber(Vector3(.039*s,-.081,-.025),Vector3(.021*s,-.408,-.033),.039,.036,SINEW)
		_tube(Vector3(0,-.232,.019),Vector3(0,-.277,.012),.076,.067,DRAB,1.09,10)
	else:
		_mass(Vector3(0,-.018,-.063),Vector3(.076,.113,.043),INK)
		_mass(Vector3(0,-.017,-.081),Vector3(.069,.093,.039),RIG)
		for i in 3:
			_box(Vector3(0,-.044+i*.026,-.119),Vector3(.061,.007,.009),DARK)
		_tube(Vector3(0,-.267,0),Vector3(0,-.44,0),.071,.069,INK,1.09,9)
		_tube(Vector3(0,-.249,.003),Vector3(0,-.286,.003),.078,.078,DARK,1.14,9)
		for i in 4:
			_box(Vector3(0,-.306-i*.027,-.071),Vector3(.084,.008,.014),RIG,Vector3(0,0,.149*(-1 if i%2 else 1)))
	_joint = thigh+2
	var foot_start := _vertices.size()
	if exposed:
		_mass(Vector3(0,-.024,-.038),Vector3(.067,.082,.132),HIDE,Vector3(-.27,0,0))
		for f in 4:
			var toe := Vector3(.034*(f-1.5),-.062,-.139)
			_fiber(toe+Vector3(0,.033,.057),toe+Vector3(0,0,-.063),.021,.033,SCAR,6)
			_spike(toe+Vector3(0,.009,-.029),toe+Vector3(-.012,-.028,-.117+f*.01),.016,BONE)
	else:
		_mass(Vector3(0,-.021,-.048),Vector3(.073,.082,.148),DARK,Vector3(-.22,0,0))
		_mass(Vector3(0,-.045,-.137),Vector3(.078,.05,.083),INK)
		_tube(Vector3(0,-.09,-.059),Vector3(0,-.061,-.065),.078,.076,INK,2.055,12)
		for i in 7:
			_box(Vector3(0,-.089,-.176+.039*i),Vector3(.133-.006*absf(i-3),.016,.021),DARK)
	if _infected and not _sole.has(_joint):
		_sole[_joint] = _vertices.slice(foot_start)


func _mutant() -> void:
	_belt()
	_joint = Joint.CHEST
	var bulk := 1.22 if _leader else 1.0
	_profile(Vector3.ZERO,Basis.IDENTITY,[
		Vector4(.018,.157,.114,.0),Vector4(.119,.137,.101,.016),
		Vector4(.208,.128*bulk,.103,.02),Vector4(.304,.175*bulk,.13,.014),
		Vector4(.424,.214*bulk,.157,.017),Vector4(.506,.21*bulk,.145,.016),
		Vector4(.569,.194*bulk,.127,.029),Vector4(.621,.105*bulk,.096,.043)
	],CHAR,16)
	_fiber(Vector3(0,.509,.049),Vector3(0,.772,-.11),.099*bulk,.108,HIDE,12)
	for s in SIDES:
		# Trapezius, shoulder blade, obliques and rib muscles.
		_fiber(Vector3(s*.275*bulk,.497,.013),Vector3(s*.03,.666,.019),.076*bulk,.115,HIDE)
		_fiber(Vector3(s*.046,.286,.101),Vector3(s*.153*bulk,.566,.086),.096*bulk,.057,HIDE,10)
		_fiber(Vector3(s*.121,.112,-.031),Vector3(s*.194*bulk,.435,-.034),.052,.063,CHAR)
		for row in 4:
			var outside := Vector3(s*(.144+row*.018)*bulk,.281+row*.046,-.045)
			var inside := Vector3(s*(.055+row*.014),.222+row*.043,-.109-row*.006)
			_fiber(outside,inside,.027,.018,HIDE if row%2==0 else SCAR)
		for i in 3:
			_mass(Vector3(s*(.047+.007*i),.158+i*.071,-.085-i*.01),Vector3(.044+.006*i,.043,.031),HIDE,Vector3(-.07,.09*s,.18*s),8)
		_mass(Vector3(s*.123*bulk,.465,-.105),Vector3(.108*bulk,.095*bulk,.059*bulk),SINEW if s<0 else HIDE,Vector3(-.19,.16*s,.19*s),12)
		_fiber(Vector3(s*.029,.515,-.136),Vector3(s*.24*bulk,.546,-.039),.021,.021,SCAR)
		_fiber(Vector3(s*.036,.517,-.123),Vector3(s*.069,.741,-.096),.024,.024,SINEW)
		# Open sternum, branching heat fissures and charred edges.
		for row in 3:
			var p0 := Vector3(s*.017,.397+.049*row,-.158)
			var p1 := Vector3(s*(.062+.015*row),p0.y+(.026 if row==2 else -.025)+.014*s,-.166-(bulk-1)*.08)
			var p2 := Vector3(s*(.126+.019*row+.019*s)*bulk,p0.y+.018-.021*s,-.149-(bulk-1)*.053)
			_tube(p0,p1,.011,.005,CRACK,.72,5)
			_tube(p1,p2,.005,.001,CRACK,.72,5)
			_fiber(p0+Vector3(0,-.011,0),p1+Vector3(.023*s,-.012,.001),.012,.009,BURN,6)
		_mutant_arm(s)
		_joint = Joint.CHEST
	# The torso is scarred down the spine, retaining an old containment harness.
	for i in 8:
		var at := Vector3(0,.201+.058*i,.118+.049*sin(i*.44))
		_mass(at,Vector3(.041,.042,.031),BURN,Vector3.ZERO,7)
		_spike(at,at+Vector3(0,.063,.067 if _leader else .042),.026,SCAR)
		_spike(at+Vector3(0,0,.027),at+Vector3(.018,.056,.024),.01,CRACK)
	_box(Vector3(-.164*bulk,.486,.134),Vector3(.059,.26,.043),DRAB,Vector3(-.23,.24,.32))
	_box(Vector3(-.201*bulk,.566,.018),Vector3(.069,.046,.267),DARK,Vector3(.018,0,.34))
	_box(Vector3(-.179*bulk,.504,-.127),Vector3(.072,.163,.046),DRAB,Vector3(-.38,-.37,.279))
	_box(Vector3(-.163*bulk,.455,-.169),Vector3(.074,.041,.022),RUST,Vector3(-.21,-.27,.318))
	for i in 4:
		var begin := Vector3((-.188+.018*i)*bulk,.437,-.167)
		_spike(begin,begin+Vector3(.012+i*.009,-.071-.026*(i%3),-.032),.015,DRAB)
	_mass(Vector3(0,.41,-.144),Vector3(.067,.125,.044),0x420f0f,Vector3.ZERO,8)
	_mass(Vector3(0,.426,-.158),Vector3(.049,.096,.042),CRACK,Vector3.ZERO,7)
	_spike(Vector3(0,.464,-.199),Vector3(-.007,.343,-.171),.027,FIRE)
	_spike(Vector3(-.008,.456,-.201),Vector3(.018,.504,-.179),.024,FIRE)
	_spike(Vector3(-.007,.44,-.213),Vector3(.005,.381,-.199),.012,SPARK)
	_mutant_head()


func _mutant_head() -> void:
	_joint = Joint.HEAD
	# Cranium rolls into a tall brow and a sunken upper jaw.
	_profile(Vector3.ZERO,Basis.IDENTITY,[
		Vector4(.052,.042,.055,-.058),Vector4(.081,.069,.082,-.049),
		Vector4(.115,.085,.091,-.027),Vector4(.139,.093,.101,-.019),
		Vector4(.172,.093,.119,-.022),Vector4(.219,.087,.107,-.015),
		Vector4(.25,.068,.079,-.008),Vector4(.269,.033,.047,-.001),
		Vector4(.273,.003,.005,-.001)
	],HIDE,14)
	_mass(Vector3(0,.07,-.092),Vector3(.061,.062,.053),COAL,Vector3.ZERO,10)
	_mass(Vector3(0,.125,-.132),Vector3(.017,.042,.026),BURN,Vector3.ZERO,8)
	_fiber(Vector3(.005,.168,-.134),Vector3(-.016,.268,.015),.012,.012,SCAR)
	for s in SIDES:
		_mass(Vector3(.035*s,.138,-.121),Vector3(.039,.022,.023),COAL,Vector3(0,.339*s,.173*s))
		_mass(Vector3(.034*s,.14,-.131),Vector3(.024,.009,.014),FIRE,Vector3(0,.339*s,.211*s))
		_mass(Vector3(.033*s,.141,-.144),Vector3(.009,.008,.007),SPARK,Vector3.ZERO,7)
		_fiber(Vector3(.002*s,.153,-.152),Vector3(.079*s,.19,-.094),.026,.021,SCAR)
		_fiber(Vector3(.045*s,.104,-.094),Vector3(.087*s,.147,-.06),.031,.024,HIDE)
		_fiber(Vector3(.063*s,.044,-.077),Vector3(.074*s,.128,-.06),.016,.029,SINEW)
		_fiber(Vector3(.065*s,.136,.016),Vector3(.107*s,.175,.059),.017,.019,CHAR,7)
		_fiber(Vector3(.008*s,.097,-.142),Vector3(.054*s,.093,-.118),.014,.011,SCAR)
		_fiber(Vector3(.059*s,.101,-.103),Vector3(.085*s,.064,-.008),.009,.012,CRACK,6)
		for f in 5:
			var pos := Vector3((.006+.011*f)*s,.092-.001*f,-.146+.0016*f*f)
			_spike(pos,pos+Vector3(-s*.002,-.013-.009*(f%3),-.004),.0068,0xd3b18b)
		if _leader:
			_fiber(Vector3(.052*s,.189,-.095),Vector3(.082*s,.218,.054),.024,.042,BURN)
			_spike(Vector3(.065*s,.215,.003),Vector3(.08*s,.268,.134),.038,CHAR)

	_joint = Joint.JAW
	_mass(Vector3(0,-.074,-.079),Vector3(.058,.036,.049),CHAR)
	_mass(Vector3(0,-.082,-.095),Vector3(.044,.026,.037),SCAR)
	for s in SIDES:
		_fiber(Vector3(s*.068,-.004,-.025),Vector3(s*.035,-.082,-.101),.019,.025,HIDE)
		for f in 4:
			var pos := Vector3(s*(.006+.012*f),-.057,-.124+.0014*f*f)
			_spike(pos,pos+Vector3(-s*.003,.015+.004*f,-.006),.0063,0xdcc799)


func _mutant_arm(s: int) -> void:
	var shoulder := Joint.L_ARM if s < 0 else Joint.R_ARM
	var bulk := 1.31 if _leader else 1.
	_joint = shoulder
	_tube(Vector3.ZERO,Vector3(0,-.376,0),.081*bulk,.047*bulk,CHAR)
	_mass(Vector3(0,.005,0),Vector3(.102,.111,.114)*bulk,HIDE,Vector3.ZERO,11)
	_fiber(Vector3(.032*s,-.043,-.028),Vector3(.019*s,-.338,-.028),.056*bulk,.063*bulk,SINEW)
	_fiber(Vector3(.028*s,-.041,.027),Vector3(-.016*s,-.37,.042),.059*bulk,.061*bulk,HIDE)
	_fiber(Vector3(.082*s*bulk,.017,-.031),Vector3(.052*s*bulk,-.216,-.043),.027*bulk,.029*bulk,SCAR)
	_fiber(Vector3(.073*s,-.184,-.067),Vector3(.037*s,-.389,-.039),.006,.007,TENDON,6)
	if s>0:
		_tube(Vector3(.003,-.096,.001),Vector3(.003,-.173,0),.098*bulk,.085*bulk,DRAB,1.07,10)
		_tube(Vector3(.003,-.138,0),Vector3(.003,-.149,0),.095*bulk,.096*bulk,INK,1.08,10)
		_box(Vector3(.097*bulk,-.143,-.035),Vector3(.022,.046,.063),RUST)
	if _leader:
		_mass(Vector3(.013*s,.083,.013),Vector3(.125,.089,.146),BURN)
		for i in 3:
			var root := Vector3(.066*s,.067,.067-i*.052)
			_fiber(root,root+Vector3(.119*s,.056,.061),.045-.004*i,.034,CHAR)
			_spike(root+Vector3(0,.064,.011),root+Vector3(.094*s,.082,.059),.011,CRACK)
	_joint = shoulder+1
	_mass(Vector3.ZERO,Vector3(.067,.075,.071)*bulk,HIDE)
	_tube(Vector3(0,-.027,0),Vector3(0,-.382,0),.079*bulk,.038*bulk,CHAR)
	_fiber(Vector3(.013*s,-.034,.013),Vector3(.018*s,-.303,.028),.075*bulk,.067*bulk,SINEW)
	_fiber(Vector3(.044*s,-.019,-.032),Vector3(.015*s,-.363,-.023),.059*bulk,.047*bulk,HIDE)
	_fiber(Vector3(-.036*s,-.089,-.036),Vector3(-.017*s,-.375,-.029),.018,.024,SCAR)
	for i in 3:
		_fiber(Vector3(s*(.048-.019*i),-.085,-.064)*Vector3(bulk,1,bulk),Vector3(s*(.027-.016*i),-.407,-.032),.004,.006,TENDON,6)
	_spike(Vector3(s*.055*bulk,-.126,.029),Vector3(s*.116*bulk,.048,.105),.029*bulk,BURN)
	_tube(Vector3(0,-.294,0),Vector3(0,-.317,0),.061*bulk,.058*bulk,DARK,1.03,9)

	_joint = shoulder+2
	_mass(Vector3(0,-.065,.003),Vector3(.072,.098,.04)*bulk,HIDE)
	for i in 4:
		var spread := (i-1.5)*s
		var p0 := Vector3(.031*spread,-.098,-.008)
		var p1 := Vector3(.054*spread,-.183+.009*absf(spread),-.039)
		var p2 := Vector3(.068*spread,-.249+.016*absf(spread),-.024)
		var tip := Vector3(.053*spread,-.381+.031*absf(spread),.082)
		_fiber(Vector3(.008*spread,.004,-.03),p0+Vector3(0,-.036,-.021),.009,.011,TENDON,6)
		_tube(p0,p1,.022*bulk,.016*bulk,SINEW,1,6)
		_mass(p1,Vector3.ONE*.018*bulk,SCAR,Vector3.ZERO,6)
		_tube(p1,p2,.017*bulk,.012*bulk,CHAR,1,6)
		_tube(p2,p2.lerp(tip,.42)+Vector3(0,-.019,-.024),.018*bulk,.011*bulk,0x5e4432,.92,6)
		_spike(p2.lerp(tip,.42)+Vector3(0,-.019,-.024),tip,.011*bulk,0xc0a27e)
	_tube(Vector3(-s*.031,-.037,0),Vector3(-s*.111,-.121,.031),.032,.019,SINEW)
	_spike(Vector3(-s*.111,-.121,.031),Vector3(-s*.081,-.222,.103),.019,BONE)


func _soldier() -> void:
	_belt()
	var plate := 0x8e856b if _leader else 0x43484a
	var trim := 0xb9a77b if _leader else 0x676c6c
	_joint = Joint.CHEST
	_profile(Vector3.ZERO,Basis.IDENTITY,[
		Vector4(.025,.142,.093,0),Vector4(.14,.161,.124,.01),
		Vector4(.382,.206,.139,.009),Vector4(.495,.218,.132,.011),
		Vector4(.552,.185,.115,.013),Vector4(.597,.074,.073,.017)
	],CLOTH,12)
	_tube(Vector3(0,.517,0),Vector3(.046,.716,-.047),.105,.069,INK,.91,9)
	# Wrapped cloth collar and shoulder loops supporting front and rear plates.
	for i in 3:
		_tube(Vector3(.014,.527+.028*i,-.018),Vector3(.017,.575+.029*i,-.025+.003*i),.133-.014*i,.133-.013*i,plate if _leader else DARK,.94,12)
	_box(Vector3(0,.368,-.109),Vector3(.309,.331,.105),DARK)
	_box(Vector3(0,.363,-.149),Vector3(.291,.296,.057),plate)
	_box(Vector3(0,.442,-.182),Vector3(.153,.048,.011),INK)
	_box(Vector3(0,.446,-.19),Vector3(.093,.016,.008),BLUE)
	_box(Vector3(-.129,.422,-.171),Vector3(.057,.085,.042),INK,Vector3(.04,0,.19))
	for j in 4:
		_box(Vector3(-.129,.405+j*.012,-.197),Vector3(.039,.005,.009),STEEL)
	# Hydration pack, radio and webbing.
	_box(Vector3(0,.353,.137),Vector3(.31,.362,.108),DARK)
	_box(Vector3(.009,.357,.178),Vector3(.26,.322,.091),plate)
	_box(Vector3(.008,.42,.226),Vector3(.169,.068,.016),INK)
	_box(Vector3(.008,.423,.237),Vector3(.137,.03,.009),BLUE)
	for j in 3:
		_box(Vector3(.019,.245+j*.048,.225),Vector3(.238,.026,.021),RIG)
		for i in 5:
			_box(Vector3(-.074+i*.046,.244+j*.048,.239),Vector3(.012,.031,.009),DARK)
	_box(Vector3(-.146,.375,.187),Vector3(.061,.181,.092),INK)
	_tube(Vector3(-.142,.433,.193),Vector3(-.171,.719,.208),.009,.005,INK,1,6)
	_tube(Vector3(-.164,.645,.205),Vector3(-.167,.664,.206),.009,.009,STEEL,1,6)
	for s in SIDES:
		_box(Vector3(s*.168,.446,-.113),Vector3(.064,.262,.057),plate,Vector3(-.262,0,s*.111))
		_box(Vector3(s*.168,.555,.014),Vector3(.069,.042,.258),plate)
		_box(Vector3(s*.163,.487,-.123),Vector3(.077,.048,.042),INK,Vector3(-.262,0,s*.111))
		_box(Vector3(s*.167,.485,-.146),Vector3(.05,.033,.013),trim,Vector3(-.27,0,s*.111))
		_box(Vector3(s*.153,.439,.137),Vector3(.051,.251,.041),plate,Vector3(.27,0,s*.136))
		_box(Vector3(s*.163,.315,.003),Vector3(.078,.176,.239),DARK)
		for i in 3:
			_box(Vector3(s*.206,.27+i*.047,.001),Vector3(.018,.028,.203),plate)
	for i in [-1,0,1]:
		var x: float = i*.095
		_box(Vector3(x,.304,-.203),Vector3(.075,.154,.043),INK)
		_box(Vector3(x,.239,-.202),Vector3(.09,.139,.065),RIG)
		_box(Vector3(x,.275,-.207),Vector3(.089,.067,.074),plate)
		_box(Vector3(x,.249,-.248),Vector3(.026,.077,.014),DARK)
		_box(Vector3(x,.215,-.252),Vector3(.017,.028,.008),STEEL)
	_soldier_head(plate,trim)
	if _carried==Tactics.SWORD:
		_greatsword(plate)
	else:
		_soldier_arms(plate)
		if _carried==Tactics.MORTAR: _launcher()
		else: _rifle()


func _soldier_head(plate: int, trim: int) -> void:
	_joint = Joint.HEAD
	_profile(Vector3.ZERO,Basis.IDENTITY,[
		Vector4(.006,.043,.065,-.047),Vector4(.043,.069,.09,-.026),
		Vector4(.078,.081,.104,-.018),Vector4(.146,.092,.111,-.015),
		Vector4(.214,.089,.104,.0),Vector4(.242,.059,.084,.01)
	],INK,12)
	_mass(Vector3(0,.08,-.096),Vector3(.067,.052,.048),DARK)
	_fiber(Vector3(0,.126,-.115),Vector3(0,.039,-.121),.037,.024,INK)
	for i in 4:
		_box(Vector3(0,.054+.011*i,-.141),Vector3(.045-.004*i,.004,.009),RIG)
	# The rim, fabric cover and night vision bracket are separate overlapping layers.
	_profile(Vector3.ZERO,Basis.IDENTITY,[
		Vector4(.148,.113,.133,.017),Vector4(.185,.12,.152,.008),
		Vector4(.222,.114,.142,.01),Vector4(.259,.098,.122,.017),
		Vector4(.282,.074,.092,.018),Vector4(.296,.036,.063,.011),Vector4(.3,.014,.018,.013)
	],plate if _leader else CLOTH,16)
	_tube(Vector3(0,.163,.008),Vector3(0,.182,.008),.119,.124,DARK,1.27,16)
	_box(Vector3(0,.198,-.144),Vector3(.054,.059,.029),INK,Vector3(-.15,0,0))
	_box(Vector3(0,.207,-.162),Vector3(.034,.034,.012),STEEL,Vector3(-.15,0,0))
	for s in SIDES:
		_mass(Vector3(s*.049,.14,-.109),Vector3(.064,.035,.041),INK,Vector3(0,.34*s,0))
		_mass(Vector3(s*.043,.142,-.124),Vector3(.055,.027,.031),
			GLASS | (0x37ba7f34 if _leader else 0x1f456477),Vector3(0,.385*s,-.074*s),10)
		_fiber(Vector3(s*.011,.153,-.158),Vector3(s*.081,.155,-.131),.003,.004,0x408aa5af,5)
		_box(Vector3(s*.093,.14,-.048),Vector3(.036,.045,.118),DARK)
		_mass(Vector3(s*.106,.115,.003),Vector3(.037,.061,.047),INK,Vector3(.123,0,0))
		_mass(Vector3(s*.123,.117,.006),Vector3(.022,.052,.042),plate)
		_box(Vector3(s*.112,.195,.022),Vector3(.026,.032,.141),INK,Vector3(.128,0,0))
		for i in 4:
			_box(Vector3(s*.124,.193,-.027+.033*i),Vector3(.012,.018,.014),plate)
		_box(Vector3(s*.073,.253,-.051),Vector3(.038,.026,.083),DARK,Vector3(.489,-.222*s,-.353*s))
		_box(Vector3(s*.073,.264,-.054),Vector3(.021,.015,.041),BLUE,Vector3(.489,-.222*s,-.353*s))
		_tube(Vector3(s*.104,.114,-.019),Vector3(s*.067,.005,-.039),.012,.011,plate,1,6)
		_tube(Vector3(s*.058,.051,-.102),Vector3(s*.071,.048,-.135),.022,.022,plate,1,8)
		if _leader:
			var p := Vector3(.036*s,.199,-.167)
			_tube(p,p+Vector3(0,.103,.032),.025,.023,DARK,1,10)
			_tube(p+Vector3(0,.042,.012),p+Vector3(0,.083,.024),.029,.027,trim,1,10)
			_tube(p+Vector3(0,.092,.029),p+Vector3(0,.117,.036),.027,.028,INK,1,10)
	_tube(Vector3(-.134,.091,-.012),Vector3(-.083,.064,-.137),.004,.005,INK,1,5)
	_tube(Vector3(-.083,.064,-.137),Vector3(-.037,.061,-.159),.005,.005,INK,1,5)
	_mass(Vector3(-.042,.063,-.158),Vector3(.019,.011,.012),INK,Vector3.ZERO,6)


func _soldier_arms(plate: int) -> void:
	_joint = Joint.RIG
	for s in SIDES:
		var shoulder := Vector3(s*.217,.491,0)
		var elbow := Vector3(.322,.223,.011) if s>0 else Vector3(-.241,.274,-.258)
		var grip := Vector3(.106,.456,-.273) if s>0 else Vector3(.075,.482,-.578)
		_tube(shoulder,elbow,.081,.068,CLOTH)
		_mass(shoulder,Vector3(.094,.094,.109),CLOTH,Vector3.ZERO,10)
		_fiber(shoulder.lerp(elbow,.034),elbow, .091,.091,CLOTH)
		_mass(shoulder.lerp(elbow,.163)+Vector3(s*.043,0,0),Vector3(.055,.088,.081),plate)
		var patch := shoulder.lerp(elbow,.19)+Vector3(s*.088,0,0)
		_box(patch,Vector3(.016,.089,.092),INK,Vector3(0,0,s*.255))
		_box(patch+Vector3(.009*s,.009,0),Vector3(.008,.052,.068),BLUE,Vector3(0,0,s*.255))
		for i in 3:
			_box(patch+Vector3(.014*s,.025-.015*i,0),Vector3(.007,.006,.049),0xa6b0ab)
		for i in 3:
			var t := .47+.133*i
			_tube(shoulder.lerp(elbow,t),shoulder.lerp(elbow,t+.109),.093-.007*i,.091-.007*i,BLUE if i==0 else CLOTH,1,9)
		_mass(elbow,Vector3(.076,.077,.078),DARK)
		_tube(elbow,grip,.069,.042,CLOTH)
		_tube(elbow.lerp(grip,.11),elbow.lerp(grip,.26),.077,.073,CLOTH)
		_tube(elbow.lerp(grip,.28),elbow.lerp(grip,.58),.076,.064,plate if _leader else RIG)
		_tube(elbow.lerp(grip,.61),elbow.lerp(grip,.696),.061,.063,INK)
		_mass(grip,Vector3(.051,.051,.067),DARK)
		for i in 4:
			var p := grip+Vector3(s*.022,.025-i*.016,-.026) if s>0 else grip+Vector3(-.017,-.009,.023-i*.02)
			var end := p+Vector3(-s*.042,-.014,-.021) if s>0 else p+Vector3(.083,-.018,0)
			_tube(p,end,.013,.012,INK,1,6)
			_mass(p,Vector3(.012,.011,.011),RIG,Vector3.ZERO,6)


func _rifle() -> void:
	_joint = Joint.RIG
	_box(Vector3(.105,.514,-.159),Vector3(.052,.064,.199),DARK)
	_box(Vector3(.105,.5,-.116),Vector3(.069,.111,.092),INK,Vector3(-.124,0,0))
	_box(Vector3(.105,.516,-.411),Vector3(.059,.084,.332),INK)
	_box(Vector3(.105,.538,-.378),Vector3(.067,.049,.202),RIG)
	_box(Vector3(.105,.536,-.631),Vector3(.059,.065,.243),DARK)
	_box(Vector3(.105,.413,-.408),Vector3(.045,.157,.086),RIG,Vector3(.189,0,0))
	_box(Vector3(.105,.348,-.426),Vector3(.05,.021,.093),INK,Vector3(.237,0,0))
	for i in 3:
		_box(Vector3(.105,.414,-.389-.023*i),Vector3(.051,.117,.01),DARK,Vector3(.189,0,0))
	_box(Vector3(.105,.568,-.391),Vector3(.063,.015,.221),INK)
	for i in 11:
		_box(Vector3(.105,.551,-.493-i*.023),Vector3(.069,.014,.013),INK)
	_box(Vector3(.105,.584,-.344),Vector3(.058,.033,.093),RIG)
	_tube(Vector3(.105,.612,-.286),Vector3(.105,.612,-.397),.035,.036,INK,1,12)
	_tube(Vector3(.105,.612,-.398),Vector3(.105,.612,-.401),.028,.028,GLASS|0x30475b55,1,12)
	_tube(Vector3(.105,.527,-.744),Vector3(.105,.527,-.934),.016,.016,INK,1,9)
	_tube(Vector3(.105,.527,-.872),Vector3(.105,.527,-.95),.021,.021,RIG,1,9)
	for i in 3:
		_tube(Vector3(.105,.527,-.879-i*.022),Vector3(.105,.527,-.892-i*.022),.022,.022,INK,1,9)
	_joint = Joint.FLASH
	_spike(Vector3.ZERO,Vector3(0,0,-.267),.051,SPARK)
	for i in 5:
		_spike(Vector3.ZERO,Vector3(.102*cos(i*TAU/5),.096*sin(i*TAU/5),-.111),.031,FIRE)


func _launcher() -> void:
	# The stock and foregrip line up with both existing rifle handholds.
	_joint=Joint.RIG
	_box(Vector3(.105,.504,-.16),Vector3(.07,.081,.212),BLUE_STEEL)
	_box(Vector3(.105,.493,-.086),Vector3(.081,.128,.048),INK)
	_box(Vector3(.105,.456,-.267),Vector3(.04,.145,.052),DARK,Vector3(-.16,0,0))
	_box(Vector3(.105,.55,-.4),Vector3(.118,.075,.381),BLUE_STEEL)
	_box(Vector3(.105,.596,-.42),Vector3(.078,.028,.283),GILT)
	_box(Vector3(.105,.622,-.313),Vector3(.065,.055,.067),DARK)
	_box(Vector3(.105,.627,-.349),Vector3(.05,.033,.006),GLASS|0x3185d5c2)
	_box(Vector3(.105,.489,-.586),Vector3(.081,.092,.119),BLUE_STEEL)
	for s in SIDES:
		_box(Vector3(.105+.062*s,.555,-.391),Vector3(.012,.039,.352),RED_STEEL)
		for j in 4:
			_box(Vector3(.105+.069*s,.551,-.345-j*.034),Vector3(.008,.015,.016),GILT)
	for band in [[.55,.938,.053,INK],[.62,.85,.064,BLUE_STEEL],[.627,.658,.072,GILT],[.824,.846,.071,GILT],[.88,.956,.066,DARK],[.926,.943,.068,GILT],[.954,.96,.046,INK]]:
		_tube(Vector3(.105,.527,-band[0]),Vector3(.105,.527,-band[1]),band[2],band[2],band[3],1.,14)
	_joint=Joint.DRUM
	_tube(Vector3(0,0,.114),Vector3(0,0,-.114),.086,.086,DARK,1,12)
	for i in 6:
		var loc=Vector3.UP.rotated(Vector3.BACK,i*PI/3.)*.086
		_tube(loc+Vector3.BACK*.101,loc+Vector3.FORWARD*.101,.044,.044,BLUE_STEEL,1,10)
		for side in SIDES:
			_tube(loc+Vector3.BACK*.089*side,loc+Vector3.BACK*.106*side,.046,.046,GILT,1,10)
			_tube(loc+Vector3.BACK*.106*side,loc+Vector3.BACK*.108*side,.032,.032,INK,1,10)
	_joint=Joint.CUE
	_mass(Vector3.ZERO,Vector3(.052,.052,.054),SPARK,Vector3.ZERO,10)
	_joint=Joint.FLASH
	_spike(Vector3.ZERO,Vector3(0,0,-.37),.09,SPARK)
	for j in 7:
		_spike(Vector3.ZERO,Vector3(.18*cos(j*TAU/7),.18*sin(j*TAU/7),-.156),.054,FIRE)

func _bevel(side:int,a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:int):
	if side>0: _quad(a,d,c,b,color)
	else: _quad(a,b,c,d,color)

func _greatsword(plate:int) -> void:
	# Each arm is a two-link chain. Vertices are local to the upper arm,
	# forearm and hand so the shoulders stay planted during the swing.
	for side in SIDES:
		var arm=Joint.L_ARM if side<0 else Joint.R_ARM
		_joint=arm
		_mass(Vector3.ZERO,Vector3(.096,.097,.107),CLOTH)
		_fiber(Vector3.ZERO,Vector3(0,-.369,0),.086,.087,CLOTH)
		_tube(Vector3(0,-.032,0),Vector3(0,-.153,0),.099,.089,plate,1.,10)
		_tube(Vector3(0,-.141,0),Vector3(0,-.157,0),.092,.089,GILT,1.,10)
		_box(Vector3(side*.09,-.079,0),Vector3(.018,.086,.069),INK)
		_box(Vector3(side*.102,-.081,0),Vector3(.009,.051,.048),BLUE)
		for i in 3:
			_tube(Vector3.DOWN*(.199+i*.034),Vector3.DOWN*(.216+i*.034),.083-i*.003,.083-i*.003,DARK,1.,9)
		_joint=arm+1
		_mass(Vector3.ZERO,Vector3(.078,.072,.076),DARK)
		_tube(Vector3.ZERO,Vector3.DOWN*.37,.071,.045,CLOTH,1.,9)
		_tube(Vector3.DOWN*.082,Vector3.DOWN*.234,.076,.061,plate,1.,9)
		_tube(Vector3.DOWN*.214,Vector3.DOWN*.229,.066,.066,GILT,1.,9)
		_tube(Vector3.DOWN*.264,Vector3.DOWN*.314,.061,.058,INK,1.,9)
		_joint=arm+2
		_mass(Vector3(.018*side,0,0),Vector3(.045,.054,.065),DARK)
		for j in 4:
			var start=Vector3(.024*side,-.023,.032-j*.021)
			_tube(start,start+Vector3(-.056*side,0,0),.014,.014,INK,1,6)
			_mass(start,Vector3(.015,.014,.014),STEEL,Vector3.ZERO,6)
		_tube(Vector3(.037*side,.016,-.044),Vector3(-.016*side,.039,-.026),.016,.014,DARK)
	_joint=Joint.RIG
	_tube(Vector3(0,0,.214),Vector3(0,0,-.179),.026,.028,INK,1.,10)
	for j in 10:
		_tube(Vector3(0,0,.183-.034*j),Vector3(0,0,.170-.034*j),.029,.029,RED_STEEL,1.,9)
	_tube(Vector3(0,0,.251),Vector3(0,0,.189),.042,.051,GILT,1.,8)
	_tube(Vector3(0,0,-.14),Vector3(0,0,-.197),.063,.078,GILT,1.,8)
	_box(Vector3(0,0,-.18),Vector3(.336,.076,.061),RED_STEEL)
	for side in SIDES:
		_box(Vector3(.164*side,0,-.202),Vector3(.155,.047,.076),GILT,Vector3(0,side*.48,0))
		_spike(Vector3(.179*side,0,-.206),Vector3(.268*side,0,-.325),.051,RED_STEEL)
		_spike(Vector3(.164*side,0,-.233),Vector3(.203*side,0,-.287),.026,EDGE_GLOW)
	# Four bevels per face, with an inset incandescent fuller.
	var rings=[[.194,.095,.042],[.35,.135,.044],[.43,.103,.042],[1.196,.078,.027],[1.335,.061,.021],[1.564,.001,.001]]
	for i in rings.size()-1:
		var a=rings[i]
		var b=rings[i+1]
		for sy in SIDES:
			for sx in SIDES:
				var c=Vector3(0,sy*a[2],-a[0])
				var n=Vector3(0,sy*b[2],-b[0])
				var u=Vector3(sx*a[1],0,-a[0])
				var v=Vector3(sx*b[1],0,-b[0])
				var ce=c.lerp(u,.737)+Vector3.UP*sy*.013
				var ne=n.lerp(v,.737)+Vector3.UP*sy*.013
				_bevel(sx*sy,c,n,ne,ce,RED_STEEL if i==0 else BLUE_STEEL)
				_bevel(sx*sy,ce,ne,v,u,0xbadbe2)
				_quad(c+Vector3.UP*sy*.002,n+Vector3.UP*sy*.002,n.lerp(ne,.18)+Vector3.UP*sy*.002,c.lerp(ce,.18)+Vector3.UP*sy*.002,EDGE_GLOW)
	for sy in SIDES:
		_mass(Vector3(0,.041*sy,-.296),Vector3(.067,.028,.11),GILT,Vector3.ZERO,7)
		_mass(Vector3(0,.066*sy,-.296),Vector3(.036,.013,.064),FIRE,Vector3.ZERO,7)

func _sword_arm(s:int,grip:Vector3,rotation:Quaternion) -> void:
	# Solve the upper arm and forearm in chest space. Point each elbow
	# outward, keeping the wrist relative to the actual moving sword grip.
	var arm=Joint.L_ARM if s<0 else Joint.R_ARM
	var shoulder=Vector3(s*.216,.51,0)
	var goal=grip-shoulder
	var axis=goal.normalized()
	var d=clampf(goal.length(),.04,.746)
	var along=(.373*.373-.374*.374+d*d)/(2.*d)
	var pole=Vector3(.84*s,-.96,.29)
	var bend=(pole-axis*pole.dot(axis)).normalized()
	var elbow=axis*along+bend*sqrt(maxf(0.,.373*.373-along*along))
	var upper=Quaternion(Vector3.DOWN,elbow.normalized())
	var lower=Quaternion(Vector3.DOWN,(axis*d-elbow).normalized())
	_skeleton.set_bone_pose_rotation(arm,upper)
	_skeleton.set_bone_pose_rotation(arm+1,upper.inverse()*lower)
	_skeleton.set_bone_pose_rotation(arm+2,lower.inverse()*rotation)

func _sword_pose(breath:float,speed:float,stride:float,hit:float):
	var t=_order.phase()
	var p=t if _order.action==Tactics.CUT else 0.
	var draw=1.-smoothstep(.0,1.,t) if _order.action==Tactics.CHANGE else 0.
	var wind=smoothstep(.0,.28,p)*(1.-smoothstep(.28,.62,p))
	var follow=smoothstep(.28,.62,p)*(1.-smoothstep(.65,.99,p))
	var cross_cut=smoothstep(.28,.442,p)*(1.-smoothstep(.45,.615,p))
	var twist=-.55*wind+.57*follow
	var lean=-.051-.148*cross_cut+.131*hit-.043*speed
	_pose(Joint.CHEST,lean,twist+.038*stride*speed,.127*wind-.087*follow)
	_pose(Joint.HEAD,-lean-.04,-twist*.85,.048*follow-.081*wind)
	_skeleton.position.z-=cross_cut*.175
	_skeleton.position.y-=.046*cross_cut+.022*wind
	var grip=Vector3(.094+.152*wind-.282*follow,.388+.168*wind-.102*follow+.012*breath,-.395+.091*(wind+follow))
	grip+=Vector3(0,-.11,.101)*draw
	grip+=Vector3(0,.019,-.168)*cross_cut
	var yaw=-.488-.84*wind+1.76*follow+.061*cross_cut
	var pitch=.887-.158*wind-1.205*follow-.052*cross_cut-.945*draw+.025*breath
	var roll=-.12+.291*wind-.235*follow-1.274*cross_cut
	var rotation=Quaternion.from_euler(Vector3(pitch,yaw,roll))
	_skeleton.set_bone_pose_rotation(Joint.RIG,rotation)
	_skeleton.set_bone_pose_position(Joint.RIG,grip)
	for side in SIDES:
		var place=grip+rotation*Vector3(0,0,-side*.091)
		_sword_arm(side,place,rotation)

func _mortar_pose(time:float,speed:float,breath:float,hit:float):
	var p=_order.phase()
	var draw=1.-smoothstep(.0,.91,p) if _order.action==Tactics.CHANGE else 0.
	var sight=smoothstep(0.,.57,p) if _order.action==Tactics.SIGHT else 0.
	var fire=p if _order.action==Tactics.RECOIL else 0.
	if fire>0.: sight=1.-smoothstep(.1,.98,fire)
	var kick=smoothstep(.04,.164,fire)*(1.-smoothstep(.075,.89,fire))
	var angle=_order.pitch*sight
	_pose(Joint.CHEST,-.04-.05*speed+.014*breath+.076*kick+.089*hit+angle*.63,0.,-.03*sight)
	_pose(Joint.HEAD,.021*breath-.14*kick+.082*sight,0.,.1+.064*sight)
	var rig=Quaternion.from_euler(Vector3(.04-.09*speed+.131*kick+angle*.37-.512*draw,0.,.145*draw))
	var pivot=Vector3(0,.491,0)
	_skeleton.set_bone_pose_rotation(Joint.RIG,rig)
	_skeleton.set_bone_pose_position(Joint.RIG,pivot-rig*pivot+Vector3(0.,-.014*speed,.054*kick))
	var drum=float(6-_order.rounds)
	if _order.action==Tactics.RECOIL: drum-=1.-smoothstep(.22,.89,fire)
	_pose(Joint.DRUM,0.,0.,drum*PI/3.)
	var muzzle=.0001
	if _order.action==Tactics.SIGHT: muzzle=.17+p*(.93+.19*sin(time*35.))
	_skeleton.set_bone_pose_scale(Joint.CUE,Vector3.ONE*muzzle)
	_skeleton.set_bone_pose_scale(Joint.FLASH,Vector3.ONE*(1. if _order.action==Tactics.RECOIL and p<.235 else .0001))

func _pose(i: int, x: float, y: float = 0.0, z: float = 0.0) -> void:
	_skeleton.set_bone_pose_rotation(i, Quaternion.from_euler(Vector3(x,y,z)))


# A planted heel travels linearly under the hips. During the swing phase the
# knee folds to bring the foot up and forward before the next heel strike.
func _step(s: int, cycle: float, speed: float, hip: float, fall: float) -> void:
	var leg := Joint.L_THIGH if s<0 else Joint.R_THIGH
	var t := fposmod(cycle + (.5 if s < 0 else .0),1.0)
	var swing := clampf((t-.35)/.65,0,1)
	var run_z := lerpf(-.355,.355,minf(t/.35,1))
	if t>.35:
		run_z = .355*cos(PI*swing) + .111*sin(TAU*swing)
	var lift := .37*pow(maxf(0,sin(PI*swing)),1.44)*(1+.38*cos(PI*swing))
	var z := lerpf(.131*s*_side,run_z,speed)
	var up := lift*speed
	var ankle := speed*(.114*cos(t*TAU)-.95*sin(swing*PI))
	var lead := s == _side
	var airborne := _air
	if not _infected and vault>=0.:
		# Blend the ankle targets before solving the knee. Blending joint
		# rotations instead would drop the sole through a box on descent.
		airborne=0.
		var phase=clampf(vault,0.,1.)
		var flight=smoothstep(0.,.19,phase)*(1.-smoothstep(.817,1.,phase))
		var extend=smoothstep(.43,1.,phase)
		var tuck=clampf(tucked/.34,0.,1.)
		var forward=lerpf(-.38,-.277,extend) if lead else lerpf(.455,.134,extend)
		var raise=lerpf(.39,.046,extend) if lead else lerpf(.304,.155,extend)
		var pitch=lerpf(.052,.133,extend) if lead else lerpf(-.702,-.19,extend)
		z=lerpf(z,forward*(1.-tuck*.26),flight)
		up=lerpf(up,raise*(1.-tuck*.709)+.028*tuck,flight)
		ankle=lerpf(ankle,pitch,flight)
	var y := hip-.097-up
	var flex := acos(clampf(Vector2(y,z).length()/(2*KNEE_LENGTH),0,1))
	var angle := atan2(-z,y)
	var thigh := lerpf(angle+flex,1.46 if lead else .28,airborne)
	var shin := lerpf(-2*flex,-1.53 if lead else -1.08,airborne)
	_pose(leg,lerpf(thigh,.095 if lead else .23,fall),0,s*(.117-.063*speed+.115*fall+.128*_air))
	_pose(leg+1,lerpf(shin,-.27,fall))
	_pose(leg+2,lerpf(ankle+flex-angle,-.21 if lead else .02,airborne),-s*.164)


# The arms wind back as the feet load. The leading hand and opposite knee
# then travel forward. Open the legs on descent instead of cycling a run.
var gather:=0.
var vault:=-1.
var landing:=0.
var tucked:=0.
var ground_speed:=0.
var _extra_cycle:=0.
const Gait=preload("res://mutant_stride.gd")
var gait:Gait

func _blend_pose(joint:int,angles:Vector3,blend:float):
	var from=_skeleton.get_bone_pose_rotation(joint)
	_skeleton.set_bone_pose_rotation(joint,from.slerp(Quaternion.from_euler(angles),blend))

func _vault_pose():
	var phase=clampf(vault,0.,1.)
	var soar=smoothstep(.0,.204,phase)*(1.-smoothstep(.762,1.07,phase))
	var drive=smoothstep(.07,.57,phase)
	var reach=smoothstep(.124,.74,phase)
	var fold=clampf(gather+.74*landing,0.,1.)
	var weight=maxf(soar,fold)
	if weight<.001: return
	var yaw=.241*_side*(drive-.16)
	var pitch=lerpf(-.716,-.896,soar)+.152*smoothstep(.6,1.,phase)
	_blend_pose(Joint.CHEST,Vector3(pitch,-yaw,.074*_side*soar),weight)
	_blend_pose(Joint.HEAD,Vector3(-pitch-.186,yaw*.632,0.),weight)
	_blend_pose(Joint.JAW,Vector3(-.338-.136*reach,0,0),weight)
	for s in SIDES:
		var arm=Joint.L_ARM if s<0 else Joint.R_ARM
		var leg=Joint.L_THIGH if s<0 else Joint.R_THIGH
		var ahead=s==_side
		var extend=(2.057+.32*reach if ahead else 1.12+.557*drive)
		var spread=(.485-.168*reach if ahead else 1.17-.152*reach)
		var elbow=(.35-.21*reach if ahead else .794-.19*drive)
		_blend_pose(arm,Vector3(lerpf(.19,extend,soar),s*.247,s*lerpf(.92,spread,soar)),weight)
		_blend_pose(arm+1,Vector3(lerpf(.718,elbow,soar),s*.227,0.),weight)
		_blend_pose(arm+2,Vector3(-.253+.263*reach,0.,s*.239),weight)
		# Keep the planted feet under the lowered hips during compression.
		if soar>.001:
			var knee=(-.48+.41*drive if ahead else 1.48-.192*reach)
			var shin=(-.615-.46*drive if ahead else -1.841+.135*reach)
			_blend_pose(leg,Vector3(knee,0.,.323*s),soar)
			_blend_pose(leg+1,Vector3(shin,0.,0.),soar)
			_blend_pose(leg+2,Vector3(-.13,-.216*s,0.),soar)


func set_protection(value:float,anchor:float=0.,rush:float=0.) -> void:
	_material.set_shader_parameter("rush",rush)
	_material.set_shader_parameter("anchor",anchor)
	_material.set_shader_parameter("protection",value)


# Capture the last visible pose. Continuing the walk or an interrupted claw
# attack during the fall would make the knees and shoulders reverse direction.
func begin_blade_fall() -> void:
	_strike_pose.clear()
	for i in _skeleton.get_bone_count():
		_strike_pose.append(_skeleton.get_bone_pose_rotation(i))
	_strike_origin = _skeleton.position


func _fall_joint(i: int, recoil: Vector3, rest: Vector3, load: float, relax: float) -> void:
	var pose := _strike_pose[i].slerp(Quaternion.from_euler(recoil),load)
	_skeleton.set_bone_pose_rotation(i,pose.slerp(Quaternion.from_euler(rest),relax))


func _blade_fall(dead: float, force: float) -> void:
	if _strike_pose.is_empty(): begin_blade_fall()
	var twist := _side * force
	var drive := smoothstep(.0,.14,dead)
	var drop := smoothstep(.13,.92,dead)
	var settle := smoothstep(.25,.92,dead)
	# Pitch the chest first. Let the chin and then the arms trail it.
	_fall_joint(Joint.CHEST,Vector3(.46*force,-.47*twist,-.25*twist),Vector3(.01,-.042*_side,0),drive,settle)
	_fall_joint(Joint.HEAD,Vector3(.23*force,.16*twist,-.23*twist),Vector3(.22,.56*_side,-.08*_side),smoothstep(.07,.245,dead),smoothstep(.38,.99,dead))
	_fall_joint(Joint.JAW,Vector3(-.35,0,0),Vector3(-.09,0,0),drive,settle)
	for s in SIDES:
		var arm := Joint.L_ARM if s<0 else Joint.R_ARM
		var lead: bool = s==_side
		var reach := smoothstep(.045,.25 if lead else .29,dead)
		var relax := smoothstep(.315 if lead else .24,.98 if lead else .88,dead)
		_fall_joint(arm,Vector3((.38 if lead else .19)*force,.14*s,s*(.31+(.64 if lead else .31)*force)),
			Vector3(.063,0,s*(.87 if lead else .48)),reach,relax)
		_fall_joint(arm+1,Vector3(.94 if lead else .62,.18*s,.09*s),Vector3(.21,.05*s,.12*s),smoothstep(.12,.36,dead),relax)
		_fall_joint(arm+2,Vector3(-.34,0,.1*s),Vector3(.17,0,.23*s),smoothstep(.17,.4,dead),relax)
		var leg := Joint.L_THIGH if s<0 else Joint.R_THIGH
		var buckle := smoothstep(.1,.62,dead)
		var stretch := smoothstep(.46,.96 if lead else .86,dead)
		_fall_joint(leg,Vector3(.64 if lead else .13,.0,s*.24),Vector3(.31 if lead else .16,.05*s,s*.21),buckle,stretch)
		_fall_joint(leg+1,Vector3(-.88 if lead else -.29,0,0),
			Vector3((-.85 if lead else -.515)-(.103 if _leader else .0),0,0),buckle,stretch)
		_fall_joint(leg+2,Vector3(.05,-.17*s,0),Vector3(.40,-.31*s,0),buckle,stretch)

	_skeleton.rotation = Vector3(1.57*drop,.21*_side*drop,-.10*twist*drive*(1.-drop))
	# Shoulder harness and spine depth differ on the larger rig.
	var rest_height := (.247 if _leader else .208)*_skeleton.scale.y
	var hip := lerpf(_strike_origin.y,rest_height,smoothstep(.13,.85,dead))
	# Mid-stride, either heel can take the weight. Keep the sole supported
	# while the hip turns, without applying impulses to the collision body.
	for foot in [Joint.L_FOOT, Joint.R_FOOT]:
		var ankle := Transform3D(_skeleton.basis,Vector3.ZERO)*_skeleton.get_bone_global_pose(foot)
		var sole: PackedVector3Array = _sole[foot]
		for p in ankle*sole:
			hip = maxf(hip,-p.y)
	_skeleton.position = Vector3(_strike_origin.x,hip,_strike_origin.z+force*(.22*drive+.19*drop))


func animate(time: float, move: float, attack: float, hit: float, dead: float, is_airborne: bool = false, blade_impact: float = 0.) -> void:
	_material.set_shader_parameter("hit", clampf(hit,0,1))
	if _infected and blade_impact>0.:
		_blade_fall(dead,blade_impact)
		return
	var fall := smoothstep(.0,.93,dead)
	var dt := minf(.2,absf(time-_last_time))
	_air = move_toward(_air,1.0 if is_airborne and dead<=0 else 0.0,dt*8.7)
	_last_time = time
	var speed := clampf(move,0,1)*(1-fall)*(1-.64*_air)
	# Lengthen the gait by distance travelled. A sprint must not slide at
	# the jogging cadence. Preserve phase continuity when leaving the ground.
	if not _infected:
		_extra_cycle=fposmod(_extra_cycle+dt*maxf(0.,ground_speed-4.)*.444,1.)
		if vault>=0.: _air=smoothstep(0.,.181,vault)*(1.-smoothstep(.747,1.,vault))
		elif landing>0.: _air=0.
	var cycle := time*1.88+_phase+_extra_cycle
	var tracked:=_infected and gait.sample_time==time
	if tracked:
		cycle=gait.cycle
		speed=gait.drive*(1.-fall)
		_air=gait.air*(1.-fall)
	elif _infected:
		cycle=time*2.17+_phase
	var stride := -cos((cycle+.05)*TAU)
	var breath := sin(time*3.2+_phase)
	var aim := 1.0-fall
	var kick := sin(attack*PI)*aim
	var rise := smoothstep(0,.23,attack)*(1-smoothstep(.23,.445,attack))*aim
	var slash := smoothstep(.204,.418,attack)*(1-smoothstep(.51,1,attack))*aim
	var hip := lerpf(.917+.007*breath,.893-.047*cos((cycle-.144)*TAU*2),speed)
	if _infected:
		hip=lerpf(.868+.005*breath,.858-.034*gait.run-.019*cos((cycle-.159)*TAU*2.),speed)
		hip-=.049*slash+.216*gather+maxf(.131*gait.compress,.166*landing)+tucked/_skeleton.scale.y
	else:
		# Retraction raises the capsule's soles, not the whole torso.
		# Compress the stance again as the leading heel takes the weight.
		hip-=tucked/_skeleton.scale.y+.078*gather+.173*landing*(1.-minf(1.,tucked*2.9))
	var sway := sin(cycle*TAU)*speed*(.012 if _infected else .023)
	_skeleton.position = Vector3(sway,lerpf(hip,.212,fall)*_skeleton.scale.y,lerpf(.047 if _infected else 0.0,.22,fall))
	_skeleton.rotation = Vector3(1.527*fall,.22*_side*fall,-.14*_side*fall)
	for s in SIDES:
		if tracked: gait.leg(_skeleton,Joint.L_THIGH if s<0 else Joint.R_THIGH,s,_side,hip,KNEE_LENGTH,fall)
		else: _step(s,cycle,speed,hip,fall)
	if _infected:
		var pump:=stride*speed*(1.-kick)*(.54+.46*absf(gait.direction.z))
		var bank:=speed*(.11*gait.turn-.14*gait.direction.x)
		var pitch:=-.294-(.077+.137*gait.run)*speed+.015*breath-.198*slash+.174*rise+.13*hit+.28*fall-.091*_air-.67*tucked-.144*gait.compress+.21*gait.climb
		_pose(Joint.CHEST,pitch,.128*pump+_side*(.61*rise-.62*slash),.023*pump+bank-.072*slash*_side)
		_pose(Joint.HEAD,-pitch-.131+.046*hit,-.105*pump+_side*(.38*slash-.38*rise),-.68*bank-.132*hit*_side)
		_pose(Joint.JAW,-.042-.023*breath-.09*speed-.253*kick-.052*_air)
		for s in SIDES:
			var arm := Joint.L_ARM if s < 0 else Joint.R_ARM
			var wind:float=(.306+.153*gait.run)*pump*s
			var reach:=_air*(1.-.67*gait.brace)
			if s == _side:
				_pose(arm,.353+wind+.023*breath+.67*rise+1.58*slash+.65*reach,.559*s*slash,s*(.274+.802*rise-.096*slash+.236*_air))
				_pose(arm+1,.864+.268*speed+.16*wind+.21*rise-.82*slash,s*.248,0)
				_pose(arm+2,-.138+.048*breath-.216*slash,0,s*.121)
			else:
				_pose(arm,.085+wind-.55*slash+.026*breath+.39*reach,0,s*(.304+.392*kick+.286*_air))
				_pose(arm+1,.748+.151*wind+.308*speed,.29*s,-.06*s)
				_pose(arm+2,-.093+.053*breath)
			if gait.climb>0.:
				var pull:float=s*cos(cycle*TAU)
				_blend_pose(arm,Vector3(1.78+.672*pull,0.,s*.143),gait.climb)
				_blend_pose(arm+1,Vector3(.88-.538*pull,s*.098,0.),gait.climb)
		if gather>0. or vault>=0. or landing>0.: _vault_pose()
	elif _carried==Tactics.SWORD:
		_sword_pose(breath,speed,stride,hit)
	elif _carried==Tactics.MORTAR:
		_mortar_pose(time,speed,breath,hit)
	else:
		# The braced rifle stays attached to both hands through recoil and jumps.
		var recoil := smoothstep(0,.164,attack)*(1-smoothstep(.164,.865,attack))*aim
		_pose(Joint.CHEST,-.047-.044*speed+.014*breath+.042*recoil+.121*hit-.072*_air,.077*stride*speed+.94*_side*fall,-.041*stride*speed)
		_pose(Joint.HEAD,-.024+.013*breath-.033*recoil,-.059*stride*speed,.115+.096*_air)
		var rig_angle := Quaternion.from_euler(Vector3(.042-.078*speed+.067*recoil-.215*_air,.041*speed*stride,-.026*speed+.119*_air))
		var shoulder := Vector3(0,.491,0)
		_skeleton.set_bone_pose_rotation(Joint.RIG,rig_angle)
		_skeleton.set_bone_pose_position(Joint.RIG,shoulder-rig_angle*shoulder+Vector3(0,-.011*speed,.026*recoil))
		var flash := 1.0 if attack > 0 and attack < .32 and dead == 0 else .0001
		_skeleton.set_bone_pose_scale(Joint.FLASH,Vector3.ONE*flash)

	if not _infected and (vault>=0. or gather>0. or landing>0. or tucked>0.):
		_crossing_pose()

func _crossing_pose():
	var phase=clampf(vault,0.,1.)
	var tuck=clampf(tucked/.34,0.,1.)
	var flight=smoothstep(0.,.15,phase)*(1.-smoothstep(.78,1.,phase))
	var weight=maxf(flight,maxf(gather,maxf(tuck*.77,landing)))
	var lean=-.248-.169*gather-.182*landing+.114*smoothstep(.35,.966,phase)
	_blend_pose(Joint.CHEST,Vector3(lean,.137*_side*flight,-.105*_side*flight),weight)
	_blend_pose(Joint.HEAD,Vector3(-lean*.87,-.168*_side*flight,.024*_side),weight)
