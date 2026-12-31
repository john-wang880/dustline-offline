extends SceneTree

const Map=preload("res://astral.gd")
const DT=1./60.
const UP=Vector3.UP
const N=Vector3.FORWARD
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
	g.prefs_path=""
	g.series.size=12 # legacy 12-player map and route fixtures
	root.add_child.call_deferred(g)
	run.call_deferred()

func _sync_navigation():
	# Physics and navigation run asynchronously even with --fixed-fps.
	# Wait for this region to own a point, including after a map rotation.
	var nav=g.get_world_3d().navigation_map
	var anchor=g.courses()[0].start
	for i in 5: await physics_frame
	var deadline=Time.get_ticks_msec()+4500
	while Time.get_ticks_msec()<deadline:
		if NavigationServer3D.map_get_iteration_id(nav)>0 and NavigationServer3D.map_get_closest_point_owner(nav,anchor)==g.map.region.get_rid():
			check(true,"navigation map synchronized")
			return
		OS.delay_msec(1)
		await physics_frame
	check(false,"level navigation sync timed out")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	check(g.city and not g.depot,"default observatory")
	var courtyard=g.map
	g.hud.activate("sky")
	check(not g.daylight and g.map==courtyard and not g.map.daylight,"night lighting keeps collision and navigation")
	g.hud.activate("sky")
	check(g.daylight and g.map==courtyard and g.map.daylight,"daylight restored")
	var titles=[g.map_title]
	for i in g.MAPS.size():
		g.next_map()
		if not g.map_title in titles: titles.append(g.map_title)
	check(titles.size()==g.MAPS.size() and g.city,"map rotation")
	g.ultimate=true
	g.initial_team=0
	g.start()
	await _sync_navigation()
	var space=g.get_world_3d().direct_space_state
	var nav=g.get_world_3d().navigation_map
	check(g.fighters.size()==12 and g.supply.size()==7,"live battle setup")
	var test=PhysicsShapeQueryParameters3D.new()
	test.shape=CapsuleShape3D.new()
	test.shape.height=1.78
	test.shape.radius=.35
	test.collision_mask=1
	for group in [Map.START, Map.POSTS, Map.RESERVES, Map.AMMO, g.DUEL_POS]:
		for pos in group:
			test.transform=Transform3D(Basis.IDENTITY,pos+UP*.94)
			var safe=space.intersect_shape(test,1).is_empty() and not g.clear(pos+UP*.15,pos-UP*.19)
			check(safe,"fighter clearance %s"%pos)
	for goal in Map.POSTS.slice(1)+Map.AMMO:
		var path=NavigationServer3D.map_get_path(nav, Map.START.front(),goal,true)
		check(path.size()>=2 and path[-1].distance_to(goal)<.51,"route to %s ending at %s"%[goal,path[-1] if path else "none"])
	var all=g.fighters
	g.block_left=0 # Measure the pursuer without the optional serum.
	var attacker=all[2]
	g.fighters=[g.player,attacker]
	for pair in [
		[Map.DRILLS[0].start,Map.POSTS[1],360],
		[Map.DRILLS[1].start,Vector3(-21.46,3.56,1.62),360],
		[Map.DRILLS[2].start,Map.POSTS[3],360],
		[Vector3(1.,0,9.),Map.POSTS[1],600],
		[Vector3(10.,0,12.61),Map.POSTS[3],600],
		[Vector3(-18.71,0,9.7),Map.POSTS[2],600],
		[Vector3(16.73,0,-6.1),Map.POSTS[4],600],
		[Vector3(-6.58,3.65,-6.6),Map.POSTS[1],600],
		[Vector3(-14.68,0,-4.),Map.POSTS[5],600],
		[Vector3(9.,0,-18.81),Map.POSTS[6],600],
		[Vector3(1.5,0,-17.1),Vector3(1.,0,4.),600]]:
		g.player.change(false)
		g.player.position=pair[1]
		g.player.protection=0.
		attacker.change(true,true)
		attacker.position=pair[0]
		attacker.velocity=Vector3.ZERO
		seed(15)
		for j in pair[2]:
			attacker.tick(DT)
			if g.player.infected: break
		check(g.player.infected,"pursuit %s to %s ended at %s"%[pair[0],pair[1],attacker.position])
	g.fighters=all
	g.go_menu()
	for i in Map.DRILLS.size():
		g.start(true,i)
		var route=Map.DRILLS[i]
		check(g.practice and g.player.position==route.start and g.courses()[i].title==route.title,"start "+route.title)
		for k in 10: g._physics_process(DT)
		hold(KEY_W,true)
		for j in 185:
			if j==27: hold(KEY_SPACE,true)
			if i==2 and j==33: hold(KEY_CTRL,true)
			g._physics_process(DT)
			if g.progress==3: break
		for key in [KEY_W,KEY_SPACE,KEY_CTRL]: hold(key,false)
		check(g.progress==3 and g.player.has_footing(),"landings %s %s/3 at %s"%[route.title,g.progress,g.player.position])
	for ladder in g.map.ladders:
		var p=g.player
		p.position=ladder.foot+ladder.normal*1.27+UP*.04
		p.velocity=Vector3.ZERO
		for i in 12: p.simulate(DT,Vector3.ZERO,0,false)
		var reached=false
		for i in 150:
			p.simulate(DT,-ladder.normal,5.,false)
			if p.position.y>=ladder.top-.04 and p.has_footing() and (p.position-ladder.foot).dot(ladder.normal)<-.4:
				reached=true
				break
		check(reached,"ladder from %s to %s"%[ladder.foot,p.position])
	for x in [-3.2,1.6,6.9]:
		var p=g.player
		p.position=Vector3(x,.08,-3.18)
		p.velocity=Vector3.ZERO
		for i in 104: p.simulate(DT,N,5.,false)
		check(p.position.z< -10.84 and p.position.y<.05,"underpass %s"%p.position)
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func hold(code,down):
	var event=InputEventKey.new()
	event.pressed=down
	event.physical_keycode=code
	event.keycode=code
	Input.parse_input_event(event)
	Input.flush_buffered_events()
