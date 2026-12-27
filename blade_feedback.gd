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
	var hold := (.05 if result == FINISH else .032) if strong else .021
	var age := now - contact
	if age <= hold: return mark
	# Recover lost time during the follow-through, with no snap at the end.
	var duration := ARMS.HEAVY_LENGTH if strong else ARMS.LIGHT_LENGTH
	var cost := hold / duration
	var advance := (age - hold) / duration
	return lerpf(mark + advance, progress, smoothstep(0., cost*2.8, advance))

# x is roll in radians, y is vertical FOV in degrees. Both preserve the
# aiming ray, including at vertical pitch limits and on a fast swap to a gun.
func camera(now: float, phase: float, strong: bool) -> Vector2:
	var age := now - drawn
	var turn := sin(PI*smoothstep(0.,.133,age))
	var motion := Vector2(-.010,.57)*turn
	if phase <= 0.: return motion
	var mark := ARMS.HEAVY_HIT if strong else ARMS.LIGHT_HIT
	var back := smoothstep(0.,mark*.68,phase) - smoothstep(mark*.68,mark,phase)
	var through := smoothstep(mark*.72,mark+.06,phase) - smoothstep(mark+.08,.91,phase)
	var tilt := 1. if strong else -.52
	motion.x += tilt*(.019*back - .024*through)
	motion.y += (1.12*back - .86*through)*absf(tilt)
	if result == MISS: return motion
	var t := now - contact
	var force := (1. if result == FINISH else (.66 if result == HIT else .43)) * (1. if strong else .68)
	var punch := 1. - smoothstep(.015,.091,t)
	var spring := smoothstep(.022,.106,t) - smoothstep(.106,.244,t)
	motion += Vector2(tilt*(-.023*punch+.014*spring), -2.94*punch+1.65*spring)*force
	return motion
