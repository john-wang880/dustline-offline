extends "res://tests/finale.gd"

func strike_right():
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_RIGHT
	e.pressed=true
	g._input(e)
	g._local(DT)
	e.pressed=false
	g._input(e)

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.bags[2][2]="knife" # Fixed 300 ms contact for frame-accurate parry cases.
	g.equip(2)
	g.start(false,0,true)
	await physics_frame
	var a=g.fighters[1]
	var p=g.player
	g.clock=2.
	p.protection=0.
	a.change(true)
	a.rush()
	check(a.guard_time==0. and a.run_time>0.,"ordinary dash is movement only")
	a.change(true,true)
	a.position=p.position+Vector3.FORWARD*1.625
	a.protection=0.
	a.rush()
	var hp=a.hp
	g.strike(p,a,100.,false,"carbine")
	check(is_equal_approx(hp-a.hp,68.) and a.guard_time>1.,"rifle mitigated")
	g.heavy=true
	g.strike(p,a,100.,false,"mounted")
	check(is_equal_approx(hp-a.hp,136.) and a.guard_time>1. and g.knife_kills==0,"mounted blade does not break rush")
	g.heavy=false
	g.strike(p,a,100.,false,"knife")
	check(is_equal_approx(hp-a.hp,204.) and a.run_time>0.,"light slash does not break rush")
	a.hp=hp
	g.shoot_time=0.
	g.yaw=PI
	strike_right()
	g._local(.31)
	check(a.hp==hp and a.guard_time>0.,"miss leaves rush active")
	g._local(.56)
	g.yaw=0.
	g.pitch=-.14
	a.push=Vector3.ZERO
	a.position=p.position+Vector3.FORWARD*1.43
	a.cooldown=0.
	a.tick(DT)
	check(a._claw_target==p,"enemy committed to a swipe")
	strike_right()
	g._local(.289)
	check(a.hp==hp and a._claw_target==p and g.windup>0.,"winding up cannot parry")
	g._local(.012)
	check(is_equal_approx(hp-a.hp,881.5) and a.guard_time==0. and a.run_time==0.,"contact deals full heavy damage and cancels movement")
	check(a._claw_target==null and a.stunned>.20 and a.special>0.,"rush interrupted without refund")
	for j in 11: a.tick(DT)
	check(p.hp==p.max_hp and a.cooldown>0.,"cancelled swing remains harmless")
	for j in 90:
		a.tick(DT)
		if p.hp<p.max_hp:break
	check(p.hp<p.max_hp,"claws can attack again after a fresh windup")
	g.go_menu()
	g.start()
	g.clock=1.
	p=g.player
	p.change(true,true)
	g.power()
	check(p.run_time==6. and p.guard_time==6. and p.special==16.,"mother skill")
	p.tick(.51)
	var left=p.guard_time
	g.power()
	check(p.guard_time==left,"cannot refresh by spamming F")
	p.tick(5.51)
	check(p.guard_time==0. and p.run_time==0. and p.special>9.,"ward and speed expire together, cooldown remains")
	p.change(false)
	check(p.run_time==0 and p.guard_time==0,"new form resets skill")
	g.go_menu()
	await exchange()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func exchange():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.equip(2)
	for distance in [5.2,3.15,2.7,1.53]:
		g.start(false,0,true)
		await physics_frame
		g.clock=2.
		var a=g.fighters[1]
		var p=g.player
		p.protection=0.
		a.change(true,true)
		a.position=p.position+Vector3.FORWARD*distance
		a.protection=0.
		a.cooldown=0.
		a.velocity=Vector3.BACK*6.68
		a.rush()
		g.shoot_time=0.
		g.yaw=0.
		g.pitch=-.14
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_RIGHT
		e.pressed=true
		g._input(e)
		var attack=-1
		var cut=-1
		var hurt=-1
		for i in 32:
			g._physics_process(DT)
			if i==0:
				e.pressed=false
				g._input(e)
			if a._claw_target!=null and attack<0:attack=i+1
			if a.guard_time==0. and cut<0: cut=i+1
			if p.hp<p.max_hp and hurt<0: hurt=i+1
		if distance>5.:
			check(cut<0 and a.hp==a.max_hp,"early swing misses the approaching mother")
		elif distance>3.:
			check(attack>0 and cut==19 and hurt<0,"claw starts at %d, held knife interrupts at tick %d"%[attack,cut])
		elif distance>2.:
			check(attack>0 and hurt==cut and cut==19 and p.hp==47,"claw and heavy can trade hits")
		else:
			check(attack==1 and hurt<cut and cut==19 and p.hp==47,"late swing cannot undo earlier damage")
	g.go_menu()
