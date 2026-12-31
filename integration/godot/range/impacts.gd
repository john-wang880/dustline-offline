## Bounded, time-based world-space traces, contact flashes and throwable arc.
extends Node3D

const Shot = preload("range_shot.gd")
const HONEY := Color("ffbe65")
const ICE := Color("71fbff")
const CORE := Color("fff3d6")

var camera: Camera3D
var paint := StandardMaterial3D.new()
var strokes := ImmediateMesh.new()
var marks := MeshInstance3D.new()
var lamp := OmniLight3D.new()
var charge := MeshInstance3D.new()
var held_model: Node3D
var fallback: Mesh
var sparks: Array[Dictionary]=[]
var launch_time := -1.0
var launch_point := Vector3.ZERO
var muzzle_cache := {}

func setup(lens: Camera3D) -> void:
    camera=lens
    paint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    paint.vertex_color_use_as_albedo=true
    paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    paint.cull_mode=BaseMaterial3D.CULL_DISABLED
    marks.mesh=strokes
    marks.material_override=paint
    marks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(marks)
    lamp.light_color=HONEY
    lamp.omni_range=2.1
    lamp.omni_attenuation=0.57
    add_child(lamp)
    var orb := SphereMesh.new()
    orb.radius=0.072
    orb.height=0.144
    orb.radial_segments=12
    orb.rings=6
    fallback=orb
    charge.mesh=fallback
    var gold := StandardMaterial3D.new()
    gold.albedo_color=Color("484135")
    gold.emission_enabled=true
    gold.emission=HONEY
    gold.emission_energy_multiplier=0.62
    charge.material_override=gold
    add_child(charge)
    reset()

func reset() -> void:
    sparks.clear()
    strokes.clear_surfaces()
    muzzle_cache.clear()
    launch_time=-1.0
    charge.visible=false
    lamp.visible=false

# Each D-series playback already has a non-skinned body with a pin and
# presentation ring. Reuse its shell meshes as the world-space projectile.
func foreground(body: Node3D, code: String) -> void:
    held_model=null
    for part in charge.get_children():
        part.free()
    charge.mesh=fallback
    if not code.begins_with("D"):
        return
    held_model=body.find_child(code+"*Weapon",true,false) as Node3D
    if not held_model:
        return
    for item in held_model.get_children():
        if item is MeshInstance3D:
            var shell := MeshInstance3D.new()
            shell.mesh=item.mesh
            shell.transform=item.transform
            charge.add_child(shell)
    if charge.get_child_count():
        charge.mesh=null
    var ring := body.find_child(code+" Ring",true,false) as Node3D
    if ring:
        ring.hide()

func _offset(x: float, y: float, z: float) -> Vector3:
    return camera.global_transform*Vector3(x,y,z)

func shot(contact: Dictionary, now: float, scoped: bool, hand: int=-1, powered: bool=false) -> void:
    var fallback_tip:=Vector3(-0.13 if hand==0 else 0.13,-0.078,-0.94)
    var local_tip: Vector3=muzzle_cache.get(hand,fallback_tip)
    var tip := camera.global_transform*local_tip
    if not scoped and tip.distance_to(contact.point)>0.9:
        sparks.append({"at":now,"to":contact.point,"from":tip,"life":0.125 if powered else 0.072,"kind":"trace","hand":hand,"fixed":false,"powered":powered})
    if contact.part<0:
        hit(contact.point,now,false,false)

func gale(point:Vector3,now:float) -> void:
    sparks.append({"at":now,"kind":"gale","from":_offset(0.0,-0.20,-0.62),"to":point,
        "life":0.32,"side":camera.global_basis.x,"up":camera.global_basis.y})

func _wind_arc(particle:Dictionary,age:float) -> void:
    var center:Vector3=particle.from.lerp(particle.to,1.0-pow(1.0-age,3.0))
    for orientation in [-1.0,1.0]:
        var prev:=Vector3.ZERO
        for i in 22:
            var a:=age*3.0+PI*i/29.0
            var point:Vector3=center+(particle.side*cos(a)+particle.up*sin(a))*orientation*(0.17+age*0.34)
            if i>0:
                _stripe(prev,point,0.002+0.013*sin(PI*i/22.0),Color(ICE,0.90*(1.0-age)))
            prev=point

func align_tip(tip: Vector3, now: float, hand: int=-1) -> void:
    muzzle_cache[hand]=camera.to_local(tip)
    for i in range(sparks.size()-1,-1,-1):
        var p: Dictionary=sparks[i]
        if now-p.at>0.04:
            break
        # Both hands can fire during the same step. The final sampled pose
        # belongs to just one of them. Never pull the other trace across.
        if p.kind=="trace" and p.hand==hand and not p.fixed:
            p["from"]=tip
            p.fixed=true

func hit(point: Vector3, now: float, blast: bool, shield: bool) -> void:
    var tint := ICE if shield else HONEY
    sparks.append({"at":now,"to":point,"life":0.39 if blast else 0.19,"kind":"burst" if blast else "spark","tint":tint})
    lamp.position=point+(camera.global_position-point).normalized()*0.32
    lamp.light_color=tint

func _stripe(a: Vector3, b: Vector3, radius: float, tint: Color) -> void:
    var edge := (b-a).cross(camera.global_position-a).normalized()*radius
    strokes.surface_set_color(tint)
    for v in [a+edge,b+edge,a-edge,b+edge,b-edge,a-edge]:
        strokes.surface_add_vertex(v)

func _radial(pos: Vector3, age: float, tint: Color, boom: bool) -> void:
    var axis := camera.global_basis
    var strength := 1.0-age
    var center := pos+axis.z*0.105
    var reach := (0.18+age*0.82)*(1.05 if boom else 0.17)
    var count := 20 if boom else 9
    for i in count:
        var angle := TAU*i/count+0.095*sin(i*2.65)
        var dir := axis.x*cos(angle)+axis.y*sin(angle)
        var arm := dir*reach*(1.08+0.32*sin(i*4.77))
        var start := center+arm*age*0.8
        var color := tint.lerp(CORE,0.55 if i%3==1 else 0.1)
        color.a=strength
        _stripe(start,center+arm,0.015*strength if boom else 0.0048*strength,color)
    if boom:
        var prev := center+axis.x*reach
        for i in range(1,37):
            var angle := TAU*i/36
            var next := center+(axis.x*cos(angle)+axis.y*sin(angle))*reach
            _stripe(prev,next,0.025*strength,Color(tint,strength))
            prev=next

func _airborne(w: Shot,delay: float) -> void:
    var start:=w.landing if w.bouncing else launch_point
    var finish:=w.second_site if w.bouncing else w.landing
    var elapsed:=w.clock-w.bounce_at if w.bouncing else w.clock-w.release_at-delay
    var span:=w.second_at-w.bounce_at if w.bouncing else minf(0.55,w.flight_time-delay)
    var t := clampf(elapsed/maxf(0.001,span),0.0,1.0)
    var point := start.lerp(finish,t)
    var height := 2.8 if w.bouncing else 1.64 if w.thrown else 0.43
    point.y=minf(5.62,point.y+t*(1-t)*height)
    charge.position=point
    charge.rotation=Vector3(9*t,4*t,t)
    if t>=1.0:
        # Long fuse. Show a pulse at the resting shell, accelerating near
        # expiry. Never keep a motion streak on a stationary projectile.
        var remaining:=maxf(0.0,w.release_at+w.flight_time-w.clock)
        var pulse:=sin(16.0*log(1.0+remaining))*0.5+0.5
        var axis:=camera.global_basis
        var reach:=0.095+0.085*pulse
        var prev:=point+axis.x*reach
        for i in range(1,25):
            var angle:=TAU*i/24
            var edge:=point+(axis.x*cos(angle)+axis.y*sin(angle))*reach
            _stripe(prev,edge,0.012,Color(HONEY,0.3+0.6*pulse))
            prev=edge
        return
    var prev_t := maxf(0.0,t-0.145)
    var trail := start.lerp(finish,prev_t)
    trail.y=minf(5.62,trail.y+prev_t*(1-prev_t)*height)
    _stripe(trail,point,0.012,Color(HONEY,0.66))

func update(w: Shot) -> void:
    var delay := 0.14 if w.thrown and not w.launched_quick else 0.0
    var launched := w.release_at>=0 and w.clock>=w.release_at+delay
    if is_instance_valid(held_model):
        held_model.visible=not launched or w.ammo>0
    charge.visible=launched and w.pending_blast
    if w.release_at>=0 and launch_time!=w.release_at:
        launch_time=w.release_at
        launch_point=_offset(0.23,0.24,-0.52) if w.thrown else _offset(0.21,-0.11,-0.69)
    while not sparks.is_empty() and (sparks.size()>34 or w.clock>=sparks[0].at+sparks[0].life):
        sparks.pop_front()
    lamp.visible=false
    strokes.clear_surfaces()
    if sparks.is_empty() and not charge.visible:
        return
    strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    if charge.visible:
        _airborne(w,delay)
    for particle in sparks:
        var age := clampf((w.clock-particle.at)/particle.life,0,1)
        if age>=1:
            continue
        if particle.kind=="gale":
            _wind_arc(particle,age)
        elif particle.kind=="trace":
            var origin: Vector3=particle.from
            var bright:bool=particle.get("powered",false)
            var point:=origin.lerp(particle.to,age)
            if bright:
                _stripe(point,particle.to,0.015,Color(ICE,(1.0-age)*0.45))
            _stripe(point,particle.to,0.004 if bright else 0.0024,Color(CORE if bright else HONEY,(1.0-age)*0.72))
        else:
            var boom: bool=particle.kind=="burst"
            _radial(particle.to,age,particle.tint,boom)
            lamp.light_energy=(1.0-age)*(3.65 if boom else 0.81)
            lamp.visible=true
    strokes.surface_end()
