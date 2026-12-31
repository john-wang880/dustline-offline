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
var sidestep=0.
var hops=0
var dodges=0
var focus=0.
var facing=-1
var observed_form=-1
var seen_at=-1.
var ready_at=0.
var crossing=false
var route_age=0.
var last_route=0.
var goal=-1
var routes=0
var routes_started=0
var drift=Vector3.ZERO
var observation={}
var predicted=Vector3.ZERO
var lane=0
var support=false
var wing_step=Vector3.ZERO
var spread_until=0.
var reloads=0
var regroup_until=0.
var rendezvous=Vector3.ZERO
var regrouping=false
var formation=false
var station=Vector3.ZERO
var thrust=0.
var thrust_timing=Vector2.ZERO
var struck=false
var intended
var life=0
var strike_dir=Vector3.ZERO

func reset():
	formation=false
	regrouping=false
	regroup_until=0.
	cancel_thrust()
	lane=0
	support=false
	wing_step=Vector3.ZERO
	spread_until=0.
	reloads=0
	evade=Vector3.ZERO
	flank=Vector3.ZERO
	next_step=0.
	mark=-1
	urgency=0.
	sidestep=0.
	focus=0.
	facing=-1
	observed_form=-1
	seen_at=-1.
	ready_at=0.
	crossing=false
	route_age=0.
	last_route=0.
	goal=-1
	drift=Vector3.ZERO
	observation.clear()
	predicted=Vector3.ZERO

# Applied only to visible prey. Reserve close contacts, share a second
# attacker, then send surplus hunters after exposed runners.
func quarry(f,actor,distance:float):
	if distance<2.6 or f.game.rules.teamwork==0: return distance
	var escort=0
	var chasing=0
	for mate in f.game.fighters:
		if mate==f or mate==actor or mate.respawn>0.: continue
		if mate.infected:
			if not f.game.rules.partner(f,mate): continue
			if mate.foe==actor and mate.aim and mate.position.distance_squared_to(actor.position)<169.: chasing+=1
		elif escort<2 and mate.position.distance_squared_to(actor.position)<26. and not mate.hidden_from(f):
			if f.game.sightline(f.upper(1.42),mate.upper()): escort+=1
	var loading=f.game.reload_time if actor==f.game.player else actor.reload_time
	var cost=distance+escort*.87+minf(4.8,maxi(0,chasing-1)*1.84)
	if actor.hero: cost+=1.45
	if loading>.18: cost-=1.64
	if chasing==1 and escort>0: cost-=.87
	return maxf(2.63,cost)

func rally(f):
	if formation and not f.hero and not f.escape.state:
		regrouping=false
		f.destination=station
		return
	if f.game.duel or f.hero or not f.game.phased or f.foe or f.climbing or f.escape.state:
		regrouping=false
		return
	if regrouping and (f.position.distance_to(rendezvous)<1.85 or f.stuck>.34): regrouping=false
	if f.time_alive>=regroup_until:
		regroup_until=f.time_alive+1.38
		regrouping=false
		var best=15.
		for mate in f.game.fighters:
			if mate==f or mate.infected or mate.respawn>0.: continue
			if absf(f.position.y-mate.position.y)>1.12: continue
			var gap=f.position.distance_to(mate.position)
			if gap>15. or not f.game.clear(f.upper(),mate.upper()): continue
			# Hold a nearby crossfire or an elevated post. Only isolated,
			# idle guards follow a nearby squad, never a hidden attacker.
			if gap<5.:
				regrouping=false
				return
			if mate.id>f.id and not mate.aim: continue
			var cost=gap-(3.6 if mate.aim else 0.)
			if cost>=best: continue
			best=cost
			regrouping=true
			rendezvous=mate.position
	if regrouping: f.destination=rendezvous

# Do not empty a partial magazine at a wall, or leave a friend reloading
# alone. Commit to the actual weapon's full reload time.
func cover(f):
	if f.game.duel or f.hero or not f.game.phased or f.reload_time>0.: return
	if f.stuck>.2: wing_step=Vector3.ZERO
	var spec=f.game.Kit.GUNS[f.gun]
	var threshold=.44 if formation and not f.aim else .28
	if f.ammo>maxi(1,floori(spec.stock*threshold)) or f.ammo>=spec.stock or f.attack>0.: return
	var covering=false
	for ally in f.game.fighters:
		if ally==f or ally.respawn>0. or ally.infected or ally.hero: continue
		if ally.position.distance_squared_to(f.position)>49.: continue
		if absf(ally.position.y-f.position.y)>2.1 or not f.game.sightline(f.upper(),ally.upper()): continue
		var loading=f.game.reload_time if ally==f.game.player else ally.reload_time
		if loading>0.: return
		covering=true
	if f.aim:
		if not covering or f.foe.position.distance_to(f.position)<maxf(13.,spec.reload*6.5): return
	f.salvo=0
	f.reload_time=spec.reload
	f.cooldown=maxf(f.cooldown,spec.reload)
	reloads+=1

func spread(f,face:Vector3):
	if not f.has_footing() or f.time_alive<spread_until: return wing_step
	spread_until=f.time_alive+.31
	wing_step=Vector3.ZERO
	# Open two firing angles when guards arrive at the same post.
	var tangent=face.cross(UP)
	for mate in f.game.fighters:
		if mate==f or mate.infected or mate.respawn>0.: continue
		var gap=f.position-mate.position
		if gap.length_squared()>4.84 or absf(gap.y)>.75: continue
		var sign_x=signf(gap.dot(tangent)) if absf(gap.dot(tangent))>.1 else (1. if f.id>mate.id else -1.)
		var dir=tangent*sign_x
		if _room(f,dir,1.45) and f.game.sightline(f.upper()+dir*1.1,f.foe.upper()):
			wing_step=dir*.79
			break
	return wing_step

func motive(actor,distance:float,defender=null):
	# Prioritise a threat already charging a nearby teammate, then finish
	# a wounded runner. Do not target a hidden or protected actor first.
	if actor.protection>.16: return distance+minf(14.,actor.protection*10.)
	if distance<=3.3: return distance
	var weight=distance
	if actor.foe and not actor.foe.infected and actor.foe.respawn<=0.:
		var gap=actor.position.distance_to(actor.foe.position)
		if gap<6.6:
			weight-=clampf(6.6-gap,0.,3.8)
			if actor.run_time>0. or actor._claw_target!=null: weight-=1.9
			var reloading=actor.game.reload_time if actor.foe==actor.game.player else actor.foe.reload_time
			if reloading>0.: weight-=1.22
			if defender and formation and actor.foe!=defender and actor.foe.position.distance_squared_to(defender.position)<49.:
				# Collapse on the visible threat to a local ally, especially
				# when their gun is down. Keep immediate self defense first.
				if defender.game.sightline(defender.upper(),actor.foe.upper()):
					weight-=3.4 if reloading>0. else 1.65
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
		# Preserve separation from a charging pack at the next step, not
		# only from where its members were when the decision was made.
		for other in agents:
			var d=other.position.distance_squared_to(near)
			if other.infected:
				var intercept=other.position+(other.velocity*FLAT*.34).limit_length(2.2)
				d=minf(d,intercept.distance_squared_to(near))
				gain-=maxf(0.,1.-d/33.)*2.65
				if d<4.: gain-=2.3
			elif d<1.97: gain-=2.54
			elif d<32.: partner=maxf(partner,1.-absf(d-9.)/28.)
		gain+=partner*1.18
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

func cancel_thrust():
	intended=null
	thrust=0.
	struck=false

func try_finish(f,target,dist):
	var g=f.game
	if g.duel or f.reload_time>0. or f.escape.state or not g.aux.knife_finish(f.gun): return false
	if dist>g.aux.reach(f.gun) or target.guard_time>0. or target.protection>0.: return false
	var from=f.upper(1.41)
	var dir=from.direction_to(target.upper(1.47 if focus>=.7 else 1.16))
	if dir.dot(-f.basis.z)<.73: return false
	var damage=g.Impact.blade(f.gun,from,dir,target,true,true).x*g.attack_multiplier()
	if damage<target.hp+target.shield: return false
	intended=target
	strike_dir=dir
	life=target._form
	thrust_timing=g.aux.timing(f.gun)
	thrust=thrust_timing.y
	struck=false
	f.cooldown=thrust
	f.concealed=false
	return true

func advance_thrust(f,dt):
	if thrust<=0.: return
	var g=f.game
	if f.snared>0. or f.escape.state:
		cancel_thrust()
		return
	thrust=maxf(0.,thrust-dt)
	if intended==null or thrust>thrust_timing.y-thrust_timing.x+.000001: return
	# Direction and target life were locked at the start. This is a
	# physical contact. Use the same bayonet reach and width as the player.
	var target=intended
	intended=null
	if not is_instance_valid(target) or target._form!=life or not target.infected: return
	if target.protection>0. or target.respawn>0.: return
	var from=f.upper(1.41)
	var point=target.upper(1.28)
	var delta=point-from
	var width=.57
	if g.Kit.ALT.get(f.gun)=="bayonet":
		width=g.aux.BAYONET_HEAD_WIDTH if g.Impact.head_band(from,strike_dir,target,true) else g.aux.BAYONET_WIDTH
	if delta.length()>=g.aux.reach(f.gun) or delta.dot(strike_dir)<=0. or delta.cross(strike_dir).length()>width: return
	if not g.clear(from,point): return
	var profile=g.Impact.blade(f.gun,from,strike_dir,target,true,true)
	struck=true
	g.strike(f,target,profile.x*g.attack_multiplier(),profile.y>0.,"mounted",Vector3.ZERO,f.gun)
	g.sparks(point,Color("ffae48"))
	if from.distance_squared_to(g.player.position)<100.:
		var cue=g.steps.placement(g,f)
		g.sfx.play("bash" if g.Kit.ALT.get(f.gun)=="butt" else "pierce",.51,cue.y,.89)

# A group with a view down a street used to fire in perfect synchrony
# at any new target, even behind them. Each defender must turn, settle
# and reacquire after a sustained loss of sight. Keep short occlusions.
func sighted(f,target,face:Vector3,dist:float)->bool:
	var forward=-f.basis.z.dot(face)
	if facing!=target.id or observed_form!=target._form or f.time_alive-seen_at>.19:
		facing=target.id
		observed_form=target._form
		focus=0.
		f.salvo=0
		var reaction=.18+.016*float((f.id*7+target.id*3)%9)+minf(.15,dist*.006)
		ready_at=f.time_alive+reaction+(.14 if forward<0. else 0.)
	seen_at=f.time_alive
	return f.time_alive>=ready_at and forward>(.88 if dist<3.2 else .974)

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

func disperse(f):
	_stop(f)
	support=false
	lane=0
	drift=Vector3.ZERO
	last_route=0.
	if f.foe: f.destination=f.foe.position

# Assign a central runner and two wings. Quantise the distance so tiny
# animation changes don't exchange roles. All choices expire on lost LOS.
func _intercept(f,flat:Vector3,length:float):
	var face=flat.normalized()
	var tangent=face.cross(UP)
	var ahead=0
	var bucket=floori(length*1.35)
	for mate in f.game.fighters:
		if mate.foe!=f.foe or not mate.aim or not f.game.rules.partner(f,mate): continue
		if mate.squad.crossing or absf(mate.position.y-f.position.y)>1.48: continue
		var gap=mate.position.distance_to(f.foe.position)
		if gap>11.: continue
		support=true
		var band=floori(gap*1.35)
		if band<bucket or (band==bucket and mate.id<f.id): ahead+=1
	if ahead>0: lane=1 if ahead%2 else -1
	elif not support and f.stagger>0. and length>3.45:
		lane=1 if (floori(f.time_alive*1.45)+f.id)%2 else -1
	var lateral=(f.foe.velocity*FLAT).slide(face)
	if not observation.is_empty(): lateral=lateral.lerp(predicted,.76)
	var lead=(lateral*clampf(length*.119,.14,.65)).limit_length(2.6)
	lead*=f.game.series.ANTICIPATION[f.game.series.mutant_ai]
	var arc=tangent*lane*smoothstep(1.98,5.7,length)*minf(2.18,length*.4)
	for offset in [lead+arc,lead]:
		if offset.length_squared()<.024: continue
		var course=(flat+offset).normalized()
		if course.dot(face)>.79 and _room(f,course,1.25):
			drift=course
			return

func can_rush(f,dist:float,height:float):
	if f.game.duel: return dist>5. and dist<11.
	if not f.alpha and (f.stagger>0. or f.claw_recovery>0. or f.attack>0.): return false
	if absf(height)>1.45 or crossing or f.climbing or f.pursuit.timer>0.: return false
	if f.foe.protection>.36 or f.stuck>.26: return false
	if f.game.series.mutant_ai==0: return dist>5.7 and dist<8.7
	if f.game.series.mutant_ai==2: return dist>2.18 and dist<(15.2 if f.alpha else 13.9)
	var escaping=f.foe.velocity.dot(f.position.direction_to(f.foe.position))>2.
	var start=14.6 if f.alpha and f.stagger>0. else 12.4 if support or escaping else 10.8
	return dist> (2.34 if escaping or support or f.stagger>0. else 3.9) and dist<start

func claw_lead(target,face:Vector3,delay:float):
	var side=(target.velocity*FLAT).slide(face)
	# A runner can reverse during the interval between two plans. Trust
	# current motion on a fresh turn, then blend in the learned velocity.
	if not observation.is_empty() and predicted.dot(side)>0.:
		side=side.lerp(predicted.slide(face),.65)
	return (side*delay).limit_length(.49)

func hunt(f):
	support=false
	lane=0
	drift=Vector3.ZERO
	predicted=Vector3.ZERO
	var actor=f.foe
	var g=f.game
	if g.duel or not g.phased or actor==null or f.climbing or f.pursuit.timer>0.:
		observation.clear()
		_stop(f)
		return
	var delta=actor.position-f.position
	var flat=delta*FLAT
	var length=flat.length()
	if f.aim and length>.25 and length<18. and g.pursuit_model.enabled and g.sightline(f.upper(1.42),actor.upper()):
		predicted=g.pursuit_model.lead(actor,flat.normalized().cross(UP),observation,f.time_alive)
	else:
		observation.clear()
	# Easy bots pursue directly without coordinated side routes. Keep
	# normal navigation, claw reach, attack telegraphs and hit points.
	if g.series.mutant_ai==0:
		_stop(f)
		return
	if f.aim and absf(delta.y)<1.5 and length>1.95 and length<8.1 and f.has_footing():
		_intercept(f,flat,length)
	if g.rules.teamwork<2:
		_stop(f)
		return
	if crossing:
		if (f.aim and length<7.15) or f.time_alive>=route_age or actor.id!=goal or f.stuck>.37 or length<5.35 or flank.distance_squared_to(f.position)<1.44:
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
	last_route=f.time_alive+(1.36 if g.series.mutant_ai==2 else 2.24)+.18*(f.id%4)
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
		# Leave a lane clear for a second attacker. Punish bunching even
		# when several bots spot the same protected corner.
		for mate in g.fighters:
			if mate==f or not mate.infected or mate.respawn>0. or not mate.squad.crossing: continue
			weight-=3.4*(1.-smoothstep(1.,5.,mate.squad.flank.distance_to(pos)))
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
