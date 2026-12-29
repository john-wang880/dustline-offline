extends Node3D
# Independent, silent 3D effects. All placements and beam lengths are in
# world metres. Manual setup/seek never reads an engine or gameplay clock.
const Bank = preload("res://model_bank.gd")
const GROUP = "skill_fx"
const KEYS = ["whirl","howl","snare","block","gate_out","gate_in","ward","evolve","beam"]
const RATE = 24.
const LIGHT = """
shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(1.0);

varying vec2 across;

void vertex() {
	// The authored filaments can be just 3 mm wide. Expand their local
	// cross sections by a bounded fraction of a pixel, never a full quad.
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	mat3 basis = mat3(MODELVIEW_MATRIX);
	vec3 side = normalize(basis * NORMAL);
	float pixel = max(-eye.z, 0.) * 2.0 / (PROJECTION_MATRIX[1][1] * VIEWPORT_SIZE.y);
	eye.xy += side.xy * min(0.040, pixel*2.15*UV.y);
	POSITION = PROJECTION_MATRIX * eye;
	across = side.xy;
}

void fragment() {
	vec3 normal = normalize(NORMAL);
	float rim = 1.0 - abs(dot(normal, VIEW));
	float energy = UV.x;
	vec3 base = COLOR.rgb;
	if (!OUTPUT_IS_SRGB) base = pow(max(base, vec3(0.0)), vec3(2.2));
	vec3 light = base * (1.12 + 0.14 * energy + 0.08 * rim);
	light += vec3(0.15 * energy * energy);
	ALBEDO = light * tint.rgb;

	// Protect the sight line at close range. Depth test still applies, so
	// distant effects behind walls never bleed through foreground cover.
	float depth = max(0.0, -VERTEX.z);
	vec2 delta = (SCREEN_UV - vec2(0.5)) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0);
	float disk = smoothstep(0.027, 0.145, length(delta));
	float reserve = clamp(0.012 * VIEWPORT_SIZE.y, 6.5, 10.0) / VIEWPORT_SIZE.y;
	float centre = smoothstep(reserve, reserve + 0.018, length(delta));
	float clear = min(centre, mix(disk, 1.0, smoothstep(1.7, 4.7, depth)));
	float near_fade = smoothstep(0.22, 1.04, depth);
	float core = 1.0-smoothstep(0.14, 0.96, length(across));
	float film = UV.y <= 0.001 ? 0.55+0.55*rim : 0.14+0.82*core*core;
	ALPHA = clamp(COLOR.a * film * tint.a * near_fade * clear, 0.0, 1.0);
}
"""

static var _meshes = {}
static var _takes = {}
static var _shader: Shader
static var _default_material: ShaderMaterial

var key = ""
var phase = 0.
var frame = 0.
var _meta = {}
var _track = PackedFloat32Array()
var _pieces = []
var _size = Vector3.ONE
var _shift = Vector3.ZERO
var _hold = false
var _travel = 1.
var _gap = .12
var _lengths = Vector2.ZERO
var _elapsed = 0.
var _seconds = 0.
var _pending_place = false

func _init():
	set_process(false)

func _enter_tree():
	if _pending_place:
		global_transform = transform
		_pending_place = false

static func _read(tag: String) -> Dictionary:
	var book = Bank.directory(GROUP)
	if tag not in book.keys: return {}
	var row = book.keys[tag]
	var file = FileAccess.open(Bank.packet_name(GROUP),FileAccess.READ)
	if not file: return {}
	file.seek(int(book.start)+int(row[0]))
	var raw = file.get_buffer(int(row[1])).decompress(int(row[2]),FileAccess.COMPRESSION_ZSTD)
	if raw.size()!=int(row[2]): return {}
	return {"info":row[3],"raw":raw}

static func _surface(tag: String) -> ArrayMesh:
	if tag not in _meshes:
		var block = _read(tag)
		if block.is_empty(): return null
		_meshes[tag] = Bank.unpack(block.raw,0,int(block.info[0]),int(block.info[1]))
	return _meshes[tag]

static func preload_effect(effect: String) -> bool:
	if effect not in KEYS: return false
	if effect in _takes: return true
	var block = _read(effect)
	if block.is_empty(): return false
	for part in block.info.parts:
		if not _surface(part[0]): return false
	_takes[effect] = {"meta":block.info,"track":block.raw.to_float32_array()}
	return true

static func _paint(tint: Color) -> ShaderMaterial:
	if not _shader:
		_shader = Shader.new()
		_shader.code = LIGHT
	if tint==Color.WHITE and _default_material: return _default_material
	var mat = ShaderMaterial.new()
	mat.shader = _shader
	mat.set_shader_parameter("tint",tint)
	if tint==Color.WHITE: _default_material=mat
	return mat

# Manual mode. The caller owns the clock and the node's lifetime.
func setup(effect: String, options: Dictionary = {}) -> bool:
	if not preload_effect(effect): return false
	set_process(false)
	for p in _pieces: p[0].free()
	_pieces.clear()
	key = effect
	_meta = _takes[key].meta
	_track = _takes[key].track
	_hold = _meta.has("hold") and options.get("hold",true)
	_shift = Vector3.ZERO
	_travel = clampf(options.get("travel",1.),0.,1.)
	var h = maxf(.01,options.get("height",1.85))/1.85
	var radius = float(_meta.radius)
	var radial = maxf(.001,options.get("radius",radius*h))/radius if radius>0. else h
	_size = Vector3(radial,h,radial)
	if key in ["howl","whirl","evolve","gate_out","gate_in"]: _shift.y = .014
	if key=="block":
		_size.z = h
		_shift = Vector3(0.,-.25*h*clampf(options.get("crouch",0.),0.,1.),options.get("distance",.70))
	elif key=="snare":
		_size = Vector3.ONE*radial
	elif key=="beam":
		_size = Vector3.ONE*maxf(.001,options.get("radius",.038))/.038
		_gap = maxf(0.,options.get("spacing",.12))
		var distance = maxf(0.,options.get("length",_meta.length))
		_lengths = options.get("lengths",Vector2.ONE*distance)
		_lengths = _lengths.max(Vector2.ZERO)
	var tint: Color = options.get("tint",Color.WHITE)
	tint.a *= clampf(options.get("opacity",1.),0.,1.)
	var material = _paint(tint)
	for part in _meta.parts:
		var role = part[1]
		if role=="aid" and not options.get("aid",true): continue
		if role in ["spark","ripple"] and not options.get("impact",true): continue
		var item = MeshInstance3D.new()
		item.mesh = _meshes[part[0]]
		item.material_override = material
		item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		item.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		item.ignore_occlusion_culling = false
		add_child(item)
		_pieces.append([item,role,int(part[2])])
	_elapsed = 0.
	_seconds = 0.
	seek(0.)
	return true

# The authored tracks face +Z and put the left port on +X.
func place(at: Vector3, forward: Vector3 = Vector3.FORWARD) -> void:
	var direction = forward
	if key not in ["beam","snare"]: direction.y = 0.
	var z = Vector3.FORWARD if direction.is_zero_approx() else direction.normalized()
	var x = Vector3.UP.cross(z).normalized()
	if x.is_zero_approx(): x=Vector3.LEFT
	var pose = Transform3D(Basis(x,z.cross(x),z),at)
	if is_inside_tree(): global_transform = pose
	else:
		transform = pose
		_pending_place = true

func set_lengths(left: float, right: float) -> void:
	_lengths = Vector2(maxf(0.,left),maxf(0.,right))
	if key=="beam": seek(phase)

func _xyz(i: int) -> Vector3:
	return Vector3(_track[i],_track[i+1],_track[i+2])

func _rotation(i: int) -> Quaternion:
	return Quaternion(_track[i+3],_track[i+4],_track[i+5],_track[i+6]).normalized()

func _time(u: float) -> float:
	if not _hold: return lerpf(_meta.first,_meta.last,u)
	var window = _meta.hold
	if u<.14: return lerpf(_meta.first,window[0],u/.14)
	if u>.84: return lerpf(window[1],_meta.last,(u-.84)/.16)
	return lerpf(window[0],window[1],(u-.14)/.70)

# Keep the two cores independent. Shared pressure rings stop at the nearer
# impact so a pulse cannot continue through a closed lane.
func _beam(role: String, local: Transform3D) -> Transform3D:
	if role in ["left","right"]:
		var left = role=="left"
		var distance = _lengths.x if left else _lengths.y
		local.origin = Vector3(_gap*(.5 if left else -.5),0.,0.)
		local.basis = local.basis.scaled_local(Vector3(_size.x,distance/_meta.length,_size.x))
	else:
		var distance = minf(_lengths.x,_lengths.y)
		if distance==0.:
			distance=maxf(_lengths.x,_lengths.y)
			local.origin.x = _gap*(.5 if _lengths.x>0. else -.5)
		if role=="pulse": local.origin.z *= distance/_meta.length
		local.basis = local.basis.scaled_local(_size)
	return local

func seek(progress: float) -> void:
	if key=="": return
	phase = clampf(progress,0.,1.)
	frame = _time(phase)
	var offset: float = frame-_meta.first
	var a = floori(offset)
	var b = mini(int(_meta.last-_meta.first),a+1)
	var w = offset-a
	for p in _pieces:
		var item: MeshInstance3D = p[0]
		var role: String = p[1]
		var j: int = p[2]+10*a
		var k: int = p[2]+10*b
		var size = _xyz(j+7).lerp(_xyz(k+7),w)
		item.visible = phase>0. and phase<1. and size.length_squared()>.000001
		if not item.visible: continue
		var pos = _xyz(j).lerp(_xyz(k),w)
		var rot = _rotation(j).slerp(_rotation(k),w)
		var local = Transform3D(Basis(rot).scaled_local(size),pos)
		if key=="beam":
			if _lengths==Vector2.ZERO or (role=="left" and _lengths.x==0.) or (role=="right" and _lengths.y==0.):
				item.visible=false
				continue
			item.transform = _beam(role,local)
		else:
			if key=="snare": local.origin *= _travel
			item.transform = local.scaled(_size).translated(_shift)

# The authoring take has one reference strike near the left shoulder.
# Use the measured incoming direction to place the flash on this block.
func block_flash(impact: Vector2, active: bool) -> void:
	if key!="block": return
	for part in _pieces:
		if part[1]=="face": continue
		var piece: MeshInstance3D=part[0]
		if not active:
			piece.visible=false
		elif piece.visible:
			piece.position.x=impact.x
			piece.position.y=impact.y

static func spawn(host: Node, effect: String, at: Vector3, forward: Vector3 = Vector3.FORWARD,
		duration: float = 0., options: Dictionary = {}):
	var node = new()
	if not node.setup(effect,options):
		node.free()
		return null
	host.add_child(node)
	node.place(at,forward)
	node._seconds = duration if duration>0. else (node._meta.last-node._meta.first)/RATE
	node.set_process(true)
	return node

func _process(delta: float):
	if _seconds<=0.:
		set_process(false)
		return
	_elapsed += delta
	seek(_elapsed/_seconds)
	if phase>=1.:
		set_process(false)
		queue_free()
