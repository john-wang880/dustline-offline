extends "res://hand_pose.gd"

# Optional combat adaptation. Show the broad face of a resting blade while
# retaining both original wrist tracks. Restore the authored edge orientation
# before contact, through each paired strike and through the scythe join.
const BY_SHAPE = {
	"hatchet":48., "kukri":42., "chopper":42., "kris":40., "shovel":42.,
	"fang":-40., "scythe":48., "sabre":46., "pick":45., "pry":43.,
	"point":38., "sword":42., "antler":-40., "sickle":-42., "knife":42.
}
const SPECIAL = {"C038":Vector2(43,0), "B036":Vector2(0,38), "E007":Vector2(34,0), "E008":Vector2(34,0)}
var presentation = 1.

static func face_blades(figure, amount:float=1.):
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

func sample_frame(at:float,aim:float=0.,camera_fov:float=0.,scale_z:float=1.):
	super.sample_frame(at,aim,camera_fov,scale_z)
	face_blades(self,presentation)

# Keep the visual impact at the game's existing hit phase. This only maps
# normalized times. It has no access to gameplay damage or the attack timer.
func swing(strong:bool, progress:float, hit_phase:float, camera_fov:float, scale_z:float=.37) -> bool:
	var clip = "power" if strong else "slash"
	var bounds = span(clip)
	if bounds.is_empty() or hit_phase<=0. or hit_phase>=1.: return false
	var marker = .48 if strong else .50
	if code=="C035": marker = 14./32. if strong else 8./26.
	var u = clampf(progress,0.,1.)
	var at = marker*u/hit_phase if u<hit_phase else marker+(1.-marker)*(u-hit_phase)/(1.-hit_phase)
	return sample_take(clip,at,0.,camera_fov,scale_z)
