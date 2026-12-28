extends RefCounted

# A pressured guard may use one of the rooftop gaps to break contact.
# The navmesh provides two lips, never a teleport. We check the approach
# and run, then steer in the air with the ordinary rifle movement limits.
const FLAT=Vector3(1,0,1)
const UP=Vector3.UP
const RUN_IN=.82
const LIP=.386
const LAND=.34
enum {IDLE, LINE_UP, SPRINT, AIRBORNE, BRAKE}
var state=IDLE
var next=0.
var age=0.
var sprint=0.
var entry=Vector3.ZERO
var exit=Vector3.ZERO
var direction=Vector3.ZERO
var duration=0.
var retract=false
var attempts=0
var launched=0
var arrived=0
var aborted=0

func reset(wait:float=0.):
	state=IDLE
	sprint=0.
	next=wait
	age=0.

func close(f,successful:bool=false):
	if not successful: aborted+=1
	reset(5.45 if successful else 1.26)
	f.think=0.
	f.stuck=0.
	f.last_pos=f.position
	f.aim=false
	f.foe=null

func _supported(g,point:Vector3)->bool:
	return not g.clear(point+UP*.16,point-UP*.165)

func _approach(f,run:Vector3)->bool:
	var g=f.game
	var delta=(run-f.position)*FLAT
	var across=delta.normalized().cross(UP)*.21
	if not g.clear(f.position+UP*.67,run+UP*.67): return false
	var steps=maxi(1,ceili(delta.length()/.66))
	for i in range(1,steps+1):
		var sample=f.position+delta*(float(i)/steps)
		if not _supported(g,sample+across) or not _supported(g,sample-across): return false
	return true

func _blocked(f,goal:Vector3)->bool:
	for other in f.game.fighters:
		if other==f or other.respawn>0.: continue
		if other.infected:
			if goal.distance_squared_to(other.position)>10.89: continue
			if f.game.sightline(f.upper(1.4),other.position+UP*1.2): return true
		elif (other.position.distance_squared_to(goal)<1.21
				or (other.escape.state and other.escape.exit.distance_squared_to(goal)<1.96)):
			return true
	return false

func _pressure(f)->bool:
	if not f.aim or f.foe==null or f.foe.respawn>0. or not f.foe.infected: return false
	var diff=f.position-f.foe.position
	var distance=diff.length()
	if distance>7.12 or diff.y>1.94: return false
	if not f.game.sightline(f.upper(1.42),f.foe.position+UP*1.2): return false
	if f.hp<=f.max_hp*.72 or f.cooldown>.64 or (not f.hero and distance<4.86): return true
	for enemy in f.game.fighters:
		if not enemy.infected or enemy.respawn>0. or enemy==f.foe: continue
		if f.position.distance_squared_to(enemy.position)>43.56: continue
		if f.game.sightline(f.upper(1.42),enemy.position+UP*1.2): return true
	return false

func _find(f)->bool:
	var best=0.
	var selected=false
	var here=f.position
	var threat=f.foe.position
	var distance=here.distance_to(threat)
	var eye=here+UP*1.42
	for path in f.game.map.connections.values():
		if path.kind!="gap": continue
		var forward=absf(path.a.y-here.y)<.07
		var start=path.a if forward else path.b
		var end=path.b if forward else path.a
		if absf(start.y-here.y)>.07 or here.distance_squared_to(start)>31.36: continue
		var diff=end-start
		var jump=f.jump_speed()
		var high=diff.y>jump*jump/(2.*f.GRAVITY)-.02
		var height=diff.y-(f.TUCK_HEIGHT if high else 0.)
		var air=jump*jump-2.*height*f.GRAVITY
		if air<=0.: continue
		var seconds=(jump+sqrt(air))/f.GRAVITY
		var heading=(diff*FLAT).normalized()
		var travel=diff.dot(heading)
		# Allow a small margin inside the far lip. The same midair
		# crouch as the player retracts the soles over a high lip.
		if travel-LIP>f.stride(f.RIFLE_PACE,1.,0.,false,false)*seconds+.13: continue
		var run=start-heading*RUN_IN
		var goal=end+heading*LAND
		var prep=here.distance_to(run)
		var separation=goal.distance_to(threat)-distance
		var score=separation-prep*.57+diff.y*.54
		if score<=best or separation<1.4: continue
		# Refuse to approach directly through the attacker.
		var approach=Geometry3D.get_closest_point_to_segment(threat,here,start)
		if approach.distance_to(threat)<minf(distance-.11,1.97): continue
		if not f.game.clear(eye,goal+UP*1.15): continue
		if not _approach(f,run) or _blocked(f,goal): continue
		if not _supported(f.game,goal) or not _supported(f.game,start+heading*LIP): continue
		entry=start
		exit=end
		direction=heading
		duration=seconds
		retract=high
		best=score
		selected=true
	if selected:
		state=LINE_UP
		attempts+=1
		f.pursuit.clear()
		f.path.clear()
		f.approach={}
		f.aim=false
	return selected

func _move(f,dt:float,vector:Vector3,pace:float,jump:bool=false):
	var heading=vector if vector.length_squared()>.001 else direction
	f.rotation.y=rotate_toward(f.rotation.y,atan2(-heading.x,-heading.z),dt*11.5)
	var tuck=state==AIRBORNE and retract and age>=.083
	f.simulate(dt,vector,pace,jump,tuck,true)

func drive(f,dt:float)->bool:
	if not state:
		next-=dt
		if next>0.: return false
		next=.13
		if not f.has_footing() or f.position.y<2.35 or f.climbing or f.protection>.2: return false
		if f.attack>0. or f.stunned>0. or f.hurt>.35 or f.chill>0. or f.push.length_squared()>1.: return false
		if f.hero and f.tactics.action!=f.tactics.IDLE: return false
		if not _pressure(f) or not _find(f): return false
	age+=dt
	var grounded=f.has_footing()
	var goal=exit+direction*LAND
	if state in [LINE_UP,SPRINT]:
		if not grounded or f.climbing or f.chill>0. or f.push.length_squared()>1. or age>1.74:
			close(f)
			return false
	if state==LINE_UP:
		var pending=(entry-direction*RUN_IN-f.position)*FLAT
		var distance=pending.length()
		if distance>.091 or (f.velocity*FLAT).length()>1.1:
			_move(f,dt,pending.normalized(),minf(5.22,distance*12.))
			return true
		state=SPRINT
	if state==SPRINT:
		var depth=(f.position-entry).dot(direction)
		var leap=depth>=LIP-.015
		if leap:
			if _blocked(f,goal) or absf((f.position-entry).cross(direction).y)>.28:
				close(f)
				_move(f,dt,Vector3.ZERO,0.)
				return true
			state=AIRBORNE
			age=0.
		sprint=move_toward(sprint,1.,5.*dt)
		_move(f,dt,direction,f.stride(f.RIFLE_PACE,sprint,0.,false,false),leap)
		if leap:
			if f.launched: launched+=1
			else: close(f)
		return true
	if state==AIRBORNE and not grounded and age<duration+.23:
		var remaining=(goal-f.position)*FLAT
		var pace=remaining.length()/maxf(.05,duration-age)
		var limit=f.stride(f.RIFLE_PACE,sprint,0.,false,false)
		_move(f,dt,remaining.normalized(),minf(pace,limit))
		return true
	if state==AIRBORNE:
		if not grounded or f.position.distance_squared_to(goal)>1.82 or absf(f.position.y-exit.y)>.12:
			close(f)
			return false
		arrived+=1
		f.guard=goal
		state=BRAKE
		age=0.
	# Finish the landing before aiming a shot. Never wait underneath a
	# low obstruction or fight a sustained knock-back indefinitely.
	if age<.23 and grounded and ((f.velocity*FLAT).length_squared()>1. or f.tuck_ratio>.001):
		_move(f,dt,Vector3.ZERO,0.)
		return true
	close(f,true)
	return false
