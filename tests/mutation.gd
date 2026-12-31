extends "res://tests/astral.gd"

func timer():
	for total in [12,16]:
		g.series.size=total
		for team in [0,1,2]:
			g.initial_team=team
			g.start()
			await _sync_navigation()
			var original=g.outbreak.booked.duplicate()
			check(original.size()==2 and original[0]!=original[1],"lock 2 player ids immediately")
			check(team==2 or (0 in original)==(team==1),"team settings active before move")
			# Move the initially selected actors and change the next match
			# preference. The late draw must not use any of those changes.
			g.initial_team=1-team if team!=2 else 0
			for k in 899: g._physics_process(DT)
			check(g.mutants==0 and not g.phased and g.countdown>0. and g.outbreak.booked==original,"human on tick 899")
			g._physics_process(DT)
			check(g.outbreak.previous==original and g.phased and g.mutants==2 and g.outbreak.booked.is_empty(),"turn on tick 900")
			for ix in original: check(g.fighters[ix].alpha and g.fighters[ix].hp==11000.,"mother life")
			g.go_menu()
	g.initial_team=0

func health():
	var p=g.player
	var f=g.fighters[1]
	var friend=g.fighters[2]
	var mid=g.fighters[3]
	g.clock=25.
	g.phased=true
	p.change(true,true)
	p.hp=50.
	f.protection=0.
	g.strike(p,f,200.,false,"claws")
	check(p.hp==11000. and g.serum==15. and f.infected,"mother fully heals and earns serum")
	f.hp=6.
	friend.protection=0.
	g.strike(f,friend,200.,false,"claws")
	check(f.hp==f.max_hp,"non-player infection fully heals")
	p.protection=0.
	p.hp=8100.
	g.power()
	g.strike(mid,p,1000.,false,g.primary)
	check(p.hp==8000. and p.guard_time==6. and p.special==16. and p.run_time>0.,"ward and dash")
	var place=p.position
	p.velocity=Vector3(0,0,3)
	g.use_action()
	g._local(1.99)
	check(p.infected and g.cure_time>0.,"cannot cure early")
	g._local(.02)
	check(not p.infected and p.protection>0. and p.position.distance_to(place)>2. and (p.velocity*Vector3(1,0,1)).is_zero_approx(),"relocate to protected position")
	p.change(true,true,true)
	check(p.max_hp==40000. and p.claw_damage(true)==4500.,"ultimate mother")
	g.ultimate=false
	p.change(true,true)
	check(p.max_hp==7000. and p.claw_damage(false)==1500.,"classic mother")
	p.change(false)
	g.ultimate=true

func movement():
	var p=g.player
	var target=g.fighters[2]
	target.change(true)
	target.protection=0.
	g.strike(p,target,72.,false,g.primary)
	check(target.mobility()<.71 and target.stagger>0.,"rifle hit slows mutant")
	var strength=target.mobility()
	for shot in 10: g.strike(p,target,72.,false,g.sidearm)
	check(target.mobility()>=.4 and absf(target.mobility()-strength)<.001,"chain fire refreshes without stun lock")
	target.tick(.4)
	check(target.mobility()==1.,"recovers quickly")
	g.strike(p,target,320.,true,g.primary)
	check(target.mobility()<strength and target.mobility(true)>target.mobility(),"heavy shots bite and jumping can escape")
	target.change(true)
	check(target.mobility()==1.,"clean next life")
	target.protection=0.
	g.strike(p,target,120.,false,g.blade)
	check(target.stagger>0. and target.mobility()<1. and target.push.is_zero_approx(),"knife slows without knockback")
	var ally=g.fighters[3]
	ally.change(false)
	p.change(true)
	p.protection=0.
	g.strike(ally,p,60.,false,"bot_round")
	check(p.mobility()<.7,"same slow for local infected")
	p.change(false)

func ammo():
	var p=g.player
	var box=g.supply[0]
	p.position=box.pos
	g.mag[0]=0
	g.mag[1]=1
	g.reload_gun()
	check(g.reload_time>0. and g.reserve[0]==g.Kit.reserve_limit(g.primary),"only magazines are short")
	g._update_items(DT)
	check(g.reload_time==0. and g.mag==g.stock and box.delay>0. and not box.node.visible,"pickup fills both mags instantly and cancels reload")
	var remaining=g.reserve.duplicate()
	g._local(4.)
	check(g.mag==g.stock and g.reserve==remaining,"no deferred reload or reserve deduction")
	box.delay=0.
	g._update_items(DT)
	check(box.delay==0.,"unused when full")
	g.mag[0]-=1
	p.change(true)
	g._update_items(DT)
	check(box.delay==0. and g.mag[0]==g.stock[0]-1,"mutants cannot take a box")
	p.change(false)

func revival():
	var p=g.player
	var victim=g.fighters[1]
	victim.change(true)
	var sampled={}
	var fair=true
	for k in 110:
		var pos=g.spawn_for(victim)
		sampled[pos]=true
		if pos.distance_to(p.position)<5.9: fair=false
		victim.position=pos
	check(sampled.size()>=6 and fair,"protected spawn diversity %d"%sampled.size())
	victim.protection=0.
	g.strike(g.player,victim,victim.hp+1.,false,g.primary)
	var at=victim.position
	victim.tick(g.respawn_delay+.01)
	check(victim.hp==victim.max_hp and victim.protection>0. and victim.position.distance_to(at)>2.,"gun death still gives a random revival")

func injection():
	var p=g.player
	p.change(true,true)
	g.ultimate=true
	g.phased=true
	g.finale=false
	g.serum=7.
	g.remain=60.
	g.use_action()
	var ev=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_RIGHT
	ev.pressed=true
	g._input(ev)
	for i in 60: g._local(DT)
	g._camera(.2)
	check(g.arms._injector.is_visible_in_tree() and not g.zoom and g.edge.pending==0,"serum held, attack is not buffered under the injector")
	p.protection=0.
	g.fighters[4].change(false)
	g.strike(g.fighters[4],p,p.hp+1.,false,"A002")
	g._camera(DT)
	check(p.respawn>0. and g.cure_time==0. and g.serum==0. and not g.arms._injector.visible,"elimination cancels the dose and hides the bottle")
	p.change(true,true)
	g.remain=45.+DT*34.
	g.serum=8.
	g.use_action()
	for i in 33: g._physics_process(DT)
	g._camera(.16)
	check(g.cure_time==0. and g.serum>0. and not g.arms._injector.visible,"insufficient time does not consume the last dose")
	g._physics_process(DT)
	g._camera(DT)
	check(g.finale and p.infected and not g.arms._injector.visible and g.can_evolve() and g.cure_time==0.,"finale clears the unused dose and returns E to the mother")
	for hand in g.arms._talons:
		check(absf(hand.rotation.x)+absf(hand.rotation.y)<.0001,"restore claw orientation after serum")

func run():
	await physics_frame
	seed(2026)
	g.set_physics_process(false)
	g.set_process(false)
	g.ultimate=true
	await timer()
	g.start()
	await _sync_navigation()
	health()
	movement()
	ammo()
	revival()
	injection()
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
