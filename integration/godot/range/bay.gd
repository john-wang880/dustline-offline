## A self-contained, original single-lane practice bay. Batch static geometry
## by material rather than attaching hundreds of independent mesh nodes.
extends Node3D

const Volume = preload("target_volume.gd")
const SLATE := Color("354556")
const INK := Color("172332")
const STEEL := Color("53687b")
const TRACK := Color("748493")
const WHITE := Color("d8f2ed")
const JADE := Color("65ffdc")
const OCHRE := Color("ffac4d")
const BLACK := Color("101923")
var skin := SurfaceTool.new()
var glow := SurfaceTool.new()
var font: Font
var pad := Node3D.new()
var shade := Node3D.new()

func build(screen_font: Font) -> void:
    font=screen_font
    var env := Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("1a2934")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("c7d4ed")
    env.ambient_light_energy=0.72
    env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=1.14
    var environment := WorldEnvironment.new()
    environment.environment=env
    add_child(environment)
    _lamp(Vector3(-3.2,4.2,3.1),Color("ffe4c7"),2.05)
    _lamp(Vector3(2.5,1.9,-3.0),Color("84e9ff"),2.42)
    _lamp(Vector3(2.4,0.5,2.8),Color("b9e8fe"),0.64)
    skin.begin(Mesh.PRIMITIVE_TRIANGLES)
    glow.begin(Mesh.PRIMITIVE_TRIANGLES)
    _deck()
    _ends()
    _sides()
    _ceiling()
    _batch(skin,false)
    _batch(glow,true)
    add_child(pad)
    add_child(shade)
    _ring(pad,0.91,0.933,OCHRE)
    _ring(pad,0.77,0.776,TRACK)
    _shadow()

func _lamp(where: Vector3, hue: Color, power: float) -> void:
    var key := DirectionalLight3D.new()
    key.light_color=hue
    key.light_energy=power
    add_child(key)
    key.look_at_from_position(where,Vector3.ZERO)

func _batch(source: SurfaceTool, lit: bool) -> void:
    var paint := ShaderMaterial.new()
    paint.shader=preload("bay.gdshader")
    paint.set_shader_parameter("lamp",lit)
    var obj := MeshInstance3D.new()
    obj.mesh=source.commit()
    obj.material_override=paint
    add_child(obj)

func _face(source: SurfaceTool, center: Vector3, a: Vector3, b: Vector3, tint: Color) -> void:
    var normal := a.cross(b).normalized()
    source.set_normal(normal)
    source.set_color(tint)
    for corner in [a+b,a-b,-a-b,-a-b,-a+b,a+b]:
        source.add_vertex(center+corner)

func _box(center: Vector3, span: Vector3, hue: Color, lit: bool = false, tilt: float = 0.0) -> void:
    var batch := glow if lit else skin
    var a := Vector3.RIGHT.rotated(Vector3.BACK,tilt)*span.x*0.5
    var b := Vector3.UP.rotated(Vector3.BACK,tilt)*span.y*0.5
    var c := Vector3.BACK*span.z*0.5
    for side in [-1,1]:
        _face(batch,center+a*side,b*side,c,hue)
        _face(batch,center+b*side,c*side,a,hue)
        _face(batch,center+c*side,a*side,b,hue)

func _type(content: String, at: Vector3, px: float, hue: Color, rot: Vector3=Vector3.ZERO) -> void:
    var label := Label3D.new()
    label.text=content
    label.font=font
    label.font_size=88
    label.pixel_size=px/88.0
    label.modulate=hue
    label.outline_size=0
    label.position=at
    label.rotation=rot
    label.double_sided=false
    label.shaded=false
    add_child(label)

func _deck() -> void:
    _box(Vector3(0,-0.13,8.8),Vector3(11.3,0.2,26.2),BLACK)
    for x in range(-3,4):
        for z in range(-2,11):
            var paint := Color("394659") if absi(x)<2 else SLATE
            var jitter := float(posmod(x*7+z*13,5))*0.013
            _box(Vector3(x*1.6,-0.026,2*z+1),Vector3(1.584,0.052,1.984),paint.lightened(jitter))
    for side in [-1,1]:
        _box(Vector3(side*2.18,0.003,8.8),Vector3(0.035,0.005,26),TRACK)
        _box(Vector3(side*2.52,0.004,8.8),Vector3(0.17,0.005,26),INK)
        _box(Vector3(side*4.72,0.004,8.8),Vector3(0.195,0.005,26),INK)
        for z in range(-3,22):
            var large := z%5==0
            _box(Vector3(side*(2.05 if large else 2.12),0.007,z),Vector3(0.29 if large else 0.13,0.003,0.034),OCHRE if large else TRACK,large)
            _box(Vector3(side*2.52,0.008,z),Vector3(0.025,0.004,0.84),Color("50bdac"),true)
            if large:
                _type("%02d M" % z,Vector3(side*1.73,0.014,z),0.187,WHITE,Vector3(-PI/2,0,0))
    _box(Vector3(0,0.006,0),Vector3(4.36,0.003,0.014),TRACK)
    for z in range(1,21):
        _box(Vector3(0,0.005,z),Vector3(0.02,0.003,0.32),TRACK)

func _ends() -> void:
    for side in [-1,1]:
        var z := Volume.END_WALL if side<0 else Volume.ENTRY
        _box(Vector3(0,2.93,z+0.18*side),Vector3(11.5,6.0,0.36),INK)
        for i in range(-4,5):
            var c := SLATE if absi(i)<2 else STEEL
            for tier in range(3):
                _box(Vector3(i*1.22,0.98+tier*1.96,z-side*0.041),Vector3(1.19,1.925,0.08),c.darkened(0.12*tier))
        for sign in [-1,1]:
            _box(Vector3(sign*1.9,2.9,z-side*0.11),Vector3(0.1,5.8,0.17),BLACK)
            _box(Vector3(sign*1.9,2.83,z-side*0.205),Vector3(0.021,3.18,0.014),JADE,true)
            _box(Vector3(sign*4.2,2.9,z-side*0.09),Vector3(0.13,5.8,0.16),INK)
            for j in 6:
                _box(Vector3(sign*(2.3+j*0.305),0.47,z-side*0.1),Vector3(0.147,0.39,0.014),OCHRE,false,sign*0.43)
        _box(Vector3(0,0.16,z-side*0.1),Vector3(11.2,0.32,0.2),INK)
        _box(Vector3(0,4.17,z-side*0.105),Vector3(11.2,0.16,0.21),BLACK)
        _box(Vector3(0,4.17,z-side*0.22),Vector3(3.1,0.046,0.02),WHITE,true)
    var panel_z := Volume.END_WALL+0.101
    _type("16",Vector3(-3.03,2.89,panel_z),1.35,OCHRE)
    _type("A R C H I V E",Vector3(-3.03,2.22,panel_z),0.185,WHITE)
    _type("0 1",Vector3(3.07,2.91,panel_z),0.82,WHITE)
    _type("T E S T   B A Y",Vector3(3.07,2.3,panel_z),0.17,JADE)
    _type("R A N G E     /     1 6",Vector3(0,2.36,Volume.ENTRY-0.11),0.33,WHITE,Vector3(0,PI,0))

func _sides() -> void:
    for side in [-1,1]:
        _box(Vector3(5.76*side,2.9,8.8),Vector3(0.32,5.8,26.2),INK)
        _box(Vector3(5.39*side,0.235,8.8),Vector3(0.49,0.47,26),BLACK)
        _box(Vector3(5.31*side,3.88,8.8),Vector3(0.48,0.18,26),INK)
        for i in 10:
            var z := -2.9+i*2.6
            _box(Vector3(5.41*side,1.17,z),Vector3(0.34,1.54,2.56),SLATE)
            _box(Vector3(5.19*side,1.78,z),Vector3(0.12,0.07,2.5),OCHRE)
            _box(Vector3(5.55*side,2.92,z),Vector3(0.15,1.83,2.54),Color("244155"))
            _box(Vector3(5.35*side,2.88,z-1.3),Vector3(0.41,5.76,0.29),STEEL)
            _box(Vector3(5.14*side,2.9,z-1.3),Vector3(0.08,4.8,0.16),INK)
            _box(Vector3(5.1*side,2.66,z-1.3),Vector3(0.043,0.68,0.051),JADE,true)
            _box(Vector3(5.1*side,3.88,z),Vector3(0.07,0.033,1.85),WHITE,true)
            _box(Vector3(5.13*side,0.27,z),Vector3(0.07,0.03,1.16),Color("4ac6b0"),true)
            for j in range(5):
                _box(Vector3(5.18*side,0.85+j*0.091,z),Vector3(0.14,0.044,1.14),INK)

func _ceiling() -> void:
    _box(Vector3(0,5.92,8.8),Vector3(11.56,0.24,26.3),BLACK)
    for i in range(11):
        var z := -4.2+i*2.6
        _box(Vector3(0,5.62,z),Vector3(11.2,0.33,0.29),SLATE)
        for side in [-1,1]:
            _box(Vector3(side*4.71,5.1,z),Vector3(0.23,2.18,0.29),STEEL, false,-side*0.8)
            _box(Vector3(side*2.41,5.34,z),Vector3(2.78,0.06,0.118),WHITE,true)
    for side in [-1,1]:
        _box(Vector3(side*0.72,5.23,8.8),Vector3(0.18,0.3,26),INK)

func _ring(parent: Node3D, inside: float, outside: float, hue: Color) -> void:
    var hoop := TorusMesh.new()
    hoop.inner_radius=inside
    hoop.outer_radius=outside
    hoop.rings=96
    hoop.ring_segments=4
    var item := MeshInstance3D.new()
    item.mesh=hoop
    var paint := StandardMaterial3D.new()
    paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.albedo_color=hue
    item.material_override=paint
    item.position.y=0.014
    parent.add_child(item)

func _shadow() -> void:
    var mesh := SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 48:
        mesh.set_color(Color(0.005,0.008,0.013,0.83))
        mesh.add_vertex(Vector3.ZERO)
        for angle in [TAU*i/48,TAU*(i+1)/48]:
            mesh.set_color(Color(0.005,0.008,0.013,0.0))
            mesh.add_vertex(Vector3(cos(angle)*0.85,0.0,sin(angle)*0.53))
    var paint := StandardMaterial3D.new()
    paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.vertex_color_use_as_albedo=true
    paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    paint.cull_mode=BaseMaterial3D.CULL_DISABLED
    var item := MeshInstance3D.new()
    item.mesh=mesh.commit()
    item.material_override=paint
    item.position=Vector3(0,0.016,0)
    shade.add_child(item)
