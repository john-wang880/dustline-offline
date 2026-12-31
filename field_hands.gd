extends "res://hand_pose.gd"

# Show the broad face of a resting blade while
# retaining both original wrist tracks. Restore the authored edge orientation
# before contact, through each paired strike and through the scythe join.
const BY_SHAPE = {
	"hatchet":48., "kukri":42., "chopper":42., "kris":40., "shovel":42.,
	"fang":-40., "scythe":48., "sabre":46., "pick":45., "pry":43.,
	"point":38., "sword":42., "antler":-40., "sickle":-42., "knife":42.
}
const SPECIAL = {"C002":Vector2(-56.,0.), "C038":Vector2(43,0), "B036":Vector2(0,38), "E007":Vector2(34,0), "E008":Vector2(34,0)}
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
	var moved={}
	for i in figure._graph.parts.size():
		var name = figure._graph.parts[i][0]
		var turn = (angles.y if name.begins_with("l_") else angles.x)*weight
		if turn==0.: continue
		var mount = figure._mounts[i]
		var roll = Transform3D(Basis(Vector3.RIGHT,deg_to_rad(turn)),Vector3.ZERO)
		mount[0].transform = figure._world[mount[1]]*roll*mount[2]
		if figure.entry.get("edition",1)==2:
			var joint=figure._world[mount[1]]
			if absf(joint.basis.determinant())>.000001:
				moved[int(mount[1])]=joint*roll*joint.affine_inverse()
	# The tassel, retracting ends and eclipse rings have their own keyed
	# pivots. Apply the presentation roll around the same moving handle.
	if moved.is_empty(): return
	for i in figure._graph.extras.size():
		var extra=figure._graph.extras[i]
		if int(extra[2])!=0: continue
		var node=int(extra[1])
		var parent=int(figure._graph.joints[node][0])
		if parent in moved:
			var mount=figure._mounts[figure._graph.parts.size()+i]
			if mount[0].visible: mount[0].transform=moved[parent]*figure._world[node]

func show_asset(key:String) -> Error:
	var result=super.show_asset(key)
	if result==OK: form=key
	return result

func sample_frame(at:float,aim:float=0.,camera_fov:float=0.,scale_z:float=1.):
	super.sample_frame(at,aim,camera_fov,scale_z)
	if form=="H003" and entry.has("primed"): _hold_open(entry.primed,"skill")
	if form in ["H002","H013","H014","H015"] and entry.has("focused"):
		_hold_open(entry.focused,"zoom")
	face_blades(self,presentation)
	if code=="C002" and camera_fov>0. and sight==0. and entry.get("edition",1)==2:
		for take in [span("power"),span("slash")]:
			if take and frame>=take[0] and frame<=take[1]:
				_frame_kukri(inverse_lerp(take[0],take[1],frame))
				break

# The revised grip passes inside the gameplay near plane on wind-up.
# Keep both hands together and turn the blade broadside about the moving
# grip through contact. Apply in source metres before the FOV correction.
func _frame_kukri(u:float):
	var eye=_world[int(_graph.cameras[0][0])]
	var view=eye.affine_inverse()
	var grip=view*_world[_mounts[0][1]].origin
	var depth=maxf(0.,grip.z+.46)
	var soft=minf(depth,.16)
	var retreat=maxf(0.,depth-.16)+soft*soft/.32
	retreat*=smoothstep(0.,.14,u)*(1.-smoothstep(.80,.98,u))
	var arc=smoothstep(.346,.48,u)*(1.-smoothstep(.68,.95,u))
	if retreat==0. and arc==0.: return
	var turn=Basis(Vector3.UP,-.42*arc)*Basis(Vector3.RIGHT,.38*arc)
	var shift=Vector3(-.31,-.23,-1.)*retreat
	transform=transform*eye*Transform3D(turn,grip-turn*grip+shift)*view

# Hold the activated shotgun panels or the charged rifle's four vanes,
# dial and focus ring. The remaining weapon and arm tracks stay live.
func _hold_open(ready,take):
	var frame_index=int(ready.frame)-1
	if frame>=span(take)[0] and frame<ready.frame: return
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

# First-person attacks only. Measure each upper arm against the bottom
# of its own lens, in source metres. Fade before the take loops.
func ease_sleeves(u:float):
	var swing=smoothstep(.02,.22,u)*(1.-smoothstep(.83,.98,u))
	if swing<=0.: return
	var eye=transform.affine_inverse()
	var back=eye.basis.z.normalized()
	var right=eye.basis.x.normalized()
	var half_height=tan(deg_to_rad(lens)*.5)
	var half_width=half_height*get_viewport().get_visible_rect().size.aspect()
	var border=eye.basis.y.normalized()-half_height*back
	for j in [8,28]:
		var arm=_world[j]
		var elbow=_world[j+1]
		var height=border.dot(arm.origin-eye.origin)
		var reach=back.dot(arm.origin-elbow.origin)
		var middle=arm.origin.lerp(elbow.origin,.5)-eye.origin
		var margin=-half_width*back.dot(middle)-absf(right.dot(middle))
		var weight=swing*smoothstep(.0,.11,reach)*smoothstep(-.10,.10,margin)
		weight*=smoothstep(-.16,-.056,maxf(height,border.dot(middle)))
		if weight<=0.: continue
		var angle=.29+.10*smoothstep(-.042,.016,height)
		# Pivot the sleeve about the elbow and cancel the turn in the
		# forearm. The world tracks, fingers and weapon mounts stay intact.
		var turn=Basis(right,angle*weight)
		var lower=Transform3D(turn,elbow.origin-turn*elbow.origin)
		var parent=_world[_skeleton.get_bone_parent(j-1)]
		var shoulder=parent.affine_inverse()*lower*_world[j-1]
		var forearm=arm.basis.inverse()*turn.transposed()*elbow.basis
		_skeleton.set_bone_pose_position(j-1,shoulder.origin)
		_skeleton.set_bone_pose_rotation(j-1,shoulder.basis.get_rotation_quaternion())
		_skeleton.set_bone_pose_rotation(j+1,forearm.get_rotation_quaternion())

# A weapon can change shape without interrupting its current animation.
# The upgrade meshes share the original grip and part order. A117 has a
# separate bolt and magazine. C035 keeps the two animated ornaments in
# their own tracks and appends rank effects only to the last static range.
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
		if code=="A117" and entry.get("edition",1)==1 and i in [0,2]: count=int(desc[3])
		if code in ["C035","A117"] and entry.get("edition",1)==2:
			var end=offset+int(desc[3])
			var stock=Bank.get_model(code).parts[tag].surface_get_array_index_len(0)
			count=int(desc[3])
			if end==stock: count+=mesh.surface_get_array_index_len(0)-stock
		if count<=0: return false
		pending.append(_section(mesh,offset,count))
	for i in pending.size(): _mounts[i][0].mesh=pending[i]
	form=key
	return true
