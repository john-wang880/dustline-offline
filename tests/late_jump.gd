extends "res://tests/trials.gd"

# Leave the actual roof on foot, then tap Space. A valid late jump used to
# land safely on the hoist but never advance the route checkpoint.
func _edge(route:int,delay:int):
	g.start(true,route)
	step(14)
	hold(KEY_W,true)
	for i in 54:
		step()
		if not g.player.has_footing(): break
	check(not g.player.has_footing() and not g.trial.jumped,"off edge on foot")
	if delay>=0:
		step(delay)
		tap(KEY_SPACE)
	step()
	var valid=delay>=0 and delay<=5
	check(g.player.launched==valid and g.trial.jumped==valid,"late input frame %d"%delay)
	for i in 70:
		step()
		if g.player.has_footing() or g.circuit.stopped: break
	hold(KEY_W,false)
	check(not g.player.launched,"launch event lasts one step")
	if valid:
		check(g.progress==1 and g.trial.splits.size()==1 and absf(g.player.position.y-4.24)<.01,"land and advance %d, delay %d"%[route+1,delay])
		check(absf(g.trial.max_rise-1.55)<.02,"height measured from launch, not destination")
		step(17)
		check(g.progress==1 and g.trial.splits.size()==1,"counted once only")
	else:
		check(g.trial.failed and g.progress==0 and g.trial.splits.is_empty(),"late miss or walk-off does not advance")

func _box():
	g.start(true,2)
	step(16)
	hold(KEY_W,true)
	step(23)
	tap(KEY_SPACE)
	step(54)
	hold(KEY_W,false)
	var t=g.trial
	check(t.advice and "0.17" in t.message and "Ctrl" in t.message and absf(t.max_rise-1.55)<.015,"high box feedback "+t.message)
	tap(KEY_T)
	step(12)
	check(not t.advice and is_zero_approx(t.max_rise) and not g.player.launched,"reset launch data")
	hold(KEY_W,true)
	step(23)
	tap(KEY_SPACE)
	step(5)
	hold(KEY_CTRL,true)
	for i in 60:
		step()
		if g.player.has_footing():break
	hold(KEY_W,false)
	hold(KEY_CTRL,false)
	check(g.progress==1 and not t.advice and absf(t.max_rise-1.89)<.015,"tuck gains 34 cm over launch level")
	step(20)
	hold(KEY_W,true)
	tap(KEY_SPACE)
	step(55)
	hold(KEY_W,false)
	check(g.progress==1 and t.advice and "Ctrl" in t.message and absf(t.max_rise-1.55)<.02,"feedback on second high box")
	tap(KEY_T)
	step(14)
	check(g.progress==0 and is_zero_approx(t.max_rise) and not t.advice,"retry clears second box feedback")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.start(true,6)
	for i in 4: await physics_frame
	for route in [6,7]:
		for delay in [-1,0,1,2,3,4,5,6,7]: _edge(route,delay)
	_box()
	g.go_menu()
	g.change_map(true,false)
	for i in 4: await physics_frame
	_box()
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
