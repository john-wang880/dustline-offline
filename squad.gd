extends RefCounted
# Per-actor decisions, independent of the physics controller and animation.
# Short steps are tested against the walkable floor and waist-height cover.
# Long crossings stay with the ladder and vault planners.
const UP=Vector3.UP
const FLAT=Vector3(1,0,1)
const FAN=[0.,.55,-.55,1.03,-1.03,1.52,-1.52,1.94,-1.94]
var evade=Vector3.ZERO
var flank=Vector3.ZERO
var next_step=0.
var mark=-1
var urgency=0.
var damage_scale=1.
var tag_time=-20.
var contribution=0
var pressure=0
var sidestep=0.
var hops=0
var dodges=0
var focus=0.
var facing=-1
var crossing=false
var route_age=0.
var last_route=0.
var goal=-1
var routes=0
var routes_started=0
var drift=Vector3.ZERO
var cures=0
var serum=0.
var injection=0.
var consider=0.

func reset():
	tag_time=-20.
	contribution=0
	evade=Vector3.ZERO
	flank=Vector3.ZERO
	next_step=0.
	mark=-1
	urgency=0.
	sidestep=0.
	focus=0.
	facing=-1
	crossing=false
	route_age=0.
	last_route=0.
	goal=-1
	drift=Vector3.ZERO
	serum=0.
	injection=0.
	consider=0.

func motive(actor,distance:float):
	# Prioritise a threat already charging a nearby teammate, then finish
	# a wounded runner. Do not target a hidden or protected actor first.
	if distance<=3.3: return distance
	var weight=distance
	if actor.protection>.16: weight+=5.
	if actor.foe and not actor.foe.infected and actor.foe.respawn<=0.:
		var gap=actor.position.distance_to(actor.foe.position)
		if gap<6.6: weight-=clampf(6.6-gap,0.,3.8)
	if actor.id==facing: weight-=1.35
	if actor.hp<actor.max_hp*.29: weight-=2.2
	if actor.guard_time>.3: weight+=.72
	return maxf(3.31,weight)

func _room(f,dir:Vector3,range_m:float):
	var from=f.position+UP*.76
	var end=from+dir*range_m
	var side=dir.cross(UP)*.26
	if not f.game.clear(from-side,end-side) or not f.game.clear(from+side,end+side): return false
	var floor_hit=f.game.ray(end,end-UP*1.34)
	if not floor_hit or floor_hit.normal.y<.73: return false
	var rise=floor_hit.position.y-f.position.y
	return rise<.29 and rise>-.56

func _choose(f,toward:Vector3,dist:float):
	var back=-toward
	var score=-INF
	var choice=Vector3.ZERO
	var prefer=1. if (f.id+f.game.series.number+floori(f.time_alive*.62))%2 else -1.
	var old=evade
	var agents=[]
	for ally in f.game.fighters:
		if ally==f or ally.respawn>0.: continue
		if ally.position.distance_squared_to(f.position)>96.: continue
		if absf(ally.position.y-f.position.y)>1.96: continue
		if ally.infected and ally!=f.foe and not f.game.clear(f.upper(),ally.upper()): continue
		agents.append(ally)
	for turn in FAN:
		var dir=back.rotated(UP,turn*prefer)
		if not _room(f,dir,1.21): continue
		var long_step=_room(f,dir,2.47)
		var near=f.position+dir*(2.27 if long_step else 1.)
		var gain=dir.dot(back)*1.29+.33*old.dot(dir)+(.64 if long_step else 0.)
		if dist<3.8 and absf(turn)>=.55: gain+=.52
		if turn>0.: gain+=.19
		if f.foe._claw_target==f: gain+=absf(dir.cross(f.foe._claw_face).y)*1.17
		var partner=0.
		for other in agents:
			var d=other.position.distance_squared_to(near)
			if other.infected:
				gain-=maxf(0.,1.-d/33.)*2.23
				if d<4.: gain-=2.3
			elif d<1.97: gain-=2.54
			elif d<32.: partner=maxf(partner,1.-absf(d-9.)/28.)
		gain+=partner*.69
		if gain>score:
			score=gain
			choice=dir
	evade=choice
	mark=f.foe.id
	next_step=f.time_alive+.203+.019*(f.id%4)

func dodge(f,face:Vector3,dist:float):
	if f.foe.id!=mark or f.time_alive>next_step or (dist<2.37 and f.foe._claw_target==f and sidestep<=f.time_alive):
		if not f.has_footing(): return evade
		_choose(f,face,dist)
		if f.foe._claw_target==f:
			sidestep=f.time_alive+.69
			dodges+=1
	urgency=f.time_alive+.24
	return evade

func jump_clear(f,dist:float):
	if not f.has_footing() or evade.is_zero_approx() or f.time_alive<sidestep+.79: return false
	if dist>2.68 or dist<1.3 or f.foe.cooldown>.27: return false
	if not _room(f,evade,3.15): return false
	if not f.game.clear(f.upper(1.63),f.upper(1.63)+UP*1.8+evade*1.6): return false
	sidestep=f.time_alive+1.7
	hops+=1
	return true

func track(target):
	if target.id!=facing:
		facing=target.id
		focus=0.
	else: focus=minf(1.,focus+.155)

func _distance(points):
	if points.is_empty(): return INF
	var length=0.
	for i in range(1,points.size()): length+=points[i-1].distance_to(points[i])
	return length

func _stop(f):
	if crossing: last_route=f.time_alive+1.22
	crossing=false
	goal=-1

func hunt(f):
	drift=Vector3.ZERO
	var actor=f.foe
	var g=f.game
	if g.duel or not g.phased or actor==null or f.climbing or f.pursuit.timer>0.:
		_stop(f)
		return
	var delta=actor.position-f.position
	var flat=delta*FLAT
	var length=flat.length()
	if f.aim and absf(delta.y)<1.5 and length<8. and f.has_footing():
		# Intercept a moving survivor rather than chasing a stale position.
		# A wall or a gap invalidates the lead before the turn starts.
		var side=(actor.velocity*FLAT).slide(flat.normalized())
		var advance_by=(side*clampf(length*.087,.08,.53)).limit_length(2.18)
		var angle=(flat+advance_by).normalized()
		drift=angle if side.length()>1.3 and _room(f,angle,1.2) else Vector3.ZERO
	if crossing:
		if f.time_alive>=route_age or actor.id!=goal or f.stuck>.37 or length<5.35 or flank.distance_squared_to(f.position)<1.44:
			_stop(f)
			if actor.id==mark: routes+=1
		else:
			f.destination=flank
			return
	if length<8.1 or length>35. or absf(delta.y)>1.4 or f.time_alive<last_route or not f.has_footing(): return
	if g.fighters.size()<4 or f.stuck>.22: return
	var partners=0
	var side=f.id%2
	# One chaser keeps pressure. The others can take different sides. An
	# isolated mutant seeks cover only when a rifle actually has it pinned.
	for mate in g.fighters:
		if mate==f or not mate.infected or mate.respawn>0. or mate.foe!=actor: continue
		if mate.id<f.id: partners+=1
		if mate.squad.crossing: side=int((mate.squad.flank-f.position).dot(flat.cross(UP))<0.)
	var under_fire=f.stagger>0. and f.aim and (actor==g.player or actor.foe==f)
	if not partners and not under_fire: return
	last_route=f.time_alive+2.24+.18*(f.id%4)
	var nav=f.get_world_3d().navigation_map
	var layers=3 if g.high_routes else 1
	var target=f.destination
	var direct=NavigationServer3D.map_get_path(nav,f.position,target,true,layers)
	var cost=_distance(direct)
	if not is_finite(cost) or cost<7.4: return
	var lateral=flat.cross(UP).normalized()*(1. if side else -1.)
	var best=-INF
	var choice
	for sign_side in [1.,-1.]:
		var pad=f.position+flat*(.46+.085*(f.id%3))+lateral*sign_side*clampf(length*.32,3.,6.85)
		var pos=NavigationServer3D.map_get_closest_point(nav,pad)
		if pos.distance_to(pad)>2.38 or absf(pos.y-f.position.y)>1.16: continue
		var via=NavigationServer3D.map_get_path(nav,f.position,pos,true,layers)
		var after=NavigationServer3D.map_get_path(nav,pos,target,true,layers)
		var total=_distance(via)+_distance(after)
		if total>cost*1.36+1.4 or via[-1].distance_squared_to(pos)>1. or after[-1].distance_squared_to(target)>3.: continue
		if absf((pos-f.position).dot(lateral))<2.28: continue
		# A covered approach is preferable. Do not spend a full detour
		# crossing to a second midpoint on the same straight corridor.
		var gap=INF
		for k in range(1,direct.size()):
			gap=minf(gap,pos.distance_to(Geometry3D.get_closest_point_to_segment(pos,direct[k-1],direct[k])))
		if gap<1.62: continue
		var cover=not g.clear(actor.upper(1.33),pos+UP*1.09)
		var weight=(2.43 if cover else .13)+.56*sign_side-.085*(total-cost)
		if weight>best:
			choice=pos
			best=weight
	if choice!=null:
		flank=choice
		crossing=true
		routes_started+=1
		mark=actor.id
		goal=actor.id
		route_age=f.time_alive+clampf(f.position.distance_to(flank)/3.21,1.36,4.24)
		f.destination=flank

func angle_in(face:Vector3,distance:float):
	if not drift.is_zero_approx() and distance>1.96 and face.dot(drift)>.79: return drift
	return face

func infection(f):
	if not f.game.ultimate or f.game.finale or f.game.duel or f.respawn>0.: return
	serum=f.game.SERUM_TIME
	consider=3.+.31*(f.id%6)

func treatment(f,dt:float):
	var g=f.game
	if not g.ultimate or g.finale or not f.infected:
		serum=0.
		injection=0.
		return false
	if injection>0.:
		injection=g.after_tick(injection,dt)
		if injection<=0.:
			f.position=g.spawn_for(f,true)
			f.velocity=Vector3.ZERO
			f.change(false)
			cures+=1
			var cue=g.steps.placement(g,f)
			if cue.x>.045: g.sfx.play("heal",.52*cue.x,cue.y,cue.z)
		else:
			f.simulate(dt,Vector3.ZERO,0.,false)
		return true
	if serum<=0.: return false
	serum=maxf(0.,serum-dt)
	consider-=dt
	if consider>0. or serum<=0. or not f.has_footing() or f.stunned>0.: return false
	consider=.67
	# Defectors use the same finite serum and two-second channel as the
	# player. Do not abandon the last opposing team or a jump in flight.
	if f._claw_target or f.pounce.state or f.pursuit.timer>0. or f.climbing: return false
	if g.mutants<=g.humans or g.humans<=0 or f.alpha: return false
	if (f.id+g.series.number)%3!=0 and f.hp>f.max_hp*.29: return false
	serum=0.
	f.run_time=0.
	injection=g.INJECTION_TIME
	return true
