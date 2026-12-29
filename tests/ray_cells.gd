extends "res://tests/astral.gd"

var p

func advance(count:int):
	for i in count:
		g.clock+=DT
		p.tick(DT)
		g._local(DT)
		g._update_items(DT)

func trigger(pressed:bool):
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=pressed
	g._input(e)

func run():
	await physics_frame
	seed(88)
	g.set_process(false)
	g.set_physics_process(false)
	g.select_arena("depot")
	g.ultimate=true
	g.start()
	await _sync_navigation()
	p=g.player
	g.finale=true
	g.phased=true
	g.clock=148.
	g.countdown=0.
	p.position=g.DUEL_POS[0]
	p.change(true,true,true)
	p.protection=0.
	g.select_weapon(5)
	g.pitch=.88
	g.yaw=0.
	advance(18)
	check(p.ray_cells==20 and g.weapon==5,"full reservoir after transformation")
	trigger(true)
	advance(13)
	check(g.windup>0. and p.ray_cells==20,"charging is free")
	g.select_weapon(3)
	trigger(false)
	advance(39)
	check(g.windup==0. and p.ray_cells==20,"cancelled cast costs no energy")
	g.select_weapon(5)
	advance(16)
	trigger(true)
	var record=[]
	var valid=true
	for t in 900:
		var prev=p.ray_cells
		advance(1)
		if p.ray_cells<prev:
			record.append(t)
			if prev-p.ray_cells!=1: valid=false
		if p.ray_cells<0 or p.ray_cells>20: valid=false
		if p.ray_cells==0: break
	check(valid and record.size()==20 and p.ray_cells==0,"one cell consumed per pair, cannot underflow")
	print("HELD ",record)
	var intervals=true
	for i in range(1,record.size()):
		if record[i]-record[i-1]!=33: intervals=false
	check(intervals,"stable held-fire cadence")
	advance(59)
	check(p.ray_cells==0 and g.windup==0.,"no pulse before regeneration")
	trigger(false)
	advance(1)
	check(p.ray_cells==1 and g.windup==0.,"one cell after sixty idle ticks")
	g.select_weapon(3)
	advance(61)
	check(p.ray_cells==2,"recharging with claws equipped")
	var balance=p.cell_progress
	g.pause()
	g._physics_process(4.)
	check(p.ray_cells==2 and p.cell_progress==balance,"pause does not generate free cells")
	g.resume()
	p.tick(22.)
	check(p.ray_cells==20 and p.cell_progress==0.,"filling stops at capacity")
	g.select_weapon(5)
	trigger(true)
	trigger(false)
	advance(37)
	check(g.windup==0. and p.ray_cells==19 and g.missiles.cooldown>1.,"tap during draw buffers one shot")
	g.select_weapon(3)
	g.select_weapon(5)
	advance(31)
	check(g.missiles.cooldown>0. and p.ray_cells==19,"quick switch cannot refill or bypass lockout")
	p.change(true,true,true)
	check(p.ray_cells==20 and p.cell_progress==0. and g.weapon==3,"fresh life resets")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
