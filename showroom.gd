extends SubViewport

# Build a clean display piece from the same parts used by the player.
class DisplayModel extends "res://arsenal.gd":
	func _ready(): pass
	func _grip(): pass
	func _sleeve(_wrist:Vector3,_elbow:Vector3): pass
	func _flash(_id:String,_rig:Node3D,_p:Vector3): pass
	func _fist(_y:float,_z:float): pass
	func _free_hand(): pass

	func _commit(parent:Node3D,opacity:float=1.) -> MeshInstance3D:
		if not _vertices.is_empty(): return super._commit(parent,opacity)
		var empty=MeshInstance3D.new()
		parent.add_child(empty)
		return empty

	func build(id,mat):
		_opaque=mat
		match id:
			"carbine": _carbine(self)
			"rifle": _rifle(self)
			"knife": _knife(self)
			"pistol": _pistol(self)
			_: Relics.new(self,{}).build(id,self)

var eye=Camera3D.new()
var pivot=Node3D.new()
var model
var last=""
var base=Basis.IDENTITY

func _ready():
	size=Vector2i(1000,480)
	own_world_3d=true
	transparent_bg=true
	msaa_3d=Viewport.MSAA_2X
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(eye)
	eye.projection=Camera3D.PROJECTION_ORTHOGONAL
	eye.position=Vector3(0,0,24)
	add_child(pivot)

func view(id,mat,t:float):
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if id!=last:
		last=id
		if model: model.queue_free()
		model=DisplayModel.new()
		pivot.add_child(model)
		model.build(id,mat)
		var blade=id in ["knife","thunder","axe"]
		base=Basis(Vector3.BACK,1.27 if blade else -.086)*Basis(Vector3.RIGHT,.142)*Basis(Vector3.UP,1.34)
		var bounds=AABB()
		for part in model.get_children():
			if not part.mesh: continue
			var bb=part.transform*part.get_aabb()
			bounds=bb if bounds.size.is_zero_approx() else bounds.merge(bb)
		model.position=-bounds.get_center()
		var s=(Transform3D(base,Vector3.ZERO)*bounds).size
		eye.size=maxf(s.y*1.13,s.x*.54)
	pivot.basis=Basis(Vector3.UP,sin(t*1.18)*.27)*base
	return get_texture()
