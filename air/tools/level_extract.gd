extends SceneTree

# Offline extraction only. Retain the authored collision volumes separately
# from the decorative meshes. No dependency on this engine in the AS3 game.
const MAPS = {
	"city": preload("res://astral.gd"),
	"depot": preload("res://depot.gd"),
	"fort": preload("res://fort.gd")
}

func _initialize():
	call_deferred("_export")

func _vector(v: Vector3) -> Array:
	return [v.x, v.y, v.z]

func _shape_info(level):
	var data = {"boxes": [], "stairs": [], "ladders": [], "gaps": [],
				"bridges": [], "cylinders": [], "plaques": []}
	for part in level.body.get_children():
		if part.has_meta("tread"):
			continue
		var sound = part.get_meta("footfall", "step")
		var p: Vector3 = part.position
		var b: Basis = part.basis
		if part.has_meta("ramp"):
			var dims: Vector3 = part.get_meta("ramp")
			data.stairs.append([p.x, p.z, dims.x, dims.z, dims.y,
					atan2(b.z.x, b.z.z), p.y, sound])
		elif part.shape is CylinderShape3D:
			data.cylinders.append(_vector(p) + [part.shape.radius, part.shape.height])
		elif part.shape is BoxShape3D:
			var size: Vector3 = part.shape.size
			if absf(b.z.y) > .0001 or absf(b.z.x*b.z.z) > .0001:
				var a = p+b.y*size.y*.5
				data.bridges.append([_vector(a-b.z*size.z*.5), _vector(a+b.z*size.z*.5),
						size.x, size.y, sound])
			else:
				var span = (b*size).abs()
				data.boxes.append(_vector(p)+_vector(span)+[sound])
		else:
			push_error("Unexpected arena shape")
			quit(1)
	for ladder in level.ladders:
		data.ladders.append(_vector(ladder.foot)+_vector(ladder.normal)+[ladder.top])
	for child in level.get_children():
		if child is NavigationLink3D and child.navigation_layers == 2:
			data.gaps.append([_vector(child.start_position), _vector(child.end_position)])
		if child is Label3D:
			data.plaques.append([child.text, _vector(child.position), child.rotation.y])
	return data

func _pack(file: FileAccess, bytes: PackedByteArray):
	var blob = bytes.compress(FileAccess.COMPRESSION_DEFLATE)
	file.store_32(blob.size())
	file.store_buffer(blob)

func _export():
	var args = OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0] in MAPS:
		push_error("Use -- <city|depot|fort> <temporary output>")
		quit(2)
		return
	var level = MAPS[args[0]].new()
	if "daylight" in level:
		level.daylight = true
	root.add_child(level)
	var file = FileAccess.open(args[1], FileAccess.WRITE)
	if not file:
		push_error("Cannot open stage geometry file")
		quit(1)
		return
	var solid_data = JSON.stringify(_shape_info(level)).to_utf8_buffer()
	file.store_32(solid_data.size())
	file.store_buffer(solid_data)
	var count = 0
	for item in level.get_children():
		if not item is MeshInstance3D or not item.mesh is ArrayMesh:
			continue
		for i in item.mesh.get_surface_count():
			var mat = item.mesh.surface_get_material(i)
			if not mat is StandardMaterial3D:
				continue
			var arrays = item.mesh.surface_get_arrays(i)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] else PackedVector3Array()
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] else PackedVector2Array()
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] else PackedColorArray()
			var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] else PackedInt32Array()
			if normals.is_empty():
				normals.resize(points.size())
				normals.fill(Vector3.UP)
			if faces.is_empty():
				faces.resize(points.size())
				for vertex in points.size():
					faces[vertex] = vertex
			if uv.is_empty():
				uv.resize(points.size())
			if colors.is_empty():
				colors.resize(points.size())
				colors.fill(mat.albedo_color)
			var index: int = level.TEXTURES.find(mat.albedo_texture) if mat.albedo_texture else 0
			if index < 0:
				push_error("Unexpected level material")
				quit(1)
				return
			file.store_32(index)
			if item.transform != Transform3D.IDENTITY:
				for j in points.size():
					points[j] = item.transform * points[j]
					normals[j] = item.transform.basis * normals[j]
			_pack(file, points.to_byte_array())
			_pack(file, normals.to_byte_array())
			_pack(file, colors.to_byte_array())
			_pack(file, uv.to_byte_array())
			_pack(file, faces.to_byte_array())
			count += faces.size()/3
	file.close()
	print(args[0], " source triangles ", count)
	level.free()
	quit(0 if count > 0 else 1)
