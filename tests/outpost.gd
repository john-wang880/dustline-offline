extends "res://tests/trials.gd"

func _right_click():
	var mouse=InputEventMouseButton.new()
	mouse.button_index=MOUSE_BUTTON_RIGHT
	mouse.pressed=true
	g._input(mouse)
	mouse.pressed=false
	g._input(mouse)

func _clear_spawn(f):
	var test=PhysicsShapeQueryParameters3D.new()
	test.shape=f._collider.shape
	test.transform=f._collider.global_transform
	test.collision_mask=1
	var supported=not g.clear(f.position+UP*.05,f.position-UP*.18)
	return supported and g.get_world_3d().direct_space_state.intersect_shape(test,1).is_empty()

func _open(course,side,rush):
	g.start(true,course)
	tap(KEY_C)
	if side: tap(KEY_V)
	if rush: tap(KEY_Z)
	seed(472+int(side)*3+int(rush))

func _assault(course,side,rush):
	_open(course,side,rush)
	var post=g.outpost
	var p=g.player
	var a=g.fighters[1]
	var label=post.station[0]+"/"+post.lane()+(" charged" if rush else " regular")
	check(g.duel and post.active and g.drill==course and post.alternate==side and a.alpha==rush,label+" selected")
	check(p.position.distance_to(post.perch())<.01 and a.position.distance_to(post.entry())<.01,label+" starting positions")
	if not rush:
		check(_clear_spawn(p),label+" clear platform")
		check(_clear_spawn(a),label+" clear approach")
	var shoulder=Vector3.FORWARD.rotated(UP,g.yaw)
	check(shoulder.dot(((a.position-p.position)*Vector3(1,0,1)).normalized())>.99,label+" initially facing lane")
	var continuous=true
	var protected=false
	var last=a.position
	for frame in 570:
		step()
		if g.defeats>0: break
		if a.position.distance_to(last)>.34: continuous=false
		if a.guard_time>0. and p.position.distance_to(a.position)<3.4: protected=true
		last=a.position
	check(continuous and g.defeats==1 and protected==rush,label+" reaches defender physically")
	check(p.position.distance_to(post.perch())<.15 and a.position.distance_to(post.entry())<.15 and p.hp==100.,label+" returns to station %s-%s hp %s"%[p.position-post.perch(),a.position-post.entry(),p.hp])
	tap(KEY_C)
	check(g.practice and not post.active and not g.duel and g.drill==course and g.progress==0,label+" back to jump route")

func _intercept(course,side):
	_open(course,side,true)
	var p=g.player
	var a=g.fighters[1]
	var post=g.outpost
	var label=post.station[0]+"/"+post.lane()
	var trigger=-1
	for frame in 462:
		var delta=a.position+UP*1.18-g._eye()
		g.yaw=atan2(-delta.x,-delta.z)
		g.pitch=asin(delta.normalized().y)
		if a.guard_time>0. and p.position.distance_to(a.position)<=g.Kit.EDGES[g.blade].reach+.35 and trigger<0:
			trigger=frame
			_right_click()
		step()
		if a.respawn>0.: break
	check(trigger>=0 and g.cuts_stopped==1 and g.knife_kills==1 and p.hp==100.,label+" uninterrupted right-button interception")
	check(is_equal_approx(a.respawn,4.) and g.stamp_age()<0.,label+" scheduled respawn and delayed mark")
	step(9)
	check(g.stamp_age()>0.,label+" visible stamp")
	g.pause()
	var frozen=a.respawn
	step(73)
	check(a.respawn==frozen,label+" paused revival")
	g.resume()
	step(229)
	check(a.respawn>0. and a.respawn<.05,label+" no early revival")
	step(4)
	check(a.respawn<=0. and a.protection>1.12 and a.position.distance_to(post.entry())<.1,label+" returns to assigned lane %s hp %s"%[a.position-post.entry(),a.protection])
	tap(KEY_T)
	check(g.rush_drill and post.active and post.alternate==side and g.knife_kills==1 and g.cuts_stopped==1,label+" retry keeps practice scores")
	tap(KEY_Y)
	var trial=g.blade
	tap(KEY_V)
	check(post.alternate!=side and p!=g.player and g.blade==trial and g.knife_kills==1,label+" switch approach keeps trial blade")
	g.player.position=post.entry()
	var safe=g.spawn_for(g.fighters[1])
	check(safe.distance_to(g.player.position)>4. and post.alternate==side,label+" occupied lane fallback")
	tap(KEY_C)
	check(g.blade==g.bags[0][2] and g.trial.record.is_empty(),label+" no training override or false best time")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.initial_team=0
	g.ultimate=true
	g.bags=g.Kit.BASES.duplicate(true)
	g.equip(0)
	for name in ["city","depot","pass","quarry","harbor"]:
		g.select_arena(name)
		await _sync_navigation()
		for n in g.courses().size():
			if "loop" in g.courses()[n]: continue # Covered in skyline.gd
			for alternate in [false,true]:
				for rush in [false,true]:
					_assault(n,alternate,rush)
					await physics_frame
				_intercept(n,alternate)
				await physics_frame
		g.start(true,2)
		tap(KEY_C)
		tap(KEY_V)
		var p=g.player
		p.position=g.outpost.entry()+UP*1.7
		p._set_tuck(1.,true,false)
		p.velocity=Vector3(1,5,1)
		p.push=Vector3(3,0,1)
		p.jump_buffer=.1
		p.climbing=true
		p.protection=0.
		g.melee=.31
		g.windup=.06
		g.fire=true
		g.jumping=true
		g.edge.pending=2
		g.strike(g.fighters[1],p,500.,false,"claws")
		check(g.defeats==1 and g.weapon==2 and g.melee==0. and g.windup==0. and not g.fire and g.edge.pending==0,"defeat cancels attack intent")
		check(p.tuck_ratio==0. and p.jump_buffer==0. and not p.climbing and not g.jumping,"defeat cancels aerial stance")
		step(10)
		check(p.has_footing() and p.position.distance_to(g.outpost.perch())<.06,"regain footing at post")
		g.pause()
		g.hud.activate("again")
		check(g.outpost.active and g.drill==2 and g.duel and not g.outpost.alternate,"pause restart at selected post")
		g.go_menu()
		g.start()
		tap(KEY_C)
		check(not g.outpost.active and not g.duel and g.fighters.size()==12 and not g.rush_drill,"regular rounds unaffected")
		g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
