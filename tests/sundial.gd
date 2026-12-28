extends "res://tests/trials.gd"

const Arch=Map.Sundial

func _leap(tuck:bool=false):
	tap(KEY_SPACE)
	step(5)
	if tuck: hold(KEY_CTRL,true)
	for i in 72:
		step()
		if g.player.has_footing(): break
	if tuck: hold(KEY_CTRL,false)
	var p=g.player
	check(p.has_footing(),"landed at %s"%p.position)

func _stop():
	hold(KEY_W,false)
	step(10)

func _platform(pos:Vector3,place:String,material:String):
	var p=g.player
	check(absf(p.position.y-pos.y)<.012 and g.map.location(p.position)==place,"%s %s at %s"%[place,g.map.location(p.position),p.position])
	check(g.steps.surface(g,p)==material,"footfall "+g.steps.surface(g,p))

func _forward():
	g.start(true,8)
	step(12)
	sprint_to(2,-9.56,0.,-1)
	_leap()
	_stop()
	check(g.progress==0 and g.player.position.y<Arch.SHADE.y-.4,"a plain jump does not scale the canopy")
	tap(KEY_T)
	step(12)
	sprint_to(2,-9.56,0.,-1)
	_leap(true)
	_platform(Arch.SHADE,"日晷红棚","plank")
	sprint_to(2,-13.746,0.,-1)
	_leap()
	_platform(Arch.DIAL,"日晷台","step")
	sprint_to(2,-20.42,0.,-1)
	_stop()
	sprint_to(0,4.387,PI*.5,-1)
	_leap()
	_platform(Arch.LEDGE,"鎏金月台","plank")
	sprint_to(0,-1.249,PI*.5,-1)
	_leap()
	_stop()
	check(absf(g.player.position.y-Arch.PALACE.y)<.012 and g.progress==4 and g.trial.splits.size()==4 and not g.trial.failed,"four manual jumps from the arcade")
	g.go_menu()

func _reverse():
	# Set only the initial spawn. Use ordinary physical keyboard input
	# for the entire retreat including both drops.
	g.start(true,8)
	var p=g.player
	p.position=Arch.PALACE+UP*.039
	step(12)
	sprint_to(0,-5.03,-PI/2,1)
	_leap()
	_platform(Arch.LEDGE,"鎏金月台","plank")
	sprint_to(0,.3,-PI/2,1)
	_leap()
	_platform(Arch.DIAL,"日晷台","step")
	sprint_to(0,4.957,-PI/2,1)
	_stop()
	sprint_to(2,-17.92,PI,1)
	_leap()
	_platform(Arch.SHADE,"日晷红棚","plank")
	sprint_to(2,-12.33,PI,1)
	_leap()
	_stop()
	check(p.position.distance_to(Arch.HALL)<.98,"reverse escape back to hall at %s"%p.position)
	g.go_menu()

func _clock():
	g.start(true,8)
	step(37)
	var dial=g.map.hand
	dial.indicate(g)
	check(absf(angle_difference(dial.rotation.z,-TAU*g.clock/60.))<.0001,"course hand")
	g.pause()
	var frozen=dial.rotation.z
	step(63)
	dial.indicate(g)
	check(dial.rotation.z==frozen,"paused clock")
	g.go_menu()
	g.start()
	step(46)
	dial.indicate(g)
	check(not g.phased and absf(angle_difference(dial.rotation.z,-TAU*g.countdown/60.))<.0001,"pre-infection countdown")
	step(392)
	dial.indicate(g)
	check(g.phased and absf(angle_difference(dial.rotation.z,-TAU*fposmod(g.remain,60.)/60.))<.0001,"remaining match time")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	for i in 2:
		if i==1: g.cycle_light()
		for x in [4.54,5.167,5.8]:
			check(g.clear(Vector3(x,1.6,-11.1),Vector3(x,1.6,-15.68)),"clear street below the red canopy")
		for z in [-21.21,-20.71,-20.21]:
			check(g.clear(Vector3(-3.3,1.6,z),Vector3(2.6,1.6,z)),"clear street under the brass ledge")
		_forward()
		_reverse()
		_clock()
		await physics_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
