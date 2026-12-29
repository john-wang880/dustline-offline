## Optional display mesh built from the visible skinned surfaces of one rig.
## The GLB, original meshes, skeleton, clips, fade materials and hit tests stay
## intact. The copy lives below the model and is freed on the next model swap.
extends RefCounted

const FIELDS := [
    Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_COLOR,
    Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS
]

var model_id := 0
var proxy: MeshInstance3D
var original: Array[MeshInstance3D]=[]
var effects: Array[MeshInstance3D]=[]
var enabled := false
var original_triangles := 0
var display_triangles := 0

func show(model: Node3D, lightweight: bool, arms: bool, refresh: bool=false) -> void:
    if not is_instance_valid(model):
        return
    var changed := model.get_instance_id()!=model_id
    if changed:
        original.clear()
        effects.clear()
        proxy=null
        enabled=false
        model_id=model.get_instance_id()
        original_triangles=0
        display_triangles=0
    if lightweight!=enabled or refresh or changed:
        if lightweight and not is_instance_valid(proxy) and original.is_empty():
            _prepare(model,arms)
        enabled=lightweight
        if is_instance_valid(proxy):
            proxy.visible=enabled
            for obj in original:
                obj.visible=not enabled
        if not enabled:
            for obj in effects:
                obj.visible=true
    if enabled:
        # An inactive FX node is scaled to zero by the animation. Avoid its
        # draw calls until the original clip brings it back into view.
        for obj in effects:
            obj.visible=obj.global_basis.get_scale().length_squared()>0.00001

func _prepare(model: Node3D, arms: bool) -> void:
    for part in model.find_children("*","MeshInstance3D",true,false):
        var obj:=part as MeshInstance3D
        if not obj.visible:
            continue
        if obj.skin:
            original.append(obj)
        elif not arms and " FX " in String(obj.name):
            effects.append(obj)
    if original.is_empty():
        return
    var ref:=original[0]
    var pieces:={}
    for obj in original:
        if obj.skin!=ref.skin or obj.skeleton!=ref.skeleton or obj.get_parent()!=ref.get_parent():
            return
        if not obj.transform.is_equal_approx(ref.transform) or not obj.mesh is ArrayMesh:
            return
        if obj.mesh.get_blend_shape_count() or obj.mesh.get_surface_count()==0:
            return
        var detailed:=String(obj.name).substr(5,2) in ["08","10","12"]
        if not _reduce(obj,0.016 if arms else 0.04 if detailed else 0.079,pieces):
            return
    if display_triangles>=original_triangles or pieces.size()>256:
        return
    var mesh:=ArrayMesh.new()
    for material in pieces:
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pieces[material])
        mesh.surface_set_material(mesh.get_surface_count()-1,material)
    proxy=MeshInstance3D.new()
    proxy.name="RangeDisplay"
    proxy.skin=ref.skin
    proxy.mesh=mesh
    proxy.skeleton=ref.skeleton
    proxy.transform=ref.transform
    ref.get_parent().add_child(proxy)

func _reduce(obj: MeshInstance3D, tolerance: float, pieces: Dictionary) -> bool:
    var source:=obj.mesh
    var queue:=ImporterMesh.new()
    for i in source.get_surface_count():
        var a:=source.surface_get_arrays(i)
        if a[Mesh.ARRAY_INDEX]==null or a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_WEIGHTS]==null:
            return false
        if a[Mesh.ARRAY_BONES].size()!=a[Mesh.ARRAY_VERTEX].size()*4:
            return false
        queue.add_surface(Mesh.PRIMITIVE_TRIANGLES,a)
    queue.generate_lods(80.0,90.0,[])
    for i in source.get_surface_count():
        var a:=queue.get_surface_arrays(i)
        var full: PackedInt32Array=a[Mesh.ARRAY_INDEX]
        var lod: PackedInt32Array
        for j in queue.get_surface_lod_count(i):
            var candidate:=queue.get_surface_lod_indices(i,j)
            # Very small surfaces include isolated stripes and visor slots.
            if queue.get_surface_lod_size(i,j)>tolerance or candidate.size()<maxi(300,full.size()/15):
                break
            lod=candidate
        original_triangles+=full.size()/3
        if not lod.is_empty():
            a=_compact(a,lod)
        display_triangles+=a[Mesh.ARRAY_INDEX].size()/3
        # Keep the active material object. The opacity animation on V004
        # updates its private material instances while the clip plays.
        if not _join(pieces,obj.get_active_material(i),a):
            return false
    return true

func _join(pieces: Dictionary, material: Material, shape: Array) -> bool:
    if not pieces.has(material):
        pieces[material]=shape
        return true
    var batch: Array=pieces[material]
    var offset: int=batch[Mesh.ARRAY_VERTEX].size()
    var index: PackedInt32Array=shape[Mesh.ARRAY_INDEX]
    for j in index.size():
        index[j]+=offset
    batch[Mesh.ARRAY_INDEX].append_array(index)
    for field in FIELDS:
        if (shape[field]==null)!=(batch[field]==null):
            return false
        if shape[field]!=null:
            batch[field].append_array(shape[field])
    return true

# A coarse index buffer alone would still skin every high-resolution vertex.
# Renumber only the survivors, keeping their four bone IDs, weights and normals.
func _compact(arrays: Array, indices: PackedInt32Array) -> Array:
    var result: Array=[]
    result.resize(Mesh.ARRAY_MAX)
    var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var remap := PackedInt32Array()
    remap.resize(vertices.size())
    remap.fill(-1)
    var order := PackedInt32Array()
    for i in indices.size():
        var source:=indices[i]
        var n:=remap[source]
        if n<0:
            n=order.size()
            remap[source]=n
            order.append(source)
        indices[i]=n
    for field in FIELDS:
        if arrays[field]==null:
            continue
        var src = arrays[field]
        var out = src.slice(0,0)
        var stride: int=src.size()/vertices.size()
        out.resize(order.size()*stride)
        if stride==1:
            for j in order.size():
                out[j]=src[order[j]]
        elif stride==4:
            for j in order.size():
                var base:=4*order[j]
                var dst:=4*j
                out[dst]=src[base]
                out[dst+1]=src[base+1]
                out[dst+2]=src[base+2]
                out[dst+3]=src[base+3]
        else:
            return arrays
        result[field]=out
    result[Mesh.ARRAY_INDEX]=indices
    return result
