extends SceneTree

func v(a:Array) -> Vector3:
	return Vector3(a[0],a[1],a[2])

func _initialize():
	var raw=JSON.parse_string(FileAccess.get_file_as_string("shore.json"))
	assert(raw is Array and raw.size()>0)
	var vertices=PackedVector3Array()
	var normals=PackedVector3Array()
	var colors=PackedColorArray()
	for face in raw:
		var normal=v(face[1])
		var paint=Color.hex(int(face[0]))
		for i in range(2,5):
			vertices.append(v(face[i]))
			normals.append(normal)
			colors.append(paint)
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_COLOR]=colors
	var blade=ArrayMesh.new()
	blade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var err=ResourceSaver.save(blade,"shore.res",ResourceSaver.FLAG_COMPRESS)
	print("Blade size ",blade.get_aabb()," triangles ",raw.size())
	quit(0 if err==OK else 1)
