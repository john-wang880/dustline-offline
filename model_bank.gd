extends RefCounted
# Archive16: independently addressable, checksummed Zstandard blocks. Mesh
# buffers are shared by first person, the rotating locker and nearby actors.
const PLACE="res://armory/"
const GROUPS={"A":"a","B":"bcd","C":"bcd","D":"bcd","E":"efh","F":"efh","H":"efh","P":"people"}
const AXIS=Basis(Vector3(0,0,-1),Vector3(0,1,0),Vector3(1,0,0))
static var directories={}
static var models={}
static var recent=[]
static var soldier_cache={}
static var lamp=preload("res://armory_metal.gdshader")
static var materials={}
const GRAIN=preload("res://surfaces/grain.png")
const RELIEF=preload("res://surfaces/relief.png")

static func apply_detail(material:ShaderMaterial):
	material.set_shader_parameter("grain_layers",GRAIN)
	material.set_shader_parameter("relief_layers",RELIEF)

static func has(id:String):
	return id.length()==4 and id[0] in GROUPS and id.substr(1).is_valid_int()

# Editor and one-file exports keep the packets in res://. The public
# portable ZIP ships these large files beside the executable so each file
# can be verified and backed up independently of the engine binary.
static func packet_name(group:String)->String:
	var internal=PLACE+group+".dlm"
	if OS.has_feature("editor") or FileAccess.file_exists(internal): return internal
	return OS.get_executable_path().get_base_dir().path_join("armory").path_join(group+".dlm")

static func directory(group:String):
	if group not in directories:
		var file=FileAccess.open(packet_name(group),FileAccess.READ)
		if not file or file.get_buffer(4).get_string_from_ascii()!="DLM3":
			push_error("Missing or corrupt armory group "+group)
			return {"keys":{}}
		var length=file.get_32()
		var keys=JSON.parse_string(file.get_buffer(length).get_string_from_utf8())
		directories[group]={"keys":keys,"start":file.get_position()}
	return directories[group]

static func fetch(id:String):
	if not has(id): return {}
	var group=GROUPS[id[0]]
	var source=directory(group)
	if not source.keys.has(id): return {}
	var record=source.keys[id]
	var file=FileAccess.open(packet_name(group),FileAccess.READ)
	file.seek(source.start+int(record[0]))
	var raw=file.get_buffer(int(record[1])).decompress(int(record[2]),FileAccess.COMPRESSION_ZSTD)
	if raw.size()!=int(record[2]):
		push_error("Corrupt mesh "+id)
		return {}
	return {"info":record[3],"raw":raw}

# These buffers only contain primitive arrays. Add Godot's typed array
# prefix at runtime and convert columns in native code, avoiding a per-vertex
# script loop. The serialized format has no object references or scripts.
static func _array(raw:PackedByteArray,off:int,total:int,dim:int,kind:int):
	var buf=PackedByteArray()
	buf.resize(8)
	buf.encode_u32(0,kind)
	buf.encode_u32(4,total)
	buf.append_array(raw.slice(off,off+total*dim*4))
	return bytes_to_var(buf)

static func unpack(raw:PackedByteArray,offset:int,n:int,ni:int,rigged=false,levels:Array=[]):
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=_array(raw,offset,n,3,TYPE_PACKED_VECTOR3_ARRAY)
	arrays[Mesh.ARRAY_NORMAL]=_array(raw,offset+12*n,n,3,TYPE_PACKED_VECTOR3_ARRAY)
	arrays[Mesh.ARRAY_COLOR]=_array(raw,offset+24*n,n,4,TYPE_PACKED_COLOR_ARRAY)
	arrays[Mesh.ARRAY_TEX_UV]=_array(raw,offset+40*n,n,2,TYPE_PACKED_VECTOR2_ARRAY)
	arrays[Mesh.ARRAY_INDEX]=raw.slice(offset+48*n,offset+48*n+ni*4).to_int32_array()
	if rigged:
		var skin=offset+48*n+ni*4
		arrays[Mesh.ARRAY_BONES]=raw.slice(skin,skin+16*n).to_int32_array()
		arrays[Mesh.ARRAY_WEIGHTS]=raw.slice(skin+16*n,skin+32*n).to_float32_array()
	var lods={}
	if rigged:
		var cursor=offset+80*n+ni*4
		for i in levels.size():
			var size=int(levels[i])*4
			lods[[.012,.031][i]]=raw.slice(cursor,cursor+size).to_int32_array()
			cursor+=size
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],lods)
	return mesh

static func get_model(id:String):
	if id in recent: recent.erase(id)
	recent.push_back(id)
	if id in models: return models[id]
	var block=fetch(id)
	if block.is_empty(): return {}
	var offset=0
	var parts={}
	var boxes={}
	for p in block.info.bounds:
		var b=block.info.bounds[p]
		var begin=Vector3(b[0],b[1],b[2])
		boxes[p]=AABB(begin,Vector3(b[3],b[4],b[5])-begin)
	for part in block.info.parts:
		var n=int(part[1])
		var idx=int(part[2])
		parts[part[0]]=unpack(block.raw,offset,n,idx)
		offset+=48*n+idx*4
	assert(offset==block.raw.size())
	models[id]={"parts":parts,"bounds":boxes}
	while recent.size()>24: models.erase(recent.pop_front())
	return models[id]

static func finish(display:int,gold:bool=false,accent=Color("ffa65a"),energy=false):
	var key=[display,gold,accent,energy]
	if key not in materials:
		var mat=ShaderMaterial.new()
		mat.shader=lamp
		apply_detail(mat)
		mat.set_shader_parameter("booth",float(display==1))
		mat.set_shader_parameter("resupply",display==2)
		mat.set_shader_parameter("gilded",float(gold))
		mat.set_shader_parameter("pulse",.86 if energy else .18)
		mat.set_shader_parameter("tint",Vector3(accent.r,accent.g,accent.b))
		materials[key]=mat
	return materials[key]

static func instance(parent,mesh,material,field=false):
	var node=MeshInstance3D.new()
	node.mesh=mesh
	node.material_override=material
	if not field: node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin=1.2
	parent.add_child(node)
	return node

static func showcase(parent,id,mat,field=false):
	var piece=get_model(id)
	for part in piece.parts:
		var node=instance(parent,piece.parts[part],mat,field)
		node.basis=AXIS
	return piece
