extends RefCounted

# The physics clock drives both poses and the camera. A catch on the blade
# never delays mouse look, a jump, another actor, or the next damage window.
enum { MISS, GUARD, HIT, FINISH }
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
	var turn := sin(PI*smoothstep(0.,.114,age))
	var motion := Vector3(-.014,.66,-.012)*turn*heft
	if phase <= 0.: return motion
	var mark := ARMS.HEAVY_HIT if strong else ARMS.LIGHT_HIT
	var back := smoothstep(0.,mark*.65,phase)-smoothstep(mark*.65,mark*.97,phase)
	var drive := smoothstep(mark*.69,mark+.046,phase)-smoothstep(mark+.073,.83,phase)
	var tilt := 1. if strong else -.5
	motion += Vector3(tilt*(.021*back-.023*drive),.82*back-.54*drive,.035*drive-.019*back)*heft
	if not strong:
		motion.y *= .48
		motion.z *= .48
	if result == MISS: return motion
	# Short compression, recoil at ~65 ms and a smaller settling movement.
	# The blade keeps moving under the recoil, independent of the framerate.
	var t := now-contact
	var force := (1. if result==FINISH else (.76 if result==HIT else .51))*heft*(1. if strong else .63)
	var bite := 1.-smoothstep(.011,.057,t)
	var recoil := smoothstep(.014,.068,t)-smoothstep(.068,.153,t)
	var settle := smoothstep(.082,.148,t)-smoothstep(.148,.231,t)
	motion.x += tilt*force*(-.018*bite+.016*recoil-.003*settle)
	motion.y += force*(-2.36*bite+.86*recoil-.18*settle)
	motion.z += force*(.034*bite-.028*recoil+.007*settle)
	return motion
