extends Node3D

# All dimensions below are in model space. The rig scales with vertical FOV
# so a change in camera zoom brings the sight up without crossing the near plane.
const BLACK := 0x111922
const CARBON := 0x222D37
const GUN := 0x354351
const METAL := 0x626F7C
const STEEL := 0x9EA9AE
const IVORY := 0xEADFC8
const BONE := 0xFFF1D6
const RED := 0xEE3A25
const OXIDE := 0x982B23
const RUBBER := 0x192128
const CYAN := 0x3AF4FA
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const O := Vector3.ZERO

var _vertices := PackedVector3Array()
var _colors := PackedColorArray()
var _opaque := StandardMaterial3D.new()
var _weapons := {}
var _slide: MeshInstance3D
var _mag: MeshInstance3D
var _pistol_mag: MeshInstance3D
var _knife_hand: MeshInstance3D
var _talons := []
var _mutant_arms := []
var _sword_arm: MeshInstance3D
const GRIP_WRIST := Vector3(0.381,-1.356,0.712)
var _attacker := 0
var _prev_melee := 0.0
var _flashes := {}
var _left_hands := {}
var _current := ""
var _phase := 0.0
var _draw := 0.0

func _ready() -> void:
	_opaque.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_opaque.vertex_color_use_as_albedo = true
	_opaque.vertex_color_is_srgb = true
	_opaque.cull_mode = BaseMaterial3D.CULL_DISABLED
	_opaque.disable_fog = true
	for id in ["rifle", "pistol", "knife", "claws"]:
		var rig := Node3D.new()
		add_child(rig)
		_weapons[id] = rig
		rig.visible = false
		match id:
			"rifle": _rifle(rig)
			"pistol": _pistol(rig)
			"knife": _knife(rig)
			"claws": _claws(rig)
	update_view(0.0, 0.0, "rifle", 0, 0, 0, 0, 0, 0)

# Bake a warm key, sky fill and hard edge glints once per face. This keeps the
# viewmodel legible in shade without an extra viewport or any world shadows.
func _shade(rgb: int, n: Vector3) -> Color:
	var paint := Color.hex((rgb << 8) | 255)
	if rgb == CYAN or rgb >= 0xFFFA00 or rgb == 0xFF4C29:
		return paint
	var sun := maxf(0.0, n.dot(Vector3(-0.61, 0.77, -0.19)))
	var spec := pow(maxf(n.dot(Vector3(-0.68, 0.63, 0.38)), 0.0), 14.0)
	var warm := maxf(0.0, -n.y)
	var diffuse := 0.66 + 0.56 * sun + 0.095 * n.y
	var c := paint * Color(diffuse + 0.06 * warm, diffuse + 0.035, diffuse + 0.135 - 0.12 * sun)
	c += Color(0.35, 0.31, 0.24) * spec
	c += Color(0.05, 0.08, 0.103) * maxf(0.0, n.y)
	c.a = 1.0
	return c.clamp()

func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_vertices.append(a)
	_vertices.append(b)
	_vertices.append(c)
	_colors.append(tint)
	_colors.append(tint)
	_colors.append(tint)

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_tri(a, b, c, tint)
	_tri(a, c, d, tint)

func _commit(parent: Node3D, opacity: float = 1.0) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_COLOR] = _colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := _opaque
	if opacity < 1.0:
		mat = _opaque.duplicate()
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = opacity
	model.material_override = mat
	parent.add_child(model)
	_vertices = PackedVector3Array()
	_colors = PackedColorArray()
	return model

# Extrude a clockwise or counter-clockwise polygon, cutting real chamfers
# between the broad face and sides. The outline need not be convex.
func _extrude(rgb: int, p: Vector3, u: Vector3, v: Vector3, n: Vector3, depth: float, xy: Array, bevel: float) -> void:
	var path := PackedVector2Array()
	for i in range(0, xy.size(), 2):
		path.append(Vector2(xy[i], xy[i+1]))
	if Geometry2D.is_polygon_clockwise(path):
		path.reverse()
	var inset := PackedVector2Array()
	var count := path.size()
	var b := minf(depth * 0.48, bevel)
	for i in count:
		var a := (path[i] - path[i-1]).normalized()
		var d := (path[(i+1)%count] - path[i]).normalized()
		var inward := Vector2(-a.y-d.y, a.x+d.x) / maxf(0.3, 1.0 + a.dot(d))
		inset.append(path[i] + inward * b)
	var indices := Geometry2D.triangulate_polygon(inset)
	for sign_dir in [-1.0, 1.0]:
		var normal := n * float(sign_dir)
		var base := p + normal * (depth * 0.5)
		var face := PackedVector3Array()
		for pt in inset:
			face.append(base + u * pt.x + v * pt.y)
		var tint := _shade(rgb, normal)
		for k in range(0, indices.size(), 3):
			_tri(face[indices[k]], face[indices[k+1]], face[indices[k+2]], tint)
		for i in count:
			var j := (i+1) % count
			var delta := (path[j] - path[i]).normalized()
			var side := u * delta.y - v * delta.x
			var a := base + u * path[i].x + v * path[i].y - normal*b
			var d := base + u * path[j].x + v * path[j].y - normal*b
			if b > 0:
				_quad(a, d, face[j], face[i], _shade(rgb, (side + normal).normalized()))
			if sign_dir > 0:
				var across := n*(depth-2*b)
				_quad(a, d, d-across, a-across, _shade(rgb, side))

func _panel(rgb: int, width: float, zy: Array, bevel: float = 0.025, x: float = 0) -> void:
	_extrude(rgb, X*x, Z, Y, X, width, zy, bevel)

func _box(rgb: int, x: float, y: float, z: float, width: float, height: float, length: float, bevel: float = 0.02) -> void:
	var l := length * 0.5
	var h := height * 0.5
	_extrude(rgb, Vector3(x,y,z), Z,Y,X,width,[-l,-h,l,-h,l,h,-l,h], minf(bevel, minf(l,h)*0.95))

func _tube(rgb: int, a: Vector3, b: Vector3, r: float, end: float = -1, sides: int = 10) -> void:
	var n := (b-a).normalized()
	var u := n.cross(X if absf(n.x) < 0.9 else Y).normalized()
	var v := n.cross(u)
	var r2 := r if end < 0 else end
	var slope := (r-r2)/maxf(0.0001, a.distance_to(b))
	var back := _shade(rgb,-n)
	var front := _shade(rgb,n)
	var prev := u*cos(PI / sides) - v*sin(PI / sides)
	for i in sides:
		var angle := TAU * (i + 0.5) / sides
		var cur := u*cos(angle)+v*sin(angle)
		var mid := (prev+cur).normalized()
		_quad(a+prev*r,a+cur*r,b+cur*r2,b+prev*r2,_shade(rgb,(mid+n*slope).normalized()))
		_tri(a,a+prev*r,a+cur*r,back)
		if r2 > 0.001:
			_tri(b,b+prev*r2,b+cur*r2,front)
		prev = cur

func _barrel(rgb: int, start: float, stop: float, radius: float, y: float = 0.0) -> void:
	_tube(rgb,Vector3(0,y,start),Vector3(0,y,stop),radius,-1,12)

func _bolt(x: float, y: float, z: float, size: float = 0.067) -> void:
	var p := Vector3(x,y,z)
	_tube(BLACK,p+X*0.01,p-X*0.012,size,-1,10)
	_tube(METAL,p-X*0.012,p-X*0.025,size*0.74,-1,8)
	_tube(BLACK,p-X*0.025,p-X*0.028,size*0.42,-1,6)

func _slash(rgb: int, x: float, y: float, z: float, h: float, w: float, skew: float = -0.12) -> void:
	_panel(rgb,0.01,[z,y,z+w,y,z+w+skew,y+h,z+skew,y+h],0,x)

func _rifle(rig: Node3D) -> void:
	# Ported muzzle brake and free-floating barrel.
	_barrel(BLACK,-7.08,-5.15,0.201)
	_barrel(GUN,-7.16,-6.15,0.27)
	_barrel(CARBON,-7.16,-7.04,0.306)
	_barrel(CARBON,-6.32,-6.08,0.31)
	_barrel(RED,-6.18,-6.025,0.316)
	_barrel(BLACK,-6.02,-5.92,0.3)
	for i in 4:
		_box(BLACK,-0.246,0,-6.91+i*0.15,0.072,0.21,0.102,0.01)
		_box(BLACK,0,0.254,-6.91+i*0.15,0.21,0.044,0.102,0.01)
	_barrel(GUN,-5.7,-5.33,0.325)
	_barrel(METAL,-5.62,-5.53,0.355)
	_panel(BLACK,0.8,[-5.45,-0.25,-5.14,-0.53,-2.15,-0.53,-2.15,0.45,-5.42,0.45],0.075)
	_panel(RED,0.89,[-5.38,0.25,-5.1,-0.42,-4.63,-0.42,-4.85,0.5,-5.27,0.5],0.045)
	_panel(IVORY,0.922,[-4.96,0.5,-4.69,-0.32,-4.26,-0.32,-4.11,-0.16,-2.05,-0.16,-2.05,0.48],0.05)
	for i in 5:
		var f := -4.79+i*0.44
		_panel(CARBON,0.018,[f,0.305,f+0.077,0.065,f+0.37,0.065,f+0.3,0.305],0.008,-0.464)
		_slash(BLACK,-0.476,0.136,f+0.087,0.151,0.255,-0.049)
		_slash(METAL,-0.477,0.08,f+0.109,0.028,0.22,-0.007)
	_bolt(-0.462,0.09,-2.372)
	_bolt(-0.449,0.16,-5.146)
	_panel(GUN,0.884,[-4.1,-0.172,-2.49,-0.172,-2.49,-0.45,-3.99,-0.45],0.032)
	for i in 8:
		_box(CARBON,-0.46,-0.32,-3.99+i*0.19,0.1,0.22,0.1)
	_box(BLACK,0,0.48,-4.05,0.508,0.118,2.77)
	for i in 14:
		_box(GUN,0,0.58,-5.35+i*0.2,0.56,0.131,0.13,0.027)
	# Folding fore-sight with luminous pin.
	_box(CARBON,0,0.69,-5.12,0.59,0.19,0.38)
	for side in [-1,1]:
		_box(GUN,side*0.225,0.875,-5.12,0.104,0.381,0.28)
	_box(BLACK,0,0.869,-5.12,0.096,0.253,0.16)
	_box(CYAN,0,0.963,-5.03,0.068,0.067,0.025,0)
	# Structural receiver, angled magwell, curved box magazine and stock.
	_panel(BLACK,0.959,[-2.71,0.46,-2.69,-0.61,-2.39,-0.915,-1.18,-0.915,-1.0,-0.63,1.5,-0.63,1.78,0.045,1.32,0.52],0.084)
	_commit(rig)
	_panel(GUN,0.74,[-2.41,-0.74,-2.59,-1.81,-2.95,-2.97,-1.98,-3.14,-1.54,-1.81,-1.38,-0.74],0.059)
	for i in 3:
		_panel(CARBON,0.06,[-2.22+i*0.27,-0.932,-2.39+i*0.27,-1.81,-2.68+i*0.27,-2.8,-2.52+i*0.27,-2.8,-2.24+i*0.27,-1.82,-2.077+i*0.27,-0.93],0.017,-0.36)
	_panel(RED,0.8,[-2.8,-2.44,-2.98,-2.99,-1.97,-3.14,-1.8,-2.6],0.024)
	_mag = _commit(rig)
	_box(GUN,0,-0.55,0.49,0.59,0.29,1.52)
	_panel(CARBON,0.594,[0.01,-0.61,0.65,-2.09,1.452,-2.09,0.87,-0.61],0.052)
	_panel(GUN,0.988,[1.29,0.42,1.19,-0.354,4.44,-1.04,4.44,0.42],0.087)
	_panel(BLACK,1.061,[1.98,0.32,2.32,-0.264,4.48,-0.33,4.48,0.34],0.057)
	_panel(RED,1.137,[1.46,0.403,1.627,0.058,2.21,0.058,2.54,0.568,1.635,0.568],0.049)
	_panel(IVORY,1.162,[2.575,0.56,2.237,0.054,2.743,-0.195,4.49,-0.195,4.49,0.49],0.053)
	_box(BLACK,0,0.58,2.142,0.916,0.113,0.844,0.032)
	for i in 4:
		_box(GUN,0,0.651,1.783+i*0.195,0.806,0.084,0.12,0.025)
	_box(BLACK,0,0.685,2.111,0.42,0.043,0.68,0.015)
	for k in 2:
		_extrude(IVORY,Y*0.712+Z*(1.83+k*0.259),X,Z,Y,0.014,[-0.138,0.138,0,0,0.138,0.138,0.138,0.22,0,0.093,-0.138,0.22],0)
	# A red engine cover with inset fasteners and two ivory racing stripes.
	_panel(RED,1.044,[-2.668,0.441,-2.668,-0.541,-2.386,-0.778,-1.296,-0.778,-0.982,-0.186,-0.41,0.389,-0.41,0.523,-2.55,0.523],0.045)
	_slash(IVORY,-0.527,-0.705,-2.245,1.192,0.15,-0.338)
	_slash(IVORY,-0.527,-0.705,-1.999,1.192,0.066,-0.338)
	_bolt(-0.525,-0.43,-2.438,0.077)
	_bolt(-0.525,-0.56,-1.454,0.072)
	for i in 9:
		_box(BONE,-0.525,-0.174,-1.698+i*0.042,0.014,0.082 if i%3 else 0.052,0.027 if i%3 == 1 else 0.012,0)
	_box(OXIDE,-0.525,-0.271,-1.524,0.014,0.04,0.38,0)
	_panel(OXIDE,0.03,[-2.59,-0.49,-2.38,-0.7,-1.32,-0.7,-1.414,-0.824,-2.42,-0.824,-2.59,-0.629],0.01,-0.498)
	# Bolt channel, reciprocating handle, locks, serial bars and markings.
	_panel(CARBON,1.095,[-2.154,0.351,-2.016,-0.038,0.421,-0.038,0.777,0.337,0.777,0.49,-1.98,0.49],0.039)
	_panel(BLACK,0.027,[-1.921,0.329,-1.841,0.099,0.307,0.099,0.548,0.329],0.009,-0.547)
	_box(METAL,-0.565,0.144,-0.811,0.022,0.029,1.977,0)
	_box(GUN,-0.592,0.212,-1.443,0.19,0.167,0.595,0.036)
	_box(BLACK,-0.692,0.212,-1.443,0.089,0.15,0.473,0.02)
	for i in 5:
		_box(METAL,-0.734,0.218,-1.61+i*0.084,0.019,0.107,0.032,0.008)
	_panel(IVORY,1.11,[-1.337,-0.676,-1.023,-0.045,0.429,-0.045,0.759,0.466,1.263,0.466,1.713,0.029,1.426,-0.569,0.499,-0.569,0.29,-0.774,-0.266,-0.774,-0.384,-0.676],0.049)
	_panel(RED,0.025,[0.605,-0.414,0.969,0.351,1.219,0.351,1.531,0.019,1.323,-0.414],0.012,-0.555)
	_bolt(-0.565,-0.037,1.215,0.12)
	_bolt(-0.559,-0.445,-1.036,0.088)
	# Stenciled 07.
	_panel(CARBON,0.009,[-0.914,-0.513,-0.792,-0.194,-0.697,-0.139,-0.446,-0.139,-0.394,-0.204,-0.509,-0.517,-0.597,-0.572,-0.864,-0.572],0,-0.558)
	_slash(IVORY,-0.567,-0.484,-0.761,0.259,0.118,0.09)
	_panel(CARBON,0.009,[-0.292,-0.139,0.111,-0.139,0.072,-0.245,-0.254,-0.572,-0.415,-0.572,-0.07,-0.249,-0.332,-0.249],0,-0.56)
	for i in 3:
		_slash(RED,-0.561,-0.323,0.135+i*0.092,0.159,0.053,0.071)
	_box(CARBON,-0.56,-0.426,0.258,0.012,0.043,0.42,0)
	_box(GUN,-0.56,-0.517,0.258,0.012,0.026,0.42,0)
	_box(BLACK,0,0.5,-0.536,0.744,0.13,4.059)
	for i in 20:
		_box(GUN,0,0.614,-2.456+i*0.2,0.836,0.142,0.128,0.021)
	_optic()
	_commit(rig)
	# Recessed glass, open center for ADS.
	_box(CYAN,0,1.377,-0.213,0.904,0.824,0.005,0)
	_commit(rig,0.12)
	_tube(CYAN,Vector3(0,1.38,-0.19),Vector3(0,1.38,-0.18),0.017)
	_commit(rig)
	_grip()
	_left_hands["rifle"] = _commit(rig)
	_flash("rifle",rig,Vector3(0,0,-7.17))

func _optic() -> void:
	_box(BLACK,0,0.714,-0.188,1.194,0.203,1.676,0.041)
	_box(GUN,0,0.829,-0.186,1.089,0.189,1.493,0.031)
	_box(CARBON,0,0.938,-0.21,1.189,0.176,1.245,0.035)
	for i in 2:
		_bolt(-0.599,0.772,-0.721+i*0.843,0.092)
	# Open reflex sight with stacked gasket, shell and rear lip.
	for layer in 3:
		var z: float = [-0.537,-0.175,0.078][layer]
		var w: float = [0.265,0.48,0.098][layer]
		var t: float = [0.172,0.226,0.144][layer]
		var rgb: int = [BLACK,GUN,BLACK][layer]
		_extrude(rgb,Z*z,X,Y,Z,w,[-0.393-t,0.91,-0.393-t,1.553,-0.212-t*0.57,1.71+t,0.212+t*0.57,1.71+t,0.393+t,1.553,0.393+t,0.91,0.393,0.91,0.393,1.513,0.213,1.71,-0.213,1.71,-0.393,1.513,-0.393,0.91],0.024)
	_box(CARBON,0,1.928,-0.201,0.539,0.035,0.29,0.011)
	_box(RED,0,1.947,-0.201,0.276,0.02,0.19,0.005)
	_panel(RED,0.048,[-0.471,1.018,-0.389,1.493,0.005,1.493,0.005,1.044],0.019,-0.615)
	_tube(BLACK,Vector3(-0.585,1.218,-0.199),Vector3(-0.691,1.218,-0.199),0.19,-1,12)
	_tube(METAL,Vector3(-0.69,1.218,-0.199),Vector3(-0.735,1.218,-0.199),0.153,-1,12)
	_tube(CARBON,Vector3(-0.733,1.218,-0.199),Vector3(-0.751,1.218,-0.199),0.119,-1,12)
	_slash(CYAN,-0.759,1.14,-0.19,0.153,0.04,-0.054)
	_box(BLACK,0,0.944,0.442,1.068,0.201,0.189,0.026)
	for i in 3:
		_box(CYAN,-0.33+i*0.139,0.943,0.541,0.088,0.054,0.02,0.009)
	_box(METAL,0.273,0.952,0.541,0.287,0.035,0.018,0.009)

func _grip() -> void:
	var wrist := Vector3(-1.24,-1.07,-3.34)
	_sleeve(wrist,Vector3(-3.25,-2.42,0.095))
	_tube(RUBBER,wrist,Vector3(-0.49,-0.663,-4.151),0.473,0.552)
	_panel(CARBON,0.44,[-4.514,-0.861,-4.429,-0.298,-3.824,-0.125,-3.489,-0.346,-3.39,-0.668,-3.832,-1.012],0.103,-0.76)
	_panel(GUN,0.073,[-4.326,-0.753,-4.246,-0.344,-3.865,-0.29,-3.675,-0.531,-3.774,-0.755,-4.091,-0.838],0.035,-0.978)
	_tube(BLACK,Vector3(-0.924,-0.599,-3.52),Vector3(-0.698,-0.162,-3.654),0.196,0.202)
	_tube(CARBON,Vector3(-0.698,-0.162,-3.654),Vector3(-0.676,0.003,-4.165),0.214,0.196)
	_tube(GUN,Vector3(-0.676,0.003,-4.162),Vector3(-0.624,0.045,-4.345),0.196,0.167)
	_tube(RUBBER,Vector3(-0.624,0.045,-4.345),Vector3(-0.559,0.016,-4.486),0.166,0.117)
	for i in 4:
		var z := -4.593+i*0.304
		_tube(RUBBER,Vector3(-0.779,-0.764,z),Vector3(0.464,-0.651,z),0.193,0.167)
		_tube(CARBON,Vector3(0.454,-0.649,z),Vector3(0.571,-0.149,z),0.174,0.162)

func _sleeve(wrist: Vector3, elbow: Vector3) -> void:
	var d := elbow - wrist
	_tube(0x303E4A,wrist,elbow,0.49,0.788,12)
	_tube(0x495A63,wrist+d*0.16,elbow,0.614,0.834,12)
	_tube(BLACK,wrist+d*0.056,wrist+d*0.18,0.604,0.646,12)
	_tube(METAL,wrist+d*0.084,wrist+d*0.119,0.621,0.651,12)
	_tube(CARBON,wrist+d*0.148,wrist+d*0.211,0.671,0.664,12)
	_tube(RED,wrist+d*0.231,wrist+d*0.274,0.666,0.691,12)
	_tube(0x394650,wrist+d*0.33,wrist+d*0.421,0.761,0.69,12)
	_tube(0x46535D,wrist+d*0.505,wrist+d*0.84,0.804,0.826,12)

func _flash(id: String, rig: Node3D, p: Vector3) -> void:
	_tube(0xFFFA59,O,-Z*1.61,0.451,0.014,6)
	for i in 7:
		var dir := Vector3(cos(i*TAU/7),sin(i*TAU/7),0)
		_tube(0xFFFA84,O,dir*(1.09+0.31*sin(i*2.3))-Z*0.28,0.177,0,4)
		_tube(0xFFFA25,dir*0.788-Z*0.101,dir*1.196-Z*1.574,0.068,0,4)
	_tube(0xFFFFDF,Z*0.096,-Z*0.63,0.565,0.118,8)
	var fire := _commit(rig)
	fire.position = p
	fire.visible = false
	_flashes[id] = fire

func update_view(time: float, dt: float, weapon: String, move: float, ads: float, reload_progress: float, recoil: float, melee: float, sprint: float) -> void:
	if not _weapons.has(weapon):
		weapon = "rifle"
	if _current != weapon:
		if _weapons.has(_current):
			_weapons[_current].visible = false
			_draw = 1.0
		_current = weapon
		_weapons[weapon].visible = true
	var rig: Node3D = _weapons[weapon]
	var cam := get_parent() as Camera3D
	var fov := cam.fov if cam else 67.0
	var viewport := get_viewport().get_visible_rect().size
	var aspect := clampf(viewport.x / viewport.y, 0.8, 2.75)
	var wide := sqrt(aspect / (16.0/9.0))
	var z_fix := 0.532 / tan(deg_to_rad(fov * 0.5))
	# Keep the muzzle inside the collision radius even at full zoom.
	var unit := minf(0.023,0.021/z_fix)
	scale = Vector3(unit,unit,unit*z_fix)
	_draw = maxf(0,_draw - dt*5)
	_phase += dt * (8.0 + sprint * 4.04)
	var p := Vector3(2.61*wide,-2.16,-5)
	var r := Vector3(0.148,0.18*wide,-0.086)
	var aim := Vector3(0,-1.38,-4.21)
	var q := sin(PI*reload_progress)
	var slash := pow(sin(PI*clampf(melee,0.0,1.0)),2)
	match weapon:
		"rifle":
			var mag_out := smoothstep(0.19,0.454,reload_progress) - smoothstep(0.529,0.78,reload_progress)
			var reach := smoothstep(0,0.182,reload_progress) - smoothstep(0.783,1.0,reload_progress)
			_mag.position = Vector3(0,-2.78,-0.58)*mag_out
			_left_hands["rifle"].position = Vector3(0,-0.93,2.02)*reach+_mag.position
		"pistol":
			p = Vector3(1.85*wide,-1.57,-5.09)
			r = Vector3(0.141,0.219*wide,-0.095)
			aim = Vector3(0,-0.858,-4.297)
			_slide.position.z = recoil*0.436+q*0.298
			var mag_out := smoothstep(0.12,0.422,reload_progress) - smoothstep(0.572,0.79,reload_progress)
			_pistol_mag.position = Vector3(0,-2.73,0.614)*mag_out
		"knife":
			p = Vector3(0,0,-5.66)
			r = O
			var arc := sin(TAU*melee)
			_knife_hand.position = Vector3(2.547*wide,-1.34,0)+Vector3(-3.984*slash,-0.43*slash+0.338*arc,-1.577*slash)
			_knife_hand.rotation = Vector3(-1.047-0.346*slash+0.234*arc,0.23*wide+0.81*slash,0.28+0.812*slash)
			_left_hands["knife"].position = Vector3(-1.272,-1.911,0.46)*slash
			_anchor(_sword_arm, _knife_hand.transform * GRIP_WRIST,Vector3(3.494,-4.593,1.42))
		"claws":
			p = Vector3(0,0,-5.67)
			r = O
			if melee > 0.0 and (_prev_melee == 0.0 or melee < _prev_melee):
				_attacker = 1 - _attacker
			for idx in 2:
				var side := idx*2.0-1.0
				var swing := slash if idx == _attacker else -slash*0.191
				_talons[idx].position = Vector3(side*(wide-1.0)*2.96,side*sin(time*3.21)*0.079,-0.121*side) + Vector3(-side*3.621,0.126,-1.117)*swing
				_talons[idx].rotation.z = side*(0.401*swing+0.032*sin(time*2.382))
				_anchor(_mutant_arms[idx],_talons[idx].transform*Vector3(3.216*side,-2.149,-1.593),Vector3(4.04*side,-4.344,1.764))
	_prev_melee = melee
	if weapon == "pistol" or weapon == "rifle":
		p = p.lerp(aim,ads)
		r = r.lerp(O,ads)
		p += Vector3(-0.421,0.487,-0.191)*q
		r += Vector3(0.209,0.11,-0.565)*q
		var run := sprint*(1.0-ads)
		p.y -= run*0.58
		r.y += run*0.275
		r.z += run*0.231
		p.z += recoil*0.438
		r.x += recoil*(0.068-ads*0.047)
		r.z += recoil*0.022
		var fire: MeshInstance3D = _flashes[weapon]
		fire.visible = recoil > 0.695
		if fire.visible:
			fire.rotation.z = time*135.0
			fire.scale = Vector3.ONE * (recoil - 0.695) * (3.7 - 1.26*ads)
	var shake := (1.0-ads*0.941)
	p.x += (sin(_phase)*move*0.112+sin(time*1.54)*0.019)*shake
	p.y += (cos(_phase*2)*move*0.061+sin(time*1.973)*0.035)*shake - _draw*3.1
	rig.rotation = r
	rig.position = p

# Rotate each swinging forearm between an on-screen wrist and an off-screen
# anchor near the elbow. Cuffs stay connected throughout the attack.
func _anchor(arm: Node3D, start: Vector3, anchor: Vector3) -> void:
	var y := anchor - start
	var x := y.cross(Z).normalized()
	var z := x.cross(y).normalized()
	arm.transform = Transform3D(Basis(x,y,z),start)

# Sleeve, palm and wrapped fingers for one-handed weapons.
func _fist(y: float, z: float) -> void:
	var wrist := Vector3(0.381,y-0.453,z+0.712)
	if z != 0:
		_sleeve(wrist,wrist+Vector3(0.833,-1.315,2.1))
	_tube(RUBBER,wrist,Vector3(0.255,y,z-0.09),0.45,0.551,9)
	for i in 4:
		var dy := y+0.358-i*0.239
		var reach := 0.396-i*0.021
		_tube(CARBON,Vector3(0.362,dy,z-0.118),Vector3(0,dy,z-0.452),0.166,0.161,8)
		_tube(GUN,Vector3(0,dy,z-0.452),Vector3(-reach,dy,z-0.294),0.164,0.157,8)
		_tube(RUBBER,Vector3(-reach,dy,z-0.294),Vector3(-reach,dy-0.069,z+0.181),0.158,0.143,8)
	_tube(CARBON,Vector3(0.016,y-0.067,z+0.734),Vector3(-0.415,y+0.393,z+0.282),0.344,0.223)
	_tube(GUN,Vector3(-0.419,y+0.373,z+0.293),Vector3(-0.474,y+0.439,z-0.06),0.234,0.184)
	_tube(RUBBER,Vector3(-0.474,y+0.439,z-0.061),Vector3(-0.427,y+0.334,z-0.269),0.192,0.129)

func _pistol(rig: Node3D) -> void:
	_panel(CARBON,0.63,[-2.81,0.038,-2.81,-0.376,-2.593,-0.574,-1.562,-0.574,-1.354,-0.343,0.431,-0.343,0.566,0.056],0.044)
	_panel(GUN,0.604,[-0.741,-0.218,-0.281,-2.463,0.666,-2.463,0.215,-0.181],0.064)
	_panel(BLACK,0.324,[-1.684,-0.381,-1.349,-1.0,-0.374,-1.0,-0.374,-0.895,-1.281,-0.895,-1.53,-0.381],0.022)
	_box(GUN,0,-0.469,-1.949,0.567,0.224,1.218)
	for i in 6:
		_box(BLACK,0,-0.614,-1.534-i*0.182,0.638,0.13,0.117)
	_barrel(BLACK,-3.401,-1.155,0.264,0.263)
	_barrel(GUN,-3.336,-2.747,0.321,0.263)
	_barrel(RED,-3.222,-3.102,0.336,0.263)
	_panel(IVORY,0.679,[-2.711,-0.057,-2.481,-0.402,-1.623,-0.402,-1.382,-0.247,-0.281,-0.247,-0.21,-0.045],0.031)
	_bolt(-0.345,-0.214,-2.293,0.085)
	_box(CARBON,-0.37,-0.154,-1.195,0.104,0.146,0.732)
	_box(RED,-0.416,-0.159,-1.146,0.064,0.128,0.337)
	_fist(-1.279,-0.086)
	_commit(rig)
	_panel(GUN,0.494,[-0.674,-0.493,-0.232,-2.411,0.58,-2.411,0.161,-0.493],0.043)
	_box(BLACK,0,-2.39,0.142,0.7,0.217,1.084,0.04)
	_box(RED,0,-2.473,0.142,0.705,0.081,1.071,0.02)
	_pistol_mag = _commit(rig)
	# The slide cycles separately after every shot.
	_panel(BLACK,0.771,[-2.866,-0.013,-2.866,0.557,-2.732,0.689,0.342,0.689,0.465,0.566,0.465,-0.013],0.078)
	_panel(RED,0.797,[-2.816,0.112,-2.816,0.516,-2.636,0.702,-1.232,0.702,-0.897,0.112],0.037)
	_panel(GUN,0.821,[-1.43,0.11,-1.091,0.707,0.337,0.707,0.45,0.552,0.45,0.11],0.055)
	for i in 4:
		_slash(BLACK,-0.402,0.253,-2.498+i*0.238,0.314,0.129,-0.085)
		_slash(BLACK,-0.415,0.185,0.065-i*0.194,0.362,0.1,0.138)
	_slash(BONE,-0.413,0.183,-1.257,0.426,0.133,0.25)
	_slash(BONE,-0.413,0.183,-1.06,0.426,0.061,0.25)
	_box(BLACK,0,0.704,-1.194,0.384,0.089,0.945,0.021)
	_box(STEEL,0,0.737,-1.278,0.242,0.044,0.711)
	_box(BLACK,0,0.29,0.475,0.515,0.437,0.076)
	_box(GUN,0,0.302,0.518,0.411,0.309,0.061)
	for s in [-1,1]:
		_box(BLACK,s*0.212,0.793,0.098,0.211,0.234,0.361)
		_box(CYAN,s*0.204,0.826,0.282,0.069,0.069,0.023,0.008)
	_box(BLACK,0,0.799,-2.552,0.124,0.206,0.267)
	_box(0xFFFA3A,0,0.854,-2.401,0.069,0.072,0.041,0.003)
	_slide = _commit(rig)
	_flash("pistol",rig,Vector3(0,0.263,-3.364))

func _knife(rig: Node3D) -> void:
	# Angled tanto blade with a bright edge and skeletonized spine.
	_panel(GUN,0.158,[-0.353,0.026,-0.43,1.983,0.111,3.628,0.353,2.531,0.353,0.026],0.029)
	_panel(0xCBDDE1,0.168,[-0.412,0.313,-0.557,1.864,-0.412,2.235,0.111,3.628,-0.189,2.161,-0.346,1.916,-0.231,0.309],0.011)
	_panel(BONE,0.184,[-0.407,0.375,-0.596,1.846,-0.44,2.235,0.111,3.628,-0.387,2.202,-0.526,1.863,-0.365,0.375],0.001)
	_panel(BLACK,0.012,[-0.146,0.367,-0.237,1.801,0.077,2.691,0.123,2.458,0.124,0.483],0,-0.081)
	_panel(RED,0.012,[-0.073,0.524,-0.138,1.817,0.052,2.421,0.021,1.891,0.058,0.584],0,-0.092)
	for i in 5:
		_panel(CARBON,0.201,[0.183,0.473+i*0.234,0.188,0.645+i*0.234,0.415,0.802+i*0.234,0.401,0.615+i*0.234],0.024)
	_box(CARBON,0,0.046,0,0.472,0.178,1.379,0.052)
	_box(RED,0,-0.069,0,0.467,0.096,0.998,0.038)
	_bolt(-0.241,0.033,-0.485,0.074)
	_tube(BLACK,Vector3(0,-0.082,0),Vector3(0,-1.878,0),0.287,0.319,12)
	_tube(RED,Vector3(0,-1.533,0),Vector3(0,-1.659,0),0.337,-1,12)
	_tube(GUN,Vector3(0,-1.659,0),Vector3(0,-1.962,0),0.367,0.285,12)
	_fist(-0.903,0)
	_knife_hand = _commit(rig)
	_sleeve(O,Y)
	_sword_arm = _commit(rig)
	# Free hand held forward for balance.
	var wrist := Vector3(-2.954,-2.516,-1.555)
	_sleeve(wrist,wrist+Vector3(-1.338,-0.952,2.097))
	_tube(RUBBER,wrist,wrist+Vector3(0.411,0.47,-0.887),0.473,0.588)
	_tube(GUN,wrist+Vector3(0.016,0.174,-0.099),wrist+Vector3(0.334,0.556,-0.754),0.448,0.542)
	for i in 4:
		var knuckle := wrist+Vector3(-0.047+i*0.228,0.417+i*0.063,-0.698)
		var joint := knuckle+Vector3(0.047+i*0.057,0.202,-0.712+i*0.051)
		_tube(CARBON,knuckle,joint,0.188,0.154)
		_tube(BLACK,joint,joint+Vector3(0.127,-0.124,-0.467),0.157,0.12)
	_tube(GUN,wrist+Vector3(0.414,0.249,-0.282),wrist+Vector3(0.97,0.365,-0.552),0.225,0.189)
	_tube(RUBBER,wrist+Vector3(0.97,0.365,-0.552),wrist+Vector3(1.247,0.631,-0.971),0.192,0.148)
	_left_hands["knife"] = _commit(rig)

func _claws(rig: Node3D) -> void:
	for side in [-1.0,1.0]:
		var s := float(side)
		var wrist := Vector3(3.216*s,-2.149,-1.593)
		_tube(0x202A38,O,Y,0.587,0.844,8)
		_tube(0x303951,O,Y*0.331,0.661,0.748,8)
		for i in 3:
			var base := Y * (i*0.144 + 0.038)
			_spike(base+Vector3(-0.362*s,0,0.317),base+Vector3((-1.214+i*0.058)*s,-0.052,0.862),0.117)
			_tube(0xFF4C29,Vector3((-0.16+i*0.113)*s,0.027,0.646),Vector3((0.111+i*0.149)*s,0.372,0.739-i*0.05),0.037,0.001,5)
		_mutant_arms.append(_commit(rig))
		var palm := wrist+Vector3(-0.391*s,0.354,-0.988)
		_tube(0x303951,wrist,palm,0.549,0.738,9)
		for i in 4:
			var a := palm+Vector3((-0.421+i*0.279)*s,0.089*sin(i*0.875),0.046)
			var b := a+Vector3((-0.219+i*0.161)*s,1.082-i*0.109,-0.755)
			var c := b+Vector3((-0.452+i*0.198)*s,0.238,-0.612+i*0.103)
			var tip := c+Vector3(-0.389*s,-0.568,-0.321)
			_tube(0x202A38,a,b,0.262,0.196,7)
			_tube(0xD52A39,b.lerp(a,0.193),b,0.204,0.219,7)
			_tube(0x505F76,b,c,0.223,0.127,7)
			_tube(0xFF4C29,c.lerp(b,0.331),c,0.139,0.164,6)
			_tube(0xFFCA92,c,tip,0.17,0.001,6)
			_tube(0xFF4C29,wrist+Y*0.513,a+Y*0.597,0.027,0.059,5)
			if i>0:
				_spike(a,a+Vector3(0.21*s,1.226-i*0.148,0.286),0.221)
		var thumb := palm+Vector3(-0.995*s,0.016,0.121)
		var end := thumb+Vector3(-0.549*s,0.251,-0.324)
		_tube(0x303951,palm+Z*0.316,thumb,0.349,0.267,7)
		_tube(0xD52A39,thumb,end,0.27,0.178,6)
		_tube(0xFFCA92,end,end+Vector3(0.113*s,0.477,-0.527),0.198,0.001,6)
		_talons.append(_commit(rig))

func _spike(a: Vector3, b: Vector3, radius: float) -> void:
	var joint := a.lerp(b,0.73)
	_tube(0xD52A39,a,joint,radius,radius*0.769,5)
	_tube(0xFF4C29,joint,b,radius*0.769,0,5)
