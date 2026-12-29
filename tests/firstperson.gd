# Public API and pose tests for the standalone transparent hands layer.
extends SceneTree

const Driver=preload("res://fp/hands.gd")
var errors:=0
var cases:=0
var checked:=0
var events:=0
var clips:=0
var cameras:=0
var full:=false
var method:=""
var path:=""
var file:= ""
var layer:Driver

func _initialize() -> void:
    run.call_deferred()

func expect(ok:bool,what:String) -> void:
    cases+=1
    if not ok:
        errors+=1
        if errors<=15:printerr("FPS_MISMATCH ",layer.id," ",what)

func complete(code:String,key:String) -> void:
    events+=1
    expect(code==layer.id and key==layer.segment and not layer.playing,"finished")

func verify_camera(profile:Dictionary,number:int,which:String) -> void:
    var vals:Array=profile[which].duplicate()
    if layer._span.has("reload"):
        var start:int=layer._span.reload[0]
        var end:int=layer._span.reload[1]
        var u:=float(number-start)/float(end-start)
        var v:=smoothstep(.03,.308,u)*(1.0-smoothstep(.771,.982,u))
        for i in 6:vals[i]=lerpf(vals[i],profile.load[i],v)
    var expected:=Transform3D(Basis.from_euler(Vector3(-vals[3],PI+vals[4],0.)),Vector3(vals[0],vals[1],vals[2]))
    var cam:=layer.eye
    expect(cam.position.distance_to(expected.origin)<.00002,"position %s %d"%[which,number])
    expect(cam.basis.z.distance_to(expected.basis.z)<.00002 and cam.basis.x.distance_to(expected.basis.x)<.00002,"rotation %s %d"%[which,number])
    expect(absf(cam.fov-vals[5])<.0001,"fov %s %d"%[which,number])
    cameras+=1

func one(code:String) -> void:
    var status:=layer.show_asset(code)
    expect(status==OK,"asset %s status %d"%[code,status])
    if status!=OK:return
    var entry:Dictionary=layer.entry
    var model:Node3D=layer.actor
    expect(layer.id==code and layer.segment=="aim" and layer.eye.current and not layer.playing,"default")
    expect(model.get_meta("detail",0)>=4,"surface")
    var hands:=0
    var extra:=0
    for m:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
        if String(m.name).begins_with("P"):
            if String(m.name).substr(5,2) in ["04","05"]:hands+=1
            else:extra+=1
    expect(hands==4 and extra==0,"meshes")
    var start:=events
    for take:Dictionary in entry.clips:
        var seconds:=.45
        expect(layer.play_take(take.key,false,seconds)==OK,"start "+take.key)
        expect(layer.frame==take.start,"first frame")
        layer.advance(.225)
        expect(absf(layer.frame-(take.start+take.end)*.5)<.001,"middle")
        layer.advance(.25)
        expect(layer.frame==take.end and not layer.playing,"end "+take.key)
        clips+=1
    expect(events==start+entry.clips.size(),"all signals")
    var frames:=[1,int(entry.frames)]
    if full:
        frames=range(1,int(entry.frames)+1)
    elif layer._span.has("reload"):
        frames+=range(layer._span.reload[0],layer._span.reload[1]+1,4)
    for f in frames:
        expect(layer.seek_frame(f)==OK,"seek")
        for which:String in ["hip","aim"]:
            layer.set_sights(0.0 if which=="hip" else 1.0)
            verify_camera(entry.profile,f,which)
    layer.play_take("aim",true)
    layer.advance(layer.duration*2.2)
    expect(layer.playing and layer.frame>layer.first and layer.frame<layer.last,"repeat")
    layer.pause()
    if layer._span.has("throw"):
        layer.released(true)
        expect(not layer._effects[0].visible,"released")
        layer.released(false)
        expect(layer._effects[0].visible,"reveal")
    expect(layer.show_asset("../X")==ERR_INVALID_PARAMETER and layer.actor==model,"no substitution")
    checked+=1
    if checked%16==0:print("HAND_MODEL ",checked," ",code," faults ",errors)

func run() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg=="--full":full=true
        if arg.begins_with("--assets="):path=arg.trim_prefix("--assets=")
        if arg.begins_with("--one="):method=arg.trim_prefix("--one=")
        if arg.begins_with("--report="):file=arg.trim_prefix("--report=")
    var world:=Camera3D.new()
    root.add_child(world)
    world.make_current()
    layer=Driver.new()
    layer.size=Vector2(1280,720)
    root.add_child(layer)
    await process_frame
    expect(layer.configure(path)==OK,"manifest")
    if not layer._folder_init:quit(2);return
    expect(layer.view.own_world_3d and layer.view.transparent_bg and layer.view.size==Vector2i(1280,720),"isolated")
    layer.completed.connect(complete)
    for code:String in layer.items:
        if not method.is_empty() and code not in method.split(","):continue
        one(code)
        if checked%24==0:await process_frame
    expect(world.current and root.get_camera_3d()==world,"world camera")
    expect(checked>0,"files")
    expect(layer.play_take("wrong")==ERR_INVALID_PARAMETER and layer.seek_frame(0)==ERR_INVALID_PARAMETER,"bounds")
    var detail:={"models":checked,"clips":clips,"frames_with_two_views":cameras/2,"cameras":cameras,
        "completed":events,"checks":cases,"errors":errors}
    print("HAND_LAYER ",JSON.stringify(detail))
    if not file.is_empty():
        var out:=FileAccess.open(file,FileAccess.WRITE)
        out.store_line(JSON.stringify(detail,"  "))
        out.close()
    layer.free()
    world.free()
    quit(int(errors>0))
