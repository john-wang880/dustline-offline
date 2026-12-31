## Supplemental feedback for the live training target. The target driver
## retains timing, opacity, body animation and all damage decisions.
extends Node3D

const Shot = preload("range_shot.gd")
const Body = preload("../archive_actor.gd")
const Contact = preload("contact.gdshader")
const ICE:=Color("5ceaff")
const HONEY:=Color("ffbf67")
const WARM:=Color("ff6748")
const LIME:=Color("98f6c7")
const ROSE:=Color("ff7590")

var pulse:=ShaderMaterial.new()
var surface:=ImmediateMesh.new()
var mesh_view:=MeshInstance3D.new()
var lit:Array[MeshInstance3D]=[]
var beams:Array[Node3D]=[]
var basis_history:Array[Basis]=[]
var rings:Array[Node3D]=[]
var ring_history:Array[Transform3D]=[]
var beam_frame:=-1
var model_id:=0
var impact_at:=-2.0
var origin:=Vector3.ZERO
var blocked:=false
var visible_beams:=false
var camera:Camera3D
var started:=false

func setup(lens:Camera3D) -> void:
    camera=lens
    pulse.shader=Contact
    var ink:=StandardMaterial3D.new()
    ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    ink.vertex_color_use_as_albedo=true
    ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    ink.cull_mode=BaseMaterial3D.CULL_DISABLED
    mesh_view.mesh=surface
    mesh_view.material_override=ink
    mesh_view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(mesh_view)

func _clear() -> void:
    for mesh in lit:
        if is_instance_valid(mesh) and mesh.material_overlay==pulse:
            mesh.material_overlay=null
    lit.clear()

func reset() -> void:
    _clear()
    impact_at=-2.0
    model_id=0
    visible_beams=false
    beam_frame=-1
    beams.clear()
    basis_history.clear()
    rings.clear()
    ring_history.clear()
    surface.clear_surfaces()

func impact(body:Body,now:float,point:Vector3,part:int,guard:bool,blast:bool) -> void:
    _clear()
    impact_at=now
    origin=point
    blocked=guard
    if body.opacity<0.20:
        return
    pulse.set_shader_parameter("site",point)
    pulse.set_shader_parameter("ink",ICE if guard else WARM if part==1 else HONEY)
    pulse.set_shader_parameter("radius",1.35 if blast else 0.49 if guard else 0.33)
    for piece in body.model.find_children("*","MeshInstance3D",true,false):
        if piece.skin and not piece.material_overlay:
            piece.material_overlay=pulse
            lit.append(piece)

func _stripe(a:Vector3,b:Vector3,size:float,tint:Color) -> void:
    if not started:
        surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
        started=true
    var edge:=(b-a).cross(camera.global_position-a).normalized()*size
    surface.surface_set_color(tint)
    for v in [a+edge,b+edge,a-edge,b+edge,b-edge,a-edge]:
        surface.surface_add_vertex(v)

func _ring(center:Vector3,r:float,tint:Color,steps:int=32,vertical:bool=false) -> void:
    var u:=camera.global_basis.x if vertical else Vector3.RIGHT
    var v:=camera.global_basis.y if vertical else Vector3.BACK
    var prev:=center+u*r
    for i in range(1,steps+1):
        var a:=TAU*i/steps
        var next:=center+(u*cos(a)+v*sin(a))*r
        _stripe(prev,next,0.014 if vertical else 0.018,tint)
        prev=next

func _rays(body:Body) -> void:
    visible_beams=false
    if body.selected!="beam" or beams.size()!=2:
        beam_frame=-1
        return
    var frame:=body.frame_number()
    if frame!=beam_frame:
        basis_history.clear()
        for ray in beams:
            basis_history.append(ray.basis)
        ring_history.clear()
        for ring in rings:
            ring_history.append(ring.transform)
        beam_frame=frame
    if basis_history[0].y.length()<0.005:
        return
    # The authored parallel rays are animated along local Y. Keep their
    # origins and pulse envelopes. Only redirect and scale the two FX nodes
    # to end just in front of the viewer, leaving the skeleton untouched.
    var mouth:=beams[0].global_position.lerp(beams[1].global_position,0.5)
    var to_eye:=camera.to_global(Vector3(-0.16,0.06,-0.68))-mouth
    if to_eye.dot(camera.global_basis.z)<0.01:
        for i in 2:
            beams[i].basis=basis_history[i]
        for i in rings.size():
            rings[i].transform=ring_history[i]
        return
    var direction:=(body.model.global_basis.inverse()*to_eye).normalized()
    var stretch:=clampf(to_eye.length()/3.06,0.04,7.0)
    for i in 2:
        var base:=basis_history[i]
        if base.y.length()<0.005:continue
        var turn:=Basis(Quaternion(base.y.normalized(),direction.normalized()))
        var result:=turn*base
        result.y*=stretch
        beams[i].basis=result
    # Each pulse ring is an independent node. Preserve its distance along
    # the two shafts as well as its animation, even when the camera moves.
    var center:=body.model.to_local(mouth)
    for i in rings.size():
        var base:=ring_history[i]
        if base.basis.y.length()<0.005:
            continue
        var axis:=base.basis.y.normalized()
        var turn:=Basis(Quaternion(axis,direction))
        var travel:=(base.origin-center).dot(axis)
        rings[i].transform=Transform3D(turn*base.basis,center+direction*travel*stretch)
    visible_beams=true

func update(shot:Shot,body:Body,action:String,age:float) -> void:
    if body.model.get_instance_id()!=model_id:
        model_id=body.model.get_instance_id()
        beam_frame=-1
        beams.clear()
        rings.clear()
        if body.id=="V008":
            for part in body.model.find_children("*平行射线*","Node3D",true,false):
                beams.append(part)
            for part in body.model.find_children("*脉冲环*","Node3D",true,false):
                rings.append(part)
    _rays(body)
    surface.clear_surfaces()
    started=false
    var hit_age:=shot.clock-impact_at
    if lit:
        if hit_age>0.145 or body.opacity<0.20:
            _clear()
        else:
            pulse.set_shader_parameter("energy",1.0-smoothstep(0.0,0.145,hit_age))
    if blocked and hit_age>=0.0 and hit_age<0.25:
        var t:=hit_age/0.25
        var point:=origin+camera.global_basis.z*0.12
        _ring(point,0.085+0.31*t,Color(ICE,1.0-t),6,true)
        _ring(point,0.11+0.39*t,Color(ICE,0.68*(1.0-t)),6,true)
    var foot:=shot.volume.ground+Vector3.UP*0.042
    if shot.id=="D009" and shot.release_at>=0.0 and (shot.pending_blast or shot.clock-shot.blast_at<0.36):
        var center:=Vector3(shot.landing.x,0.034,shot.landing.z)
        var fade:=1.0 if shot.pending_blast else 1.0-smoothstep(0.0,0.36,shot.clock-shot.blast_at)
        _ring(center,shot.throw_radius,Color(HONEY,0.66*fade),64)
    if action in ["howl","snare","whirl","ward","fade","gate","evolve","beam"]:
        var tint:Color={"howl":WARM,"snare":LIME,"whirl":LIME,"ward":HONEY,
            "fade":ICE,"gate":ROSE,"evolve":WARM,"beam":ICE}[action]
        var span:=0.36 if action=="fade" else 1.45 if action=="howl" else 0.83
        var t:=age/span
        if t>=0.0 and t<1.0:
            var reach:=minf(4.8,shot.enemy.rules.howlRadius) if action=="howl" else 1.48
            _ring(foot,lerpf(0.36,reach,t),Color(tint,0.88*(1.0-t)))
            if action in ["howl","ward","evolve"] and t>0.14:
                _ring(foot,lerpf(0.36,reach,t-0.14),Color(tint,0.72*(1.0-t)))
    if started:
        surface.surface_end()
