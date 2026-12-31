extends Node3D

const Kit=preload("res://loadouts.gd")
const Longarm=preload("res://longarms.gd")
const Sidearm=preload("res://sidearms.gd")
const Canister=preload("res://canisters.gd")
const EdgeForge=preload("res://edged.gd")
const Issue=preload("res://issued.gd")
var forms={}
var rotary=0.
var families={}
var recent=[]
var hand_fired=1
var shot_age=20.
var charge=0.
var stab=0.
var attachment=false

func assemble(model,id,showcase=false):
	if Kit.model_id(id) in Issue.Frames:
		return Issue.mount(self,model,id,forms.get(id,Kit.model_id(id)))
	var frame=Kit.META[id].form
	if frame in Longarm.LAYOUTS: return Longarm.new().mount(self,model,id,showcase)
	if id in Kit.GUNS: return Sidearm.new().mount(self,model,id,showcase)
	if id in Kit.UTILITY: return Canister.new().mount(self,model,id,showcase)
	if id in Kit.EDGES: return EdgeForge.new().mount(self,model,id,showcase)
	return {}

func choose_form(id,key):
	if not key in Kit.EXTRAS and key!=id: return
	if forms.get(id,id)==key: return
	forms[id]=key
	if not id in _weapons: return
	var old=_weapons[id]
	if old==_old_rig: _old_rig=null
	if id==_current: _current=""
	old.visible=false
	old.queue_free()
	_weapons.erase(id)
	families.erase(id)
	_flashes.erase(id)
	recent.erase(id)

func prepare(id):
	if not id in Kit.META: return
	if id in recent: recent.erase(id)
	recent.append(id)
	if _weapons.has(id): return
	var stage=Node3D.new()
	add_child(stage)
	stage.visible=false
	var built=assemble(stage,id)
	if built.is_empty():
		recent.erase(id)
		stage.queue_free()
		return
	_weapons[id]=stage
	families[id]=built
	# Bound resident mesh memory when inspecting many bags in a single session.
	while recent.size()>8:
		var oldest=recent.pop_front()
		if _weapons[oldest] in [_old_rig,_weapons.get(_current)]:
			recent.append(oldest)
			continue
		_weapons[oldest].queue_free()
		families.erase(oldest)
		_flashes.erase(oldest)
		_weapons.erase(oldest)

const Relics = preload("res://relics.gd")
# The axe and the two blades share a contact pose, but their animations
# have independent clocks. A blade takes 18 physics ticks to get there.
const HEAVY_LENGTH := .81
const AXE_LENGTH := .54
const CLAW_HEAVY := .203
const CLAW_LIGHT := .078
const LIGHT_LENGTH := .32
const HEAVY_HIT := .30 / HEAVY_LENGTH
const LIGHT_HIT := .075 / LIGHT_LENGTH
const DRAW_RATE := 5.2
const Motion=preload("res://weapon_motion.gd")
var _parts := {}
var _old_rig: Node3D
var _old_p := Vector3.ZERO
var _old_r := Vector3.ZERO
var _rotor_speed := 0.0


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
const BLUED := 0x313337
const IRON := 0x454546
const INK := 0x090b0f
const FERRULE := 0x565752
const WALNUT := 0x8C4322
const ROSEWOOD := 0x6E3419
const LINEN := 0x494535
const CLOTH := 0x2D302C
const STRAP := 0x36372C
const SUEDE := 0x403B32
const LEATHER := 0x302D28
const HIDE := 0x655048
const SINEW := 0x974D39
const INFECTION := 0x4F2B23
const TUSK := 0xADA088
const BLADE := 0x858C90
const POLISH := 0xC4BCA7

var _normals := PackedVector3Array()
var _normal := Y
var _chamfer := false
var _opaque := ShaderMaterial.new()
var _blade_finish: ShaderMaterial
var _carbine_mag: MeshInstance3D
var _charging_handle: MeshInstance3D

# In model coordinates the wood grain follows the length of the furniture.
# Mipmapped noise is shared by every surface, including the fine woven cuffs
# and pitted steel. The simulated studio lights follow the camera.
const SURFACE_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
#include "res://surfaces/detail.gdshaderinc"
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float display_lamp = 0.;
uniform vec2 blade_glint = vec2(0.0);
varying vec3 obj;
varying vec3 face;
void vertex() {
	obj = VERTEX;
	face = NORMAL;
}
float noise(vec2 p) {
	return texture(grain,p/512.0).r;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 p = obj;
	vec3 fn = abs(normalize(face));
	vec2 uv = vec2(p.z + p.x*.47, p.y + p.x*.73);
	if(fn.z > max(fn.x,fn.y)) { uv = p.xy + vec2(.03,.01)*p.z; }
	float grit = noise(uv*98.0);
	float worn = noise(uv*7.0);
	float dirt = noise(uv*2.4);
	float flecks = noise(uv*42.0);
	float patina = .38*flecks+.36*worn+.26*dirt;
	int id = int(round(COLOR.a * 255.0));
	vec3 paint = COLOR.rgb;
	vec3 view = normalize(VIEW);
	float edge = pow(1.0-clamp(abs(dot(n,view)),0.0,1.0), 3.5);
	vec3 key = normalize(vec3(-.55,.72,.23));
	vec3 h = normalize(key+view);
	float rough = 0.4;
	float shine = 1.;
	float variation = .48*(patina-.5)+.15*(grit-.5);
	float chipping = 0.;
	float relief = .03;
	if (id <= 2) {
		float brush = noise(uv*vec2(2.2,110.0)+worn*.9);
		float scuff = noise(uv*vec2(2.7,56.)+uv.yx*.71);
		float wear = smoothstep(.57,.85,scuff-.12*patina)*smoothstep(.39,.59,dirt);
		paint += vec3(.09,.087,.079)*wear;
		variation += (brush-.5)*.21;
		if (id==2){
			chipping = smoothstep(.33,.76,patina+.17*brush)*.16;
			shine = 1.25;
		}
		if(max(paint.r,max(paint.g,paint.b)) < .1){shine=.23;}
	} else if (id == 3) {
		float radial = length(p.xy*vec2(1.,.69)+vec2(.14,-.28));
		float den = radial*25.+p.z*.94+noise(vec2(p.z*.63,radial*6.0))*2.12;
		float fibers = noise(vec2(p.z*2.1,den*2.9));
		float rings = sin(den*5.2+fibers*1.54+sin(den));
		float dark = smoothstep(.15,.73,fibers+.135*rings);
		float fine = noise(vec2(p.z*7.8,den*5.8));
		paint *= vec3(.65,.58,.5)+vec3(.66,.81,.81)*dark;
		paint += vec3(.12,.081,.034)*max(0.,fine-.5);
		paint *= .92+.20*worn;
		variation += .26*(fine-.5);
		shine = .52; rough = .61;
	} else if (id == 4 || id == 5) {
		// Glove and sleeve coordinates are in rig units, about 12.5 per metre.
		bool fabric = id == 4;
		vec3 slope;
		vec4 tile = surface_detail(p/(12.5*(fabric ? .124 : .154)),normalize(face),fabric ? 3. : 2.,slope);
		n = normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*(face+slope*(fabric ? .79 : 1.24)));
		variation = .42*(patina-.5)+(tile.g-(fabric ? .825 : .795))*1.96;
		paint *= fabric ? 1.32 : 1.23;
		rough = tile.a*(fabric ? 1. : .82);
		shine = fabric ? .24 : .47;
		relief = 0.;
	} else if (id == 6) {
		vec2 fibres = vec2(p.z*2.+p.y*1.1,p.x*12.+p.y*7.2)+1.33*worn;
		float sinew = noise(fibres);
		float veins = smoothstep(.61,.9,noise(fibres*1.6)-.13*dirt);
		paint = mix(paint,vec3(.18,.065,.04),veins);
		paint *= vec3(.57,.54,.52)+vec3(.9,1.,.9)*sinew;
		paint += vec3(.09,.08,.052)*smoothstep(.55,.92,dirt);
		variation += .30*(sinew-.5);
		shine=.37; rough=.71; relief=.078;
	} else if (id == 7) {
		shine = 1.45; rough = .17;
		paint *= .91+.21*noise(uv*vec2(87.,1.8));
	}
	n = normalize(n+relief*vec3(grit-.5, flecks-.5, worn-.5));
	float k = max(dot(key,n),0.);
	float ambient = .57 +.32*n.y;
	vec3 diffuse = vec3(ambient)+vec3(.55,.504,.428)*k;
	diffuse += vec3(.095,.05,.025)*max(0.,-n.y);
	vec3 r = reflect(-view,n);
	float gloss = pow(max(dot(h,n),0.),mix(110.,9.,rough))*(.23+.22*patina);
	float strip = exp(-abs(r.y-.61)*mix(12.,4.,rough))*.153;
	vec3 reflected = vec3(.86,.93,1.)*(max(r.y,0.)*.106+strip + edge*.103);
	vec3 col = paint * diffuse * (1.+variation) + shine*(reflected+vec3(1.,.93,.81)*gloss)+chipping;
	if (id==8){col=paint;}
	// Hard-enamel shells, polished alloys and internal crystal light.
	float pulse = .5+.5*sin(TIME*4.1-p.z*3.21-p.y*2.6);
	if (id == 9 || id == 12) {
		float band=pow(max(0.,1.-abs(r.y-.21)),12.);
		float bright=pow(max(0.,dot(n,h)),22.);
		vec3 light=mix(vec3(.48,.27,.16),vec3(1.11,1.27,1.47),smoothstep(-.16,.64,r.y));
		vec3 enamel=paint*(.44+.37*n.y+.49*k);
		vec3 alloy=paint*(.65*light+.38+.23*k+band*.4);
		col=mix(enamel,alloy,id==9 ? .94:.3);
		col=col*(1.+.14*(grit-.5))+.43*reflected+vec3(.92,.88,.77)*(.41*bright+.22*band+.19*edge);
		if (id == 9) { col = min(col,vec3(.76)) + .29 * max(col-.76,vec3(0.)); }
	}
	if (id == 10) {
		col=paint*(.98+.57*pulse)+vec3(.13,.13,.09)*pulse*pulse;
	}
	if (id == 11) {
		float seam=sin(dot(p,vec3(13.8,9.7,17.4))+2.3*dirt+TIME*1.91);
		col=paint*(.41+.39*pulse+.45*k+.32*n.y+.44*edge)+reflected*1.55;
		col+=vec3(.19,.22,.29)*(seam*.34+.54+edge*.93);
	}
	if (blade_glint.y > 0.0 && p.y > .18) {
		float band = abs(p.y-.42*p.z-blade_glint.x);
		float rim = .82*exp2(-5.2*band)+.48*exp2(-2.4*band*band);
		col += vec3(.93,.97,1.)*rim*blade_glint.y;
	}
	if(display_lamp > .0){
		vec3 fill=vec3(.75,.88,1.)*max(dot(n,normalize(vec3(.54,.46,.84))),0.);
		float gleam=pow(1.-abs(dot(n,view)),3.);
		col+=(paint*(.14+.19*fill)+.08*fill+vec3(.058,.087,.113)*gleam)*display_lamp;
	}
	if (!OUTPUT_IS_SRGB){col=pow(max(col,vec3(0)),vec3(2.2));}
	ALBEDO = col;
}
"""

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
var cast_amount:=0.
const Supply=preload("res://supply_kit.gd")
var injecting:=0.
var _injector:MeshInstance3D
var _nucleus:MeshInstance3D

func _ready() -> void:
	var shader := Shader.new()
	shader.code = SURFACE_SHADER
	_opaque.shader = shader
	Issue.Bank.apply_detail(_opaque)
	var random := RandomNumberGenerator.new()
	random.seed = 738842
	var grain := PackedByteArray()
	grain.resize(512*512)
	for i in grain.size():
		grain[i] = random.randi() & 255
	var noise := Image.create_from_data(512,512,false,Image.FORMAT_R8,grain)
	noise.generate_mipmaps()
	_opaque.set_shader_parameter("grain",ImageTexture.create_from_image(noise))
	var heroes := Relics.new(self,_parts)
	for id in ["carbine","rifle","pistol","knife","claws","ember","frost","comet","jade","thunder","axe","grenade"]:
		var rig := Node3D.new()
		add_child(rig)
		_weapons[id] = rig
		rig.visible = false
		match id:
			"carbine": _carbine(rig)
			"rifle": _rifle(rig)
			"pistol": _pistol(rig)
			"knife": _knife(rig)
			"claws": _claws(rig)
			_: heroes.build(id,rig)
	_weapons["spore"] = _weapons.claws
	# The active blade catches its own reflection during the draw and strike.
	# The shared gun and locker finish stays independent of animation.
	_blade_finish = _opaque.duplicate()
	for hand in [_knife_hand,_parts.thunder_hand,_parts.axe_hand]:
		hand.material_override = _blade_finish
	update_view(0.0, 0.0, "carbine", 0, 0, 0, 0, 0, 0)

# Store the surface class in the vertex alpha byte. Flat chamfers take
# stronger edge wear than adjacent flat steel surfaces.
func _shade(rgb: int, n: Vector3) -> Color:
	_normal = n
	var kind := 2 if _chamfer else 1
	match rgb:
		WALNUT,ROSEWOOD: kind = 3
		LINEN,CLOTH,STRAP: kind = 4
		SUEDE,LEATHER,RUBBER: kind = 5
		HIDE,SINEW,INFECTION: kind = 6
		TUSK,BLADE,POLISH: kind = 7
		CYAN,0xFF4C29: kind = 8
		Relics.GOLD,Relics.BRASS,Relics.WHITE,Relics.TITANIUM: kind = 9
		Relics.LAVA,Relics.FIRE,Relics.CYAN,Relics.ICE,Relics.PLASMA,Relics.BOLT,Relics.MINT: kind = 10
		Relics.RUBY,Relics.GLACIER,Relics.NEBULA,Relics.JADE: kind = 11
		Relics.SCARLET,Relics.WINE,Relics.BLUE,Relics.INDIGO,Relics.VIOLET,Relics.OBSIDIAN,Relics.GREEN,Relics.PINE: kind = 12
	if rgb >= 0xFFFA00 or rgb == 0xFFCD71:
		kind = 8
	return Color.hex((rgb << 8) | kind)

func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_normals.append(_normal)
	_normals.append(_normal)
	_normals.append(_normal)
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
	arrays[Mesh.ARRAY_NORMAL] = _normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var model := MeshInstance3D.new()
	model.mesh = mesh
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: Material = _opaque
	if opacity < 1.0:
		mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("33dae0")
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = opacity
	model.material_override = mat
	parent.add_child(model)
	_vertices = PackedVector3Array()
	_colors = PackedColorArray()
	_normals = PackedVector3Array()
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
				_chamfer = true
				_quad(a, d, face[j], face[i], _shade(rgb, (side + normal).normalized()))
				_chamfer = false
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
		if sides >= 8:
			var pre_n := (prev+n*slope).normalized()
			var cur_n := (cur+n*slope).normalized()
			_normals[-6] = pre_n
			_normals[-5] = cur_n
			_normals[-4] = cur_n
			_normals[-3] = pre_n
			_normals[-2] = cur_n
			_normals[-1] = pre_n
		_normal = -n
		_tri(a,a+prev*r,a+cur*r,back)
		if r2 > 0.001:
			_normal = n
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
	_panel(BLACK,.284,[-1.03,-.483,-.768,-1.182,.477,-1.182,.287,-1.041,-.67,-1.041,-.923,-.465],.037)
	_panel(GUN,.117,[-.706,-.549,-.456,-.92,-.334,-.927,-.426,-.577],.024)
	_panel(GUN,.632,[.184,-.701,.741,-1.954,1.29,-1.954,.738,-.726],.032)
	for i in 6:
		_slash(BLACK,-.317,-1.907+i*.171,.838-i*.078,.17,.316,-.212)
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

# Round off glove panels and fingertips without adding draw calls. Expand
# a single unit sphere into the same triangle buffer as the rest of the hand.
static var _padding := PackedVector3Array()

func _pad(rgb:int, center:Vector3, radii:Vector3, turn:=Basis.IDENTITY) -> void:
	if _padding.is_empty():
		var sphere := SphereMesh.new()
		sphere.height=2.
		sphere.radius=1.
		sphere.radial_segments=10
		sphere.rings=5
		var mesh := sphere.get_mesh_arrays()
		var vertices:PackedVector3Array=mesh[Mesh.ARRAY_VERTEX]
		var indices:PackedInt32Array=mesh[Mesh.ARRAY_INDEX]
		# SphereMesh duplicates the two poles for its UV seams.
		for i in range(0,indices.size(),3):
			var a:=vertices[indices[i]]
			var b:=vertices[indices[i+1]]
			var c:=vertices[indices[i+2]]
			if (b-a).cross(c-a).is_zero_approx(): continue
			_padding.append(a)
			_padding.append(b)
			_padding.append(c)
	var paint := PackedColorArray()
	paint.resize(_padding.size())
	paint.fill(_shade(rgb,Y))
	_colors.append_array(paint)
	_vertices.append_array(Transform3D(turn*Basis.from_scale(radii),center)*_padding)
	var normals := Transform3D(turn*Basis.from_scale(radii.inverse()),O)*_padding
	for i in normals.size(): normals[i]=normals[i].normalized()
	_normals.append_array(normals)

# A single open strip between successive cross-sections, with smooth
# circumference normals. A change in radius can still make a distinct crease.
func _strip(rgb:int, a:PackedVector3Array, b:PackedVector3Array) -> void:
	var normals:=PackedVector3Array()
	for i in a.size():
		var across:=a[(i+1)%a.size()]-a[i-1]+b[(i+1)%a.size()]-b[i-1]
		normals.append(across.cross(b[i]-a[i]).normalized())
	for i in a.size():
		_tri(a[i-1],a[i],b[i],_shade(rgb,normals[i-1]))
		_normals[-2]=normals[i]
		_normals[-1]=normals[i]
		if b[i]!=b[i-1]:
			_tri(a[i-1],b[i],b[i-1],_shade(rgb,normals[i-1]))
			_normals[-2]=normals[i]

func _finger(origin:Vector3, path:Array, widths:Array, panels:Array) -> void:
	var ring:=PackedVector3Array()
	var u:=Y
	for i in path.size():
		var axis:Vector3=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		u=(u-axis*axis.dot(u)).normalized()
		var v:=axis.cross(u)
		var next:=PackedVector3Array()
		for j in 10:
			var angle:=TAU*j/10.
			next.append(origin+path[i]+(u*cos(angle)+v*sin(angle))*float(widths[i]))
		if i>0: _strip(panels[i-1],ring,next)
		ring=next

func _grip() -> void:
	var wrist := Vector3(-1.24,-1.07,-3.34)
	_sleeve(wrist,Vector3(-3.25,-2.42,0.095))
	_tube(RUBBER,wrist,Vector3(-0.49,-0.663,-4.151),0.473,0.552)
	_panel(LEATHER,0.44,[-4.514,-0.861,-4.429,-0.298,-3.824,-0.125,-3.489,-0.346,-3.39,-0.668,-3.832,-1.012],0.103,-0.76)
	_panel(SUEDE,0.073,[-4.326,-0.753,-4.246,-0.344,-3.865,-0.29,-3.675,-0.531,-3.774,-0.755,-4.091,-0.838],0.035,-0.978)
	_finger(O,[Vector3(-1.05,-.94,-3.602),Vector3(-.972,-.581,-3.542),Vector3(-.874,-.35,-3.548),
		Vector3(-.772,-.122,-3.711),Vector3(-.703,-.022,-3.994),Vector3(-.676,.003,-4.165),
		Vector3(-.624,.045,-4.345),Vector3(-.559,.016,-4.486),Vector3(-.498,-.021,-4.55)],
		[.201,.33,.265,.232,.204,.182,.18,.121,0.],
		[SUEDE,SUEDE,LEATHER,LEATHER,SUEDE,LEATHER,RUBBER,RUBBER])
	for j in 3:
		var at:=Vector3(-.914+j*.028,-.466+j*.068,-3.231-j*.019)
		_tube(LEATHER,at-X*.118-Y*.03-Z*.036,at+X*.104+Y*.032-Z*.036,.018,.017,7)
	for i in 4:
		var z := -4.593+i*0.304
		_tube(RUBBER,Vector3(-0.779,-0.764,z),Vector3(0.464,-0.651,z),0.193,0.167)
		_tube(LEATHER,Vector3(0.454,-0.649,z),Vector3(0.571,-0.149,z),0.174,0.162)

func _sleeve(wrist: Vector3, elbow: Vector3) -> void:
	var d := elbow-wrist
	var u := d.normalized().cross(X).normalized()
	var v := d.normalized().cross(u)
	_pad(RUBBER,wrist,Vector3.ONE*.486)
	_tube(SUEDE,wrist+d*.021,wrist+d*.223,.493,.572,17)
	_tube(RUBBER,wrist+d*.066,wrist+d*.137,.558,.591,16)
	_tube(STRAP,wrist+d*.123,wrist+d*.204,.611,.598,18)
	for fraction in [.138,.186]:
		var t := float(fraction)
		_tube(LINEN,wrist+d*t,wrist+d*(t+.005),.614,.614,18)
	_tube(RUBBER,wrist+d*.207,wrist+d*.232,.574,.635,19)
	# Angled stitch line, keeper and metal pin on the webbing cuff.
	for i in 17:
		var a := TAU*i/17
		var a2 := a+.177
		var n := u*cos(a)+v*sin(a)
		var m := u*cos(a2)+v*sin(a2)
		_tube(LINEN,wrist+d*.094+n*.576,wrist+d*.094+m*.576,.009,-1,6)
	_tube(LEATHER,wrist+d*.13+u*.58,wrist+d*.196+u*.58,.121,.128)
	_tube(BLUED,wrist+d*.151+u*.681,wrist+d*.151+u*.742,.059,.051,12)
	var stations := [.215,.253,.291,.316,.358,.433,.471,.544,.602,.669,.716,1.]
	var radii := [.602,.694,.719,.661,.714,.684,.738,.803,.748,.824,.786,.829]
	# Connected, slightly raked folds. Internal tube caps would cut through
	# the next fold each time its centreline turned.
	var ring := PackedVector3Array()
	var sides := 18
	for i in stations.size():
		var next := PackedVector3Array()
		for j in sides:
			var angle := TAU*j/sides
			var n := u*cos(angle)+v*sin(angle)
			var inset := .027*sin(3.*angle+i*.41)
			var skew := (.073+.013*i)*cos(angle+i*.48) if i>0 else 0.
			next.append(wrist+d*float(stations[i])+n*(float(radii[i])+inset)+d.normalized()*skew)
		if i>0:
			_strip(CLOTH,ring,next)
			for j in [1,7,13]:
				var n:=(u*cos(TAU*j/sides)+v*sin(TAU*j/sides))*.008
				_tube(STRAP,ring[j]+n,next[j]+n,.017,.017,6)
		ring=next

func _flash(id: String, rig: Node3D, p: Vector3) -> void:
	var glow: int = {"ember":Relics.LAVA,"frost":Relics.CYAN,"comet":Relics.PLASMA,"jade":Relics.MINT}.get(id,Kit.PAINT.get(id,0xffcd71))
	_tube(glow,O,-Z*1.61,0.451,0.014,6)
	for i in 7:
		var dir := Vector3(cos(i*TAU/7),sin(i*TAU/7),0)
		_tube(glow,O,dir*(1.09+0.31*sin(i*2.3))-Z*0.28,0.177,0,4)
		_tube(0xFFFA25,dir*0.788-Z*0.101,dir*1.196-Z*1.574,0.068,0,4)
	_tube(0xFFFFDF,Z*0.096,-Z*0.63,0.565,0.118,8)
	var fire := _commit(rig)
	fire.position = p
	fire.visible = false
	if Kit.is_gold(id):
		preload("res://gilding.gd").gleam(fire,-Z*.4,4.3)
	_flashes[id] = fire

func update_view(time: float, dt: float, weapon: String, move: float, ads: float, reload_progress: float, recoil: float, melee: float, sprint: float, heavy: bool = false) -> void:
	var ranged:=weapon=="spore"
	if ranged: weapon="claws"
	if weapon in Kit.META and _current!=weapon: prepare(weapon)
	if not _weapons.has(weapon):
		weapon = "rifle"
	if _current != weapon:
		if _weapons.has(_current):
			if _old_rig:
				_old_rig.visible = false
			_old_rig = _weapons[_current]
			_old_p = _old_rig.position
			_old_r = _old_rig.rotation
			if _flashes.has(_current):
				_flashes[_current].visible = false
			# Changing factions swaps both arms. Never leave a human
			# blade crossing the mutant's field of view, or vice versa.
			if weapon=="claws" or _current=="claws":
				_old_rig.visible=false
				_old_rig=null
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
	var unit := minf(0.023,0.023/z_fix)
	scale = Vector3(unit,unit,unit*z_fix)
	var blade:bool = weapon in Kit.EDGES
	var tune=Motion.ROWS.get(weapon)
	var raise_rate=1./tune[Motion.DRAW] if tune and not blade else DRAW_RATE
	_draw = maxf(0,_draw - dt*raise_rate)
	if tune and (shot_age<.08 or melee>0. or stab>0. or reload_progress>0.): _draw=0.
	if _old_rig:
		var drop := smoothstep(0.0,.126 if blade else .333,1.0-_draw)
		_old_rig.position = _old_p+Vector3(.338,-3.172,.389)*drop
		_old_rig.rotation = _old_r+Vector3(-.635,.12,.376)*drop
		if drop >= .999:
			_old_rig.visible = false
			_old_rig = null
	var lower := smoothstep(.193,1.224,-cam.rotation.x) if cam else 0.0
	_phase += dt * (8.0 + sprint * 4.04)
	var p := Vector3(2.61*wide,-2.16,-5)
	var r := Vector3(0.148,0.18*wide,-0.086)
	var aim := Vector3(0,-1.38,-4.21)
	var q := sin(PI*reload_progress)
	var slash := pow(sin(PI*clampf(melee,0.0,1.0)),2)
	match weapon:
		"ember", "frost", "comet", "jade":
			var mag_out := smoothstep(.175,.442,reload_progress) - smoothstep(.531,.784,reload_progress)
			var reach := smoothstep(0,.187,reload_progress)-smoothstep(.76,.966,reload_progress)
			var mag: MeshInstance3D = _parts[weapon+"_mag"]
			var core: MeshInstance3D = _parts[weapon+"_core"]
			core.rotation.x = time*.73 + recoil*.692 + q*TAU
			if weapon == "comet" or weapon == "jade":
				var green := weapon == "jade"
				p = Vector3(2.156*wide,-1.783,-5.291) if green else Vector3(2.098*wide,-1.682,-5.412)
				r = Vector3(.123,.201*wide,-.071)
				aim = Vector3(0,-1.124 if green else -1.038,-4.348)
				mag.position = Vector3(0,-2.72,.647)*mag_out
				var slide: MeshInstance3D = _parts[weapon+"_slide"]
				slide.position.z = recoil*(.307 if green else .468)+q*.211
				core.position.z = (-2.613 if green else -1.653)+slide.position.z
			else:
				var cold := weapon == "frost"
				p = Vector3(2.807*wide,-2.188,-5.732) if cold else Vector3(2.631*wide,-2.004,-5.474)
				r = Vector3(.136,.177*wide,-.092)
				aim = Vector3(0,-1.331,-4.176) if cold else Vector3(0,-1.039,-4.578)
				mag.position = Vector3(-.504 if cold else 0.,-3.136,-.421)*mag_out
				mag.rotation.z = -.137*mag_out
				_parts[weapon+"_arm"].position = Vector3(-.296 if cold else 0.,-.837,1.943)*reach + mag.position
				if cold:
					_rotor_speed = move_toward(_rotor_speed,24.0 if recoil>.27 else 0.0,dt*(151. if recoil>.27 else 27.))
					_parts.frost_rotor.rotation.z += dt*_rotor_speed
		"carbine", "rifle":
			var mag_out := smoothstep(0.19,0.454,reload_progress) - smoothstep(0.529,0.78,reload_progress)
			var reach := smoothstep(0,0.182,reload_progress) - smoothstep(0.783,1.0,reload_progress)
			if weapon == "carbine":
				p = Vector3(2.664*wide,-1.82,-5.42)
				r = Vector3(0.078,0.156*wide,-0.071)
				aim = Vector3(0,-0.976,-4.78)
				_carbine_mag.position = Vector3(0,-3.3,-0.79)*mag_out
				_carbine_mag.rotation.x = 0.22*mag_out
				_left_hands["carbine"].position = Vector3(0,-0.98,2.02)*reach+_carbine_mag.position
				_charging_handle.position.z = recoil*.52 + .37*sin(PI*clampf((reload_progress-.79)/.15,0,1))
			else:
				_mag.position = Vector3(0,-2.78,-0.58)*mag_out
				_left_hands["rifle"].position = Vector3(0,-0.93,2.02)*reach+_mag.position
		"pistol":
			p = Vector3(1.85*wide,-1.57,-5.09)
			r = Vector3(0.141,0.219*wide,-0.095)
			aim = Vector3(0,-0.858,-4.297)
			_slide.position.z = recoil*0.436+q*0.298
			var mag_out := smoothstep(0.12,0.422,reload_progress) - smoothstep(0.572,0.79,reload_progress)
			_pistol_mag.position = Vector3(0,-2.73,0.614)*mag_out
		"knife", "thunder", "axe":
			p = Vector3(0,0,-6.0)
			r = O
			_blade_pose(weapon,melee,heavy,wide,lower,move)
		"grenade":
			p = Vector3(0,0,-5.341)
			r = O
			_throw_pose(melee,wide,lower)
		"claws":
			p = Vector3(0,0,-5.67)
			r = O
			_injector.visible=injecting>=.085 and injecting<.963
			_injector.rotation.z=.098+.73*smoothstep(.305,.464,injecting)*(1.-smoothstep(.77,.944,injecting))
			_nucleus.visible=ranged
			if ranged:
				var bloom:=1.+cast_amount*.56-recoil*.66
				_nucleus.position=Vector3(1.94*wide-.75*cast_amount,-1.27+.46*cast_amount,-3.23-recoil*1.5)
				_nucleus.rotation=Vector3(.31*sin(time*3.),.32*cos(time*2.),time*2.83+cast_amount*2.)
				_nucleus.scale=Vector3.ONE*bloom
			if melee > 0.0 and (_prev_melee == 0.0 or melee < _prev_melee):
				_attacker = 1 - _attacker
			# Lock the extension of the hands to the actual impact
			# frame. The second half of the clip is follow-through.
			var contact:float=(CLAW_HEAVY/AXE_LENGTH if heavy else CLAW_LIGHT/LIGHT_LENGTH)
			var sweep:float=smoothstep(.0,contact,melee)*(1.-smoothstep(contact,1.,melee))
			for idx in 2:
				var side := idx*2.0-1.0
				var swing := sweep if idx == _attacker else -sweep*0.191
				_talons[idx].basis=Basis.IDENTITY
				_talons[idx].position = Vector3(side*(wide-1.0)*2.96,side*sin(time*3.21)*0.079,-0.121*side) + Vector3(-side*3.621,0.126,-1.117)*swing
				_talons[idx].rotation.z = side*(0.401*swing+0.032*sin(time*2.382))
				if heavy:
					_talons[idx].position = Vector3(-side*1.48,.71+1.07*cos(melee*PI*1.194),-2.11)*sweep
					_talons[idx].rotation.z = side*(.281+sin(melee*TAU)*.337)*sweep
				if ranged:
					var turn:=.21+cast_amount*.72
					_talons[idx].position+=Vector3(-side*(.36+turn*.77),.12+turn*.28,-turn*.34-recoil*1.74)
					_talons[idx].rotation.z-=side*(.13+turn*.1)
				if injecting>0.: Supply.inject(_talons[idx],side,injecting)
				_anchor(_mutant_arms[idx],_talons[idx].transform*Vector3(3.216*side,-2.149,-1.593),Vector3(4.04*side,-4.344,1.764))
		_:
			if weapon in families:
				var part=families[weapon]
				if weapon in Kit.UTILITY:
					p=Vector3(0,0,-5.341)
					r=O
					_throw_pose(melee,wide,lower,part)
				elif weapon in Kit.EDGES:
					p=Vector3(0,0,-6.0)
					r=O
					if Kit.EDGES[weapon].style=="pair" and not part.get("joined",false):
						_pair_pose(part,melee,heavy,wide,lower,move)
					else: _blade_pose(weapon,melee,heavy,wide,lower,move)
				elif weapon in Kit.GUNS:
					var shape=Kit.META[weapon].form
					var spec=Kit.GUNS[weapon]
					var sight=spec.sight
					var sidearm=weapon in Kit.OPTIONS[1]
					var heavy_arm=sight=="scope" or sight=="hip"
					p=Vector3(2.586*wide,-1.958,-5.649)
					r=Vector3(.113,.177*wide,-.072)
					aim=Vector3(0,-part.height,-4.976)
					if heavy_arm:
						p=Vector3(2.764*wide,-2.288,-6.038)
						r=Vector3(.105,.162*wide,-.084)
						aim.z=-5.615
					elif sidearm:
						p=Vector3(2.056*wide,-1.718,-5.412)
						r=Vector3(.126,.195*wide,-.073)
						aim.z=-4.52
					elif shape in ["p90","mp5","ump","ots"]:
						p=Vector3(2.35*wide,-1.79,-5.251)
					if part.has("issued"):
						if sight=="dual":
							p=Vector3(0,-1.741,-5.504)
							r=O
						elif part.pull:
							p=Vector3(1.66*wide,-.838,-5.494)
							r=Vector3(.096,.133,-.226)
							aim=Vector3(1.36,-.44,-6.02)
						Issue.pose(self,part,weapon,time,dt,wide,ads,reload_progress,recoil,sprint)
					elif part.has("feed"):
						part.butt.rotation.x=smoothstep(.13,.95,ads)*(.12 if part.bull else .27)
						part.butt.scale.z=1.-ads*(.083 if part.bull else .386)
						_long_action(part,spec,dt,reload_progress,recoil)
					else:
						if sight=="dual":
							p=Vector3(0,-1.828,-5.496)
							r=O
							_dual_action(part,wide,ads,reload_progress,recoil,sprint,time)
						else: _side_action(part,reload_progress,recoil)
					rig.visible=ads<.84 or sight!="scope"
	_prev_melee = melee
	if _flashes.has(weapon) and Kit.GUNS[weapon].sight!="dual":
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
		if stab>0.:
			var u=1.-stab
			var load=smoothstep(.0,.23,u)-smoothstep(.27,.465,u)
			var stab_out=smoothstep(.28,.50,u)-smoothstep(.50,.84,u)
			match Kit.ALT.get(weapon,""):
				"butt":
					p+=Vector3(.53,.23,.42)*load+Vector3(-2.86,.61,-2.64)*stab_out
					r+=Vector3(.42,-.34,.32)*load+Vector3(.26,1.87,-.64)*stab_out
					r.x+=.24*sin(PI*smoothstep(.50,.87,u))
				"fang":
					p+=Vector3(.44,-.67,.28)*stab_out
					r+=Vector3(-.18,.082,-.35)*stab_out
				"saber":
					p+=Vector3(-.44,-.86,.12)*load+Vector3(-3.62,.82,-1.31)*stab_out
					r+=Vector3(.2,-.49,-.26)*load+Vector3(-.13,.64,.68)*stab_out
				_:
					var raised=weapon in ["A064","A113"]
					p+=(Vector3(.32,.84,.46) if raised else Vector3(.171,-.149,.855))*load
					r+=(Vector3(.56,-.10,.47) if raised else Vector3(.076,-.035,-.197))*load
					p+=Vector3(-1.56,1.009,-1.633)*stab_out
					r+=Vector3(-.069,-.117,.127)*stab_out
		if charge>0.:
			p+=Vector3(-.617,.271,-1.139)*charge
			r+=Vector3(-.051,-.037,.077)*charge
		if attachment:
			p.z+=.473*recoil
			r.x+=.049*recoil
		var fire: MeshInstance3D = _flashes[weapon]
		if weapon in families:
			var mount=families[weapon]
			if mount.has("secondary_tip"):
				fire.position=mount.secondary_tip if attachment else mount.tip
		fire.visible = recoil > 0.695 and weapon not in ["crossbow","bow_gilt","sling","sling_gilt","snow"]
		if Kit.GUNS[weapon].effect in ["stone","arrow","snow"]: fire.visible=false
		if fire.visible:
			fire.rotation.z = time*135.0
			fire.scale = Vector3.ONE * (recoil - 0.695) * (3.7 - 1.26*ads)
			if weapon in Kit.META:
				var spec=Kit.GUNS[weapon]
				if spec.tune=="quiet" or spec.effect=="quiet": fire.scale*=.319
				elif spec.pellets>2 or attachment: fire.scale*=1.41
	var draw := 0.0 if blade else smoothstep(0.,.824,_draw)
	p += Vector3(.619,-3.226,.187)*draw
	r += Vector3(-.438,-.27,deg_to_rad(tune[Motion.ROLL]) if tune else -.495)*draw
	if tune:
		if blade and melee>0.:
			var contact=HEAVY_HIT if heavy else LIGHT_HIT
			var load=Motion.cut_load(melee/contact,tune)
			r.z+=deg_to_rad(tune[Motion.LIFT])*.43*load
			p.z+=tune[Motion.DRIVE]*.013*load
		elif weapon in Kit.GUNS and stab<=0. and shot_age<tune[Motion.SETTLE] and Kit.GUNS[weapon].sight!="dual":
			var thrust=Motion.impulse(shot_age,tune[Motion.SETTLE])*(1.-ads*.83)
			p.z+=tune[Motion.DRIVE]*.024*thrust
			r.x+=deg_to_rad(tune[Motion.LIFT])*.56*thrust
		elif weapon in Kit.UTILITY and melee>0. and melee<.37:
			var load=Motion.cut_load(melee/.37,tune)
			p.z+=tune[Motion.DRIVE]*.022*load
			r.z+=deg_to_rad(tune[Motion.LIFT])*.58*load
	var shake := (1.0-ads*0.941)
	if blade and melee > 0.:
		# Keep idle sway from sliding the point of contact during a hit stop.
		shake *= smoothstep(.004,.093,absf(melee-(HEAVY_HIT if heavy else LIGHT_HIT)))
	p.x += (sin(_phase)*move*0.112+sin(time*1.54)*0.019)*shake
	p.y += (cos(_phase*2)*move*0.061+sin(time*1.973)*0.035)*shake
	rig.rotation = r
	rig.position = p

# Rotate each swinging forearm between an on-screen wrist and an off-screen
# anchor near the elbow. Cuffs stay connected throughout the attack.
func _anchor(arm: Node3D, start: Vector3, anchor: Vector3) -> void:
	var y := anchor - start
	var x := y.cross(Z).normalized()
	var z := x.cross(y).normalized()
	arm.transform = Transform3D(Basis(x,y/3.6,z),start)

# Sleeve, palm and wrapped fingers for one-handed weapons.
func _fist(y: float, z: float) -> void:
	var wrist := Vector3(0.381,y-0.453,z+0.712)
	if z != 0:
		_sleeve(wrist,wrist+Vector3(0.833,-1.315,2.1))
	_tube(RUBBER,wrist,Vector3(0.255,y,z-0.09),0.45,0.551,9)
	var grip:=Vector3(0,y,z)
	for i in 4:
		var dy:=y+.358-i*.239
		var reach:=.392-i*.021
		if i==0 and z!=0.:
			_finger(grip,[Vector3(.34,.36,-.136),Vector3(.314,.427,-.553),Vector3(.192,.446,-.813),
				Vector3(-.061,.437,-.95),Vector3(-.143,.41,-.838),Vector3(-.143,.407,-.768)],
				[.165,.15,.15,.131,.107,0.],[LEATHER,SUEDE,LEATHER,RUBBER,RUBBER])
		else:
			_finger(Vector3(0,dy,z),[Vector3(.362,0,-.118),Vector3(.086,0,-.45),Vector3(-.145,0,-.448),
				Vector3(-reach,0,-.294),Vector3(-reach-.018,-.04,-.092),Vector3(-reach,-.069,.151),
				Vector3(-reach+.049,-.071,.247),Vector3(-reach+.086,-.074,.279)],
				[.167,.161,.15,.167,.144,.147,.11,0.],[LEATHER,SUEDE,LEATHER,RUBBER,RUBBER,RUBBER,RUBBER])
	_finger(grip,[Vector3(.362,-.443,.633),Vector3(.114,-.18,.682),Vector3(-.134,.087,.62),
		Vector3(-.241,.21,.522),Vector3(-.262,.235,.5),Vector3(-.282,.256,.478),
		Vector3(-.339,.324,.408),Vector3(-.419,.389,.282),Vector3(-.474,.439,-.06),
		Vector3(-.427,.334,-.269),Vector3(-.39,.288,-.314)],
		[.431,.417,.326,.291,.277,.284,.262,.238,.201,.129,0.],
		[RUBBER,LEATHER,LEATHER,RUBBER,RUBBER,SUEDE,SUEDE,LEATHER,RUBBER,RUBBER])

func _pistol(rig: Node3D) -> void:
	_panel(CARBON,0.63,[-2.81,0.038,-2.81,-0.376,-2.593,-0.574,-1.562,-0.574,-1.354,-0.343,0.431,-0.343,0.566,0.056],0.044)
	_panel(GUN,0.604,[-0.741,-0.218,-0.281,-2.463,0.666,-2.463,0.215,-0.181],0.064)
	_panel(BLACK,0.324,[-1.684,-0.381,-1.349,-1.0,-0.374,-1.0,-0.374,-0.895,-1.281,-0.895,-1.53,-0.381],0.022)
	_panel(BLACK,.118,[-1.215,-.323,-1.016,-.648,-1.041,-.799,-.918,-.675,-.978,-.331],.021)
	_panel(CARBON,.659,[-.571,-.526,-.198,-2.247,.519,-2.247,.103,-.489],.041)
	for i in 8:
		_slash(RUBBER,-.335,-2.144+i*.168,-.151-i*.039,.177,.386,.148)
	_bolt(-.333,-.672,-.252,.102)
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
	# Offline-baked Blender geometry, combined with the rigged fist
	# into one surface so the glint and lighting use the same shader.
	var geo = preload("res://shore.res").surface_get_arrays(0)
	_vertices = geo[Mesh.ARRAY_VERTEX]
	_normals = geo[Mesh.ARRAY_NORMAL]
	_colors = geo[Mesh.ARRAY_COLOR]
	_fist(-0.903,0)
	_knife_hand = _commit(rig)
	_sleeve(O,Y*3.6)
	_sword_arm = _commit(rig)
	_free_hand()
	_left_hands["knife"] = _commit(rig)

func _free_hand() -> void:
	# Free hand held forward for balance.
	var wrist := Vector3(-2.954,-2.516,-1.555)
	_sleeve(wrist,wrist+Vector3(-1.338,-0.952,2.097))
	var roll := Basis.from_euler(Vector3(.47,-.38,.23))
	_pad(RUBBER,wrist+Vector3(.249,.315,-.551),Vector3(.592,.434,.802),roll)
	_pad(SUEDE,wrist+Vector3(.153,.598,-.402),Vector3(.46,.243,.568),roll)
	_pad(LEATHER,wrist+Vector3(.129,.684,-.345),Vector3(.382,.163,.412),roll)
	for i in 4:
		var knuckle := wrist+Vector3(-.073+i*.258,.679+i*.014,-.734)
		var joint := knuckle+Vector3(-.023+i*.072,.228,-.594-.17*sin(PI*i/3))
		var tip := joint+Vector3(.128,-.207,-.381-i*.024)
		_finger(O,[knuckle-Vector3(.07,.197,-.241),knuckle,knuckle.lerp(joint,.75),joint,joint.lerp(tip,.71),tip,tip+.081*(tip-joint).normalized()],
			[.188,.174,.13,.142,.129,.107,0.],[SUEDE,LEATHER,SUEDE,RUBBER,RUBBER,RUBBER])
		_pad(RUBBER,knuckle+Y*.092,Vector3(.118,.138,.188),roll)
	var thumb := wrist+Vector3(.902,.31,-.634)
	var end := wrist+Vector3(1.146,.608,-1.064)
	_pad(SUEDE,wrist+Vector3(.692,.272,-.465),Vector3(.406,.266,.243),Basis(Y,.51))
	_pad(LEATHER,thumb,Vector3.ONE*.183)
	_tube(RUBBER,thumb,end,.181,.142)
	_pad(RUBBER,end,Vector3.ONE*.143)


func _anatomy(rgb: int, a: Vector3, b: Vector3, r: float, r2: float, sides: int) -> void:
	var proportions := Vector3(1,3.6,1)
	_tube(rgb,a*proportions,b*proportions,r,r2,sides)

var _ghost:ShaderMaterial

func veil(enabled:bool) -> void:
	if enabled and not _ghost:
		_ghost=ShaderMaterial.new()
		_ghost.shader=preload("res://strain_veil.gdshader")
	for part in _mutant_arms+_talons:
		part.material_override=_ghost if enabled else _opaque

func _claws(rig: Node3D) -> void:
	for side in [-1.0,1.0]:
		var s := float(side)
		var wrist := Vector3(3.216*s,-2.149,-1.593)
		_anatomy(HIDE,O,Y*.184,.436,.533,18)
		_anatomy(HIDE,Y*.184,Y*.502,.533,.704,18)
		_anatomy(HIDE,Y*.502,Y,.704,.603,18)
		for i in 7:
			var across := (i-3)*.113
			var a := Vector3(across*.72*s,.015,.385-absf(across)*.34)
			var b := Vector3((across+.044)*s,.178,.474-absf(across)*.23)
			var c := Vector3((across*1.28-.058)*s,.404,.623-absf(across)*.36)
			var d := Vector3((across*1.61-.116)*s,.669,.41-absf(across)*.21)
			var skin := SINEW if i%3==0 else HIDE
			_anatomy(skin,a,b,.056,.077,10)
			_anatomy(skin,b,c,.077,.111,10)
			_anatomy(skin,c,d,.111,.036,10)
		for i in 3:
			var v := Vector3(-.38*s,i*.109+.071,.28)
			_anatomy(INFECTION,v,v+Vector3(-.134*s,.015,.126),.139,.084,10)
			_anatomy(TUSK,v+Vector3(-.134*s,.015,.126),v+Vector3(-.339*s,.129,.221),.083,.002,10)
		_mutant_arms.append(_commit(rig))
		var palm := wrist+Vector3(-.391*s,.413,-.988)
		_tube(HIDE,wrist,palm,.438,.561,16)
		for i in 4:
			var a := palm+Vector3((-0.481+i*.306)*s,.108*sin(i*.875),.046)
			var b := a+Vector3((-.279+i*.168)*s,.978-i*.107,-.798)
			var c := b+Vector3((-.491+i*.192)*s,.187,-.719+i*.079)
			var tip := c+Vector3((-.691+.043*i)*s,-1.405+i*.164,-.331)
			var bend := c.lerp(tip,.5)+Vector3(-.017*s,.072,-.207)
			var tendon := wrist+Vector3((-0.236+i*.153)*s,.347,-.079)
			var knuckle := a+Vector3(.038*s,.353,-.126)
			_tube(HIDE,tendon,knuckle,.123,.194,14)
			_tube(SINEW,tendon+Y*.071,knuckle+Y*.112,.029,.037,9)
			_tube(HIDE,a,b,.241,.142,12)
			_tube(HIDE,knuckle,b,.189,.144,12)
			_joint(HIDE,b,.177)
			_tube(HIDE,b,c,.15,.121,12)
			_tube(INFECTION,c.lerp(b,.219),c,.126,.138,12)
			_joint(HIDE,c,.133)
			_tube(TUSK,c,bend,.127,.073,13)
			_tube(0x2C201E,bend,tip,.074,.001,12)
		var thumb := palm+Vector3(-.946*s,.031,.243)
		var end := thumb+Vector3(-.401*s,.048,-.319)
		_tube(HIDE,palm+Z*.32,thumb,.344,.191,12)
		_joint(HIDE,thumb,.215)
		_tube(HIDE,thumb,end,.204,.149,12)
		_joint(INFECTION,end,.154)
		_tube(TUSK,end,end+Vector3(-.067*s,.352,-.271),.141,.069,12)
		_tube(0x402D26,end+Vector3(-.067*s,.352,-.271),end+Vector3(.074*s,.601,-.611),.071,.001,12)
		_talons.append(_commit(rig))
	_injector=Supply.injector(_talons[1])
	# A broken carapace with six articulated-looking spines orbiting the core.
	_joint(Relics.MINT,O,.247)
	for i in 6:
		var ray:=Vector3(cos(i*TAU/6.),sin(i*TAU/6.),0.)
		var crown:=ray*.39
		_tube(Relics.JADE,crown-Z*.26,crown+Z*.072,.027,.093,7)
		_tube(Relics.ICE,crown+Z*.072,crown+Z*.12,.093,.074,7)
		_tube(Relics.GREEN,crown+Z*.12,ray*.32+Z*.34,.08,.008,7)
		_tube(Relics.MINT,ray*.24,ray*.37,.012,.028,7)
		_tube(TUSK,ray*.422,ray*.644-Z*.22,.047,.002,7)
	_nucleus=_commit(rig)
	_nucleus.visible=false

func _joint(rgb: int,p: Vector3,r: float) -> void:
	for i in 6:
		var a := PI*i/6
		var b := PI*(i+1)/6
		_tube(rgb,p+Z*(r*cos(a)),p+Z*(r*cos(b)),maxf(.001,r*sin(a)),maxf(.001,r*sin(b)),12)

func _carbine(rig: Node3D) -> void:
	# Cut muzzle brake, narrow barrel, return tube and sunken front post.
	_barrel(BLUED,-8.54,-5.49,.124)
	_barrel(IRON,-8.71,-7.77,.186)
	_barrel(BLUED,-8.73,-8.62,.213)
	_barrel(FERRULE,-8.63,-8.59,.203)
	_barrel(BLUED,-7.91,-7.69,.203)
	for i in 3:
		var z := -8.48+i*.193
		_box(INK,-.166,0,z,.048,.204,.122,.011)
		_box(INK,0,.161,z,.165,.051,.099,.009)
	for i in 5:
		_barrel(0x242424,-7.69+i*.036,-7.67+i*.036,.194)
	_barrel(BLUED,-7.36,-6.992,.22)
	_panel(BLUED,.227,[-7.327,.119,-7.268,.481,-7.185,.694,-7.036,.694,-7.027,.11],.031)
	_barrel(IRON,-7.277,-7.017,.189,.573)
	for s in [-1,1]:
		_tube(BLUED,Vector3(.133*s,.527,-7.148),Vector3(.214*s,1.029,-7.148),.052,.038,12)
		_tube(FERRULE,Vector3(.212*s,1.011,-7.148),Vector3(.224*s,1.041,-7.148),.041,.036,12)
	_tube(INK,Vector3(0,.711,-7.146),Vector3(0,.946,-7.146),.039,.024,12)
	_box(0xFFFA84,0,.95,-7.146,.044,.052,.051,.004)
	_barrel(IRON,-6.69,-6.31,.191)
	_panel(BLUED,.313,[-6.67,0,-6.55,.131,-6.147,.508,-5.891,.508,-5.89,.239,-6.37,.089],.024)
	_barrel(IRON,-6.069,-5.486,.199,.387)
	_barrel(BLACK,-6.021,-5.76,.232,.387)
	for i in 4:
		_barrel(INK,-5.731+i*.052,-5.705+i*.052,.213,.387)
	# Hand-rubbed timber shells and stamped retaining bands.
	_panel(WALNUT,.794,[-5.824,.182,-5.723,-.244,-5.474,-.361,-4.96,-.464,-3.37,-.481,-3.011,-.378,-2.959,.19],.108)
	_panel(ROSEWOOD,.832,[-5.64,-.175,-5.389,-.227,-3.454,-.226,-3.207,-.097,-3.243,.019,-5.479,.012],.043)
	_barrel(INK,-5.659,-2.737,.208,.349)
	_panel(WALNUT,.694,[-5.442,.259,-5.36,.518,-5.129,.619,-3.619,.633,-3.223,.55,-3.13,.249],.104)
	_box(INK,0,.221,-4.206,.534,.071,2.538)
	for i in 4:
		_box(ROSEWOOD,0,.231,-5.168+i*.569,.653,.146,.213,.042)
	for z in [-5.638,-3.138]:
		_box(BLUED,0,-.031,z,.841,.819,.156,.069)
		_box(IRON,0,.403,z,.751,.496,.156,.072)
		_box(FERRULE,0,.432,z+.061,.754,.461,.032,.012)
		_bolt(-.42,-.038,z,.066)
	# Receiver, action cover, recoil ribs, release lever and sling anchor.
	_box(INK,0,-.058,-.818,.842,.892,4.481,.045)
	_box(BLUED,0,-.143,-.897,.886,.826,4.284,.067)
	_box(IRON,0,-.039,-2.857,.902,.956,.367,.048)
	_box(BLACK,0,.177,-.436,.894,.089,3.749,.015)
	_barrel(BLUED,-2.234,1.133,.418,.248)
	_box(0x292B2F,0,.274,-.521,.865,.196,3.323,.054)
	_barrel(IRON,-2.301,-2.102,.436,.259)
	_barrel(IRON,.934,1.146,.429,.256)
	_tube(BLUED,Vector3(0,.251,1.13),Vector3(0,.239,1.337),.421,.323,18)
	_box(INK,0,.378,1.286,.351,.237,.174,.036)
	_box(IRON,0,.386,1.369,.267,.168,.157,.029)
	for i in 5:
		_box(FERRULE,0,.329+i*.027,1.451,.192,.013,.019,.004)
	for z in [-1.542,-.28,.311]:
		_barrel(0x292b2e,z-.038,z+.038,.435,.251)
		_barrel(IRON,z+.011,z+.037,.435,.254)
	for z in [-2.903,-2.71,-2.39,-1.114,-.813,.162,.968,1.144]:
		_bolt(-.447,-.253,z,.063)
	for z in [-2.851,-2.66,-.941,.131,.913]:
		_tube(IRON,Vector3(-.439,.019,z),Vector3(-.476,.019,z),.079,.068,18)
		_tube(BLUED,Vector3(-.474,.019,z),Vector3(-.488,.019,z),.058,.044,18)
	_panel(INK,.038,[-2.586,-.177,-2.519,-.064,-1.419,-.054,-1.304,-.188,-1.46,-.359,-2.385,-.359],.013,-.45)
	_panel(BLUED,.031,[-2.515,-.174,-2.491,-.095,-1.441,-.076,-1.372,-.191,-1.506,-.328,-2.358,-.328],.014,-.472)
	_box(IRON,-.451,-.397,-.496,.039,.081,1.479,.021)
	_box(INK,-.456,.061,-1.403,.044,.209,1.756,.02)
	_box(FERRULE,-.464,.086,-1.291,.052,.041,1.423,.009)
	_bolt(-.481,-.097,.403,.168)
	_panel(IRON,.07,[.329,-.097,.378,-.179,.925,-.219,.948,-.076],.018,-.487)
	_box(BLACK,-.542,-.146,.916,.087,.21,.199)
	for i in 5:
		_box(IRON,-.589,-.144,.842+i*.031,.019,.16,.016,.006)
	for i in 6:
		_box(POLISH,-.45,-.205,-.678+i*.041,.016,.042 if i%2 else .056,.015,0)
	_box(INK,0,-.524,-1.868,.947,.231,1.932,.044)
	_box(BLUED,0,-.594,-1.788,.977,.169,1.771,.038)
	_panel(INK,.337,[-1.154,-.561,-1.049,-1.006,-.875,-1.137,.118,-1.137,.213,-.945,.077,-.996,-.809,-1.007,-.931,-.851,-.948,-.571],.022)
	_panel(0x43403E,.113,[-.693,-.542,-.496,-.756,-.461,-.912,-.379,-.919,-.354,-.715,-.516,-.531],.021)
	_panel(ROSEWOOD,.637,[-.084,-.537,.529,-2.291,1.303,-2.281,.592,-.449],.107)
	_panel(WALNUT,.877,[1.163,.287,1.83,.304,2.461,.276,4.485,.098,4.563,-1.097,2.213,-.514,1.126,-.422],.138)
	_box(BLUED,0,-.089,1.309,.948,.831,.301,.062)
	_box(IRON,0,-.089,1.456,.923,.794,.031,.013)
	# Open tangent sight, witness notches and knurled elevation wheel.
	_box(BLUED,0,.64,-2.488,.689,.228,1.21,.043)
	_box(INK,0,.764,-2.493,.427,.044,1.026,.011)
	_box(IRON,0,.817,-2.411,.349,.084,.968,.012)
	for i in 8:
		_box(POLISH,-.095, .859,-2.828+i*.078,.098 if i%2 else .141,.005,.013,0)
	_box(IRON,0,.777,-1.936,.61,.251,.153,.023)
	for s in [-1,1]:
		_box(BLUED,s*.23,.908,-1.917,.214,.178,.163,.016)
		_box(POLISH,s*.168,.951,-1.827,.039,.037,.015,.003)
	_tube(IRON,Vector3(-.391,.806,-2.351),Vector3(.391,.806,-2.351),.135,-1,18)
	for i in 12:
		var phi := i*TAU/12.0
		_tube(BLUED,Vector3(-.438,.806+cos(phi)*.121,-2.351+sin(phi)*.121),Vector3(-.246,.806+cos(phi)*.121,-2.351+sin(phi)*.121),.031,-1,8)
	_bolt(-.42,.807,-2.351,.111)
	# Braided carry sling suspended from the left front swivel.
	_tube(IRON,Vector3(-.41,-.176,-5.553),Vector3(-.599,-.176,-5.553),.087,-1,12)
	_tube(BLUED,Vector3(-.581,-.179,-5.546),Vector3(-.581,-.67,-5.552),.034)
	_tube(BLUED,Vector3(-.581,-.66,-5.552),Vector3(-.314,-.66,-5.552),.034)
	_tube(BLUED,Vector3(-.323,-.66,-5.552),Vector3(-.323,-.272,-5.552),.037)
	_panel(STRAP,.219,[-5.605,-.618,-5.483,-1.557,-5.101,-2.393,-4.346,-3.116,-3.454,-3.504,-2.132,-3.517,.371,-2.991,3.862,-.424,3.796,-.341,.252,-2.852,-2.142,-3.381,-3.412,-3.36,-4.208,-3.029,-4.988,-2.302,-5.361,-1.53,-5.46,-.619],.024,-.471)
	_bolt(-.458,-.358,3.821,.139)
	_box(IRON,-.478,-1.054,-5.478,.316,.132,.234,.012)
	_commit(rig)
	_box(BLUED,-.576,.067,-2.132,.241,.136,.436,.042)
	_tube(IRON,Vector3(-.635,.062,-2.146),Vector3(-.916,.086,-2.21),.062,.099,16)
	_tube(BLUED,Vector3(-.853,.081,-2.19),Vector3(-.986,.097,-2.227),.111,.098,16)
	_charging_handle = _commit(rig)
	# The leading and trailing edges of the magazine curve in parallel.
	_panel(0x242627,.684,[-2.574,-.568,-2.753,-1.532,-3.097,-2.451,-3.583,-3.238,-2.241,-3.883,-1.68,-2.791,-1.339,-1.623,-1.226,-.594],.072)
	for i in 5:
		var f := i*.218
		_panel(BLUED,.061,[-2.501+f,-.894,-2.657+f,-1.556,-2.996+f,-2.489,-3.397+f,-3.153-i*.101,-3.273+f,-3.201-i*.101,-2.852+f,-2.529,-2.531+f,-1.631,-2.381+f,-.894],.029,-.343)
	_box(IRON,0,-.817,-1.954,.738,.078,1.396,.02)
	_panel(IRON,.742,[-3.572,-3.042,-3.688,-3.274,-2.22,-3.982,-2.124,-3.74],.039)
	_carbine_mag = _commit(rig)
	_grip()
	_left_hands["carbine"] = _commit(rig)
	_flash("carbine",rig,Vector3(0,0,-8.747))

func _blade_pose(weapon:String,t:float,heavy:bool,wide:float,lower:float,move:float) -> void:
	var knife:bool = Kit.gesture(weapon)=="knife"
	var axe:bool = Kit.gesture(weapon)=="axe"
	var added:bool = weapon in families
	var style:String=Kit.EDGES[weapon].style
	var sweep:bool=heavy and style=="wide" and added
	var hammer:bool=heavy and style=="chop"
	var two_handed:bool=added and families[weapon].has("support")
	var hand: MeshInstance3D
	var sleeve: MeshInstance3D
	var left: MeshInstance3D
	if added:
		hand=families[weapon].hand
		sleeve=families[weapon].arm
		left=families[weapon].left
	else:
		hand=_knife_hand if knife else _parts[weapon+"_hand"]
		sleeve=_sword_arm if knife else _parts[weapon+"_arm"]
		left=_left_hands.knife if knife else _parts[weapon+"_left"]
	# Local point on the sharpened bevel that crosses the sight line. This
	# also keeps the wider axe head beside the target when a hit is held.
	var bevel := Vector3(0,6.394,.173)
	var idle := Vector3(3.046*wide,-1.527,-.284)
	var tilt := Vector3(-1.133,.071*wide,.179)
	if knife:
		bevel = Vector3(0,3.423,.029)
		idle = Vector3(2.826*wide,-1.594,-.161)
		tilt = Vector3(-.867,.083*wide,.283)
	elif axe:
		bevel = Vector3(0,5.487,1.709)
		idle = Vector3(3.152*wide,-1.843,-.314)
		tilt = Vector3(-1.194,.110*wide,.12)
	if added:
		bevel=families[weapon].bevel
		if Kit.META[weapon].form in ["scythe","sabre","shovel","flail","mace"]:
			tilt.x-=.084
			idle.y-=.19
		if Kit.META[weapon].form in ["pick","hatchet"]: tilt.x+=.179
		if two_handed:
			idle=Vector3(1.446*wide,-1.117,-1.712)
			tilt=Vector3(-1.172,-.162,-.175)
			if weapon=="claymore":
				idle=Vector3(2.048*wide,-1.338,-1.481)
				tilt=Vector3(-.812,.018,.148)
	idle += Vector3(.893,-1.044,-.61)*lower - Y*.113*move
	tilt.x -= lower*.23
	var pose := Transform3D(Basis.from_euler(tilt),idle)
	if weapon=="claymore": pose.basis*=Basis(Y,.868)
	var offhand := Vector3(-.182*wide,-.264-.831*lower,-.147)
	var elbow := Vector3(4.241*wide,-4.593,1.42)
	var glint := Vector2.ZERO
	var age := (1.0-_draw)/DRAW_RATE
	if t > 0. and knife and heavy:
		# The short blade is driven straight out from the shoulder. Turn
		# the palm out on extraction so the point never crosses twice.
		var pull := smoothstep(0.,HEAVY_HIT*.61,t)
		var drive := smoothstep(HEAVY_HIT*.59,HEAVY_HIT,t)
		var roll := smoothstep(HEAVY_HIT,HEAVY_HIT+.195,t)
		var reset := smoothstep(HEAVY_HIT+.175,.89,t)
		var axis := Vector3(-.44,.48,-.782).normalized()
		var normal := axis.cross(Z).normalized()
		var edge := Basis(normal,axis,normal.cross(axis))*Basis(Y,.55)
		var contact := Vector3(.012,-.016,0)-edge*bevel
		contact.z = -4.0
		var ready := Transform3D(Basis.from_euler(Vector3(-1.27,-.52,.20)),Vector3(6.37*wide,-1.83,.38))
		var wrist := pose.interpolate_with(ready,pull).interpolate_with(Transform3D(edge,contact),drive)
		wrist.origin.y -= .37*sin(PI*drive)
		var follow := Transform3D(Basis.from_euler(Vector3(-.53,.35,-.56)),Vector3(3.6*wide,-1.43,-1.7))
		wrist = wrist.interpolate_with(follow,roll)
		wrist.origin.z -= .55*sin(roll*PI)
		pose = wrist.interpolate_with(pose,reset)
		pose.origin.y -= .60*sin(reset*PI)
		offhand += Vector3(.54,.55,-.75)*pull*(1.-drive)+Vector3(-1.15,-1.98,.25)*drive*(1.-reset)
		elbow += Vector3(.55,.35,.28)*pull*(1.-drive)+Vector3(-.98,-.16,-.66)*drive*(1.-reset)
		glint = Vector2(bevel.y-.42*bevel.z+clampf((t-HEAVY_HIT)*24.,-3.,.48),.89*drive*(1.-smoothstep(0.,.65,roll)))
	elif t > 0.:
		# Pull up and back for an overhand chop, or dip right for a rising
		# snap cut. The axe has a wider swing and a slower change of direction.
		var hit := HEAVY_HIT if heavy else LIGHT_HIT
		var chop := heavy and not axe
		var release := hit*(.60 if chop else (.675 if heavy else .335))
		var stop := (.567 if axe else .513) if heavy else (.458 if axe else .419)
		var pull := smoothstep(0.,release,t)
		var drive := clampf((t-release)/(hit-release),0.,1.)
		drive = drive*drive*(2.-drive)
		var follow := clampf((t-hit)/(stop-hit),0.,1.)
		follow = 1.-pow(1.-follow,2.25)
		var reset := smoothstep(stop,.861 if chop else .926,t)
		var loop := sin(reset*PI)
		var loaded := pull*(1.-drive)
		var carried := follow*(1.-reset)
		var wind := Vector3(3.612*wide,.274,.087) if heavy else Vector3(3.35*wide,-2.245,-.219)
		var cock := Vector3(-.844,.344,-.52) if heavy else Vector3(-1.696,-.284,.219)
		if knife:
			wind.x -= .389
			cock.x += .197
		elif axe:
			cock.z -= .16
		# Draw the hand out to the right, then roll the edge in. This
		# leaves an open sightline until the last part of the stroke.
		if chop:
			wind=Vector3(5.47*wide,-.76,.12)
			cock=Vector3(-1.26,-.23,-.53)
		elif sweep:
			wind=Vector3(5.77*wide,-1.407,.251)
			cock=Vector3(-1.364,.594,-.71)
		elif hammer:
			wind=Vector3(3.728*wide,.73,.336)
			cock=Vector3(-.663,.117,-.405)
		if two_handed:
			wind+=Vector3(-1.272,.287,-1.486)
			cock.z+=.118
		var ready := Transform3D(Basis.from_euler(cock),wind)
		# Keep the bevel over the point of contact and change how the
		# forearm carries it there. A slash exposes the flat as it rolls.
		var axis := Vector3(-.507,.403,-.763) if heavy else Vector3(-.64,.289,-.716)
		if knife:
			axis = Vector3(-.69,.371,-.621)
		elif axe:
			axis = Vector3(-.473,.327,-.824) if heavy else Vector3(-.514,.261,-.819)
		if chop:
			axis=Vector3(-.592,.396,-.716)
		elif sweep:
			axis=Vector3(-.726,.15,-.672)
		elif hammer:
			axis=Vector3(-.34,.496,-.799)
		axis = axis.normalized()
		var normal := axis.cross(Z).normalized()
		var roll:=.333 if not axe else .127
		if chop: roll=.996
		elif sweep: roll=1.137
		elif hammer: roll=.79
		elif not heavy and added: roll=.704
		var edge := Basis(normal,axis,normal.cross(axis))*Basis(Y,roll)
		var contact := Vector3(.024,-.026,0.)-edge*bevel
		contact.z = -3.709 if heavy else -3.256
		if sweep or chop: contact.z=-2.653
		elif hammer: contact.z=-2.982
		var impact := Transform3D(edge,contact)
		var across := Vector3(-1.375,-3.312,-2.634) if heavy else Vector3(-1.712,-2.983,-2.038)
		var finish := Vector3(-1.822,1.143,.063) if heavy else Vector3(-1.514,1.082,.107)
		if axe:
			across.x -= .417
			across.y -= .332
		elif knife:
			across.x -= .724
		if chop:
			# Carry the wrist over to the left before dropping it clear.
			# A blade comes back below the target, never through its face.
			across=Vector3(-2.36,-2.33,-3.45)
			finish=Vector3(-1.956,.68,1.02)
		elif sweep:
			across=Vector3(-3.765,-1.55,-2.382)
			finish=Vector3(-1.515,1.22,.47)
		elif hammer:
			across=Vector3(.016,-3.956,-2.716)
			finish=Vector3(-2.086,.292,.17)
		var end := Transform3D(Basis.from_euler(finish),across)
		var cut := pose.interpolate_with(ready,pull).interpolate_with(impact,drive)
		cut = cut.interpolate_with(end,follow)
		# Press down before drawing back. The edge drops clear of a target
		# during the brief catch, without adding a second swing on the return.
		if chop:
			cut.origin.y += .42*sin(PI*drive)-.29*sin(PI*follow)
			cut.origin.z -= .50*sin(PI*drive)
		elif sweep:
			cut.origin.y+=.22*sin(PI*drive)-.098*sin(PI*follow)
			cut.origin.z-=.52*sin(PI*follow)
		else:
			cut.origin.y -= sin(PI*follow)*(.749 if heavy else .585)
		pose = cut.interpolate_with(pose,reset)
		pose.origin += (Vector3(.86,-2.17,-.28) if chop else Vector3(.681,-1.304,.17))*loop
		pose.basis *= Basis(X,-.242*loop)*Basis(Y,-.45*loop)
		offhand += (Vector3(.54,.323,-.68) if chop else Vector3(-.42,.204,-.273))*loaded
		offhand += Vector3(-1.349,-2.994,.191)*drive*(1.-smoothstep(.25,.92,reset))
		elbow += Vector3(.45,.52,.386)*loaded+Vector3(-1.833,-.392,.456)*carried
		if chop:
			elbow += Vector3(-2.13,-.23,.58)*carried
		elif sweep:
			elbow+=Vector3(-2.63,-.27,.81)*carried
		var center := bevel.y-.42*bevel.z
		glint = Vector2(center+(t-hit)*22.,(.49 if heavy else .31)*drive*(1.-follow))
		if chop:
			glint.x=center+clampf((t-hit)*29.,-3.5,.54)
			glint.y=.84*smoothstep(.17,.91,drive)*(1.-smoothstep(.0,.52,follow))
	elif _draw > 0.:
		# Roll the edge out beside the lowering gun, then let the weighted
		# guard settle. The blade is ready to attack at 110 ms.
		var flip := smoothstep(.0,.092,age)
		var raise := smoothstep(.00,.073 if axe else .094,age)
		var settle := sin(PI*smoothstep(.042,.11,age))
		var start := Vector3(4.566*wide,-3.369 if axe else -4.144,-.311)
		var cock := Vector3(-.658,.08,-.463)
		if knife:
			start += Vector3(-.933,.571,.521)
			cock = Vector3(-.28,-.44,-.97)
		elif axe:
			cock.z += .161
			start.y -= .429
		pose.origin = start.lerp(idle,raise)+Vector3(-.115,.27,-.377)*settle
		pose.basis = Basis.from_euler(cock.lerp(tilt,flip))
		pose.basis *= Basis(Y,1.459*(1.-flip)-.306*settle)
		if weapon=="claymore": pose.basis*=Basis(Y,.868*flip)
		if knife:
			# The tip describes a small arc before the guard seats in the palm.
			var arc := sin(PI*smoothstep(.004,.095,age))
			pose.origin += Vector3(-.30,.44,.50)*arc
			pose.basis *= Basis(Z,.53*arc)*Basis(X,.31*arc)
		offhand += Vector3(-.559,-2.512,.285)*(1.-smoothstep(.011,.095,age))
		glint.x = (2.34 if knife else 3.77)*lerpf(.04,1.77,smoothstep(.028,.099,age))
		glint.y = smoothstep(.029,.049,age)-smoothstep(.075,.104,age)
	_blade_finish.set_shader_parameter("blade_glint",glint)
	hand.transform = pose
	if added and families[weapon].has("spark"):
		var star=families[weapon].spark
		star.visible=glint.y>.10
		star.position=Vector3(0,clampf(glint.x,.18,bevel.y),bevel.z+.105)
		star.scale=Vector3.ONE*maxf(.004,glint.y*2.32)
	if weapon=="flail":
		_flail_follow(families[weapon],pose,t,heavy,age,move)
	if two_handed:
		var grip=Transform3D(Basis(Y,.968).scaled(Vector3(-1,1,1)),Vector3(0,-1.327,0))
		left.transform=pose*grip
		_anchor(families[weapon].support,left.transform*GRIP_WRIST,Vector3(-3.627*wide,-4.551,1.24))
	else: left.position = offhand
	_anchor(sleeve,pose*GRIP_WRIST,elbow)

func _flail_follow(part,pose:Transform3D,t:float,heavy:bool,age:float,move:float):
	# Successive links pivot about their neighbour. The chain tightens on
	# contact and its free end overshoots the handle during the recovery.
	var hit:=HEAVY_HIT if heavy else LIGHT_HIT
	var loaded:=smoothstep(0.,hit*.6,t)-smoothstep(hit*.6,hit,t)
	var carry:=smoothstep(hit,hit+.23,t)-smoothstep(hit+.23,.94,t)
	var loose:=1.-smoothstep(0.,hit,t)+smoothstep(hit+.29,.98,t)
	var bend:=.96*loaded-.82*carry+.158*loose*sin(_phase*.79)*move
	var droop:=-.531*loose-.311*loaded-.225*carry-.24*(1.-smoothstep(.012,.097,age))
	for j in 7:
		var pivot:=Y*(3.31+j*.341)
		var turn:=Basis(X,droop/7.)*Basis(Z,bend*(.19-.015*j))
		pose=pose*Transform3D(turn,pivot-turn*pivot)
		part.chain[j].transform=pose
	part.weight.transform=pose

func _throw_pose(t:float,wide:float,lower:float,kit:Dictionary={}) -> void:
	var held=_parts if kit.is_empty() else kit
	var back := smoothstep(0.,.212,t)-smoothstep(.212,.367,t)
	var cast := smoothstep(.213,.394,t)-smoothstep(.54,.877,t)
	var fold := smoothstep(.491,.84,t)
	var hand := Transform3D.IDENTITY
	hand.origin = Vector3(2.328*wide,-1.562-lower*.552,-.071) + Vector3(1.732,1.277,1.144)*back
	hand.origin += Vector3(-1.729,1.289,-3.041)*cast + Vector3(.546,-3.218,.132)*fold
	hand.basis = Basis.from_euler(Vector3(-.19,.419,-.156)+Vector3(.782,-.27,-.847)*back+Vector3(-.591,.312,.628)*cast)
	held.shell.visible = t < .37
	held.fist.visible = t < .37
	held.palm.visible = t >= .37
	held.shell.transform = hand
	held.fist.transform = hand
	held.palm.transform = hand
	_anchor(held.throw_arm,hand*Vector3(.381,-.689,.712),Vector3(3.473,-4.379,1.493))

func _long_action(part,spec,dt,reload,recoil):
	var pull=smoothstep(.155,.417,reload)-smoothstep(.53,.806,reload)
	var grab=smoothstep(0.,.171,reload)-smoothstep(.781,.943,reload)
	var cycle=sin(PI*clampf((reload-.787)/.163,0.,1.))
	var drop=Vector3(-.237,-2.945,-.494)
	var twist=Vector3(.223,0.,-.172)
	var reach=Vector3(.163,-.834,1.939)
	match part.feed:
		"top","reservoir":
			drop=Vector3(-1.813,2.511,-.711)
			reach=Vector3(.488,1.551,1.529)
		"wheel":
			drop=Vector3(-1.749,-.532,-.151)
			reach=Vector3(.406,-.116,1.613)
			twist=Vector3(-.028,.419,-.18)
		"belt","power","drum":
			drop=Vector3(-1.084,-3.465,.117)
			reach=Vector3(-.258,-.938,1.581)
		"helix":
			drop=Vector3(-.925,-2.125,-1.116)
			reach=Vector3(0,-.481,.441)
		"tube":
			drop=Vector3(0,0,.62)
			reach=Vector3(.041,-.616,1.926)
			pull=absf(sin(PI*reload*4.))*.483
		"quiver":
			drop=Vector3(-1.047,1.356,.369)
			reach=Vector3(.482,1.059,.551)
	part.mag.position=drop*pull
	part.mag.rotation=twist*pull
	part.forearm.position=reach*grab+part.mag.position
	part.forearm.rotation=twist*pull*.56
	if part.feed=="wheel":
		var index=smoothstep(.029,.264,shot_age)
		var loading=smoothstep(.29,.69,reload)
		part.mag.rotation.z+=TAU/6.*(index+6.*loading)
		part.mag.position+=part.axle-part.mag.basis*part.axle
	if part.has("pump"):
		var pump=.749*sin(PI*clampf((shot_age-.119)/.335,0.,1.))
		part.pump.position.z=pump
		part.forearm.position.z+=pump
	if part.has("rotor"):
		_rotor_speed=move_toward(_rotor_speed,29. if recoil>.223 else 0.,dt*(127. if recoil>.223 else 16.))
		part.rotor.rotation.z+=dt*_rotor_speed
	if part.has("bolt"):
		var bolt=sin(PI*clampf((shot_age-.126)/.394,0.,1.)) if spec.effect=="bolt" else 0.
		part.bolt.position.z=.46*recoil+.626*cycle+.951*bolt
		part.bolt.rotation.z=.483*bolt
	if part.has("arrow"):
		var tension=smoothstep(.272,.746,shot_age)*(1.-pull)
		part.arrow.visible=tension>.541
		part.arrow.position.z=-(1.-tension)*1.34
		part.string.scale.z=.118+.882*tension
		part.string.position.z=-5.788*(1.-part.string.scale.z)

func _side_action(part,reload,recoil):
	var drop=smoothstep(.141,.432,reload)-smoothstep(.523,.817,reload)
	var lock=sin(PI*clampf((reload-.745)/.229,0.,1.))
	if part.has("slide"): part.slide.position.z=recoil*.391+lock*.441
	if part.has("mag"): part.mag.position=Vector3(-.193,-2.581,.377)*drop
	if part.has("wheel"):
		part.wheel.position=part.hub+Vector3(-1.053,-.266,.385)*drop
		part.wheel.rotation=Vector3(.212*drop,-.28*drop,TAU*(drop*.832+(shot_step-recoil)/float(part.n)))
	if part.has("hinge"):
		var pivot=Vector3(0,-.09,-1.871)
		part.hinge.transform=Transform3D(Basis(X,-.665*drop),O)
		part.hinge.position=pivot-part.hinge.basis*pivot
	if part.has("rubber"):
		var flex=.039+.961*smoothstep(.10,.46,shot_age)+charge*.589
		part.rubber.scale.z=flex

var shot_step=0
var fired_at=Vector2(-100.,-100.)

func report(clock:float,hand:int):
	hand_fired=hand
	shot_age=0.
	shot_step+=1
	if hand>=0: fired_at.x=clock
	if hand<=0: fired_at.y=clock

func _dual_action(part,wide,aim,reload,recoil,sprint,time):
	for side in [-1.,1.]:
		var pieces=part if side>0 else part.pair
		var pulse=recoil if hand_fired==int(side) or hand_fired==0 else 0.
		var q=clampf((reload-(.14 if side<0. else 0.))/.85,0.,1.)
		var tilt=sin(PI*q)
		var drop=smoothstep(.117,.386,q)-smoothstep(.557,.755,q)
		var pose=Transform3D(Basis.from_euler(Vector3(.134+.105*pulse+.215*tilt,.194*wide*side+sprint*.109*side,-side*(.081+.613*tilt+.163*sprint))),Vector3(side*(2.243*wide+.321*tilt-aim*.42),.15*tilt-sprint*.38+.061*side*sin(_phase),.553*pulse))
		if side<0.: pose.basis=pose.basis.scaled_local(Vector3(-1,1,1))
		pieces.receiver.transform=pose
		pieces.mag.transform=pose.translated_local(Vector3(0,-2.795,.641)*drop)
		pieces.slide.transform=pose.translated_local(Vector3(0,0,.337*pulse+.482*tilt))
		pieces.flash.visible=pulse>.695
		if pieces.flash.visible:
			var power=(pulse-.695)*(1.1 if Kit.GUNS[_current].tune=="quiet" else 3.38)
			pieces.flash.transform=pose.translated_local(part.tip)*Transform3D(Basis(Z,time*163.).scaled(Vector3.ONE*power),O)

# The two wrists are posed independently, keeping a separate elbow for each.
func _pair_pose(part,t,strong,wide,lower,move):
	if _current not in Kit.ENTRIES and t>0. and (_prev_melee==0. or _prev_melee>t): _attacker=1-_attacker
	var age=(1.-_draw)/DRAW_RATE
	var mark=HEAVY_HIT if strong else LIGHT_HIT
	var pull=smoothstep(.0,mark*.58,t)
	var drive=smoothstep(mark*.56,mark,t)
	var follow=smoothstep(mark,mark+.23,t)
	var reset=smoothstep(mark+.164,.948,t)
	var draw=1.-smoothstep(.001,.104,age)
	var style=Kit.META[_current].form
	var punch=style in ["punch","knuckle","gloves"] or _current=="hero_knife"
	var gleam=0.
	for i in 2:
		var s=1. if i==0 else -1.
		var pieces=part if i==0 else part.pair
		var ready=Vector3(2.884*wide+.619*lower,(-.934 if punch else -1.474)-.64*lower-.103*move,-.271)
		var tilt=Vector3(-.96 if not punch else -.588,.325,.344)
		if style=="gloves":
			tilt=Vector3(.074,.113,-.208)
			ready=Vector3(2.345*wide+.73*lower,-.827-.77*lower,-.319)
		if _current=="C035":
			# Keep both curved cutting edges away from the reticle at rest.
			tilt=Vector3(-1.19,.064,-.164)
			ready=Vector3(3.245*wide+.55*lower,-1.323-.46*lower,-.585)
		if _current=="hero_knife":
			tilt=Vector3(.12,.19,-.168)
			ready=Vector3(2.597*wide+.64*lower,-1.178-.63*lower,-.428)
		if style=="tonfa": tilt.x=.171
		var pose=Transform3D(Basis.from_euler(tilt),ready)
		pose.origin+=Vector3(.68,-2.909,.24)*draw
		pose.basis*=Basis(Z,.97*draw)
		if t>0. and (strong or i==_attacker):
			var start=pose
			var wind=Transform3D(Basis.from_euler(Vector3(-.643,.159,-.365)),ready+Vector3(.99,.663,.285))
			var axis=Vector3(-.49,.367,-.791).normalized()
			var normal=axis.cross(Z).normalized()
			var basis=Basis(normal,axis,normal.cross(axis))*Basis(Y,.21)
			if style=="tonfa": basis=Basis.looking_at(Vector3(-.482,.029,-.89).normalized(),Y)
			if style=="gloves" or _current=="hero_knife": basis=Basis.from_euler(Vector3(-.27,.239,-.279))
			var crossing=Vector3(.014 if i==0 else -.034,.098*s,0.)-basis*part.bevel
			crossing.z=-4.069-.698*i
			if punch: crossing.x=maxf(.608,crossing.x)
			if style=="knuckle":
				basis=Basis.from_euler(Vector3(-.361,.173,-.311))
				crossing=Vector3(.691,.39-.226*i,-2.928-.524*i)
			if style=="gloves" or _current=="hero_knife":
				crossing=Vector3(.846,.167-.342*i,-2.461-.429*i)
			if style=="tonfa":
				crossing.z=-2.457-.673*i
			var contact=Transform3D(basis,crossing)
			var past=Transform3D(Basis.from_euler(Vector3(-1.473,1.017,.091)),Vector3(-1.094,-2.762,-3.07-.718*i))
			if style=="tonfa": past=Transform3D(Basis.from_euler(Vector3(-.181,.814,.143)),Vector3(1.316,-1.603,-2.46))
			if punch: past=Transform3D(Basis.from_euler(tilt),Vector3(1.419,-1.489,-2.525))
			pose=pose.interpolate_with(wind,pull).interpolate_with(contact,drive).interpolate_with(past,follow)
			pose.origin.y+=sin(PI*drive)*.236-sin(PI*follow)*.557
			pose=pose.interpolate_with(start,reset)
			pose.origin.y-=sin(PI*reset)*.597
			gleam=drive*(1.-follow)
		elif t>0.:
			pose.origin+=Vector3(.735,-.872,.216)*sin(t*PI)
		if s<0:
			pose.origin.x*=-1.
			pose.basis=pose.basis.scaled(Vector3(-1,1,1))
		pieces.hand.transform=pose
		_anchor(pieces.arm,pose*(EdgeForge.CUFF if style=="gloves" else GRIP_WRIST),Vector3(s*4.16*wide,-4.8,1.587))
	_blade_finish.set_shader_parameter("blade_glint",Vector2(part.bevel.y+(t-mark)*17.,gleam))
