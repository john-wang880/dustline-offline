extends "res://tests/arsenal16.gd"

func press_f():
	var e=InputEventKey.new()
	e.keycode=KEY_F
	e.physical_keycode=KEY_F
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	for id in ["A033","A127","B006","A030"]:
		ready_for(id)
		var slot=g.weapon
		g.mag[slot]=2
		var spare=g.reserve[slot]
		press_f()
		check(g.free_fire() and g.boost==5.5 and g.player.special==22.,"power "+id)
		tap(L)
		check(g.recoil>0. and g.mag[slot]==2 and g.reserve[slot]==spare,"shot costs nothing "+id)
		advance(328)
		check(g.free_fire() and g.boost<.018,"still enabled at 329 "+id)
		press_f()
		advance(1)
		check(not g.free_fire() and g.boost==0.,"expires at 330 without refresh "+id)
		tap(L)
		check(g.mag[slot]==1 and g.reserve[slot]==spare,"normal cost restored "+id)
	for id in ["A086","A101","A124"]:
		ready_for(id)
		g.mag[0]=0
		g.reserve[0]=0
		var pair=g.ballistics.hands(id,0)
		press_f()
		mouse(L,true)
		mouse(R,true)
		advance(1)
		check(g.arms.hand_fired==0 and g.recoil>0. and g.reload_time==0.,"both empty hands fire "+id)
		mouse(L,false)
		mouse(R,false)
		check(pair.rounds==Vector2i.ZERO and g.mag[0]==0,"no phantom rounds "+id)
	ready_for("A033")
	g.mag[0]=0
	g.reserve[0]=6
	press_f()
	tap(L)
	check(g.mag[0]==0 and g.reserve[0]==6 and g.reload_time==0. and g.recoil>0.,"can shoot while empty")
	g.select_weapon(1)
	advance(60)
	var count=g.mag[1]
	tap(L)
	check(g.recoil>0. and g.mag[1]==count,"persists across sidearm switch")
	g.select_weapon(0)
	advance(270)
	tap(L)
	check(g.reload_time>0. and g.mag[0]==0,"empty again after expiry")
	ready_for("A113")
	g.skills.energy.A113=1.
	press_f()
	check(not g.free_fire() and g.skills.dragon==8.,"dedicated F still has priority")
	ready_for("A033")
	press_f()
	g.player.change(true,true)
	check(not g.free_fire() and g.boost==0.,"ends on infection")
	press_f()
	check(g.player.guard_time==3. and g.player.run_time==0.,"mother F is ward only")
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
