extends RefCounted

# Link endpoints are on the walkable mesh. Human guards use only the
# stair and ladder routes. Mutants can also select a gap crossing.
# An agent must still move to the lip, jump and land using the normal physics.
const FLOOR=Vector3(1,0,1)
var params=NavigationPathQueryParameters3D.new()
var result=NavigationPathQueryResult3D.new()
var index=-1
var kind=""
var entry=Vector3.ZERO
var exit=Vector3.ZERO
var forward=Vector3.ZERO
var timer=0.
var underway=false
var airborne=false

func clear():
	index=-1
	timer=0.
	underway=false
	airborne=false

func plan(f):
	if timer>0.: return
	var target=f.game.map.assault_goal(f.position,f.destination) if f.infected else f.destination
	# On either side of a large obstacle two routes can have nearly the
	# same cost. Preserve a valid approach instead of reversing at every
	# replan. A shove, stalled progress or a new target invalidates it.
	if f.infected and f.game.frontier and f.has_footing() and f.stuck<=0. and f.path_index>0 and f.path_index<f.path.size()-1:
		if target.distance_squared_to(params.target_position)<.25 and target.distance_squared_to(f.position)>24.:
			var near=Geometry3D.get_closest_point_to_segment(f.position,f.path[f.path_index-1],f.path[f.path_index])
			if near.distance_squared_to(f.position)<.76: return
	clear()
	params.map=f.get_world_3d().navigation_map
	params.navigation_layers=3 if f.infected else 5
	params.start_position=f.position
	params.target_position=target
	NavigationServer3D.query_path(params,result)
	f.path=result.path
	extend_edge(f,target)
	f.path_index=1 if f.path.size()>1 else 0
	var types=result.path_types
	for i in types.size()-1:
		if types[i]!=NavigationPathQueryResult3D.PATH_SEGMENT_TYPE_LINK: continue
		var route=f.game.map.connections.get(result.path_owner_ids[i])
		if not route: continue
		index=i
		kind=route.kind
		if f.path[i].distance_squared_to(route.a)<f.path[i].distance_squared_to(route.b):
			entry=route.a
			exit=route.b
		else:
			entry=route.b
			exit=route.a
		forward=((exit-entry)*FLOOR).normalized()
		if kind=="ladder" and exit.y<entry.y: kind="drop"
		break

func extend_edge(f,target:Vector3):
	# A jump, recoil or a fall can leave an attacker on an isolated crate.
	# Continue past the end of an incomplete path until the bot steps off.
	# It will replan from the connected floor. Never move an actor by hand.
	if not f.path.is_empty() and f.position.y>.92 and f.has_footing():
		var shortfall=(target-f.path[-1])*FLOOR
		if shortfall.length()>2.5 and f.path[-1].distance_squared_to(f.position)<2.25:
			var edge=f.path[-1]+shortfall.normalized()*1.37
			if f.game.clear(f.position+Vector3.UP*.47,edge+Vector3.UP*.47):
				f.path.append(edge)

func follow(f,dt:float,speed:float):
	if index<0: return false
	var off=(entry-f.position)*FLOOR
	var dist=off.length()
	if timer<=0.:
		if f.path_index<index and dist>1.13: return false
		if absf(f.position.y-entry.y)>.38 or dist>1.2: return false
		timer=2.9
	timer-=dt
	var remain=(exit-f.position)*FLOOR
	# Sprinting down from a ladder can carry the body well past the
	# bottom waypoint. Replan from the real landing, even on a crate.
	var grounded=f.has_footing()
	var dropped=kind=="drop" and underway and grounded and f.position.y<entry.y-.42
	var arrived=underway and grounded and absf(f.position.y-exit.y)<.2 and remain.length()<1.44
	if dropped: f.path_index=f.path.size()
	if dropped or arrived or timer<=0. or (airborne and grounded):
		clear()
		f.think=0.
		return false
	var step=off.normalized()
	var jump=false
	if kind=="ladder":
		underway=true
		# Square up just outside the ladder before turning in. Steering
		# diagonally at the rungs too soon catches the near support post.
		var across=off-forward*off.dot(forward)
		if f.climbing: step=forward
		elif across.length()>.36: step=(off-forward*.18).normalized()
		else: step=(off+forward*.99).normalized()
	elif kind=="drop":
		# Approach the middle of the ladder opening. Moving only along
		# the normal can wedge a shoulder against neighbouring supports.
		var across=off-forward*off.dot(forward)
		if not underway and across.length()>.19 and f.has_footing():
			step=across.normalized()
			speed=minf(speed,across.length()*14.)
		else:
			underway=true
			step=(forward+across*1.7).normalized()
	else:
		# Centre on the takeoff lane first. The launch point is a little
		# farther ahead than the inset navigation edge.
		var lateral=off-forward*off.dot(forward)
		if not underway and (dist<.31 or (lateral.length()<.33 and off.dot(forward)<.58)):
			underway=true
		if underway:
			step=remain.normalized()
			if not airborne and off.dot(forward)<-.37 and f.has_footing():
				jump=true
				airborne=true
			if airborne and remain.length()<.61: speed=minf(speed,remain.length()*4.)
			else: speed=minf(speed,5.06)
	if not step.is_zero_approx():
		f.rotation.y=lerp_angle(f.rotation.y,atan2(-step.x,-step.z),minf(1.,dt*14.))
	f.simulate(dt,step,speed,jump)
	return true
