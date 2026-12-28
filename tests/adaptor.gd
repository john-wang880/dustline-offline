# Runs against the repository, or an unpacked bundle using a CLI root path.
extends SceneTree

var bad := 0
var tests := 0
var codes := 0
var clips := 0
var controls := 0
var sampled := 0
var fx_keys := 0
var fx_peak := 0.0
var follow_count := 0
var current := ""
var completed: Array = []

func _initialize() -> void:
    run.call_deferred()

func check(valid: bool, why: String) -> bool:
    tests += 1
    if not valid:
        bad += 1
        if bad < 18:
            printerr("FAIL ",current," ",why)
    return valid

func compare_fx(a: Node, key: String) -> void:
    var timeline := a.get("player") as AnimationPlayer
    var all := timeline.get_animation("Preview")
    var take := timeline.get_animation(key)
    var start: int = int(a.get("record").clips[key].start)
    var count: int = int(a.get("record").clips[key].end) - start + 1
    check(take.get_track_count()==all.get_track_count(),"immutable tracks "+key)
    for i in all.get_track_count():
        if all.track_get_type(i) != Animation.TYPE_SCALE_3D:
            continue
        var path := all.track_get_path(i)
        if path.get_subname_count()!=0:
            continue
        var local := take.find_track(path,Animation.TYPE_SCALE_3D)
        if not check(local>=0,"effect has scale "+key+" "+str(path)):
            continue
        for f in count:
            var expected := all.scale_track_interpolate(i, (start-1+f)/24.0)
            var got := take.scale_track_interpolate(local, f/24.0)
            var diff := expected.distance_to(got)
            fx_peak = maxf(diff,fx_peak)
            fx_keys += 1
            check(diff<0.0005,"effect scale mismatch "+key+" "+str(path)+" "+str(start+f)+" "+str(diff))

func run() -> void:
    var args := OS.get_cmdline_user_args()
    var path := args[0]
    var sample := "sample" in args
    var folder := path.path_join("integration/godot")
    var klass: GDScript = load(folder.path_join("archive_actor.gd"))
    if not klass or not klass.can_instantiate():
        quit(2)
        return
    var a = klass.new()
    get_root().add_child(a)
    a.finished.connect(func(code, key): completed.append(code + "/" + key))
    var cam := Camera3D.new()
    a.add_child(cam)
    if not check(a.configure(path) == OK, "configure"):
        quit(1)
        return
    check(a.file_for("../V001") == "", "relative path not allowed")
    check(a.show_asset("Z999") == ERR_INVALID_PARAMETER, "unknown asset")
    var all = a.catalog.items
    if all.has("V004"):
        current = "V004"
        if check(a.show_asset("V004") == OK, "load"):
            print("VISIBILITY materials ",a._fade.size()," retained ",a._kept)
            check(a._fade.size() >= 25 and a._kept > 0, "private overrides and preserved eye surfaces")
            var shadow = klass.new()
            get_root().add_child(shadow)
            check(shadow.configure(path) == OK and shadow.show_asset("V004") == OK, "second instance")
            a.play_take("fade")
            # Cross-checked against the Blender/GLB reference evaluation.
            var examples := {440:1.0, 454:1.0, 461:0.0874815, 462:0.05, 468:0.05, 479:0.05,
                480:0.05, 481:0.0685923, 484:0.328858, 490:0.9780896, 491:1.0, 495:1.0, 500:1.0}
            for frame in examples:
                a.seek_frame(frame)
                var expected: float = examples[frame]
                check(absf(a.opacity - expected) < 0.002, "opacity " + str(frame)+" "+str(a.opacity))
                check(shadow.opacity == 1.0, "opacity is not shared")
                if a.opacity < .999:
                    check(a._fade[0].material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "alpha blending")
                if not a._fade.is_empty():
                    check(a._fade[0].material != shadow._fade[0].material, "material resource")
                    var albedo: Color = a._fade[0].material.albedo_color
                    check(absf(albedo.a - expected * a._fade[0].colour.a) < 0.003, "material alpha")
            shadow.free()
    if all.has("A002"):
        current = "A002"
        check(a.show_asset("A002") == OK, "load")
        check(a.play_reload() == OK and absf(a.duration - 2.44) < 0.0001, "use reload config")
        a.advance_playback(2.439)
        check(a.playing, "not complete before gameplay deadline")
        a.advance_playback(0.002)
        check(not a.playing and a.frame_number()==115 and completed.has("A002/reload"), "finish")
        check(a.show_asset("Z999") != OK and a.id=="A002", "preserve actor on error")
        check(a.play_take("missing")!=OK and a.selected=="reload", "missing action")
        check(a.seek_frame(0)!=OK and a.seek_frame(99999)!=OK and a.frame_number()==115, "range")
        check(a.configure_camera(cam,4) == OK and cam.projection == Camera3D.PROJECTION_PERSPECTIVE, "first person")
        check(a.configure_camera(cam,2) == OK and cam.projection == Camera3D.PROJECTION_ORTHOGONAL, "side camera")
        check(a.configure_camera(cam,0) != OK, "camera index")
    var wanted = ["V008","V007","V004","P001","A002","A113","C035","D010","H027"] if sample else all.keys()
    for k in wanted:
        if not all.has(k):
            continue
        current = k
        var entry: Dictionary = all[k]
        codes += 1
        if entry.has("still"):
            if check(a.show_asset(k,true)==OK and not a.animated,"static"):
                var meshes: Array = a.model.find_children("*","MeshInstance3D",true,false)
                check(not meshes.is_empty() and a.player == null and a.skeleton == null,"static scene")
                check(a.play_take("Preview")!=OK and a.seek_frame(1)!=OK,"static controls")
                sampled += 1
        if entry.has("animation"):
            if not check(a.show_asset(k)==OK and a.animated,"take"):
                continue
            check(a.skeleton.get_bone_count()==int(entry.bones),"bone count")
            check(not a.playing and a.frame_number()==int(entry.camera.reference),"reference")
            check(a.seek_frame(1)==OK and a.frame_number()==1,"first")
            check(a.seek_frame(int(entry.frames))==OK and a.frame_number()==int(entry.frames),"last")
            if k.begins_with("V"):
                check(a.mutation_data().get("ability","") in entry.clips,"ability")
            check(a.configure_follow(cam,1.77778)==OK and cam.size>0.1 and cam.transform.is_finite(),"follow camera")
            follow_count += 1
            for key in entry.clips:
                compare_fx(a,key)
                var row: Dictionary=entry.clips[key]
                check(a.play_take(key)==OK and a.selected==key,"take "+key)
                check(a.repeating==row.loop,"loop flag "+key)
                check(a.frame_number()==int(row.start),"start "+key)
                a.advance_playback(a.duration * .51)
                check(a.frame_number()>int(row.start) and a.frame_number()<int(row.end),"middle "+key)
                a.advance_playback(a.duration * .71)
                if row.loop:
                    check(a.playing and a.frame_number()<int(row.end),"repeat "+key)
                else:
                    check(not a.playing and a.frame_number()==int(row.end),"done "+key+" "+str(a.frame_number()))
                clips += 1
            for n in entry.camera.lenses.size():
                check(a.configure_camera(cam,n+1)==OK,"configure camera")
                check(cam.transform.is_finite() and absf(cam.transform.basis.determinant()-1.0)<.001,"view matrix")
                controls += 1
            sampled += 1
        if codes % 25 == 0:
            print("RUNTIME ",current," loaded ",sampled," clips ",clips," checks ",tests," failed ",bad)
    a.free()
    print("FOLLOW ",follow_count," FX_KEYS ",fx_keys," max_delta ",fx_peak)
    print("RUNTIME_OK " if bad==0 else "RUNTIME_FAILED ",codes," ids ",sampled," models ",clips," clips ",controls," cameras ",tests," checks ",bad," failed")
    quit(0 if bad == 0 and codes > 0 else 1)
