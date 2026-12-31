extends "res://tests/arsenal16.gd"

func scatter():
	ready_for("A093")
	var spec=Kit.GUNS.A093
	var n=g.stock[0]
	check(spec.attachment.count==5 and spec.attachment.stock==4 and g.aux.amount("A093")==4,"5 pellets x 4 charges")
	reset(primary,2.)
	tap(R)
	check(g.missiles.active.is_empty() and g.mag[0]==n and g.aux.amount("A093")==3,"scatter keeps the rifle magazine")
	check(is_equal_approx(primary.hp,8000.) and rear.hp==9000.,"single 1000 point near volley, no wall or body penetration")
	advance(45)
	g.select_weapon(1)
	advance(8)
	g.select_weapon(0)
	advance(12)
	tap(R)
	check(g.aux.amount("A093")==3,"rest survives switch")
	advance(26)
	reset(primary,2.)
	tap(R)
	check(g.aux.amount("A093")==2 and primary.hp==8000.,"ready next volley")
	g.full_ammo()
	check(g.aux.amount("A093")==4,"grenade pickup restores independent charges")
	for id in ["A051","A083"]:
		ready_for(id)
		tap(R)
		check(g.missiles.active.size()==1 and g.missiles.active[0].damage==(391. if id=="A083" else 610.),"projectile power "+id)
		check(g.aux.amount(id)==4 and g.mag[0]==g.stock[0],"independent 5-round launcher "+id)

func rapid():
	ready_for("B022")
	var span=Kit.GUNS.B022.reload
	g.mag[1]=1
	g.reload_gun()
	check(is_equal_approx(g.reload_max,span),"tactical reload is normal")
	advance(143)
	check(g.mag[1]==16 and not g.ballistics.first_reload_used.has("B022"),"tactical reload preserves the opportunity")
	g.full_ammo()
	var spare=g.reserve[1]
	g.mag[1]=0
	g.reload_gun()
	check(is_equal_approx(g.reload_max,span*.65),"first empty reload is faster")
	advance(40)
	g.select_weapon(0)
	g.select_weapon(1)
	g.reload_gun()
	check(is_equal_approx(g.reload_max,span*.65),"interruption does not consume first-empty perk")
	advance(86)
	check(g.mag[1]==0,"first magazine is not loaded too early")
	advance(1)
	check(g.mag[1]==16 and g.reserve[1]==spare-16 and g.ballistics.first_reload_used.get("B022",false),"one successful accelerated refill")
	g.mag[1]=0
	g.reload_gun()
	check(is_equal_approx(g.reload_max,span),"second empty reload is normal")
	g.full_ammo()
	check(g.reload_time==0. and g.mag[1]==16,"supply interrupts safely")

func recycle():
	ready_for("B019")
	var spare=g.reserve[1]
	g.mag[1]=1
	tap(L)
	check(g.mag[1]==0 and g.reload_time>1.97 and g.shoot_time>1.97,"flintlock and refill begin together")
	advance(119)
	check(g.mag[1]==0 and g.reload_time>0.,"last tick before refill")
	advance(1)
	check(g.mag[1]==5 and g.reserve[1]==spare-5 and g.reload_time==0. and g.shoot_time==0. and not g.ballistics.reserve_time.has("B019"),"last shot loads five in exactly one cycle")
	g.mag[1]=1
	tap(L)
	advance(23)
	g.select_weapon(2)
	advance(59)
	g.select_weapon(1)
	advance(37)
	check(g.mag[1]==0 and g.reload_time>0.,"holstering cannot skip recovery")
	advance(1)
	check(g.mag[1]==5 and g.reserve[1]==spare-10,"holstering cannot double the final reload")
	ready_for("B028")
	spare=g.reserve[1]
	check(Kit.GUNS.B028.feed=="stream","pneumatic feed")
	g.mag[1]=1
	mouse(L,true)
	advance(55)
	mouse(L,false)
	advance(1)
	check(g.mag[1]==6 and g.reserve[1]==spare-6 and g.reload_time<=0.,"snow launcher auto-loads on release")
	g.mag[1]=1
	g.reserve[1]=3
	g.shoot_time=0.
	g.shoot()
	check(g.mag[1]==3 and g.reserve[1]==0,"last partial group")
	g.mag[1]=0
	g.reload_gun()
	check(g.mag[1]==0 and g.reserve[1]==0 and g.reload_time<=0.,"dry feed stays empty")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	seed(5129)
	g.ballistics.rng.seed=63
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	scatter()
	rapid()
	recycle()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
