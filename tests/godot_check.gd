# Godot 4 command-line verification. This imports each GLB directly, without
# adding files to the user's game project or requiring a prebuilt import cache.
extends SceneTree

var errors: Array[String] = []
var total_nodes := 0
var total_faces := 0
var current := ""
var bounds := AABB()
var found_mesh := false

func _initialize() -> void:
    _verify.call_deferred()

func issue(desc: String) -> void:
    errors.append(current + " " + desc)
    printerr("FAILED ", current, " ", desc)

func visit(node: Node, parent_transform: Transform3D) -> void:
    var tx := parent_transform
    if node is Node3D:
        tx = parent_transform * node.transform
    if node is MeshInstance3D:
        var mesh: Mesh = node.mesh
        if mesh == null or mesh.get_surface_count() == 0:
            issue("empty mesh " + str(node.name))
            return
        var part_aabb: AABB = tx * mesh.get_aabb()
        bounds = bounds.merge(part_aabb) if found_mesh else part_aabb
        found_mesh = true
        total_nodes += 1
        for j in mesh.get_surface_count():
            if mesh.surface_get_material(j) == null:
                issue("missing surface material " + str(node.name))
            var arrays: Array = mesh.surface_get_arrays(j)
            if arrays[Mesh.ARRAY_TEX_UV] == null or arrays[Mesh.ARRAY_NORMAL] == null:
                issue("missing normals or UVs " + str(node.name))
            if arrays[Mesh.ARRAY_INDEX] == null:
                issue("missing indexes " + str(node.name))
            else:
                total_faces += int(arrays[Mesh.ARRAY_INDEX].size() / 3.0)
    for child in node.get_children():
        visit(child, tx)

func inspect_model(source: String) -> void:
    current = source.get_file()
    found_mesh = false
    bounds = AABB()
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    var status := doc.append_from_file(source, state)
    if status != OK:
        issue("could not read file " + error_string(status))
        return
    var root := doc.generate_scene(state)
    if root == null:
        issue("could not instantiate file")
        return
    var raw := state.json
    var first: int = raw.scenes[0].nodes[0]
    var info: Dictionary = raw.nodes[first].extras
    if info.id != current.get_basename():
        issue("metadata ID differs")
    var count_before := total_nodes
    visit(root, Transform3D.IDENTITY)
    if not found_mesh or total_nodes - count_before != raw.meshes.size():
        issue("incomplete geometry")
    var xyz: Array = info["原始包围盒"]
    var expected := Vector3(xyz[0], xyz[2], xyz[1])
    if not bounds.size.is_finite() or (bounds.size - expected).length() > 0.00005:
        issue("size " + str(bounds.size) + " expected " + str(expected))
    root.free()

func _verify() -> void:
    var args := OS.get_cmdline_user_args()
    if args.is_empty():
        printerr("Pass an absolute path to the GLB directory after --")
        quit(2)
        return
    var folder := args[0]
    var count := 0
    var names := DirAccess.get_files_at(folder)
    names.sort()
    for file in names:
        if file.get_extension().to_lower() != "glb" or file.begins_with("."):
            continue
        inspect_model(folder.path_join(file))
        count += 1
    if count == 0 or (args.size() > 1 and count != int(args[1])):
        issue("unexpected file count " + str(count))
    print("GODOT ", Engine.get_version_info().string, " files=", count, " mesh_nodes=", total_nodes,
        " triangles=", total_faces, " errors=", errors.size())
    quit(0 if errors.is_empty() else 1)
