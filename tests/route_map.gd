extends "res://tests/trials.gd"

func _switches(chart):
	var count=g.courses().size()
	g.start(true,count-1)
	g.select_weapon(1)
	tap(KEY_J)
	hold(KEY_M,true)
	check(g.map_open and g.map_upper and g.coach.running,"show routes while watching the coach")
	step(45)
	check(g.clock==0. and g.coach.elapsed==0,"reading the map pauses the trial and coach")
	for idx in count:
		var course=g.courses()[idx]
		tap(KEY_1+idx)
		check(g.practice and g.map_open and g.drill==idx and not g.coach.running and g.weapon==1,"switch "+course.title+" without weapon change")
		check(g.trial.splits.is_empty() and g.trial.began<0 and not g.trial.failed and g.progress==0,"fresh attempt")
		check(g.player.position.distance_to(course.start)<.01 and g.trial.target==g.trial.checkpoint(course,0),"world start and first goal match")
		var marks=chart._route_marks(g)
		check(marks[0]==chart.pos(course.start) and marks.size()==course.heights.size()+1,"map and trial agree")
		var area=Rect2(chart.origin-chart.extents*chart.scale,chart.extents*chart.scale*2.)
		for j in course.heights.size():
			var p=g.trial.checkpoint(course,j)
			check(marks[j+1]==chart.pos(p) and area.has_point(marks[j+1]),"landing within map")
		var same=g.player
		tap(KEY_1+idx)
		tap(KEY_9 if count<9 else KEY_0)
		check(g.player==same and g.weapon==1,"current or invalid key does not restart or change loadout")
	hold(KEY_M,false)
	tap(KEY_3)
	check(not g.map_open and g.weapon==2,"normal controls after release")
	tap(KEY_Y)
	check(g.drill==0,"advance and wrap")
	var prev=InputEventKey.new()
	prev.pressed=true
	prev.shift_pressed=true
	prev.physical_keycode=KEY_Y
	g._input(prev)
	check(g.drill==count-1,"previous and wrap")
	tap(KEY_C)
	tap(KEY_Z)
	tap(KEY_V)
	tap(KEY_Y)
	var edge=g.blade
	g.knife_kills=5
	g.defeats=3
	g.cuts_stopped=2
	g.attack_percent=200
	hold(KEY_M,true)
	for idx in count:
		tap(KEY_1+idx)
		var s=g.outpost
		step(90)
		check(g.duel and s.active and g.map_open and g.drill==idx and g.player.position==s.perch() and g.fighters[1].position==s.entry(),"selected "+s.station[0])
		check(s.alternate and g.rush_drill and g.fighters[1].alpha and g.blade==edge,"retain lane, difficulty and blade")
		check(g.knife_kills==5 and g.defeats==3 and g.cuts_stopped==2 and g.attack_percent==200,"retain scorecard")
		for j in [3,5]:
			var point=chart.pos(s.station[j])
			var flag=chart._flag_position(point)
			check(flag.distance_to(point)>25. and absf(flag.x-chart.origin.x)<chart.extents.x*chart.scale,"clear enemy markers")
	hold(KEY_M,false)
	if g.circuit.active: hold(KEY_W,true)
	step(14)
	hold(KEY_W,false)
	check(g.clock>0. and g.fighters[1].position!=g.outpost.entry(),"assault begins on release")
	tap(KEY_C)
	check(g.practice and g.drill==count-1 and g.blade==g.bags[0][2],"return to route")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	var chart=g.hud.chart
	chart.origin=Vector2(370,325)
	chart.scale=10.
	for name in ["city","depot","pass","quarry","harbor"]:
		g.select_arena(name)
		await physics_frame
		_switches(chart)
		await physics_frame
	g.start()
	hold(KEY_M,true)
	tap(KEY_2)
	step(6)
	check(g.clock>0. and g.countdown<15.,"viewing the tactical map does not pause a regular match")
	hold(KEY_M,false)
	check(g.weapon==1 and not g.outpost.active and not g.practice,"regular game does not switch practice stations")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
