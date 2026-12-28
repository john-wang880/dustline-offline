## Isolated view with an orthographic tracking option and native GLB cameras.
extends SubViewportContainer
const Actor = preload("../archive_actor.gd")

var performer: Actor
var view := SubViewport.new()
var scene := Node3D.new()
var camera := Camera3D.new()
var pulse := OmniLight3D.new()
var target := false
var current := -1
var last := -1
var asset := ""
var yaw := 0.0
var pitch := 0.0
var zoom := 1.0
var _shade := Color("273b55")

func mount(node: Actor, opponent: bool = false) -> void:
    target = opponent
    performer = node
    stretch = true
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    view.size = Vector2i(size)
    view.msaa_3d = Viewport.MSAA_4X
    view.own_world_3d = true
    view.transparent_bg = true
    view.render_target_update_mode = SubViewport.UPDATE_ONCE
    add_child(view)
    view.add_child(scene)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("121d2b")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("c9d8e3")
    env.ambient_light_energy = 0.57
    env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure = 1.11
    var world := WorldEnvironment.new()
    world.environment = env
    scene.add_child(world)
    _key(Vector3(-3.6,4,2.3),Color("ffe6c9"),2.1)
    _key(Vector3(2.8,2,-3.5),Color("95deff") if not target else Color("ffb285"),2.6)
    _key(Vector3(3.8,0.3,2.8),Color("c5e2ff"),0.92)
    pulse.visible = false
    pulse.omni_range = 1.35
    pulse.omni_attenuation = 1.55
    scene.add_child(pulse)
    camera.current = true
    scene.add_child(camera)
    scene.add_child(performer)
    if target:
        _plinth()

func _key(eye: Vector3, tint: Color, strength: float) -> void:
    var lamp := DirectionalLight3D.new()
    lamp.light_energy = strength
    lamp.light_color = tint
    scene.add_child(lamp)
    lamp.look_at_from_position(eye,Vector3.ZERO)

func _surface(mesh: Mesh, color: Color, elevation: float, lit: bool = false) -> void:
    var obj := MeshInstance3D.new()
    var paint := StandardMaterial3D.new()
    paint.albedo_color = color
    paint.metallic = 0.39
    paint.roughness = 0.68
    if lit:
        paint.emission_enabled = true
        paint.emission = color
        paint.emission_energy_multiplier = 0.67
    obj.mesh = mesh
    obj.material_override = paint
    obj.position.y = elevation
    scene.add_child(obj)

func _plinth() -> void:
    for i in 2:
        var plate := CylinderMesh.new()
        plate.radial_segments = 84
        plate.top_radius = 0.82-i*0.025
        plate.bottom_radius = plate.top_radius+0.012
        plate.height = 0.039
        _surface(plate,Color("142335") if i==0 else Color("213242"),-0.064+0.04*i)
    for radius: float in [0.69,0.75]:
        var shape := TorusMesh.new()
        shape.inner_radius = radius
        shape.outer_radius = radius+0.006
        shape.rings = 92
        shape.ring_segments = 6
        _surface(shape,Color("865535") if radius<0.7 else Color("d98954"),-0.003,true)

func reset_camera() -> void:
    current = -1
    yaw = 0
    pitch = 0
    zoom = 1.0

func draw_pose(index: int, force: bool = false) -> void:
    visible = performer.visible and performer.animated
    if not visible:
        last = -1
        return
    var frame := performer.frame_number()
    if not force and frame == last and current == index and asset == performer.id:
        return
    if index != current or asset != performer.id:
        reset_camera()
    last = frame
    asset = performer.id
    current = index
    performer.update_light(pulse,0.85)
    var aspect := size.x/size.y
    if index < 1 or index > performer.record.camera.lenses.size():
        performer.configure_follow(camera,aspect)
    else:
        performer.configure_camera(camera,index,aspect)
    if yaw != 0.0 or pitch != 0.0:
        var axis := camera.global_basis.z
        var depth := camera.global_position.dot(axis) if camera.projection==Camera3D.PROJECTION_ORTHOGONAL else 0.0
        var focus := camera.global_position-axis*depth
        var a := atan2(axis.x,axis.z)+yaw
        var b := clampf(asin(axis.y)+pitch,-1.49,1.49)
        axis = Vector3(sin(a)*cos(b),sin(b),cos(a)*cos(b))
        camera.global_transform = Transform3D(Basis.looking_at(-axis,Vector3.UP),focus+axis*depth)
    if camera.projection==Camera3D.PROJECTION_ORTHOGONAL:
        camera.size = camera.size/zoom
    else:
        camera.fov = clampf(rad_to_deg(2*atan(tan(deg_to_rad(camera.fov)*0.5)/zoom)),8,163)
    view.render_target_update_mode = SubViewport.UPDATE_ONCE
