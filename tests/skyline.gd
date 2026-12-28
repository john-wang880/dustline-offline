extends "res://tests/trials.gd"

func _walk(x,z):
	hold(KEY_W,true)
	var goal=Vector2(x,z)
	var p=g.player
	for i in 230:
		var d=goal-Vector2(p.position.x,p.position.z)
		if d.length()<.27 or g.circuit.stopped: break
		g.yaw=atan2(-d.x,-d.y)
		step()
	hold(KEY_W,false)
	step(9)
	check(not g.circuit.stopped and p.has_footing() and goal.distance_to(Vector2(p.position.x,p.position.z))<.35,"on roof at "+str(p.position))

func _lap():
	# Independent player inputs, no guide, forced position or jump boost.
	var clock=g.trial.began if g.trial.began>=0. else g.clock
	var previous=g.circuit.laps
	sprint_to(0,-2.79,-PI*.5,1)
	land(1)
	sprint_to(0,4.67,-PI*.5,1)
	land(2)
	sprint_to(0,18.92,-PI*.5,1)
	land(3)
	_walk(24.27,6.27)
	sprint_to(2,-4.577,0.,-1)
	land(4)
	_walk(24.27,-9.451)
	sprint_to(0,19.241,PI/2, -1)
	land(5)
	_walk(11.,-9.31)
	_walk(5.89,-6.62)
	_walk(1.24,-6.52)
	_walk(-1.35,-8.916)
	_walk(-6.51,-8.932)
	_walk(-6.51,-3.442)
	check(g.progress==6,"passes the gate running, no jump required")
	_walk(-6.51,7.414)
	var c=g.circuit
	check(c.laps==previous+1 and g.progress==0 and not c.stopped,"count another lap without resetting world")
	check(c.last_lap>9. and absf(c.last_lap-(g.trial.began-clock))<.02 and g.trial.record.size()==7,"time measured between crossings")
	check(g.player.position.distance_to(c.COURSE.start)>1.,"no teleport at finish")

func _hunt(side:bool,mother:bool):
	g.start(true,7)
	tap(KEY_C)
	if side: tap(KEY_V)
	if mother: tap(KEY_Z)
	check(g.circuit.active and not g.practice and g.duel and g.outpost.active and g.trial.record.is_empty(),"pursuit has its own record slot")
	var a=g.fighters[1]
	var p=g.player
	var initial=a.position
	step(189)
	check(a.position==initial and g.trial.began<0. and p.hp==100.,"enemy waits for movement")
	hold(KEY_W,true)
	step(4)
	hold(KEY_W,false)
	step(37)
	hold(KEY_M,true)
	var saved=[a.position,p.position,g.trial.seconds,g.clock]
	step(159)
	check(saved==[a.position,p.position,g.trial.seconds,g.clock],"map freezes chase and clock")
	hold(KEY_M,false)
	for i in 1020:
		step()
		if g.circuit.stopped: break
	check(g.circuit.stopped and p.hp==0. and not p.infected and g.defeats==1,"caught on "+g.outpost.lane()+" by "+a.role())
	var t=g.clock
	step(50)
	check(t==g.clock and not g.options.has_section_key("time_trials",g.trial.key),"failure freezes timer and does not save a time")
	tap(KEY_T)
	check(not g.circuit.stopped and g.defeats==1 and g.player.hp==100. and g.outpost.alternate==side and g.rush_drill==mother,"retry keeps opponent and score")
	return g.trial.key

func _check_spawns():
	var a=g.fighters[1]
	var p=g.player
	var c=g.circuit
	for mark in c.REVIVE:
		var test=PhysicsShapeQueryParameters3D.new()
		test.shape=a._collider.shape
		test.transform=Transform3D(Basis.IDENTITY,mark+UP*.93)
		test.collision_mask=1
		var safe=g.get_world_3d().direct_space_state.intersect_shape(test,1).is_empty()
		check(safe and not g.clear(mark+UP*.2,mark-UP*.13),"spawn with headroom above solid roof "+str(mark))
	for side in [true,false]:
		g.outpost.alternate=side
		for i in c.REVIVE.size():
			g.progress=i
			var safe=true
			for point in c.REVIVE:
				p.position=point
				var location=g.spawn_for(a)
				if location.distance_to(point)<8. or g.outpost.alternate!=side: safe=false
			check(safe,"no occupied checkpoint spawn or change of record class "+str(i))

func _counter_on_run():
	g.lethal_claws=true
	g.start(true,7)
	tap(KEY_C)
	tap(KEY_V)
	tap(KEY_Z)
	seed(240)
	step(20)
	var a=g.fighters[1]
	var p=g.player
	sprint_to(0,-2.79,-PI*.5,1)
	land(1)
	sprint_to(0,4.67,-PI*.5,1)
	land(2)
	var t=-1
	for i in 240:
		var delta=a.position+UP*1.2-g._eye()
		g.yaw=atan2(-delta.x,-delta.z)
		g.pitch=asin(delta.normalized().y)
		if p.position.distance_to(a.position)<3.61 and t<0:
			t=i
			var event=InputEventMouseButton.new()
			event.button_index=MOUSE_BUTTON_RIGHT
			event.pressed=true
			g._input(event)
			event.pressed=false
			g._input(event)
		step()
		if a.respawn>0. or g.circuit.stopped: break
	check(t>=0 and p.hp==100. and g.knife_kills==1 and g.cuts_stopped==1 and g.progress==2 and g.attack_percent==120,"melee intercept on the hangar plank")
	var key=g.trial.key
	check(a.respawn==4. and g.stamp_age()<0.,"delayed seal and revival")
	step(9)
	check(g.stamp_age()>0.,"seal visible")
	step(229)
	check(a.respawn>0. and a.respawn<.05,"no early spawn during circuit")
	step(3)
	check(a.respawn==0. and a.protection>1.1 and p.position.distance_to(a.position)>=8. and g.trial.key==key,"returns away from defender without changing category")
	tap(KEY_T)
	check(g.knife_kills==1 and g.cuts_stopped==1 and g.attack_percent==120 and g.rush_drill,"T retains duel score")
	_check_spawns()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.lethal_claws=false
	g.bags=g.Kit.BASES.duplicate(true)
	g.equip(0)
	g.start(true,0)
	await _sync_navigation()
	hold(KEY_M,true)
	tap(KEY_8)
	hold(KEY_M,false)
	step(7)
	check(g.circuit.active and g.practice and g.trial.began<0. and g.drill==7,"select loop on the chart")
	var first=g.player
	_lap()
	var fastest=g.circuit.last_lap
	step(81)
	_lap()
	check(g.player==first and g.trial.record.back()==fastest and not g.circuit.new_best,"slower repeat keeps best time")
	tap(KEY_T)
	check(g.circuit.laps==0 and g.trial.record.back()==fastest,"best retained after restart")
	hold(KEY_W,true)
	step(85)
	hold(KEY_W,false)
	check(g.circuit.stopped and g.trial.record.back()==fastest and g.progress==0,"miss the gap without improving record")
	tap(KEY_T)
	tap(KEY_J)
	step(80)
	tap(KEY_J)
	check(not g.circuit.stopped and g.trial.record.back()==fastest and not g.coach.running,"demo does not affect record")
	var keys={}
	for side in [false,true]:
		for mother in [false,true]:
			keys[_hunt(side,mother)]=true
	check(keys.size()==4,"four independent pursuit records")
	tap(KEY_C)
	check(g.practice and g.trial.record.back()==fastest,"solo time restored")
	_counter_on_run()
	g.go_menu()
	g.start()
	check(not g.circuit.active and not g.circuit.stopped and g.fighters.size()==12 and g.supply.size()==7,"back to twelve-player match")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
