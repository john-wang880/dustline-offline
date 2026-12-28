extends SceneTree

const Yard=preload("res://depot.gd")
var g
var checks=0
var failures=0

func check(ok:bool,msg:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
	else: print("OK ",msg)

func _initialize():
	g=load("res://main.gd").new()
	root.add_child.call_deferred(g)
	run.call_deferred()

func run():
	g.change_map(true)
	seed(20)
	g.initial_team=0
	g.ultimate=true
	g.start()
	for i in 5: await physics_frame
	g.set_physics_process(false)
	var space=g.get_world_3d().direct_space_state
	var nav=g.get_world_3d().navigation_map
	check(g.fighters.size()==12 and g.supply.size()==7,"depot battle setup")
	var test=PhysicsShapeQueryParameters3D.new()
	test.shape=CapsuleShape3D.new()
	test.shape.height=1.78
	test.shape.radius=.35
	test.collision_mask=1
	for points in [Yard.START,Yard.POSTS,Yard.RESERVES,Yard.AMMO]:
		var valid=true
		for point in points:
			test.transform=Transform3D(Basis.IDENTITY,point+Vector3.UP*.94)
			if not space.intersect_shape(test,1).is_empty() or g.clear(point+Vector3.UP*.2,point-Vector3.UP*.18):
				valid=false
				printerr("blocked or floating: ",point)
		check(valid,"safe placements for "+str(points[0]))
	for goal in [Vector3(4,3.65,9),Vector3(-10,3.65,11),Vector3(-28,4.8,-3),Vector3(2,5.1,-11),Vector3(20,4.85,5),Vector3(-6,2.43,-24.5),Vector3(-12,0,-5),Vector3(2,0,-12)]:
		var path=NavigationServer3D.map_get_path(nav,Yard.START.front(),goal,true)
		check(path.size()>=2 and path[-1].distance_to(goal)<.45,"path to "+str(goal))
	g.countdown=.001
	g._physics_process(1./60.)
	check(g.phased and g.mutants==2,"outbreak on new map")
	var everyone=g.fighters
	var enemy=everyone[2]
	g.fighters=[g.player,enemy]
	var chases=[
		[Yard.DRILLS[0].start,Vector3(0,3.65,10)],
		[Yard.DRILLS[1].start,Vector3(-28,4.8,4.6)],
		[Yard.DRILLS[2].start,Vector3(21,4.85,10.8)],
		[Vector3(-1,0,4),Vector3(2,3.65,10)], [Vector3(-12,0,17),Vector3(-9,3.65,11)], [Vector3(24,0,10), Vector3(21,4.85,10)], [Vector3(-4,0,-4),Vector3(-2,5.1,-11)], [Vector3(-24,0,-4),Vector3(-28,4.8,-3)]]
	for pair in chases:
		g.player.change(false)
		g.player.position=pair[1]
		g.player.protection=0.
		enemy.change(true,true)
		enemy.velocity=Vector3.ZERO
		enemy.position=pair[0]
		seed(15)
		var budget=360 if pair in chases.slice(0,3) else 1200
		for i in budget:
			enemy.tick(1./60.)
			if g.player.infected: break
		check(g.player.infected,"pursuit to "+str(pair[1])+" ended at "+str(enemy.position))
	# Vary takeoff and jump duration. The third landing is a narrow shelf,
	# so drifting past its far lip drops the pursuer under the fire escape.
	for dx in [-.49,0.,.49]:
		for dz in [-.84,-.41,0.,.4,.82]:
			for kind in 4:
				g.player.change(false)
				g.player.position=Vector3(-28,4.8,4.6)
				g.player.protection=0.
				enemy.change(true,kind%2==1,kind>1)
				enemy.velocity=Vector3.ZERO
				enemy.position=Yard.DRILLS[1].start+Vector3(dx,0,dz)
				seed(15)
				for i in 360:
					enemy.tick(1./60.)
					if g.player.infected: break
				check(g.player.infected,"west boards from %.2f,%.2f as %s"%[dx,dz,enemy.role()])
	g.fighters=everyone
	g.go_menu()
	g.hud.activate("train")
	var warp=InputEventMouseMotion.new()
	warp.screen_relative=Vector2(430,325)
	g._input(warp)
	check(is_zero_approx(g.yaw) and is_equal_approx(g.pitch,-.09),"mouse capture preserves practice heading")
	g.mouse_capture_frame=Engine.get_process_frames()-3
	warp.screen_relative=Vector2(5,10)
	g._input(warp)
	check(g.yaw<0 and g.pitch<-.09,"aim responds after capture")
	g.start(true)
	for route in Yard.DRILLS.size():
		var goal=Yard.DRILLS[route]
		check(g.practice and g.drill==route and g.fighters.size()==1 and g.player.position==goal.start,"practice spawn "+goal.title)
		for i in 10: g._physics_process(1./60.)
		hold(KEY_W,true)
		for i in 190:
			if i==27: hold(KEY_SPACE,true)
			if route==2 and i==33: hold(KEY_CTRL,true)
			g._physics_process(1./60.)
			if g.progress==goal.heights.size(): break
		for key in [KEY_W,KEY_SPACE,KEY_CTRL]: hold(key,false)
		check(g.progress==goal.heights.size(),"drill records all landings "+goal.title)
		send_key(KEY_T)
		check(g.progress==0 and g.player.position==goal.start,"reset on T")
		send_key(KEY_Y)
	send_key(KEY_1)
	send_key(KEY_T)
	check(g.weapon==0,"reset keeps selected practice weapon")
	send_key(KEY_Y)
	g.pause()
	g.hud.activate("again")
	check(g.practice and g.drill==1 and g.fighters.size()==1,"pause restart preserves current drill")
	g.start(true)
	g.clock=90.
	g._physics_process(.1)
	check(g.practice and not g.phased and g.state=="active" and g.drill==0,"route wrap and untimed practice")
	g.go_menu()
	g.change_map(false)
	g.change_map(true)
	g.start()
	check(not g.practice and g.fighters.size()==12 and g.countdown>0,"switch maps and return to live match")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func send_key(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.physical_keycode=code
	event.keycode=code
	g._input(event)

func hold(code,down):
	var event=InputEventKey.new()
	event.pressed=down
	event.physical_keycode=code
	event.keycode=code
	Input.parse_input_event(event)
	Input.flush_buffered_events()
