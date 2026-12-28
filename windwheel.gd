extends MeshInstance3D

# One mesh for the copper fan. Rotor geometry stays within the clearance
# in front of the tower face, well outside the lane used for the long jump.
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const BRONZE=0xBE7040
const GOLD=0xFFC868
const SHADE=0x653521
const ENAMEL=0x4CC6CB
var surface=SurfaceTool.new()

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,paint:int):
	surface.set_normal((c-a).cross(b-a).normalized())
	surface.set_color(Color.hex((paint<<8)+255))
	for point in [a,b,c,a,c,d]: surface.add_vertex(point)

func _band(r:float,outer:float,depth:float,tint:int):
	for n in 36:
		var a=Y.rotated(Z,n*TAU/36.)
		var b=Y.rotated(Z,(n+1)*TAU/36.)
		var face=Z*depth
		_quad(a*r+face,b*r+face,b*outer+face,a*outer+face,tint)
		_quad(a*outer+face,b*outer+face,b*outer,a*outer,SHADE)

func _init():
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_band(1.028,1.074,.104,BRONZE)
	_band(.001,.192,.178,GOLD)
	_band(.001,.129,.192,ENAMEL)
	for n in 8:
		var r=Y.rotated(Z,n*TAU/8.)
		var side=r.cross(Z)
		var root_a=r*.13+Z*.061-side*.038
		var root_b=r*.186+Z*.088+side*.104
		var end_a=r*.931+Z*.006-side*.302
		var end_b=r*.998+Z*.165+side*.174
		_quad(root_a,end_a,end_b,root_b,BRONZE if n%2 else GOLD)
		_quad(end_a-Z*.033,end_a,end_b,end_b-Z*.033,SHADE)
		_quad(root_a,end_a,end_a-Z*.033,root_a-Z*.033,SHADE)
		_quad(root_a+Z*.005,end_a+Z*.005,end_a.lerp(end_b,.16)+Z*.005,root_a.lerp(root_b,.16)+Z*.005,ENAMEL)
		_quad(root_b+Z*.008,end_b+Z*.008,end_b-side*.055+Z*.008,root_b-side*.041+Z*.008,GOLD)
	var mat=StandardMaterial3D.new()
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.metallic=.24
	mat.roughness=.46
	surface.set_material(mat)
	surface.index()
	mesh=surface.commit()
	surface=null
