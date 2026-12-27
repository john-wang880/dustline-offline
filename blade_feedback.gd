extends RefCounted

# The physics clock drives both poses and the camera. A catch on the blade
# never delays mouse look, a jump, another actor, or the next damage window.
enum { MISS, GUARD, HIT, FINISH }
const STAMP_DELAY := .16
const READY := .11
const BUFFER := .12
const ARMS := preload("res://arsenal.gd")

var drawn := -1.
var contact := -1.
var result := MISS
var pending := 0

func reset() -> void:
	drawn = -1.
	pending = 0
	result = MISS
	contact = -1.

func queue_cut(strong: bool, cooldown: float) -> void:
	if cooldown <= BUFFER:
		pending = 2 if strong else 1

func land(now: float, outcome: int) -> void:
	contact = now
	result = outcome

func pose(progress: float, now: float, strong: bool) -> float:
	if result == MISS or progress <= 0.: return progress
	var mark := ARMS.HEAVY_HIT if strong else ARMS.LIGHT_HIT
	var duration := ARMS.HEAVY_LENGTH if strong else ARMS.LIGHT_LENGTH
	# Let the cutting edge cross the sight first. The catch happens just
	# beyond it, so the target's reaction is visible during the brief pause.
	var carry := .021 if strong else .010
	var hold := (.033 if result == FINISH else .020) if strong else .013
	var age := maxf(now - contact,0.)
	var travel := minf(carry,age) + maxf(0.,age-carry-hold)
	var resume := smoothstep(carry+hold,carry+hold+(.103 if strong else .075),age)
	return lerpf(mark+travel/duration,progress,resume)


# Roll, vertical FOV, and movement along the viewing axis (metres).
# No persistent change to pitch, yaw or to the physics reach of a blade.
func camera(now: float, phase: float, strong: bool, blade: String) -> Vector3:
	var age := now - drawn
	var heft := 1.12 if blade=="axe" else (.79 if blade=="knife" else 1.)
	var turn := sin(PI*smoothstep(0.,.109,age))
	var motion := Vector3(-.0012,0.,-.006)*turn*heft
	if phase <= 0.: return motion
	var mark := ARMS.HEAVY_HIT if strong else ARMS.LIGHT_HIT
	var back := smoothstep(0.,mark*.65,phase)-smoothstep(mark*.65,mark*.97,phase)
	var drive := smoothstep(mark*.69,mark+.046,phase)-smoothstep(mark+.04,.71,phase)
	var tilt := 1. if strong else -.5
	motion += Vector3(tilt*(.002*back-.003*drive),0.,.024*drive-.010*back)*heft
	if not strong:
		motion.z *= .48
	if result == MISS: return motion
	# Move mostly along the line of sight. The recoil ends before the
	# emblem appears, leaving the horizon still during the confirmation.
	var t := now-contact
	var force := (1. if result==FINISH else (.76 if result==HIT else .51))*heft*(1. if strong else .63)
	var bite := 1.-smoothstep(.015,.063,t)
	var recoil := smoothstep(.017,.074,t)-smoothstep(.074,STAMP_DELAY,t)
	motion.x += tilt*force*(-.0019*bite+.002*recoil)
	motion.y += force*(-.16*bite+.045*recoil)
	motion.z += force*(.026*bite-.014*recoil)
	return motion
