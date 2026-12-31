extends Node3D

# World coordinates in the source take are metres, Y up. This node is the
# inverse of the sampled eye so it can also live directly under a player
# Camera3D. It never changes the host camera, input, ammo or combat events.
const Bank = preload("res://model_bank.gd")
const Grips = preload("res://armory/grips.gd").PIECES
const Entries = preload("res://armory/tables.gd").ENTRIES
const RATE = 24.
const FULL = "Preview"
const COUNT = 47 # Root through Grip.L. Legs have no weights in the arm mesh.
static var _rigs = {}
static var _recent = []
static var _anatomy = {}
static var _detail = {}
static var _detail_recent = []
static var _lights = {}
static var _suit: ShaderMaterial
var code = ""
var entry = {}
var frame = 1.
# Optional outgoing take, in the same rig. Blend bone-local translations
# and orientations so a buffered cut can interrupt the draw mid-grip.
var blend_frame:=1.
var blend_weight:=0.
var sight = 0.
var lens = 66.
var clip_near = .048
var _skeleton: Skeleton3D
var _graph = {}
var _weights = PackedFloat32Array()
var _world: Array[Transform3D] = []
var _mounts = []
var _span = {}
# An optional second time for independent left and right triggers.
var _limb=PackedByteArray()
var _left_frame=0.

static func has(key: String) -> bool:
	return Bank.directory("fp_motion").keys.has(key)

static func info(key: String) -> Dictionary:
	var records = Bank.directory("fp_motion").keys
	return records[key][3] if key in records else {}

static func _read(group: String, key: String) -> Dictionary:
	var book = Bank.directory(group)
	if key not in book.keys: return {}
	var rec = book.keys[key]
	var file = FileAccess.open(Bank.packet_name(group), FileAccess.READ)
	if not file: return {}
	file.seek(int(book.start) + int(rec[0]))
	var raw = file.get_buffer(int(rec[1])).decompress(int(rec[2]), FileAccess.COMPRESSION_ZSTD)
	if raw.size() != int(rec[2]): return {}
	return {"raw":raw, "info":rec[3]}

static func _v(d, i = 0) -> Vector3:
	return Vector3(d[i], d[i+1], d[i+2])

static func _seat(d) -> Transform3D:
	return Transform3D(Basis(_v(d),_v(d,3),_v(d,6)),_v(d,9))

static func _arms(key: String, region: Array):
	if key in _recent: _recent.erase(key)
	_recent.append(key)
	if key in _rigs: return _rigs[key]
	if _anatomy.is_empty():
		_anatomy = Bank.directory("people").keys.P000[3]
	var actor = Bank.fetch(key)
	if actor.is_empty(): return {}
	var data: PackedByteArray = actor.raw
	var total = int(actor.info.n)
	var first = int(region[0])
	var n = int(region[1])
	var start = int(region[2])
	var ix = int(region[3])
	var skin_base = 48*total + int(actor.info.ix)*4
	var a = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = Bank._array(data, 12*first, n, 3, TYPE_PACKED_VECTOR3_ARRAY)
	a[Mesh.ARRAY_NORMAL] = Bank._array(data, 12*total+12*first, n, 3, TYPE_PACKED_VECTOR3_ARRAY)
	a[Mesh.ARRAY_COLOR] = Bank._array(data, 24*total+16*first, n, 4, TYPE_PACKED_COLOR_ARRAY)
	a[Mesh.ARRAY_TEX_UV] = Bank._array(data, 40*total+8*first, n, 2, TYPE_PACKED_VECTOR2_ARRAY)
	var index = data.slice(48*total+4*start, 48*total+4*(start+ix)).to_int32_array()
	for k in ix: index[k] -= first
	a[Mesh.ARRAY_INDEX] = index
	a[Mesh.ARRAY_BONES] = data.slice(skin_base+16*first,skin_base+16*(first+n)).to_int32_array()
	skin_base += 16*total
	a[Mesh.ARRAY_WEIGHTS] = data.slice(skin_base+16*first,skin_base+16*(first+n)).to_float32_array()
	# Bind-space anchors keep the cloth texture fixed on moving joints.
	a[Mesh.ARRAY_CUSTOM0] = data.slice(12*first,12*(first+n)).to_float32_array()
	a[Mesh.ARRAY_CUSTOM1] = data.slice(12*(total+first),12*(total+first+n)).to_float32_array()
	var flags = Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	flags |= Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	var surface = ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
	var skin = Skin.new()
	var rest: Array[Transform3D] = []
	var bind: Array[Transform3D] = []
	for i in COUNT:
		var d = actor.info.rest[i]
		var q = Quaternion(d[3], d[4], d[5], d[6]).normalized()
		var local = Transform3D(Basis(q), _v(d))
		var parent = int(_anatomy.parents[i])
		rest.append(local)
		bind.append(bind[parent]*local if parent>=0 else local)
		skin.add_bind(i,bind[i].affine_inverse())
	_rigs[key] = {"mesh":surface, "skin":skin, "rest":rest}
	while _recent.size()>4: _rigs.erase(_recent.pop_front())
	return _rigs[key]

static func _effect(key: String):
	if key in _detail_recent: _detail_recent.erase(key)
	_detail_recent.append(key)
	if key in _detail: return _detail[key]
	var data = _read("fp_detail",key)
	if data.is_empty(): return null
	_detail[key] = Bank.unpack(data.raw,0,int(data.info[0]),int(data.info[1]))
	while _detail_recent.size()>12: _detail.erase(_detail_recent.pop_front())
	return _detail[key]

static func _spark(style):
	if style not in _lights:
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.albedo_color = Color(1.2,1.2,1.2,1.) if style==1 else Color(1.,1.,1.,1.)
		_lights[style] = mat
	return _lights[style]

# A fixed magwell can share a bank surface with a moving magazine. Reuse
# the vertex data and split only when the authored animation requires it.
static func _section(mesh: ArrayMesh, start: int, count: int):
	if start==0 and count==mesh.surface_get_array_index_len(0): return mesh
	var a = mesh.surface_get_arrays(0)
	a[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX].slice(start,start+count)
	var part = ArrayMesh.new()
	part.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return part

func show_asset(key: String) -> Error:
	if not has(key): return ERR_DOES_NOT_EXIST
	if key == code: return OK
	var source = _read("fp_motion",key)
	if source.is_empty(): return ERR_FILE_CORRUPT
	var raw: PackedByteArray = source.raw
	var offset = 4+raw.decode_u32(0)
	var graph = JSON.parse_string(raw.slice(4,offset).get_string_from_utf8())
	if not graph is Dictionary: return ERR_FILE_CORRUPT
	var actor = _arms(source.info.rig, graph.arms)
	if actor.is_empty(): return ERR_FILE_CORRUPT
	var spec = Entries.get(key,{})
	var accent = Color.hex((int(spec.get("paint",0xffb655))<<8)+255)
	var finish = Bank.finish(0,spec.get("gold",false),accent,spec.get("hero",false))
	var stock = Bank.get_model(key) if not graph.parts.is_empty() else {}
	var pending = []
	for mount in graph.parts:
		var part = mount[0]
		if part not in stock.parts: return ERR_FILE_CORRUPT
		var mesh = _section(stock.parts[part],int(mount[2]),int(mount[3]))
		var seat = _seat(Grips[key][part[0]].frame)
		pending.append([mesh,finish,int(mount[1]),seat])
	for extra in graph.extras:
		var mesh = _effect(extra[0])
		if not mesh: return ERR_FILE_CORRUPT
		var style = int(extra[2])
		pending.append([mesh,finish if style==0 else _spark(style),int(extra[1]),Transform3D.IDENTITY])
	if _skeleton: _skeleton.free()
	_mounts.clear()
	code = key
	entry = source.info
	_span = {FULL:[1,int(entry.frames)]}
	for clip in entry.clips: _span[clip.key] = [int(clip.start),int(clip.end)]
	_graph = graph
	_weights = raw.slice(offset).to_float32_array()
	_world.resize(_graph.joints.size())
	_limb.resize(_graph.joints.size())
	var left=_anatomy.names.find("Shoulder.L")
	var right=_anatomy.names.find("Shoulder.R")
	for i in _graph.joints.size():
		var parent=int(_graph.joints[i][0])
		_limb[i]=2 if i==left else 1 if i==right else _limb[parent] if parent>=0 else 0
	_skeleton = Skeleton3D.new()
	add_child(_skeleton)
	for i in COUNT:
		_skeleton.add_bone(_anatomy.names[i])
		if i>0: _skeleton.set_bone_parent(i,int(_anatomy.parents[i]))
		_skeleton.set_bone_rest(i,actor.rest[i])
	_skeleton.reset_bone_poses()
	if not _suit:
		_suit = ShaderMaterial.new()
		_suit.shader = preload("res://hand_fabric.gdshader")
		Bank.apply_detail(_suit)
	var body = Bank.instance(_skeleton,actor.mesh,_suit)
	body.skeleton = NodePath("..")
	body.skin = actor.skin
	body.custom_aabb = AABB(Vector3(-1.2,0.,-1.),Vector3(2.4,2.5,3.))
	for item in pending:
		var mesh = Bank.instance(_skeleton,item[0],item[1])
		_mounts.append([mesh,item[2],item[3]])
	sample_take("aim",.5)
	return OK

func span(key: String) -> Array:
	return _span.get(key,[])

func _read_v(offset: int, a: int, b: int, u: float) -> Vector3:
	if offset<0: return _v(_weights,-1-offset)
	return _v(_weights,offset+3*a).lerp(_v(_weights,offset+3*b),u)

func _quat(j: int) -> Quaternion:
	return Quaternion(_weights[j],_weights[j+1],_weights[j+2],_weights[j+3]).normalized()

func _read_q(offset: int, a: int, b: int, u: float) -> Quaternion:
	if offset<0: return _quat(-1-offset)
	return _quat(offset+4*a).slerp(_quat(offset+4*b),u)

func _fov(offset: int, a: int, b: int, u: float) -> float:
	if offset<0: return _weights[-1-offset]
	return lerpf(_weights[offset+a],_weights[offset+b],u)

func sample_take(key:String,progress:float,aim:float=0.,camera_fov:float=0.,scale_z:float=1.) -> bool:
	if key not in _span: return false
	var bounds = _span[key]
	sample_frame(lerpf(bounds[0],bounds[1],clampf(progress,0.,1.)),aim,camera_fov,scale_z)
	return true

# Use a steady chest and eye, then sample each shoulder, elbow, wrist, grip
# and magazine on its own clock. Otherwise the recoil in the right-hand
# demonstration also moves the idle left pistol by about two centimetres.
func sample_pair(right_at:float,left_at:float,aim:float,camera_fov:float,scale_z:float):
	_left_frame=clampf(left_at,1.,float(entry.frames))
	sample_frame(right_at,aim,camera_fov,scale_z)
	_left_frame=0.

func sample_frame(at:float,aim:float=0.,camera_fov:float=0.,scale_z:float=1.):
	if not _skeleton: return
	frame = clampf(at,1.,float(entry.frames))
	sight = clampf(aim,0.,1.)
	var a = floori(frame)-1
	var b = mini(a+1,int(entry.frames)-1)
	var u = frame-1.-a
	var source=floori(blend_frame)-1
	var source_next=mini(source+1,int(entry.frames)-1)
	var fraction=blend_frame-source-1.
	var alt=floori(_left_frame)-1
	var alt_next=mini(alt+1,int(entry.frames)-1)
	var frac=_left_frame-1.-alt
	var middle=(_span.aim[0]+_span.aim[1])*.5-1. if alt>=0 else 0.
	var rest=floori(middle)
	for i in _world.size():
		var c = _graph.joints[i]
		var limb=_limb[i] if alt>=0 else 1
		var first=a if limb==1 else alt if limb==2 else rest
		var second=b if limb==1 else alt_next if limb==2 else rest+1
		var w=u if limb==1 else frac if limb==2 else middle-rest
		var pos = _read_v(int(c[1]),first,second,w)
		var rot = _read_q(int(c[2]),first,second,w)
		if blend_weight>0.:
			pos=pos.lerp(_read_v(int(c[1]),source,source_next,fraction),blend_weight)
			rot=rot.slerp(_read_q(int(c[2]),source,source_next,fraction),blend_weight)
		var local = Transform3D(Basis(rot),pos)
		if i<COUNT:
			_skeleton.set_bone_pose_position(i,pos)
			_skeleton.set_bone_pose_rotation(i,rot)
		else:
			local.basis = local.basis.scaled_local(_read_v(int(c[3]),first,second,w))
		var parent = int(c[0])
		_world[i] = _world[parent]*local if parent>=0 else local
	for record in _mounts:
		var target: MeshInstance3D = record[0]
		var world = _world[record[1]] if record[1]>=0 else Transform3D.IDENTITY
		target.visible = world.basis.x.length_squared()>.0000001
		if target.visible: target.transform = world*record[2]
	var h = _graph.cameras[0]
	var s = _graph.cameras[1]
	var view = _world[int(h[0])].interpolate_with(_world[int(s[0])],sight)
	lens = lerpf(_fov(int(h[1]),a,b,u),_fov(int(s[1]),a,b,u),sight)
	clip_near = lerpf(h[2],s[2],sight)
	# Counteract the host FOV when parented to a gameplay camera so the
	# world and hit test can stay in their own unchanged projection.
	var xy = scale_z
	if camera_fov>0.: xy *= tan(deg_to_rad(camera_fov)*.5)/tan(deg_to_rad(lens)*.5)
	transform = Transform3D(Basis.from_scale(Vector3(xy,xy,scale_z)),Vector3.ZERO)*view.affine_inverse()

# Apply the small additional recoil about a single wrist. The shot track
# still owns the elbow, slide and fingers. Update child sockets in the same
# pass so the flash and tracer follow the barrel even with split triggers.
func wrist_kick(side:int,travel:float,radians:float):
	var wrist=10 if side==0 else 30
	var origin=_world[wrist].origin
	var eye=transform.affine_inverse()
	var twist=Basis(eye.basis.x.normalized(),radians)
	var kick=Transform3D(twist,origin-twist*origin+eye.basis.z*travel)
	var joint=_world[int(_graph.joints[wrist][0])].affine_inverse()*kick*_world[wrist]
	_skeleton.set_bone_pose_position(wrist,joint.origin)
	_skeleton.set_bone_pose_rotation(wrist,joint.basis.get_rotation_quaternion())
	for i in range(wrist,_world.size()):
		if _limb[i]==side+1: _world[i]=kick*_world[i]
	for record in _mounts:
		if record[1]>=0 and _limb[record[1]]==side+1:
			record[0].transform=kick*record[0].transform
