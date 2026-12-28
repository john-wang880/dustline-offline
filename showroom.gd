extends SubViewport
const Book=preload("res://loadouts.gd")
const Bank=preload("res://model_bank.gd")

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
		var key=Kit.model_id(id)
		if Bank.has(key):
			Bank.showcase(self,key,Bank.finish(1,Kit.is_gold(id),Kit.accent(id),id in Kit.HERO))
			return
		if id in Kit.META:
			assemble(self,id,true)
			return
		match id:
			"carbine": _carbine(self)
			"rifle": _rifle(self)
			"knife": _knife(self)
			"pistol": _pistol(self)
			_: Relics.new(self,{}).build(id,self)

var eye=Camera3D.new()
var pivot=Node3D.new()
var model
var lamp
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

func view(id,mat,t:float,turn:=0.):
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	if id!=last:
		last=id
		if model: model.queue_free()
		model=DisplayModel.new()
		pivot.add_child(model)
		if not lamp:
			lamp=mat.duplicate()
			lamp.set_shader_parameter("display_lamp",1.)
		model.build(id,lamp)
		var blade=id in Book.EDGES
		base=Basis(Vector3.BACK,1.27 if blade else -.086)*Basis(Vector3.RIGHT,.142)*Basis(Vector3.UP,1.34)
		if Bank.has(Book.model_id(id)):
			base=Basis(Vector3.BACK,.18 if blade else -.046)*Basis(Vector3.RIGHT,-.09)*Basis(Vector3.UP,-1.39)
		var bounds=AABB()
		for part in model.get_children():
			if not part.mesh: continue
			var bb=part.transform*part.get_aabb()
			bounds=bb if bounds.size.is_zero_approx() else bounds.merge(bb)
		model.position=-bounds.get_center()
		var s=(Transform3D(base,Vector3.ZERO)*bounds).size
		eye.size=maxf(s.y*1.21,s.x*.548)
	pivot.basis=Basis(Vector3.UP,sin(t*1.18)*.16+turn)*base
	return get_texture()
