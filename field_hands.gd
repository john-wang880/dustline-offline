extends "res://hand_pose.gd"

# Show the broad face of a resting blade while
# retaining both original wrist tracks. Restore the authored edge orientation
# before contact, through each paired strike and through the scythe join.
const BY_SHAPE = {
	"hatchet":48., "kukri":42., "chopper":42., "kris":40., "shovel":42.,
	"fang":-40., "scythe":48., "sabre":46., "pick":45., "pry":43.,
	"point":38., "sword":42., "antler":-40., "sickle":-42., "knife":42.
}
const SPECIAL = {"C038":Vector2(43,0), "B036":Vector2(0,38), "E007":Vector2(34,0), "E008":Vector2(34,0)}
var presentation = 1.
var form=""

static func face_blades(figure, amount:float=1.):
	if figure.code in ["C007","C033"]:
		fit_gloves(figure)
		return
	# The saw has two load-bearing grips. Tilt the entire hand layer
	# around the front grip instead of rotating either hand independently.
	if figure.code=="C032":
		var w = clampf(amount,0.,1.)
		var m = figure.transform.basis.transposed()
		var projection = Transform3D(Basis.from_scale(Vector3(m.x.length(),m.y.length(),m.z.length())),Vector3.ZERO)
		var pivot = Vector3(.092,-.237,-.50)
		var turn = Basis(Vector3.RIGHT,.52*w)*Basis(Vector3.UP,.38*w)
		var align = Transform3D(turn,pivot-turn*pivot+Vector3(0.,.082,-.044)*w)
		figure.transform=projection*align*projection.affine_inverse()*figure.transform
		return
	var angles = Vector2.ZERO
	if figure.code in SPECIAL:
		angles = SPECIAL[figure.code]
	elif figure.code.begins_with("C"):
		var shape = Entries[figure.code].form
		if shape not in BY_SHAPE: return
		angles = Vector2(BY_SHAPE[shape],-BY_SHAPE[shape])
	else: return
	var weight = clampf(amount,0.,1.)
	for take in figure.entry.clips:
		if figure.frame<take.start or figure.frame>take.end: continue
		if take.key in ["slash","power","alt","link"]:
			var u = inverse_lerp(take.start,take.end,figure.frame)
			weight *= 1.-smoothstep(.0,.20,u)+smoothstep(.82,1.,u)
		break
	if weight<=0.: return
	for i in figure._graph.parts.size():
		var name = figure._graph.parts[i][0]
		var turn = (angles.y if name.begins_with("l_") else angles.x)*weight
		if turn==0.: continue
		var mount = figure._mounts[i]
		var roll = Transform3D(Basis(Vector3.RIGHT,deg_to_rad(turn)),Vector3.ZERO)
		mount[0].transform = figure._world[mount[1]]*roll*mount[2]

func show_asset(key:String) -> Error:
	var result=super.show_asset(key)
	if result==OK: form=key
	return result

func sample_frame(at:float,aim:float=0.,camera_fov:float=0.,scale_z:float=1.):
	super.sample_frame(at,aim,camera_fov,scale_z)
	if form=="H003" and entry.has("primed"): _hold_open()
	face_blades(self,presentation)

# The revised shotgun opens five moving panels on activation. Keep only
# those mounts at their deployed local offsets until the charged round is
# fired. The arms, cam, loading action and hit flash continue to run live.
func _hold_open():
	var ready=entry.primed
	var frame_index=int(ready.frame)-1
	if frame>=span("skill")[0] and frame<ready.frame: return
	for n in ready.mounts:
		var mount=_mounts[int(n)]
		var track=_graph.joints[int(mount[1])]
		var position_at=_read_v(int(track[1]),frame_index,frame_index,0.)
		var rotation_at=_read_q(int(track[2]),frame_index,frame_index,0.)
		mount[0].transform=_world[int(track[0])]*Transform3D(Basis(rotation_at),position_at)

# The boxing glove and paw meshes were authored down local -Y. Seat their
# wrist openings on the moving forearm and turn the padded faces forward.
static func fit_gloves(figure) -> void:
	var paw: bool = figure.code == "C033"
	var seat = Transform3D(Basis(Vector3.BACK, PI*.5), Vector3(0.,.066,0.))
	figure.transform.origin.y += .05 * figure.transform.basis.transposed().y.length()
	for i in figure._graph.parts.size():
		var mount = figure._mounts[i]
		var right: bool = figure._graph.parts[i][0].begins_with("r_")
		var wrist = 10 if right else 30
		var joint: Transform3D = figure._world[mount[1]]
		var pivot: Vector3 = figure._world[wrist].origin.lerp(figure._world[wrist-1].origin,.18)
		var cuff: Vector3 = joint.affine_inverse() * pivot
		var direction = -cuff.normalized()
		if paw: direction.z += .17 if right else -.17
		var x = direction.normalized()
		var z = x.cross(Vector3.UP).normalized()
		var axis = Basis(x,z.cross(x),z)*Basis(Vector3.RIGHT,-1.43)
		var fit = Transform3D(axis, cuff + x*(.119 if paw else .116))
		mount[0].transform = joint*fit*seat*mount[2]
		# The skin under these full gloves stays inside the cuff. Skin
		# scaling does not alter the authored joint array or attachment.
		figure._skeleton.set_bone_pose_scale(wrist,Vector3.ONE*.30)

# A weapon can change shape without interrupting its current animation.
# The upgrade meshes share the original grip and part order. Only A117
# splits the receiver in two: an identical moving bolt followed by the body.
# Its magazine split remains fixed. A joined scythe uses its own two-hand rig.
func wear(key:String) -> bool:
	if key==form: return true
	if entry.has("primed") and key in [code,"H003"]:
		form=key
		return true
	if not form and key==code:
		form=code
		return true
	var record=Bank.get_model(key)
	var pending=[]
	for i in _graph.parts.size():
		var desc=_graph.parts[i]
		var tag=desc[0]
		if not tag in record.parts: return false
		var mesh=record.parts[tag]
		var offset=int(desc[2])
		var count=mesh.surface_get_array_index_len(0)-offset
		if code=="A117" and i in [0,2]: count=int(desc[3])
		if count<=0: return false
		pending.append(_section(mesh,offset,count))
	for i in pending.size(): _mounts[i][0].mesh=pending[i]
	form=key
	return true
