## Small factory for the offline rule tables. The provided JSON can be
## replaced by a Godot viewer's already-loaded ArchiveActor.catalog.
extends RefCounted

const Weapon = preload("weapon_state.gd")
const Mutation = preload("mutation_state.gd")
var data: Dictionary = {}

func configure(catalog: Dictionary = {}) -> Error:
    var doc := catalog
    if doc.is_empty():
        var filename: String = get_script().resource_path.get_base_dir().path_join("parameters.json")
        if not FileAccess.file_exists(filename):
            return ERR_FILE_NOT_FOUND
        var reader := JSON.new()
        if reader.parse(FileAccess.get_file_as_string(filename)) != OK or not reader.data is Dictionary:
            return ERR_PARSE_ERROR
        doc = reader.data
    if not doc.get("weapons") is Dictionary or not doc.get("mutation") is Dictionary:
        return ERR_INVALID_DATA
    if not Mutation.supports(doc.mutation,"V008"):
        return ERR_INVALID_DATA
    data = doc
    return OK

func weapon(code: String, mode: String = "match", options: Dictionary = {}) -> Weapon:
    if not Weapon.supports(data,code,mode):
        return null
    if mode == "bio" and options.get("mutant") and not Mutation.supports(data.mutation,options.mutant):
        return null
    return Weapon.new(data,code,mode,options)

func mutation(code: String, options: Dictionary = {}) -> Mutation:
    if not Mutation.supports(data.get("mutation",{}),code):
        return null
    return Mutation.new(data.mutation,code,options)

func weapon_ids() -> PackedStringArray:
    var result := PackedStringArray(data.get("weapons",{}).keys())
    result.sort()
    return result

func mutation_ids() -> PackedStringArray:
    var result := PackedStringArray(data.get("mutation",{}).get("strains",{}).keys())
    result.sort()
    return result
