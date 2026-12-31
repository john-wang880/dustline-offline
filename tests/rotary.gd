extends "res://tests/detonation.gd"

func hold(code,down):
	var event=InputEventKey.new()
	event.pressed=down
	event.physical_keycode=code
	event.keycode=code
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.start()
	await physics_frame
	seed(9571)
	g.ballistics.rng.seed=571
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	home=Vector3(1.,42.01,4.65)
	var deck=barrier(home-UP*.51,Vector3(72.,1.,72.))
	await physics_frame
	await physics_frame
	ready_for("A031")
	advance(5)
	check(g.player.has_footing(),"platform")
	tap(L)
	check(g.mag[0]==g.stock[0]-1 and g.spin>.99 and not g.aux.warm,"starts on first click")
	var ordinary=g.kickback.peak
	advance(15)
	g.kickback.clear()
	tap(R)
	check(g.aux.braced and not g.zoom and g.ads==0.,"brace after button release")
	var locked=g.player.position
	hold(KEY_W,true)
	hold(KEY_D,true)
	hold(KEY_SPACE,true)
	advance(37)
	check(g.player.position.distance_to(locked)<.01 and g.aux.settle==1.,"no jumping, sprinting or strafing")
	hold(KEY_SPACE,false)
	tap(L)
	check(g.kickback.peak.x<ordinary.x*.85 and g.kickback.peak.x>0.,"steady but nonzero recoil")
	var count=g.mag[0]
	mouse(L,true)
	advance(60)
	mouse(L,false)
	check(count-g.mag[0] in [17,18] and g.aux.braced,"full cyclic rate")
	tap(R)
	advance(20)
	check(not g.aux.braced and g.player.position.distance_to(locked)>1. and g.aux.settle==0.,"free after release")
	hold(KEY_W,false)
	hold(KEY_D,false)
	advance(12)
	hold(KEY_SPACE,true)
	advance(4)
	hold(KEY_SPACE,false)
	tap(R)
	check(not g.aux.braced and not g.player.has_footing(),"cannot brace in the air")
	advance(60)
	tap(R)
	check(g.aux.braced,"may brace on landing")
	g.reload_gun()
	check(not g.aux.braced and is_equal_approx(g.reload_max,5.32),"fast magazine change stows support")
	ready_for("A031")
	advance(4)
	tap(R)
	g.select_weapon(1)
	check(not g.aux.braced and g.aux.settle==0. and g.weapon==1,"switch discards stability")
	ready_for("A031")
	advance(4)
	tap(R)
	g.locker()
	g.close_locker(true)
	check(g.panel=="" and not g.aux.braced and g.aux.settle==0.,"no lock after equipping")
	g.classic_rotary=true
	ready_for("A031")
	mouse(L,true)
	advance(119)
	check(not g.aux.braced and g.spin<1. and g.mag[0]==g.stock[0],"classic requires full warmup")
	advance(1)
	mouse(L,false)
	check(g.mag[0]==g.stock[0]-1,"fires at two seconds")
	g.reload_gun()
	check(g.reload_max==7.,"original rotary reload")
	deck.queue_free()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
