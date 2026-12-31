extends "res://tests/arsenal16.gd"

func check_motion():
	for source in ["A080","mounted","C002","grenade","cyclone","bot_round"]:
		primary.change(true)
		ready_for("A080")
		var origin=primary.position
		g.strike(g.player,primary,150.,false,source,g.player.position,"A080" if source=="mounted" else "")
		for i in 6: primary.simulate(DT,Vector3.ZERO,0.,false)
		var drift=(primary.position-origin)*Vector3(1,0,1)
		check(drift.length()<.001 and primary.push.is_zero_approx(),"stationary target holds position "+source)
		primary.velocity=Vector3.BACK*4.
		var forward=true
		for i in 6:
			var z=primary.position.z
			primary.simulate(DT,Vector3.BACK,4.,false)
			forward=forward and primary.position.z>z
		check(forward and primary.velocity.z>0. and primary.velocity.z<4.,"approach slows without reversing "+source)

func finish_with(id):
	primary.change(true)
	ready_for(id)
	reset(primary,1.76,1.)
	var cuts=g.knife_kills
	var score=g.player.merit()
	var hit_with_knife=Kit.ALT[id] in ["butt","bayonet"]
	var tag=id+(" ultimate" if g.ultimate else " classic")
	tap(R)
	advance(contact_ticks(id)-1)
	check(primary.hp==1. and g.knife_kills==cuts,"no credit during windup "+tag)
	advance(1)
	check(primary.hp==0. and primary.eliminated==hit_with_knife,"contact and elimination "+tag)
	check(g.feed[0].id==id and (g.feed[0].action=="斩杀")==hit_with_knife,"correct icon and kill type "+tag)
	check(g.attack_percent==(120 if hit_with_knife else 110),"attack gain "+tag)
	check(g.player.merit()-score==(40 if hit_with_knife else 10),"base points and finish bonus "+tag)
	check(g.knife_kills==cuts+int(hit_with_knife),"exactly one credit "+tag)
	if hit_with_knife:
		check(is_equal_approx(g.stamp_age(),-.1),"seal delay from contact "+tag)
		advance(6)
		check(g.stamp_age()==0.,"seal starts 100 ms after contact "+tag)
	primary.tick(5.)
	check((primary.hp<=0.)==hit_with_knife and (primary.respawn>0.)==hit_with_knife,"five-second revival check "+tag)
	# Fire the very same gun while the attachment remains the last active
	# alternate. A bullet must not inherit the finish or refresh the timer.
	var last=g.slash_time
	primary.change(true)
	ready_for(id)
	primary.hp=1.
	g.shoot()
	check(primary.hp==0. and not primary.eliminated and g.knife_kills==cuts+int(hit_with_knife),"normal bullet kill "+tag)
	check(g.slash_time==last and g.attack_percent==110,"ordinary bullet credit "+tag)
	primary.tick(5.)
	check(primary.hp>0. and primary.respawn==0.,"revival after gunfire "+tag)

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	g.phased=true
	g.countdown=0.
	seed(5129)
	g.ballistics.rng.seed=63
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	check_motion()
	for ultimate in [false,true]:
		g.ultimate=ultimate
		var start=g.knife_kills
		for id in Kit.ENTRIES:
			if Kit.ALT.get(id,"") in g.skills.MELEE: finish_with(id)
		check(g.knife_kills-start==20,"five stocks and fifteen bayonets")
	g.clock+=5.
	var prior=g.blade_streak
	for id in ["A080","B006"]:
		primary.change(true)
		ready_for(id)
		reset(primary,1.76,1.)
		tap(R)
		advance(contact_ticks(id)+6)
		check(g.blade_streak==prior+(1 if id=="A080" else 2) and g.stamp_age()==0.,"mixed finish refreshes the seal "+id)
	g.practice=true
	primary.change(true)
	ready_for("A080")
	reset(primary,1.76,1.)
	tap(R)
	advance(contact_ticks("A080")+6)
	check(g.feed[0].action=="斩杀" and not primary.eliminated and primary.respawn>0.,"training keeps the stamp and allows respawn")
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
