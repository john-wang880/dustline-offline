extends "res://tests/trials.gd"

# Tap C while the coach is moving, on landing and during its final hold.
# A second C must restore the selected practice slot and jump, never a
# half-finished time, a loaned blade, or the movement from the recording.
func roundtrip(index:int,segment:int,stop:int,reading:bool):
	var route=g.courses()[index]
	var tag="%s %d/%d"%[route.title,segment,stop]
	g.start(true,index)
	var slot=posmod(index+segment+stop,3)
	g.select_weapon(slot)
	var lap=g.trial
	var key=lap.key
	var best=[]
	for i in route.heights.size(): best.append((i+1)*10.)
	g.options.set_value("time_trials",key,best.duplicate())
	if segment>=0:
		lap.retry_index=segment
		tap(KEY_K)
	var at=g.player.position
	var heading=g.yaw
	tap(KEY_J)
	await physics_frame
	if stop==0:
		step(53)
	else:
		var goal=segment+1 if segment>=0 else route.heights.size()
		for frame in 1560:
			if g.progress==goal or not g.coach.running or lap.failed: break
			step()
		check(g.progress==goal and not lap.failed,tag+" at landing")
		if stop==2: step(81)
	check(g.coach.running and g.weapon==2 and g.coach.prior_weapon==slot,tag+" ready to interrupt")
	if reading: hold(KEY_M,true)
	tap(KEY_C)
	check(g.duel and g.outpost.active and not g.practice and not g.coach.running and g.drill==index and g.weapon==2,tag+" enter defence")
	check(g.map_open==reading and g.fighters.size()==2 and g.player.position==g.outpost.perch() and g.fighters[1].position==g.outpost.entry(),tag+" positioned")
	if reading:
		step(91)
		check(g.clock==0. and g.fighters[1].position==g.outpost.entry(),tag+" no surprise attack on chart")
		tap(KEY_V)
		tap(KEY_Z)
		tap(KEY_T)
		step(43)
		check(g._viewing_route() and g.clock==0. and g.outpost.alternate and g.rush_drill,tag+" briefing stays open")
		hold(KEY_M,false)
	if g.circuit.active: hold(KEY_W,true)
	step(31)
	hold(KEY_W,false)
	check(g.clock>0. and g.fighters[1].position!=g.outpost.entry(),tag+" release starts duel")
	tap(KEY_Y)
	if reading: hold(KEY_M,true)
	tap(KEY_C)
	check(g.practice and not g.duel and g.map_open==reading and g.drill==index and not g.coach.running and g.weapon==slot and g.blade==g.bags[g.bag][2],tag+" restore equipment")
	check(g.progress==maxi(0,segment) and lap.practice_from==segment and g.player.position.distance_to(at)<.01 and absf(g.yaw-heading)<.01,tag+" exact runway")
	check(lap.record==best and lap.splits.is_empty() and lap.began<0. and g.options.get_value("time_trials",key)==best,tag+" preserve record")
	if reading:
		tap(KEY_J)
		step(19)
		check(g.map_open and g.coach.running and g.coach.elapsed==0,tag+" paused rehearsal")
		hold(KEY_M,false)
		step()
		check(g.coach.elapsed==1,tag+" starts on release")
	g.go_menu()

func other_route():
	g.start(true,3)
	g.select_weapon(1)
	var last=g.courses()[g.drill].heights.size()-1
	g.trial.retry_index=last
	tap(KEY_K)
	tap(KEY_J)
	tap(KEY_C)
	check(g.outpost.active and g.outpost.route_step==last,"last section saved before switching routes")
	hold(KEY_M,true)
	tap(KEY_1)
	tap(KEY_C)
	check(g.map_open and g.practice and g.drill==0 and g.weapon==1 and g.progress==0 and g.trial.practice_from==-1,"different route discards previous step")
	hold(KEY_M,false)
	g.go_menu()
	g.start(true,1)
	tap(KEY_C)
	tap(KEY_C)
	check(g.weapon==2 and g.trial.practice_from==-1,"new session opens with the regular blade")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	for key in ["pass","quarry","harbor","city","depot"]:
		g.select_arena(key)
		await _sync_navigation()
		for i in g.courses().size():
			for when in 3:
				await roundtrip(i,-1,when,when!=1)
			if g.frontier:
				for step_id in g.courses()[i].heights.size():
					await roundtrip(i,step_id,2,step_id%2==0)
		if g.frontier: other_route()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
