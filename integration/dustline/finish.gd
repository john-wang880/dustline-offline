## Optional detail maps on local instances. No changes to GLB data on disk.
extends RefCounted

var tile_root: String = get_script().resource_path.get_base_dir().path_join("finish")+"/"
const KEYS := ["metal","wood","cloth","rubber"]
var tiles := {}
var active := true
var uses := {"wood":0,"cloth":0,"rubber":0,"metal":0}

func _image(path: String) -> Texture2D:
    if not FileAccess.file_exists(path):
        return null
    var picture := Image.new()
    if picture.load_png_from_buffer(FileAccess.get_file_as_bytes(path))!=OK:
        return null
    if picture.get_format()==Image.FORMAT_L8:
        picture.convert(Image.FORMAT_RGB8)
    picture.generate_mipmaps()
    return ImageTexture.create_from_image(picture)

func load_tiles() -> void:
    if not active or not FileAccess.file_exists(tile_root+"tiles.json"):
        return
    var specification: Variant = JSON.parse_string(FileAccess.get_file_as_string(tile_root+"tiles.json"))
    if not specification is Dictionary:
        return
    for family: String in KEYS:
        if not specification.has(family):
            continue
        var size: float = specification[family].width_m
        var color := _image(tile_root+family+"-color.png")
        var normal := _image(tile_root+family+"-normal.png")
        var rough := _image(tile_root+family+"-rough.png")
        if color and normal and rough and size>0:
            tiles[family]={"color":color,"normal":normal,"rough":rough,"scale":1.0/size}

func _classify(mat: StandardMaterial3D, sleeve: bool) -> String:
    if mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED or mat.emission_enabled:
        return ""
    var label := mat.resource_name
    if sleeve:
        var part := label.get_slice(" ",1)
        if part in ["glow","light","glass","lens","trim","visor"]:return ""
        if part in ["rubber","void","under","rib"]:return "rubber"
        return "cloth" if mat.metallic<0.20 else "metal"
    var role := label.get_slice(" ",0)
    if role in ["wood","blackwood"] or (role=="furn" and mat.metallic<0.12):return "wood"
    if role=="cloth":return "cloth"
    if role in ["grip","rubber"]:return "rubber"
    if role in ["light","lens","well","chrome","ivory","jadeglass"]:return ""
    if " · " in label:return "metal"
    return ""

func _apply(source: StandardMaterial3D, family: String, cloth_uv: bool) -> StandardMaterial3D:
    var material := source.duplicate() as StandardMaterial3D
    var tile: Dictionary = tiles[family]
    material.albedo_texture = tile.color
    material.normal_enabled = true
    material.normal_texture = tile.normal
    material.normal_scale = {"cloth":0.73,"rubber":1.2,"metal":0.82,"wood":0.68}[family]
    material.roughness_texture = tile.rough
    material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
    material.roughness = minf(1.0,source.roughness*1.19+0.043)
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    material.uv1_scale = Vector3.ONE * float(tile.scale) * (1.03 if cloth_uv else 1.0)
    if not cloth_uv:
        material.uv1_triplanar = true
        material.uv1_triplanar_sharpness = 4.0
    uses[family]+=1
    return material

func dress(model: Node) -> int:
    var materials := {}
    var count := 0
    if not active or tiles.is_empty():
        return 0
    for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
        if not node.visible or not node.mesh:
            continue
        var sleeve := String(node.name).begins_with("P")
        for i in node.mesh.get_surface_count():
            var original := node.mesh.surface_get_material(i) as StandardMaterial3D
            if not original or original.albedo_texture:
                continue
            if not materials.has(original):
                var family := _classify(original,sleeve)
                materials[original]=_apply(original,family,sleeve) if tiles.has(family) else null
            if materials[original]:
                node.set_surface_override_material(i,materials[original])
                count+=1
    return count

func light(scene: Node3D) -> void:
    var panels := scene.find_children("*","DirectionalLight3D",true,false)
    var colors := [Color("fff3e6"),Color("ffe5cb"),Color("c6dff5")]
    var power := [1.5,1.86,0.92]
    for i in mini(panels.size(),3):
        var lamp := panels[i] as DirectionalLight3D
        lamp.light_color = colors[i]
        lamp.light_energy = power[i]
    for world: WorldEnvironment in scene.find_children("*","WorldEnvironment",true,false):
        world.environment.ambient_light_color = Color("b3c9df")
        world.environment.ambient_light_energy = 0.54
        world.environment.tonemap_exposure = 1.0
