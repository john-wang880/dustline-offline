extends RefCounted

# Rotor time and charge follow the simulation, never an audio playhead.
# A 125 ms period is 7.5 physics ticks, so retain the fractional remainder.
const Kit=preload("res://loadouts.gd")
const Arm=preload("res://arsenal.gd")
var spec=Kit.EDGES.C032.saw
var period=Kit.EDGES.C032.period
const EPS=.000001
var energy=1.
var active=false
var locked=false
var elapsed=0.
var next_hit=0.
var strikes=0

func reset(g):
	stop(g)
	energy=1.
	locked=false
	strikes=0

func stop(g,brake:bool=false):
	if active: g.sfx.saw_off(brake,minf(1.,elapsed/spec.warm))
	elapsed=0.
	active=false
	next_hit=0.

func recover(g,dt):
	if not g.fire: locked=false
	if active:
		if g.player.infected or g.player.respawn>0. or g.weapon!=2 or g.blade!="C032":
			stop(g)
		elif not g.fire or g.zoom or g.edge.pending==2:
			stop(g,true)
	if not active and energy<1.:
		energy=minf(1.,energy+dt/spec.recovery)
		if energy+EPS>=1.: energy=1.

func winding():
	return active and elapsed+EPS<spec.warm

func pose(motion:bool):
	var spin=smoothstep(.015,spec.warm,elapsed)
	var travel=Arm.LIGHT_HIT*spin
	if motion:
		travel+=spin*(.006*sin(87.*elapsed)+.011*sin(TAU*(elapsed-spec.warm)/period))
	return travel

func drive(g,dt:float)->bool:
	# No buffered tap on release. Right-click always has priority and uses
	# the separate uppercut animation, even with an empty battery.
	if g.edge.pending==1: g.edge.pending=0
	if not g.fire or g.zoom or g.edge.pending==2: return false
	if locked: return true
	if not active:
		if g.shoot_time>0. or g.windup>0.: return true
		if energy+EPS<spec.restart:
			g.skills.alert(g,"锯齿停转   恢复至 20% 后再按左键")
			locked=true
			return true
		g.player.concealed=false
		g.melee=0.
		g.heavy=false
		g.edge.reset()
		active=true
		next_hit=spec.warm
		g.sfx.saw_on()
	var before=elapsed
	elapsed+=dt
	if winding(): return true
	energy=maxf(0.,energy-(elapsed-maxf(before,spec.warm))/spec.duration)
	if energy<EPS:
		energy=0.
		locked=true
		stop(g,true)
		return true
	if elapsed+EPS>=next_hit:
		strikes+=1
		next_hit+=period
		g._contact()
	return true
