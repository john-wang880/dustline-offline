## Runtime reader for the original Archive 16 assets. No autoload is required.
## Add this script to a Node3D and load the map before assigning a model.
## Untrusted paths are not accepted as model IDs. The map itself is project data.
extends Node3D

signal loaded(id: String)
signal finished(id: String, clip: String)
signal segment_changed(id: String, key: String, title: String)

const FPS := 24.0
const FULL := "Preview"
const MAP := "armory.json"

var catalog: Dictionary = {}
var directory := ""
var id := ""
var record: Dictionary = {}
var model: Node3D
var player: AnimationPlayer
var skeleton: Skeleton3D
var animated := false
var selected := ""
var segment := ""
var playing := false
var repeating := false
var position_seconds := 0.0
var duration := 0.0
var clip_speed := 1.0
var opacity := 1.0
var _track := PackedByteArray()
var _fade: Array[Dictionary] = []
var _kept := 0
var _clip_start := 1
var _clip_end := 1
var _length := 0.0

func configure(root_path: String, mapping: String = "") -> Error:
    var path := mapping
    if path.is_empty():
        path = get_script().resource_path.get_base_dir().path_join(MAP)
    if not FileAccess.file_exists(path):
        return ERR_FILE_NOT_FOUND
    var reader := JSON.new()
    if reader.parse(FileAccess.get_file_as_string(path)) != OK or typeof(reader.data) != TYPE_DICTIONARY:
        return ERR_PARSE_ERROR
    var doc: Dictionary = reader.data
    if int(doc.get("format_version", 0)) != 1 or int(doc.get("fps", 0)) != int(FPS):
        return ERR_FILE_UNRECOGNIZED
    if typeof(doc.get("items")) != TYPE_DICTIONARY or doc.items.is_empty():
        return ERR_INVALID_DATA
    var resolved := ProjectSettings.globalize_path(root_path).simplify_path()
    if not DirAccess.dir_exists_absolute(resolved):
        return ERR_FILE_BAD_PATH
    clear_model()
    directory = resolved
    catalog = doc
    return OK

func clear_model() -> void:
    _track = PackedByteArray()
    _fade.clear()
    _kept = 0
    if is_instance_valid(model):
        model.free()
    model = null
    player = null
    skeleton = null
    id = ""
    record = {}
    playing = false
    animated = false
    repeating = false
    selected = ""
    segment = ""
    _clip_start = 1
    _clip_end = 1
    duration = 0.0
    position_seconds = 0.0
    opacity = 1.0
    clip_speed = 1.0
    set_process(false)

func file_for(code: String, still: bool = false) -> String:
    var item: Dictionary = catalog.get("items", {}).get(code, {})
    var field := "still" if still or not item.has("animation") else "animation"
    if not item.has(field) or code.get_file() != code or code.length() != 4:
        return ""
    var relative: String = item[field]
    if relative.get_base_dir() not in ["repertory", "playback", "glb"] or relative.get_file() != code + ".glb":
        return ""
    return directory.path_join(relative)

func show_asset(code: String, still: bool = false, verify: bool = true) -> Error:
    # Prepare before replacing the live object, so failed switches do not
    # discard a pose the caller was using.
    var path := file_for(code, still)
    if path.is_empty():
        return ERR_INVALID_PARAMETER
    if not FileAccess.file_exists(path):
        return ERR_FILE_NOT_FOUND
    var row: Dictionary = catalog.items[code]
    var take := row.has("animation") and not still
    var expected: String = row["animation_sha" if take else "still_sha"]
    if verify and FileAccess.get_sha256(path) != expected:
        return ERR_FILE_CORRUPT
    var track := PackedByteArray()
    if take:
        track = Marshalls.base64_to_raw(row.get("follow",""))
        if track.size() != 26 * int(row.frames):
            return ERR_INVALID_DATA
    var doc := GLTFDocument.new()
    var state := GLTFState.new()
    var error := doc.append_from_file(path, state)
    if error != OK:
        return error
    # Constant scale keys such as the 1e-5 on the muzzle during reload
    # disappear if the default remove_immutable_tracks option is enabled.
    # Godot then falls back to unit scale for several one-shot effects.
    var candidate := doc.generate_scene(state, FPS, false, false) as Node3D
    if not candidate:
        return ERR_FILE_CORRUPT
    var players := candidate.find_children("*", "AnimationPlayer", true, false)
    var rigs := candidate.find_children("*", "Skeleton3D", true, false)
    if take and (players.size() != 1 or rigs.size() != 1):
        candidate.free()
        return ERR_FILE_CORRUPT
    if take:
        var all_clips := players[0] as AnimationPlayer
        if not all_clips.has_animation(FULL):
            candidate.free()
            return ERR_FILE_CORRUPT
        for key: String in row.clips:
            if not all_clips.has_animation(key):
                candidate.free()
                return ERR_FILE_CORRUPT
        if (rigs[0] as Skeleton3D).get_bone_count() != int(row.bones):
            candidate.free()
            return ERR_INVALID_DATA
    clear_model()
    id = code
    record = row
    model = candidate
    model.name = "A16_" + code
    add_child(model)
    animated = take
    if animated:
        _track = track
        player = players[0] as AnimationPlayer
        skeleton = rigs[0] as Skeleton3D
        player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
        if row.has("opacity"):
            _collect_fade_materials()
        play_take(FULL, false)
        seek_frame(int(row.camera.reference))
        pause()
    loaded.emit(id)
    return OK

func weapon_data() -> Dictionary:
    return catalog.get("weapons", {}).get(id, {})

func mutation_data() -> Dictionary:
    return catalog.get("mutation", {}).get("strains", {}).get(id, {})

func play_take(key: String = FULL, loop: Variant = null, seconds: float = 0.0) -> Error:
    if not animated or (key != FULL and not record.clips.has(key)):
        return ERR_INVALID_PARAMETER
    if not is_finite(seconds) or seconds < 0.0:
        return ERR_INVALID_PARAMETER
    var info: Dictionary = record.clips.get(key, {})
    _clip_start = int(info.get("start", 1))
    _clip_end = int(info.get("end", record.frames))
    selected = key
    segment = ""
    repeating = bool(info.get("loop", false)) if loop == null else bool(loop)
    _length = player.get_animation(key).length
    duration = seconds if seconds > 0.0 else _length
    player.play(key, 0.0)
    _sample(0.0)
    resume()
    return OK

func play_reload() -> Error:
    var p := weapon_data()
    if not animated or not record.clips.has("reload") or p.is_empty():
        return ERR_UNAVAILABLE
    var timing: Dictionary = p.timing
    return play_take("reload", false, maxf(0.0, float(timing.get("reload", 0.0))))

func frame_number() -> int:
    if not animated:
        return 1
    return clampi(_clip_start + roundi(position_seconds * FPS), _clip_start, _clip_end)

func seek_frame(frame: int) -> Error:
    if not animated or frame < 1 or frame > int(record.frames):
        return ERR_INVALID_PARAMETER
    var was_playing := playing
    if frame < _clip_start or frame > _clip_end:
        play_take(FULL, false)
        if not was_playing:
            pause()
    _sample((frame - _clip_start) / FPS)
    return OK

func pause() -> void:
    playing = false
    set_process(false)

func resume() -> void:
    if not animated:
        return
    if position_seconds >= _length and _length > 0.0:
        _sample(0.0)
    playing = true
    set_process(true)

func _process(delta: float) -> void:
    advance_playback(delta)

func advance_playback(delta: float) -> void:
    if not playing or not animated or not is_finite(delta) or delta < 0.0 or duration <= 0.0:
        return
    var next := position_seconds + delta * maxf(0.0, clip_speed) * _length / duration
    if next + 1e-7 >= _length and not repeating:
        _sample(_length)
        pause()
        finished.emit(id, selected)
    elif next >= _length and _length > 0.0:
        _sample(fposmod(next, _length))
    else:
        _sample(next)

func _sample(seconds: float) -> void:
    position_seconds = clampf(seconds, 0.0, _length)
    player.seek(position_seconds, true)
    player.advance(0.0)
    var frame := frame_number()
    if not _fade.is_empty():
        set_opacity(_opacity_at(_clip_start + position_seconds * FPS))
    var current := selected
    if current == FULL:
        for key: String in record.clips:
            if frame <= int(record.clips[key].end):
                current = key
                break
    if current != segment:
        segment = current
        if record.clips.has(current):
            segment_changed.emit(id, current, record.clips[current].title)

func configure_camera(camera: Camera3D, number: int, aspect: float = 1.77777778) -> Error:
    if not is_instance_valid(camera) or not animated or not is_finite(aspect) or aspect <= 0.0:
        return ERR_INVALID_PARAMETER
    var info: Dictionary = record.camera
    if number < 1 or number > info.lenses.size():
        return ERR_INVALID_PARAMETER
    var data: Array = info.lenses[number - 1]
    var eye := Vector3(data[1][0], data[1][1], data[1][2])
    var back := Vector3(data[2][0], data[2][1], data[2][2]).normalized()
    var source_aspect := float(info.aspect)
    var lens := float(data[3])
    var cutoff := float(data[4])
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    if lens > 0.0:
        var height := lens * maxf(1.0 / maxf(1.0, source_aspect), minf(1.0, source_aspect) / aspect)
        camera.set_orthogonal(height, cutoff, 65.0)
    else:
        var half := tan(-0.5 * lens) / maxf(1.0, source_aspect)
        var vertical := 2.0 * atan(half * maxf(1.0, source_aspect / aspect))
        camera.set_perspective(rad_to_deg(vertical), cutoff, 65.0)
    var local := Transform3D(Basis.looking_at(-back, Vector3.UP), eye)
    if camera.get_parent() == self:
        camera.transform = local
    elif is_inside_tree() and camera.is_inside_tree():
        camera.global_transform = global_transform * local
    else:
        camera.transform = local
    return OK

func _collect_fade_materials() -> void:
    # Only affected skinned surfaces get private overrides. Never change the
    # resource on the Mesh, the glow in the eyes or the independent FX geometry.
    var preserve: Array = record.opacity.preserve
    var copies: Dictionary = {}
    for node in model.find_children("*", "MeshInstance3D", true, false):
        var instance := node as MeshInstance3D
        if instance.skin == null:
            continue
        for index in instance.mesh.get_surface_count():
            var base := instance.get_active_material(index) as BaseMaterial3D
            if not base:
                continue
            var fields := base.resource_name.replace("_", " ").split(" ", false)
            if not fields.is_empty() and fields[-1] in preserve:
                _kept += 1
                continue
            if not copies.has(base):
                var copy := base.duplicate() as BaseMaterial3D
                copies[base] = copy
                _fade.append({"material":copy, "colour":copy.albedo_color, "mode":copy.transparency})
            instance.set_surface_override_material(index, copies[base])

func _opacity_at(frame: float) -> float:
    var rule: Dictionary = record.opacity
    var window: Dictionary = record.clips[rule.clip]
    var t := (frame - float(window.start)) / maxf(1.0, float(window.end) - float(window.start))
    if t <= 0.0 or t >= 1.0:
        return 1.0
    var times: Array = rule.normalizedTime
    var alpha: Array = rule.alpha
    for i in range(1, times.size()):
        if t <= float(times[i]):
            var amount := smoothstep(float(times[i-1]), float(times[i]), t)
            return lerpf(float(alpha[i-1]), float(alpha[i]), amount)
    return 1.0

func set_opacity(value: float) -> void:
    var desired := clampf(value, 0.0, 1.0)
    if is_equal_approx(desired, opacity) or not is_finite(desired):
        return
    opacity = desired
    for info in _fade:
        var mat: BaseMaterial3D = info.material
        var colour: Color = info.colour
        colour.a *= opacity
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if opacity < 0.999 else info.mode
        mat.albedo_color = colour


# Each reference frame of the GLB has 13 signed little-endian words.
# All geometry and bone poses are evaluated by Godot itself.
func _field(i: int) -> float:
    return _track.decode_s16((frame_number() - 1) * 26 + i * 2) / 2048.0

func _vec(i: int) -> Vector3:
    return Vector3(_field(i), _field(i+1), _field(i+2))

func configure_follow(camera: Camera3D, aspect: float = 1.77777778) -> Error:
    if not animated or not is_instance_valid(camera) or not is_finite(aspect) or aspect <= 0:
        return ERR_INVALID_PARAMETER
    var yaw := _field(0)
    var pitch := _field(1)
    var back := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
    var local := Transform3D(Basis.looking_at(-back,Vector3.UP),_vec(2)+back*10.0)
    camera.keep_aspect = Camera3D.KEEP_HEIGHT
    camera.set_orthogonal(_field(5)*maxf(1.0,4.0/(3.0*aspect)),0.015,65.0)
    if camera.get_parent() == self or not is_inside_tree() or not camera.is_inside_tree():
        camera.transform = local
    else:
        camera.global_transform = global_transform * local
    return OK

func update_light(light: OmniLight3D, intensity: float = 1.0) -> void:
    if not is_instance_valid(light):
        return
    if not animated or _field(9) < 0.001 or intensity <= 0:
        light.visible = false
        return
    light.visible = true
    var rgb := _vec(10)
    light.light_color = Color(rgb.x,rgb.y,rgb.z)
    light.light_energy = _field(9)*intensity
    if light.get_parent() == self or not is_inside_tree() or not light.is_inside_tree():
        light.position = _vec(6)
    else:
        light.global_position = to_global(_vec(6))
