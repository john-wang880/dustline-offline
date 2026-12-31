extends RefCounted

# Rooftop run-ups are available to either side in the final phase. The AI
# commits to a fixed heading and stops steering when it releases forward.
# No position changes, custom gravity, bonus damage or midair homing.
const UP=Vector3.UP
const FLAT=Vector3(1,0,1)
const CLAW_PACE=6.4
const ARCADE=Vector3(-.53,3.65,-9.8)
# The new rooftop lines include a short rising hop to the stone bridge.
# Telegraph a full stance so the defender can read the direction even there.
const PREP=.48
const ROOFTOP_PREP=.80
var windup=PREP
const RUN_TICKS=13
const GATHER=1
const SET=2
const RUN=3
const FLIGHT=4

var state=0
var lane=-1
var origin=Vector3.ZERO
var endpoint=Vector3.ZERO
var heading=Vector3.ZERO
var elapsed=0.
var age=0.
var warned=false
var cooldown=0.
var released=0.
var duration=0.
var sprint=0.
var launches=0
var arrivals=0

func clear(delay:float=0.):
	state=0
	lane=-1
	cooldown=delay
	elapsed=0.
	age=0.
	sprint=0.
	warned=false

func _step(phase:int):
	state=phase
	elapsed=0.

func _valid(f)->bool:
	var game=f.game
	# Smoke or a wall hides the target. A closer defender can also drive
	# the attacker off the takeoff line before it commits.
	var seen=false
	var eyes=f.position+UP*1.4
	for other in game.fighters:
		if other.infected or other.respawn>0.: continue
		var near=other.position.distance_squared_to(f.position)<12.25
		if not near and other.position.distance_squared_to(endpoint)>6.35: continue
		if not game.sightline(eyes,other.upper(1.19)): continue
		if near: return false
		seen=true
	return seen

func _line(f)->bool:
	var field=f.game.frontier
	windup=ROOFTOP_PREP if field else PREP
	if field:
		# Two headings may start on the same roof. Choose the closest
		# marker with a real sightline, independent of the data order.
		var dist=2.64
		lane=-1
		for i in field.LEAPS.size():
			var approach=field.LEAPS[i]
			var range2=f.position.distance_squared_to(approach.start)
			if absf(f.position.y-approach.start.y)>.11 or range2>dist: continue
			var previous=endpoint
			endpoint=field.TEAMS[i][0]
			if not _valid(f):
				endpoint=previous
				continue
			origin=approach.start
			heading=((endpoint-origin)*FLAT).normalized()
			lane=i
			released=approach.release/60.
			dist=range2
		return lane>=0
	if absf(f.position.y-3.65)>.12: return false
	var city=f.game.Astral
	if f.position.distance_squared_to(ARCADE)<4.84:
		lane=0
		endpoint=city.PALACE_POST
		heading=((endpoint-ARCADE)*FLAT).normalized()
		origin=ARCADE-heading*1.24
		released=20./60.
	elif f.position.distance_squared_to(city.Sundial.HALL)<3.19:
		lane=1
		endpoint=city.Sundial.POST
		origin=city.Sundial.HALL
		heading=((endpoint-origin)*FLAT).normalized()
		released=18./60.
	else: return false
	return true

func _choose(f)->bool:
	if not f.has_footing() or f.climbing or f.pursuit.timer>0.: return false
	if f.attack>0. or f.special>0. or f in f.game.missiles.casting: return false
	if not _line(f): return false
	if not _valid(f) or not f.game.clear(f.position+UP*.69,origin+UP*.69):
		clear(.42)
		return false
	f.pursuit.clear()
	f.foe=null
	f.aim=false
	f.approach={}
	f.think=0.
	_step(GATHER)
	return true

func warning(f,viewer)->float:
	if state<SET or f.respawn>0. or not f.ascended or not f.alpha: return -1.
	if viewer.infected or viewer.position.distance_squared_to(endpoint)>19.36: return -1.
	var wind=minf(elapsed,windup) if state==SET else windup+elapsed
	if state==FLIGHT: wind+=RUN_TICKS/60.
	return clampf(wind/(windup+RUN_TICKS/60.+duration),0.,1.)

func _call(f,sound:String,volume:float):
	var g=f.game
	var at=g.steps.placement(g,f)
	if at.x>0. and not g.player.infected and g.player.respawn<=0.:
		g.sfx.play(sound,volume*sqrt(at.x),at.y,at.z)

# The counter coach and the actual movement must use the same release decision.
func running(f,at:Vector3,velocity:Vector3,elapsed_time:float,dt:float)->bool:
	var forward=elapsed_time<released-.00001
	if elapsed_time>0. and f.game.frontier:
		# Re-evaluate the usual release point under fire. Use exactly the
		# player's air brake and acceleration, with no position correction.
		var range_left=(endpoint-at).dot(heading)
		var time_left=maxf(0.,duration-elapsed_time)
		var planar=maxf(0.,velocity.dot(heading))
		var coast=minf(time_left,planar/f.AIR_BRAKE)
		var braking=coast*(planar-.5*f.AIR_BRAKE*(coast+dt))
		if range_left>braking+.38 and range_left>.5:
			forward=true
		elif range_left<braking-.14:
			forward=false
	return forward

func drive(f,dt:float)->bool:
	if cooldown>0.:
		cooldown-=dt
		return false
	# A new body starts 4.5 cm above its support. Let it land before
	# a route to another roof can reserve a conflicting gap jump.
	if not state and f.game.frontier and f.time_alive<.19 and not f.has_footing() and f.velocity.y<=0.:
		for launch in f.game.frontier.LEAPS:
			if f.position.distance_squared_to(launch.start)<.01:
				f.simulate(dt,Vector3.ZERO,0.,false,false,true)
				return true
	if not state and not _choose(f): return false
	age+=dt
	elapsed+=dt
	var grounded=f.has_footing()
	if f.chill>0. or f.stunned>0. or age>4.6:
		clear(1.2)
		return false
	if state<=SET:
		if not grounded or f.special>0. or f.push.length_squared()>4.84 or not _valid(f):
			clear(1.)
			return false
		var move=(origin-f.position)*FLAT
		# Re-centre after a moving target or another actor disrupts the run-up.
		if state==SET and move.length()>.081: _step(GATHER)
		if state==GATHER:
			if elapsed>1.1:
				clear(1.2)
				return false
			if move.length()<.081 and (f.velocity*FLAT).length()<.12:
				_step(SET)
				if f.ascended and not warned:
					warned=true
					var rise=f.jump_speed()
					var g=f.GRAVITY
					duration=(rise+sqrt(maxf(0.,rise*rise-2.*g*(endpoint.y-origin.y))))/g
					_call(f,"roar",.95)
			else:
				f.rotation.y=lerp_angle(f.rotation.y,atan2(-heading.x,-heading.z),minf(1.,dt*16.))
				f.simulate(dt,move.normalized(),minf(5.5,move.length()*12.),false,false,true)
				return true
		if not f.ascended or elapsed<windup-.000001 or f.protection>.64:
			f.simulate(dt,Vector3.ZERO,0.,false,false,true)
			return true
		f.rush()
		_call(f,"dash",1.19)
		_step(RUN)
	if state==FLIGHT and grounded:
		if f.position.distance_squared_to(endpoint)<5.29: arrivals+=1
		clear(1.)
		f.think=0.
		return false
	var launch=state==RUN and elapsed>=RUN_TICKS/60.-.00001
	if launch:
		_step(FLIGHT)
		launches+=1
	var forward=state==RUN or running(f,f.position,f.velocity,elapsed,dt)
	sprint=move_toward(sprint,1. if forward else 0.,5.*dt)
	# A committed roof leap has its own approach speed, even if the
	# ward is unavailable. This speed ends on landing.
	var speed=f.stride(CLAW_PACE,sprint,0.,f.ascended,true)
	f.rotation.y=atan2(-heading.x,-heading.z)
	f.simulate(dt,heading if forward else Vector3.ZERO,speed,launch,false,true)
	if launch and not f.launched: clear(1.1)
	return true
