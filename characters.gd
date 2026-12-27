extends Node3D

# All vertices use the local coordinates of their joint. Identity binds keep
# the rigid plates and crystal facets crisp, with a single surface per actor.
enum Joint {
	HIPS, CHEST, HEAD, L_THIGH, L_SHIN, L_FOOT, R_THIGH, R_SHIN, R_FOOT,
	L_ARM, L_FOREARM, L_HAND, R_ARM, R_FOREARM, R_HAND, FLASH
}

const INK := 0x101722
const DARK := 0x202a38
const SLATE := 0x39455a
const HIDE := 0x303951
const RIDGE := 0x505f76
const BONE := 0xffdfac
const VERMILION := 0xd52a39
# Upper byte stores emission strength.
const CORAL := 0x72ff3846
const AMBER := 0x9aff8032
const GOLD := 0xfbffe577
const CYAN := 0xb042f8fa
const ICE := 0xe3c6ffff
const IVORY := 0xe2e1d1
const NAVY := 0x20394b
const TEAL := 0x16748a
const KNEE_LENGTH := .44
const SIDES := [-1, 1]
const BODY_SHADER := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform float hit = 0.0;
uniform float tint = 1.0;
void fragment() {
	vec3 base = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) {
		base = pow(base, vec3(2.2));
	}
	ALBEDO = base * tint;
	EMISSION = base * COLOR.a * 1.45 + vec3(1.0,0.68,0.43) * hit;
	ROUGHNESS = mix(0.82,0.38,COLOR.a);
	SPECULAR = 0.22;
}
"""

static var _surfaces := {}
static var _shader: Shader
var _skeleton: Skeleton3D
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
	_leader = type == "alpha" or type == "hero"
	_phase = variant * 2.41
	_side = 1 if variant % 2 == 0 else -1
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	if type == "alpha":
		_skeleton.scale = Vector3(1.19, 1.15, 1.19)
	elif type == "mutant":
		_skeleton.scale = Vector3(1, 1.025, 1)
	elif type == "hero":
		_skeleton.scale = Vector3(1.055, 1.03, 1.055)
	var shoulder := .292 if _infected else .235
	_bone(Joint.HIPS, -1, Vector3.ZERO)
	_bone(Joint.CHEST, Joint.HIPS, Vector3.ZERO)
	_bone(Joint.HEAD, Joint.CHEST, Vector3(0,.647,-.056) if _infected else Vector3(.025,.636,-.048))
	for s in SIDES:
		var leg := Joint.L_THIGH if s < 0 else Joint.R_THIGH
		_bone(leg, Joint.HIPS, Vector3(s*.112,0,0))
		_bone(leg+1, leg, Vector3.DOWN * KNEE_LENGTH)
		_bone(leg+2, leg+1, Vector3.DOWN * KNEE_LENGTH)
	for s in SIDES:
		var arm := Joint.L_ARM if s < 0 else Joint.R_ARM
		_bone(arm, Joint.CHEST, Vector3(s*shoulder,.51,0))
		_bone(arm+1, arm, Vector3.DOWN * .373)
		_bone(arm+2, arm+1, Vector3.DOWN * .374)
	_bone(Joint.FLASH, Joint.CHEST, Vector3(.111,.504,-.95))
	_skeleton.reset_bone_poses()
	var model := MeshInstance3D.new()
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
	_material = ShaderMaterial.new()
	_material.shader = _shader
	_material.set_shader_parameter("tint", 1.0 - (variant % 4) * .045)
	model.material_override = _material
	animate(0,0,0,0,0)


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
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _colors
	data[Mesh.ARRAY_BONES] = _bones
	data[Mesh.ARRAY_WEIGHTS] = _weights
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	_vertices = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_bones = PackedInt32Array()
	_weights = PackedFloat32Array()
	return mesh


func _face(a: Vector3, b: Vector3, c: Vector3, rgb: int) -> void:
	var norm := (b-a).cross(c-a).normalized()
	var color := Color8((rgb>>16)&255, (rgb>>8)&255, rgb&255, (rgb>>24)&255)
	_vertices.append(a)
	_vertices.append(c)
	_vertices.append(b)
	for i in 3:
		_normals.append(norm)
		_colors.append(color)
		_bones.append(_joint)
		_weights.append(1.0)
		for j in 3:
			_bones.append(0)
			_weights.append(0.0)


func _band(lo: PackedVector3Array, hi: PackedVector3Array, color: int, edge: int = -1) -> void:
	for i in lo.size():
		var j := (i+1) % lo.size()
		var tint := edge if edge >= 0 and i == 0 else color
		_face(lo[i],hi[i],hi[j],tint)
		_face(lo[i],hi[j],lo[j],tint)


func _cap(ring: PackedVector3Array, top: bool, color: int) -> void:
	for i in range(1,ring.size()-1):
		if top:
			_face(ring[0],ring[i+1],ring[i],color)
		else:
			_face(ring[0],ring[i],ring[i+1],color)


func _box(center: Vector3, size: Vector3, color: int, rot := Vector3.ZERO) -> void:
	var axis := Basis.from_euler(rot)
	var x := axis.x * size.x*.5
	var y := axis.y * size.y*.5
	var z := axis.z * size.z*.5
	var lo := PackedVector3Array([center-y+x+z,center-y-x+z,center-y-x-z,center-y+x-z])
	var hi := PackedVector3Array([center+y+x+z,center+y-x+z,center+y-x-z,center+y+x-z])
	_band(lo,hi,color)
	_cap(lo,false,color)
	_cap(hi,true,color)


func _ring(center: Vector3, x: Vector3, z: Vector3, sides: int) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in sides:
		var angle := (i+.5)*TAU/sides
		ring.append(center + x*cos(angle) + z*sin(angle))
	return ring


func _tube(a: Vector3,b: Vector3,r0: float,r1: float,color: int,depth := 1.0,n := 7) -> void:
	var dir := (b-a).normalized()
	var z := (Vector3.RIGHT if absf(dir.x)<.95 else Vector3.BACK).cross(dir).normalized()
	var x := dir.cross(z)
	z *= depth
	var lo := _ring(a,x*r0,z*r0,n)
	var hi := _ring(b,x*r1,z*r1,n)
	_band(lo,hi,color)
	_cap(lo,false,color)
	_cap(hi,true,color)


func _mass(pos: Vector3, radius: Vector3, color: int, rot := Vector3.ZERO, n := 7) -> void:
	var axis := Basis.from_euler(rot)
	var x := axis.x * radius.x
	var y := axis.y * radius.y
	var z := axis.z * radius.z
	var lo := _ring(pos-y*.81,x*.61,z*.57,n)
	var mid := _ring(pos+y*.11,x,z,n)
	var hi := _ring(pos+y*.88,x*.56,z*.52,n)
	_band(lo,mid,color)
	_band(mid,hi,color)
	_cap(lo,false,color)
	_cap(hi,true,color)


func _spike(a: Vector3,b: Vector3,r: float,color: int,edge: int = -1) -> void:
	var dir := (b-a).normalized()
	var z := (Vector3.RIGHT if absf(dir.x)<.94 else Vector3.BACK).cross(dir).normalized()
	var x := dir.cross(z)
	var lo := _ring(a,x*r,z*r*.81,5)
	for i in 5:
		_face(lo[i],b,lo[(i+1)%5],edge if edge>=0 and i==0 else color)
	_cap(lo,false,color)


func _shard(a: Vector3, b: Vector3, r: float) -> void:
	var dir := (b-a).normalized()
	var z := Vector3.RIGHT.cross(dir).normalized()
	var x := dir.cross(z)
	var base := _ring(a,x*r*.73,z*r*.6,5)
	var break_line := _ring(a.lerp(b,.36),x*r,z*r*.7,5)
	_band(base,break_line,VERMILION,CORAL)
	_cap(base,false,INK)
	for i in 5:
		var color := [AMBER if _leader else CORAL,VERMILION,CORAL,AMBER if _leader else 0x55ff5a32,0xb82045][i] as int
		_face(break_line[i],b,break_line[(i+1)%5],color)


func _leg(s: int) -> void:
	var thigh := Joint.L_THIGH if s<0 else Joint.R_THIGH
	_joint = thigh
	_tube(Vector3(0,.015,0),Vector3(0,-.414,0),.141,.084,HIDE if _infected else NAVY,1.08,8)
	_mass(Vector3(0,-.184,-.057),Vector3(.117,.219,.088),SLATE if _infected else 0x405565)
	_tube(Vector3(0,-.248,0),Vector3(0,-.30,0),.113,.108,INK,1.26,8)
	if _infected:
		_spike(Vector3(.078*s,-.24,0),Vector3(.151*s,-.041,.054),.058,VERMILION,CORAL)
	else:
		_box(Vector3(s*.106,-.192,.015),Vector3(.067,.186,.144),SLATE)
		_box(Vector3(s*.117,-.152,.015),Vector3(.075,.058,.158),INK)
		_box(Vector3(s*.158,-.152,.015),Vector3(.014,.035,.067),TEAL)

	_joint = thigh+1
	_mass(Vector3.ZERO,Vector3(.107,.108,.116),INK)
	_mass(Vector3(0,-.014,-.091),Vector3(.088,.126,.059),RIDGE if _infected else (IVORY if _leader else TEAL),Vector3.ZERO,6)
	_tube(Vector3(0,-.036,0),Vector3(0,-.435,0),.09,.066,DARK)
	_mass(Vector3(0,-.163,.021),Vector3(.099,.197,.106),HIDE if _infected else NAVY)
	if _infected:
		_spike(Vector3(0,-.09,-.078),Vector3(0,-.418,-.062),.073,SLATE,VERMILION)
		_shard(Vector3(.063*s,-.172,.04),Vector3(.143*s,-.033,.132),.042)
	else:
		_tube(Vector3(0,-.28,0),Vector3(0,-.448,0),.095,.09,INK,1.13,8)
		_tube(Vector3(0,-.272,0),Vector3(0,-.314,0),.096,.098,SLATE,1.2,8)
		_box(Vector3(0,-.359,-.091),Vector3(.111,.04,.03),DARK)

	_joint = thigh+2
	_mass(Vector3(0,-.022,-.037),Vector3(.097,.105,.152),INK,Vector3(-.15,0,0))
	if _infected:
		for f in [-1,0,1]:
			var toe := Vector3(f*.058,-.054,-.137)
			_mass(toe,Vector3(.045,.055,.092),SLATE,Vector3.ZERO,5)
			_spike(toe,Vector3(f*.087,-.094,-.278+absf(f)*.03),.039,BONE)
	else:
		_box(Vector3(0,-.068,-.059),Vector3(.168,.06,.304),INK)
		_box(Vector3(0,-.036,-.13),Vector3(.167,.074,.154),DARK,Vector3(-.12,0,0))


func _mutant() -> void:
	_joint = Joint.HIPS
	_mass(Vector3(0,.039,0), Vector3(.225,.169,.15),DARK)
	_tube(Vector3(0,.049,0),Vector3(0,.101,0),.221,.202,INK,.77,8)
	_joint = Joint.CHEST
	_tube(Vector3(0,.034,0),Vector3(0,.367,0),.159,.217,HIDE,.677,8)
	_mass(Vector3(0,.427,0),Vector3(.325,.234,.204),DARK)
	_tube(Vector3(0,.536,0),Vector3(0,.71,-.12),.153,.115,HIDE)
	for s in SIDES:
		_mass(Vector3(.161*s,.502,.05),Vector3(.171,.155,.172),HIDE,Vector3(0,0,s*-.4))
		_mass(Vector3(.143*s,.459,-.121),Vector3(.154,.143,.11),RIDGE,Vector3(-.16,0,s*.13))
		for j in 3:
			_mass(Vector3(s*(.064+j*.011),.146+j*.075,-.125-j*.013),Vector3(.073+j*.009,.067,.045),SLATE,Vector3(0,0,s*.28),6)
		_spike(Vector3(s*.022,.439,-.211), Vector3(s*.213,.533,-.208),.027,CORAL,AMBER)
		_spike(Vector3(s*.105,.536,-.169), Vector3(s*.256,.604,-.082),.034,VERMILION,CORAL)
		_spike(Vector3(s*.063,.312,-.19), Vector3(s*.246,.434,-.172),.021,VERMILION,CORAL)
		_shard(Vector3(.14*s,.546,.091),Vector3(.235*s,.891,.327),.085)
		_shard(Vector3(.205*s,.508,.114),Vector3(.402*s,.766,.363),.082)
		_shard(Vector3(.12*s,.42,.112),Vector3(.22*s,.555,.355),.067)
		if _leader:
			_shard(Vector3(.172*s,.568,.036),Vector3(.343*s,.997,.264),.091)
			_shard(Vector3(.139*s,.427,.097),Vector3(.342*s,.558,.425),.078)
	_mass(Vector3(0,.414,-.195),Vector3(.066,.126,.045),VERMILION,Vector3.ZERO,5)
	_mass(Vector3(0,.44,-.213),Vector3(.035,.078,.041),GOLD if _leader else AMBER,Vector3.ZERO,5)
	_spike(Vector3(0,.358,-.175),Vector3(0,.105,-.165),.018,CORAL)
	_spike(Vector3(0,.558,.184),Vector3(0,.152,.134),.082,VERMILION,CORAL)

	_joint = Joint.HEAD
	_mass(Vector3(0,.137,-.013),Vector3(.156,.166,.161),HIDE,Vector3.ZERO,8)
	_mass(Vector3(0,.084,-.109),Vector3(.124,.123,.113),INK,Vector3.ZERO,8)
	_mass(Vector3(0,.004,-.132),Vector3(.075,.061,.096),SLATE)
	_mass(Vector3(0,.229,-.078),Vector3(.116,.102,.094),RIDGE,Vector3.ZERO,6)
	_spike(Vector3(0,.292,-.105),Vector3(0,.136,-.194),.039,CORAL)
	if _leader:
		_shard(Vector3(0,.216,-.095), Vector3(0,.433,.065), .053)
		_spike(Vector3(0,.246,-.145),Vector3(0,.148,-.195),.031,AMBER,GOLD)
	for s in SIDES:
		_shard(Vector3(.094*s,.184,0),Vector3(.205*s,.327,.127),.054)
		_mass(Vector3(s*.081,.193,-.136),Vector3(.094,.057,.068),SLATE,Vector3(0,s*.37,s*.32))
		_mass(Vector3(s*.061,.142,-.182),Vector3(.073,.038,.028),CORAL,Vector3(0,s*.39,s*.36))
		_mass(Vector3(s*.055,.14,-.193),Vector3(.052,.022,.027),GOLD,Vector3(0,s*.39,s*.36),5)
		_spike(Vector3(s*.094,.124,-.124),Vector3(s*.119,-.009,-.177),.052,VERMILION,CORAL)
		for f in 3:
			var fx: float = s*(.015+.029*f)
			var fy := .095+f*.003
			var fz := -.205+.009*f
			_spike(Vector3(fx,fy,fz),Vector3(fx,fy-.041-.014*f,fz-.014),.016,BONE)
			_spike(Vector3(fx,.021,fz),Vector3(fx,.053+.013*f,fz-.023),.014,BONE)
		if _leader:
			_shard(Vector3(.07*s,.226,-.01),Vector3(.162*s,.423,-.048),.047)
	for s in SIDES:
		_mutant_arm(s)


func _mutant_arm(s: int) -> void:
	var shoulder := Joint.L_ARM if s < 0 else Joint.R_ARM
	_joint = shoulder
	_tube(Vector3.ZERO,Vector3(0,-.37,0),.124,.083,HIDE)
	_mass(Vector3(0,-.19,-.033),Vector3(.116,.166,.109),RIDGE)
	_mass(Vector3(0,.004,.012),Vector3(.161,.17,.177),SLATE)
	_shard(Vector3(.061*s,.044,.02),Vector3(.232*s,.222,.08),.091)
	_shard(Vector3(.082*s,-.024,-.055),Vector3(.286*s,.058,-.085),.067)
	_shard(Vector3(.072*s,-.034,.076),Vector3(.226*s,.014,.207),.063)
	_spike(Vector3(s*.114,-.014,-.113),Vector3(s*.073,-.248,-.132),.038,CORAL)
	if _leader:
		_shard(Vector3(.01*s,.056,-.048),Vector3(.124*s,.297,-.096),.082)

	_joint = shoulder+1
	_mass(Vector3.ZERO,Vector3(.101,.117,.108),DARK)
	_tube(Vector3(0,-.084,0),Vector3(0,-.385,0),.123,.067,SLATE)
	_mass(Vector3(0,-.14,.014),Vector3(.132,.196,.146),HIDE)
	_shard(Vector3(.081*s,-.18,.04),Vector3(.177*s,.084,.16),.07)
	_shard(Vector3(.079*s,-.294,.035),Vector3(.187*s,-.163,.073),.041)
	_spike(Vector3(0,-.088,-.104),Vector3(0,-.373,-.062),.062,VERMILION,CORAL)

	_joint = shoulder+2
	_mass(Vector3(0,-.065,0),Vector3(.094,.133,.094),SLATE)
	for f in [-1,0,1]:
		var start := Vector3(.052*f,-.122,-.02)
		var joint := Vector3(.085*f,-.218+.02*absf(f),-.073)
		var tip := Vector3(.082*f,-.30+.035*absf(f),.019)
		_tube(start,joint,.039,.029,VERMILION,1,5)
		_spike(joint,tip,.032,BONE,CORAL)
	_spike(Vector3(-s*.046,-.04,0),Vector3(-s*.16,-.152,.011),.046,CORAL)


func _soldier() -> void:
	var shell := IVORY if _leader else TEAL
	var plate := 0x2895a2 if _leader else 0x295568
	var stripe := 0xff993a if _leader else IVORY
	_joint = Joint.HIPS
	_mass(Vector3(0,.039,0),Vector3(.219,.174,.149),NAVY)
	_tube(Vector3(0,.049,0),Vector3(0,.11,0),.23,.215,INK,.74,8)
	_box(Vector3(0,.083,-.157),Vector3(.096,.053,.027),RIDGE)
	_joint = Joint.CHEST
	_tube(Vector3(0,.073,0),Vector3(0,.517,0),.177,.253,NAVY,.72,8)
	_mass(Vector3(0,.496,0),Vector3(.26,.142,.163),SLATE)
	_tube(Vector3(0,.52,0),Vector3(0,.69,-.04),.122,.093,DARK,.91,8)
	_tube(Vector3(0,.531,-.009),Vector3(0,.586,-.029),.154,.143,plate,.91,8)
	_box(Vector3(0,.364,-.085),Vector3(.39,.318,.209),DARK)
	_box(Vector3(0,.399,-.179),Vector3(.291,.201,.057),plate)
	_box(Vector3(0,.406,-.213),Vector3(.127,.026,.014),CYAN)
	_box(Vector3(0,.355,.16),Vector3(.333,.383,.143),INK)
	_box(Vector3(0,.387,.201),Vector3(.301,.276,.123),plate)
	_box(Vector3(0,.42,.263),Vector3(.185,.04,.016),CYAN)
	_box(Vector3(0,.214,.204),Vector3(.315,.103,.128),SLATE)
	_tube(Vector3(-.13,.507,.2),Vector3(-.158,.737,.221),.012,.008,INK,1,5)
	for s in SIDES:
		_box(Vector3(s*.166,.441,-.153),Vector3(.077,.259,.065),shell,Vector3(-.27,0,s*.136))
		_box(Vector3(s*.186,.558,.014),Vector3(.082,.034,.282),plate)
		_box(Vector3(s*.112,.369,.25),Vector3(.042,.241,.042),NAVY)
		_box(Vector3(s*.219,.126,.065),Vector3(.054,.156,.118),DARK)
		_box(Vector3(s*.231,.155,.065),Vector3(.054,.043,.123),RIDGE)
	for i in [-1,0,1]:
		_box(Vector3(i*.114,.225,-.191),Vector3(.103,.167,.093),NAVY)
		_box(Vector3(i*.114,.262,-.202),Vector3(.105,.052,.104),SLATE)
		_box(Vector3(i*.114,.244,-.257),Vector3(.031,.068,.021),INK)

	_joint = Joint.HEAD
	_mass(Vector3(0,.109,-.01),Vector3(.138,.173,.137),INK,Vector3.ZERO,8)
	_mass(Vector3(0,.067,-.092),Vector3(.111,.085,.081),DARK)
	_box(Vector3(0,.061,-.165),Vector3(.068,.054,.019),SLATE)
	_tube(Vector3(0,.159,.006),Vector3(0,.264,.018),.165,.127,shell,.995,8)
	_tube(Vector3(0,.251,.014),Vector3(0,.303,.019),.136,.077,shell,1.04,8)
	_box(Vector3(0,.195,-.126),Vector3(.27,.032,.152),DARK,Vector3(-.074,0,0))
	_box(Vector3(0,.235,-.134),Vector3(.071,.086,.046),INK)
	_box(Vector3(0,.241,-.158),Vector3(.043,.025,.009),CYAN)
	for s in SIDES:
		_box(Vector3(s*.054,.138,-.129),Vector3(.13,.077,.056),DARK,Vector3(0,.331*s,0))
		_box(Vector3(s*.052,.138,-.143),Vector3(.118,.054,.056),0x6835cde2,Vector3(0,.331*s,0))
		_box(Vector3(s*.052,.154,-.149),Vector3(.11,.011,.051),ICE,Vector3(0,.331*s,0))
		_box(Vector3(s*.136,.128,0),Vector3(.049,.139,.107),INK)
		_box(Vector3(s*.146,.129,0),Vector3(.047,.101,.079),plate)
		_box(Vector3(s*.169,.138,0),Vector3(.012,.026,.069),stripe)
		_tube(Vector3(s*.062,.062,-.095),Vector3(s*.093,.062,-.144),.036,.036,SLATE,1,6)
		_box(Vector3(s*.104,.258,-.067),Vector3(.036,.034,.128),stripe,Vector3(.201,-.266*s,0))

	# Braced arms share the chest joint so the front hand stays on the rifle.
	_joint = Joint.CHEST
	for s in SIDES:
		var shoulder := Vector3(s*.235,.51,0)
		var elbow := Vector3(.331,.248,-.006) if s>0 else Vector3(-.216,.279,-.265)
		var grip := Vector3(.109,.417,-.278) if s>0 else Vector3(.077,.455,-.56)
		_tube(shoulder,elbow,.107,.082,NAVY)
		_mass(shoulder,Vector3(.121,.133,.141),shell,Vector3.ZERO,8)
		_box(shoulder+Vector3(s*.107,.003,0),Vector3(.025,.056,.121),stripe)
		_tube(shoulder.lerp(elbow,.42),shoulder.lerp(elbow,.61),.11,.104,plate)
		_mass(elbow,Vector3(.085,.091,.097),DARK)
		_tube(elbow,grip,.08,.055,SLATE)
		_tube(elbow.lerp(grip,.16),elbow.lerp(grip,.61),.091,.072,shell)
		_tube(elbow.lerp(grip,.61),elbow.lerp(grip,.72),.077,.073,INK)
		_mass(grip,Vector3(.075,.075,.089),INK)
		_box(grip+Vector3(s*.051,-.012,-.014),Vector3(.036,.057,.091),SLATE)
	_box(Vector3(.111,.478,-.159),Vector3(.096,.099,.196),DARK)
	_box(Vector3(.111,.492,-.416),Vector3(.091,.105,.383),INK)
	_box(Vector3(.111,.529,-.409),Vector3(.103,.059,.282),plate)
	_box(Vector3(.111,.515,-.643),Vector3(.084,.093,.234),SLATE)
	_box(Vector3(.111,.381,-.41),Vector3(.073,.173,.114),DARK,Vector3(.172,0,0))
	_box(Vector3(.111,.582,-.344),Vector3(.078,.038,.109),INK)
	_box(Vector3(.111,.617,-.344),Vector3(.075,.06,.044),SLATE)
	_box(Vector3(.111,.617,-.371),Vector3(.046,.038,.023),CYAN)
	for i in 5:
		_box(Vector3(.111,.529,-.565-i*.038),Vector3(.09,.03,.018),INK)
	_tube(Vector3(.111,.504,-.733),Vector3(.111,.504,-.92),.024,.024,INK,1,8)
	_tube(Vector3(.111,.504,-.864),Vector3(.111,.504,-.954),.036,.036,DARK,1,8)
	_joint = Joint.FLASH
	_spike(Vector3.ZERO,Vector3(0,0,-.329),.076,GOLD)
	for i in 5:
		_spike(Vector3.ZERO,Vector3(.117*cos(i*TAU/5),.116*sin(i*TAU/5),-.124),.048,AMBER)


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
	var y := hip-.097-lift*speed
	var flex := acos(clampf(Vector2(y,z).length()/(2*KNEE_LENGTH),0,1))
	var angle := atan2(-z,y)
	var ankle := speed*(.114*cos(t*TAU)-.95*sin(swing*PI))
	_pose(leg,lerpf(angle+flex,.095 if s==_side else .23,fall),0,s*(.117-.063*speed+.115*fall))
	_pose(leg+1,lerpf(-2*flex,-.27,fall))
	_pose(leg+2,ankle+flex-angle,-s*.164)


func animate(time: float, move: float, attack: float, hit: float, dead: float) -> void:
	var fall := smoothstep(.0,.93,dead)
	var speed := clampf(move,0,1)*(1-fall)
	var cycle := time*(2.09 if _infected else 1.88)+_phase
	var stride := cos(cycle*TAU)
	var breath := sin(time*3.2+_phase)
	var aim := 1.0-fall
	var kick := sin(attack*PI)*aim
	var rise := smoothstep(0,.24,attack)*(1-smoothstep(.24,.47,attack))*aim
	var slash := smoothstep(.21,.43,attack)*(1-smoothstep(.55,1,attack))*aim
	var hip := lerpf(.917+.007*breath,.893-.047*cos((cycle-.144)*TAU*2),speed)
	if _infected:
		hip -= .038+.055*slash
	_skeleton.position = Vector3(0,lerpf(hip,.212,fall)*_skeleton.scale.y,lerpf(.047 if _infected else 0.0,.22,fall))
	_skeleton.rotation = Vector3(1.527*fall,.22*_side*fall,-.14*_side*fall)
	_material.set_shader_parameter("hit", clampf(hit,0,1))
	for s in SIDES:
		_step(s,cycle,speed,hip,fall)
	if _infected:
		var pitch := -.238-.159*speed+.04*breath-.198*slash+.174*rise+.16*hit+.28*fall
		_pose(Joint.CHEST,pitch,.202*stride*speed+_side*(.55*rise-.54*slash),.077*stride*speed)
		_pose(Joint.HEAD,-pitch-.069,-.152*stride*speed + _side*(.36*slash-.34*rise),.054*breath)
		for s in SIDES:
			var arm := Joint.L_ARM if s < 0 else Joint.R_ARM
			var wind: float = .667*stride*speed*s*(1-kick)
			if s == _side:
				_pose(arm,.018+wind+.047*breath+.77*rise+1.912*slash,.43*s*slash,s*(.485-.17*speed+.985*rise-.191*slash))
				_pose(arm+1,.87+.177*speed-.28*wind+.26*rise-.65*slash,s*.275,0)
				_pose(arm+2,.139+.194*breath-.216*slash,0,s*.085)
			else:
				_pose(arm,-.192+wind-.59*slash+.05*breath,0,s*(.461+.409*kick))
				_pose(arm+1,.687-.256*wind+.247*speed,.38*s,-.06*s)
				_pose(arm+2,.13+.146*breath)
	else:
		_pose(Joint.CHEST,-.025-.045*speed+.015*breath+.078*kick+.147*hit,.074*stride*speed+.918*_side*fall,-.027*stride*speed)
		_pose(Joint.HEAD,-.053+.016*breath-.062*kick,-.056*stride*speed,.094)
		var flash := 1.0 if attack > 0 and attack<.32 and dead == 0 else .0001
		_skeleton.set_bone_pose_scale(Joint.FLASH,Vector3.ONE*flash)
