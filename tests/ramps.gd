extends "res://tests/trials.gd"

# A ray can see the sloping surface even on a hollow mesh. Probe the
# interior separately, including points near both visible side walls.
func _solid(at:Vector3,part)->bool:
	var q=PhysicsPointQueryParameters3D.new()
	q.position=at
	q.collision_mask=1
	for hit in g.get_world_3d().direct_space_state.intersect_point(q,16):
		if hit.collider==g.map.body:
			var owner=g.map.body.shape_find_owner(hit.shape)
			if g.map.body.shape_owner_get_owner(owner)==part: return true
	return false

func _surface(ramp,spec:Vector3):
	for across in [-.46,0.,.46]:
		for fraction in [.2,.48,.76]:
			var foot=ramp.global_transform*Vector3(across*spec.x,spec.y*fraction,(.5-fraction)*spec.z)
			var ray=g.ray(foot+UP*.06,foot-UP*.07)
			check(not ray.is_empty() and absf(ray.position.y-foot.y)<.008 and ray.normal.y>.765,"continuous walking plane at %s"%foot)
			check(_solid(foot-UP*spec.y*fraction*.54,ramp),"stairs solid at %s"%foot)
			check(not _solid(foot+UP*.08,ramp),"air over slope at %s"%foot)

	# Test the navigation data itself as well as physical collision.
	var nav=g.get_world_3d().navigation_map
	for fraction in [.43,.68,.84]:
		if fraction*spec.y<2.: continue
		var query=ramp.global_transform*Vector3(0.,.1,(.5-fraction)*spec.z)
		var inside=ramp.to_local(NavigationServer3D.map_get_closest_point(nav,query))
		var clearance=(.5-inside.z/spec.z)*spec.y-inside.y
		check(absf(inside.x)>=spec.x*.5 or absf(inside.z)>=spec.z*.5 or clearance<.3,"no route underneath %s at %s"%[ramp.position,query])

func _walk(ramp,spec:Vector3,uphill:bool,pace:float,side:float):
	var p=g.player
	var along=-ramp.basis.z if uphill else ramp.basis.z
	var start=.1 if uphill else .9
	p.reset_motion()
	p.position=ramp.global_transform*Vector3(side*spec.x,spec.y*start+.27,(.5-start)*spec.z)
	p.velocity=Vector3.ZERO
	for i in 20: p.simulate(DT,Vector3.ZERO,0.,false)
	var highest_gap=0.
	var airborne=0
	var reach=false
	for i in ceili(spec.length()*60./(pace*.88))+10:
		p.simulate(DT,along,pace,false)
		var relative:Vector3=ramp.to_local(p.position)
		var fraction=.5-relative.z/spec.z
		var surface=fraction*spec.y
		highest_gap=maxf(highest_gap,absf(surface-relative.y))
		if not p.has_footing(): airborne+=1
		if (fraction>=.86 if uphill else fraction<=.14):
			reach=true
			break
	check(reach and highest_gap<.32 and airborne==0,"walk %s %s v%.2f lateral %.2f gap %.3f air %d"%["up" if uphill else "down",ramp.position,pace,side,highest_gap,airborne])

func _bell(ramp):
	var p=g.player
	var pocket=Vector3(15.14,.98,-.6)
	check(_solid(pocket,ramp),"bell stair pocket filled")
	check(not g.clear(Vector3(14.,1.,-.6),Vector3(16.,1.,-.6)),"a bullet cannot enter the side of the stairs")
	for side in [-1.,1.]:
		p.reset_motion()
		p.position=Vector3(16.43+2.71*side,.021,-.6)
		p.velocity=Vector3.ZERO
		var smallest=INF
		for i in 60:
			if i==8: p.push=Vector3.LEFT*side*13.
			p.simulate(DT,Vector3.LEFT*side,4.55,false)
			smallest=minf(smallest,(p.position.x-16.43)*side)
		check(smallest>2.12 and p.position.y<.15,"hold against bell steps from %s at %s"%[side,p.position])
	var nav=g.get_world_3d().navigation_map
	var nearest=NavigationServer3D.map_get_closest_point(nav,Vector3(pocket.x,0.,pocket.z))
	check(absf(nearest.x-16.43)>1.84 or nearest.y>1.8,"no path through the stairs at %s"%nearest)

func run():
	g.set_process(false)
	g.set_physics_process(false)
	for level in 6:
		g.select_arena(["city","depot","fort","pass","quarry","harbor"][level])
		await _sync_navigation()
		g.initial_team=0
		g.start()
		var all=g.fighters
		g.fighters=[g.player]
		var count=0
		for ramp in g.map.body.get_children():
			if not ramp.has_meta("ramp"): continue
			count+=1
			var spec=ramp.get_meta("ramp")
			_surface(ramp,spec)
			for pace in [4.55,5.26,7.18]:
				for side in [-.21,0.,.21]:
					_walk(ramp,spec,false,pace,side)
					_walk(ramp,spec,true,pace,side)
			if level==0 and absf(ramp.position.x-16.43)<.01: _bell(ramp)
		check(count==[5,7,8,4,3,8][level],"tested every staircase in map %d"%level)
		g.fighters=all
		g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
