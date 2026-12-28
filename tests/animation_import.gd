# Import the generated GLB from disk, seek every named clip and verify
# skin bindings and end effector movement in Godot 4.
extends SceneTree

var failures := []
var total := 0
var samples := 0
var skins := 0
var current := ""

func _initialize() -> void:
    run.call_deferred()

func fail(message: String) -> void:
    var value := current+" "+message
    failures.append(value)
    printerr("BAD_CLIP ", value)

func inspect_scene(source: String) -> void:
    current = source.get_file()
    var doc := GLTFDocument.new()
    var status := GLTFState.new()
    if doc.append_from_file(source, status) != OK:
        fail("Invalid GLB")
        return
    var root := doc.generate_scene(status, 24, false, false)
    if not root:
        fail("Missing scene")
        return
    get_root().add_child(root)
    var players := root.find_children("*","AnimationPlayer",true,false)
    var rigs := root.find_children("*","Skeleton3D",true,false)
    if players.size()!=1 or rigs.size()!=1:
        fail("Missing player or rig")
        root.free()
        return
    var rig: Skeleton3D = rigs[0]
    var anims: AnimationPlayer = players[0]
    var clips := anims.get_animation_list()
    if not "Preview" in clips or clips.size()<4:
        fail("Missing animation segments "+str(clips))
    var wrist := rig.find_bone("Hand_R")
    if wrist == -1:
        wrist = rig.find_bone("Hand.R")
    if wrist == -1 or rig.get_bone_count() < 55:
        fail("Missing wrist or incomplete skeleton "+str(wrist))
        root.free()
        return
    if total==0:
        print("FIRST_IMPORT ",current," ",rig.get_bone_count()," ",clips)
    var local_meshes := 0
    for mesh in root.find_children("*","MeshInstance3D",true,false):
        if not mesh.mesh or mesh.mesh.get_surface_count() < 1:
            fail("Empty mesh")
        if mesh.skin:
            if mesh.get_node_or_null(mesh.skeleton)!=rig:
                fail("Invalid skeleton path "+str(mesh.name))
            else:
                local_meshes += 1
    if local_meshes<4:
        fail("Missing deformed meshes")
    skins += local_meshes
    for clip in clips:
        var action := anims.get_animation(clip)
        if not action or action.length<=0 or action.get_track_count()<2:
            fail("Empty animation "+clip)
            continue
        anims.play(clip)
        var last := Vector3.ZERO
        var movement := 0.
        var steps := 16 if clip=="Preview" else 4
        for i in range(steps+1):
            anims.seek(action.length*i/steps,true)
            anims.advance(0)
            var hand := rig.get_bone_global_pose(wrist).origin
            if not hand.is_finite() or hand.length()>11:
                fail("Invalid joint at "+clip)
            if i>0:
                movement += hand.distance_to(last)
            last = hand
            samples += 1
        if clip=="Preview" and movement<.038:
            fail("Frozen movement "+str(movement))
        anims.stop()
    total += 1
    root.free()

func run() -> void:
    var args := OS.get_cmdline_user_args()
    for input in args:
        if input.get_extension().to_lower()=="glb":
            inspect_scene(input)
        else:
            for name in DirAccess.get_files_at(input):
                if name.get_extension().to_lower()=="glb" and not name.begins_with("."):
                    inspect_scene(input.path_join(name))
    print("ANIMATED_IMPORT ",total," bindings ",skins," samples ",samples," failures ",failures.size())
    quit(0 if failures.is_empty() and total>0 else 1)
