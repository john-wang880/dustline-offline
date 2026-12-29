## Independent 24 fps arm-and-prop presentation with a transparent background.
## Embed the whole fp directory. HUD layers, collisions and input are host-owned.
extends TextureRect

signal loaded(code: String)
signal completed(code: String, take: String)
signal pose_changed(code: String, frame: int)

const RATE := 24.0
const REFERENCE := 16.0/9.0
const FULL := "Preview"
const Finish = preload("finish.gd")

var directory := ""
var items := {}
var id := ""
var entry := {}
var frame := 1.0
var playing := false
var loop := false
var segment := FULL
var first := 1
var last := 1
var duration := 0.0
var speed := 1.0
var sight := 0.0
var view := SubViewport.new()
var rig := Node3D.new()
var eye := Camera3D.new()
var actor: Node3D
var player: AnimationPlayer
var hip: Camera3D
var aim: Camera3D
var finish := Finish.new()
var pulses: Array[MeshInstance3D]=[]
var flash:=OmniLight3D.new()
var _aspect := REFERENCE
var _last := 0
var _elapsed := 0.0
var _span := {}
var _effects: Array[MeshInstance3D]=[]
var _released := false
var _folder_init := false

@export var high_detail:=true
@export_range(0.5,2.0,0.125) var supersample:=1.0

func _ready() -> void:
    expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    stretch_mode=TextureRect.STRETCH_SCALE
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    # Transparent viewport samples are already weighted by coverage. Applying
    # ordinary alpha blending here would darken antialiased silhouettes twice.
    if not material:
        var composite:=CanvasItemMaterial.new()
        composite.blend_mode=CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
        material=composite
    view.own_world_3d=true
    view.transparent_bg=true
    view.msaa_3d=Viewport.MSAA_4X
    view.render_target_update_mode=SubViewport.UPDATE_ONCE
    add_child(view)
    texture=view.get_texture()
    view.add_child(rig)
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color(0,0,0,0)
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color("c9d8e3")
    env.ambient_light_energy=0.55
    env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    env.tonemap_exposure=1.04
    var world:=WorldEnvironment.new()
    world.environment=env
    rig.add_child(world)
    for point: Vector3 in [Vector3(-3.6,4.0,2.3),Vector3(2.8,2.0,-3.5),Vector3(3.8,.3,2.8)]:
        var lamp:=DirectionalLight3D.new()
        rig.add_child(lamp)
        lamp.look_at_from_position(point,Vector3.ZERO)
    finish.light(rig)
    finish.active=high_detail
    finish.load_tiles()
    flash.visible=false
    flash.light_color=Color("ffb365")
    flash.omni_range=.65
    flash.omni_attenuation=1.4
    rig.add_child(flash)
    rig.add_child(eye)
    eye.current=true
    eye.keep_aspect=Camera3D.KEEP_HEIGHT
    eye.near=.048
    eye.far=65.
    resized.connect(_resize)
    _resize()
    set_process(false)

func _resize() -> void:
    if not is_node_ready() and not view.is_inside_tree():return
    var canvas:=Vector2(maxf(size.x,1.0),maxf(size.y,1.0))
    _aspect=canvas.aspect()
    var raster:=canvas*minf(clampf(supersample,.5,2.),minf(3840.0/canvas.x,2160.0/canvas.y))
    view.size=Vector2i(maxi(2,roundi(raster.x)),maxi(2,roundi(raster.y)))
    _project()

func configure(root_path:String="",manifest:String="") -> Error:
    if not is_inside_tree():return ERR_UNCONFIGURED
    var base:String=get_script().resource_path.get_base_dir()
    if manifest.is_empty():manifest=base.path_join("manifest.json")
    if not FileAccess.file_exists(manifest):return ERR_FILE_NOT_FOUND
    var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(manifest))
    if not data is Dictionary or data.get("fps",0)!=24 or data.get("version",0)!=1 or not data.get("items") is Dictionary:
        return ERR_FILE_UNRECOGNIZED
    var src:String=ProjectSettings.globalize_path(root_path if not root_path.is_empty() else base).simplify_path()
    var found:=""
    for path in [src.path_join("foreglb"),src.path_join("../foreglb"),src.path_join("../../foreglb"),src.path_join("../../../foreglb"),src]:
        var p:String=path.simplify_path()
        if not DirAccess.dir_exists_absolute(p):continue
        for code:String in data.items:
            if _valid_id(code) and FileAccess.file_exists(p.path_join(code+".glb")):
                found=p
                break
        if not found.is_empty():break
    if found.is_empty():return ERR_FILE_BAD_PATH
    directory=found
    items=data.items
    _folder_init=true
    return OK

func _valid_id(code:String) -> bool:
    return code.length()==4 and code[0] in ["A","B","C","D","E"] and code.substr(1).is_valid_int() and code.get_file()==code

func file_for(code:String) -> String:
    if not _folder_init or not items.has(code) or not _valid_id(code):return ""
    return directory.path_join(code+".glb")

func show_asset(code:String) -> Error:
    var path:=file_for(code)
    if path.is_empty():return ERR_INVALID_PARAMETER
    if not FileAccess.file_exists(path):return ERR_FILE_NOT_FOUND
    var next:Dictionary=items[code]
    if FileAccess.get_sha256(path)!=next.sha256:return ERR_FILE_CORRUPT
    var document:=GLTFDocument.new()
    var state:=GLTFState.new()
    var result:=document.append_from_file(path,state)
    if result!=OK:return result
    # Generated files keep constant channels such as the hidden muzzle scale.
    var body:=document.generate_scene(state,RATE,false,false) as Node3D
    if body==null:return ERR_INVALID_DATA
    var animations:=body.find_children("*","AnimationPlayer",true,false)
    var cameras:=body.find_children("*","Camera3D",true,false)
    var skeletons:=body.find_children("*","Skeleton3D",true,false)
    if animations.size()!=1 or cameras.size()!=2 or skeletons.size()!=1:
        body.free()
        return ERR_INVALID_DATA
    var control:=animations[0] as AnimationPlayer
    var low:Camera3D
    var high:Camera3D
    for c:Camera3D in cameras:
        if String(c.name).begins_with("07"):low=c
        if String(c.name).begins_with("08"):high=c
        c.current=false
    if low==null or high==null or not control.has_animation(FULL):
        body.free()
        return ERR_INVALID_DATA
    var slices:={}
    for cut in next.clips:
        if not control.has_animation(cut.key):
            body.free()
            return ERR_INVALID_DATA
        slices[cut.key]=[int(cut.start),int(cut.end)]
    if not slices.has("aim") or (skeletons[0] as Skeleton3D).get_bone_count()!=55:
        body.free()
        return ERR_INVALID_DATA
    slices[FULL]=[1,int(next.frames)]
    if actor:actor.free()
    id=code
    entry=next
    _span=slices
    actor=body
    player=control
    hip=low
    aim=high
    pulses.clear()
    _effects.clear()
    _released=false
    for mesh:MeshInstance3D in actor.find_children("*","MeshInstance3D",true,false):
        mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        var tag:=String(mesh.name)
        if not tag.begins_with("P"):_effects.append(mesh)
        if " Shot" in tag:pulses.append(mesh)
    if high_detail:actor.set_meta("detail",finish.dress(actor))
    rig.add_child(actor)
    eye.make_current()
    player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
    player.play(FULL)
    player.advance(0.)
    _last=0
    sight=0.
    play_take("aim",false)
    pause()
    seek_frame(int(floor((_span.aim[0]+_span.aim[1])*.5)))
    loaded.emit(id)
    return OK

func play_take(key:String=FULL,repeating:=false,seconds:=0.) -> Error:
    if not actor or not _span.has(key) or not is_finite(seconds) or seconds<0:return ERR_INVALID_PARAMETER
    first=_span[key][0]
    last=_span[key][1]
    segment=key
    duration=seconds if seconds>0. else maxf(1.,float(last-first))/RATE
    _elapsed=0.
    loop=repeating
    _sample(float(first))
    resume()
    return OK

func advance(delta:float) -> void:
    if not playing or not actor or not is_finite(delta) or delta<0.:return
    _elapsed+=delta*maxf(0.,speed)
    if _elapsed>=duration-1e-8:
        if not loop:
            var code:=id
            var key:=segment
            _elapsed=duration
            _sample(float(last))
            pause()
            completed.emit(code,key)
            return
        _elapsed=fposmod(_elapsed,duration)
    _sample(lerpf(float(first),float(last),clampf(_elapsed/duration,0.,1.)))

func _process(delta:float) -> void:
    advance(delta)

func pause() -> void:
    playing=false
    set_process(false)

func resume() -> void:
    if not actor:return
    if _elapsed>=duration:
        _elapsed=0.
        _sample(float(first))
    playing=true
    set_process(true)

func seek_frame(which:int) -> Error:
    if not actor or which<1 or which>int(entry.frames):return ERR_INVALID_PARAMETER
    if which<first or which>last:
        first=1
        last=int(entry.frames)
        segment=FULL
        duration=(last-first)/RATE
    _elapsed=duration*(which-first)/maxf(1.,float(last-first))
    _sample(float(which))
    return OK

func set_sights(level:float) -> void:
    if not is_finite(level):return
    sight=clampf(level,0.,1.)
    _project()

func released(value:bool) -> void:
    if not actor or not _span.has("throw") or _released==value:return
    _released=value
    for part in _effects:part.visible=not _released
    view.render_target_update_mode=SubViewport.UPDATE_ONCE

func _sample(sample_frame:float) -> void:
    frame=sample_frame
    player.seek((sample_frame-1.)/RATE,true)
    player.advance(0.)
    _project()
    var n:=roundi(frame)
    if n!=_last:
        _last=n
        pose_changed.emit(id,n)

func _project() -> void:
    view.render_target_update_mode=SubViewport.UPDATE_ONCE
    if not actor:return
    eye.transform=hip.transform.interpolate_with(aim.transform,sight)
    var settings:Dictionary=entry.profile
    var angle:float=lerpf(settings.hip[5],settings.aim[5],sight)
    if _span.has("reload"):
        var u:float=(frame-_span.reload[0])/maxf(1.,_span.reload[1]-_span.reload[0])
        var k:=smoothstep(.03,.308,u)*(1.-smoothstep(.771,.982,u))
        angle=lerpf(angle,settings.load[5],k)
    eye.fov=rad_to_deg(2.*atan(tan(deg_to_rad(angle)*.5)*maxf(1.,REFERENCE/maxf(_aspect,.15))))
    flash.visible=false
    for piece in pulses:
        if piece.visible and piece.global_basis.x.length()>.01:
            flash.global_position=piece.global_position
            flash.light_energy=.44
            flash.visible=true
            break

func get_frame_texture() -> ViewportTexture:
    return view.get_texture()
