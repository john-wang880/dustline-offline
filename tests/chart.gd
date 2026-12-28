extends "res://tests/astral.gd"
func roll(button):
	var event=InputEventMouseButton.new()
	event.button_index=button
	event.pressed=true
	g._input(event)
	event.pressed=false
	g._input(event)

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.start()
	for i in 5: await physics_frame
	var chart=g.hud.chart
	var a=g.fighters[1]
	var b=g.player
	var w=g.weapon
	check(chart.extents.x>26. and chart.layers[1].size()>chart.layers[0].size(),"overhead surfaces kept on separate layer")
	check(chart.slopes.size()==5 and not chart.known(g,b),"five stair directions and no self marker")
	hold(KEY_M,true)
	check(g.map_open and not g.map_upper,"starts on street")
	roll(MOUSE_BUTTON_WHEEL_UP)
	check(g.map_upper and g.weapon==w,"wheel up changes view without cycling gun")
	roll(MOUSE_BUTTON_WHEEL_DOWN)
	check(not g.map_upper and g.weapon==w,"wheel down returns")
	hold(KEY_M,false)
	check(not g.map_open,"released")
	b.position=Map.POSTS[3]
	hold(KEY_M,true)
	check(g.map_open and g.map_upper,"starts upstairs")
	g.pause()
	hold(KEY_M,false)
	g.resume()
	check(not g.map_open,"pause clears held map")
	b.position=Vector3(1.,0,4.)
	a.position=Vector3(1.,0,-4.)
	check(chart.known(g,a),"ally")
	a.change(true)
	check(chart.known(g,a),"local sightline")
	g.ordnance.clouds.append({"kind":"smoke","pos":Vector3.ZERO,"r":3.8})
	check(not chart.known(g,a),"smoke hides regular opponent")
	g.ordnance.clouds.clear()
	a.position=Vector3(-10.,0,10.)
	check(not chart.known(g,a),"solid cover")
	a.position=Map.START[7]
	check(not chart.known(g,a),"regular at distance")
	a.change(true,true)
	check(chart.known(g,a),"alpha visible at distance")
	a.respawn=1.
	check(not chart.known(g,a),"does not reveal respawn")
	a.change(false)
	b.change(true)
	check(not chart.known(g,a),"regular mutant needs line of sight")
	b.change(true,true)
	check(chart.known(g,a),"alpha can locate survivors")
	g.go_menu()
	for i in 2:
		g.next_map()
		check(chart.extents.x==[29.,23.][i] and chart.layers[1].size()>0,"floorplan reflects map change")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
