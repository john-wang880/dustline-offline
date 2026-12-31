extends "res://tests/astral.gd"

func timer():
	for total in [12,16]:
		g.series.size=total
		for team in [0,1,2]:
			g.initial_team=team
			g.start()
			await _sync_navigation()
			var original=g.outbreak.booked.duplicate()
			check(original.size()==6,"book one mother and five regular mutants immediately")
			check(team==2 or (0 in original)==(team==1),"team settings active before move")
			# Move the initially selected actors and change the next match
			# preference. The late draw must not use any of those changes.
			g.initial_team=1-team if team!=2 else 0
			for k in 899: g._physics_process(DT)
			check(g.mutants==0 and not g.phased and g.countdown>0. and g.outbreak.booked==original,"human on tick 899")
			g._physics_process(DT)
			check(g.outbreak.previous==original and g.phased and g.mutants==6 and g.humans==total-6 and g.outbreak.booked.is_empty(),"turn on tick 900")
			for ix in original:
				var actor=g.fighters[ix]
				var is_mother=ix==original[0]
				check(actor.infected and actor.alpha==is_mother and actor.max_hp==(11000. if is_mother else 3000.) and actor.protection==0.,
					"booked role, health and no immunity at tick 900, actor %d"%ix)
			check(g.attack_percent==100 and g.fighters.filter(func(f): return f.alpha).size()==1,"one mother and no artificial infection bonus")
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
	check(p.hp==50. and g.serum==0. and f.infected,"infection does not heal the mother or grant a dose")
	f.hp=6.
	friend.protection=0.
	g.strike(f,friend,200.,false,"claws")
	check(f.hp==f.max_hp,"non-player infection fully heals")
	p.protection=0.
	p.hp=8100.
	g.power()
	g.strike(mid,p,1000.,false,g.primary)
	check(p.hp==7600. and p.guard_time==3. and p.special==30. and p.run_time==0.,"ward without dash")
	g.use_action()
	check(p.alpha and g.cure_time==0. and g.serum==0.,"mother cannot use serum")
	p.change(true)
	p.earn_antidote()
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
	check(is_equal_approx(target.mobility(),.4775) and is_equal_approx(target.stagger,.52675),"rifle hit slows mutant")
	var strength=target.mobility()
	for shot in 10: g.strike(p,target,72.,false,g.sidearm)
	check(target.mobility()>=.19999 and absf(target.mobility()-strength)<.001,"chain fire refreshes without stun lock")
	target.tick(.4)
	check(target.mobility()<.75,"retreat window after a single bullet")
	target.tick(.14)
	check(target.mobility()==1.,"normal movement returns")
	target.tagged(1.,false)
	check(is_equal_approx(target.mobility(),.5),"50 percent minimum hit slow")
	target.tagged(9999.,true)
	check(is_equal_approx(target.mobility(),.2),"80 percent bullet slow leaves 20 percent speed")
	target.tick(.66)
	target.tagged(9999.,true,false)
	check(is_equal_approx(target.mobility(),.3),"70 percent cap for melee and explosions")
	target.tick(.5)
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
	check(g.reload_time>0. and g.reserve[0]==g.skills.capacity(g,g.primary),"only magazines are short")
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
	check(victim.hp==victim.max_hp and victim.protection==0. and victim.position.distance_to(at)>2.,"gun death still gives a random revival")

func injection():
	var p=g.player
	p.change(true)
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
	check(p.respawn>0. and g.cure_time>0. and g.serum==0. and not g.arms.visible,"death hides equipment but preserves injection")
	for i in 60: g._local(DT)
	check(p.returning and not p.infected and p.hp==p.max_hp,"return after death during injection")
	p.change(true)
	g.remain=45.+DT*34.
	g.serum=8.
	g.use_action()
	for i in 34: g._physics_process(DT)
	check(g.finale and p.infected and g.cure_time>0.,"committed dose crosses phase transition")
	for i in 86: g._physics_process(DT)
	check(not p.infected and g.cure_time==0.,"committed dose returns a human in the finale")
	p.change(true,true)
	g._camera(.2)
	check(g.can_evolve() and not g.arms._injector.visible,"finale E belongs to mother evolution")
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
