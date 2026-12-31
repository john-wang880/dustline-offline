extends RefCounted

# The physics clock drives both poses and the camera. A catch on the blade
# never delays mouse look, a jump, another actor, or the next damage window.
enum { MISS, GUARD, HIT, FINISH }
const STAMP_DELAY := .10
const READY := .11
const BUFFER := .12
const ARMS := preload("res://arsenal.gd")

var drawn := -1.
var contact := -1.
var result := MISS
var pending := 0
var flick_due:=false

func reset() -> void:
	drawn = -1.
	pending = 0
	flick_due=false
	result = MISS
	contact = -1.

func queue_cut(strong: bool, cooldown: float) -> void:
	if cooldown <= BUFFER:
		pending = 2 if strong else 1

func land(now: float, outcome: int) -> void:
	contact = now
	result = outcome

func pose(progress: float, now: float, strong: bool, axe: bool = false, clip_length: float = 0.) -> float:
	if result == MISS or progress <= 0.: return progress
	var mark := ARMS.HEAVY_HIT if strong else ARMS.LIGHT_HIT
	var duration := (ARMS.AXE_LENGTH if axe else ARMS.HEAVY_LENGTH) if strong else ARMS.LIGHT_LENGTH
	if clip_length>0.: duration=clip_length
	# Let the cutting edge cross the sight first. The catch happens just
	# beyond it, so the target's reaction is visible during the brief pause.
	var carry := .023 if strong else .010
	var hold := (.061 if result == FINISH else .032) if strong else .017
	var age := maxf(now - contact,0.)
	var travel := minf(carry,age) + maxf(0.,age-carry-hold)
	var resume := smoothstep(carry+hold,carry+hold+(.096 if strong else .075),age)
	return lerpf(mark+travel/duration,progress,resume)


# The aiming ray and FOV stay fixed. Return roll in radians and translation
# along the line of sight in metres. The hand supplies the lateral motion.
func camera(now: float, phase: float, strong: bool, blade: String) -> Vector2:
	var age := now - drawn
	var heft := 1.12 if blade=="axe" else (.79 if blade=="knife" else 1.)
	var turn := sin(PI*smoothstep(0.,READY,age))
	var movement := Vector2(-.0009,-.005)*turn*heft
	if phase <= 0.: return movement
	var mark := ARMS.HEAVY_HIT if strong else ARMS.LIGHT_HIT
	var back := smoothstep(0.,mark*.51,phase)-smoothstep(mark*.66,mark,phase)
	var drive := smoothstep(mark*.71,mark+.017,phase)-smoothstep(mark+.042,mark+.171,phase)
	# The wrist may remain caught after the forward camera impulse ends.
	if result != MISS: drive*=1.-smoothstep(.081,.142,now-contact)
	if strong and blade=="knife":
		# Push along the point with less lateral roll than an overhand cut.
		var pressure := 0.
		if result != MISS:
			pressure = (1.-smoothstep(.010,.082,now-contact))*(1. if result==FINISH else .70)
		return movement+Vector2(.0007*back-.0008*drive,.022*drive-.008*back+.014*pressure)
	var tilt := 1. if strong else -.61
	movement += Vector2(tilt*(.0027*back-.0032*drive),(.018*drive-.011*back)*(1. if strong else .48))*heft
	if result == MISS: return movement
	# Brief pressure at contact, then settle without reversing or zooming.
	var force := (1. if result==FINISH else (.76 if result==HIT else .51))*heft*(1. if strong else .63)
	var impulse := 1.-smoothstep(.012,STAMP_DELAY,now-contact)
	return movement+Vector2(-tilt*.0015,.016)*force*impulse
