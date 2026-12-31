extends "res://tests/inventory.gd"
const DT=1./60.

func charge(distance):
	var a=g.fighters[1]
	var p=g.player
	for i in 260:
		if a.position.distance_to(p.position)<=distance: break
		g._physics_process(DT)
	expect(a.guard_time>0 and a.protection==0 and a.run_time==0.,"target shielding at normal pace")
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_RIGHT
	event.pressed=true
	g._input(event)
	g._physics_process(DT)
	event.pressed=false
	g._input(event)
	for i in 18: g._physics_process(DT)

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.equip(2)
	for city in [true,false]:
		g.change_map(not city,city)
		g.start(false,0,true)
		await physics_frame
		key(KEY_Z)
		await physics_frame
		expect(g.duel and g.rush_drill and g.weapon==2 and g.fighters[1].alpha,"training toggle")
		for j in 65: g._physics_process(DT)
		expect(g.fighters[1].protection==0. and g.fighters[1].position.distance_to(g.DUEL_POS[1])<.06,"ready before dash")
		charge(3.4)
		expect(g.cuts_stopped==1 and g.player.hp==100. and g.drill_hint.contains("无伤"),"clean intercept")
		expect(g.fighters[1].guard_time>0. and g.fighters[1].stunned<=0.,"heavy strike does not strip rush")
		key(KEY_T)
		await physics_frame
		expect(g.cuts_stopped==1 and g.rush_drill,"retry retains challenge")
		charge(1.77)
		expect(g.cuts_stopped==1 and g.player.hp<100. and g.drill_hint.contains("受伤"),"trade is not a clean stop")
		key(KEY_T)
		await physics_frame
		charge(5.7)
		expect(g.cuts_stopped==1 and g.fighters[1].guard_time>0. and g.drill_hint.contains("挥空"),"early swing")
		for j in 185:g._physics_process(DT)
		expect(g.defeats>=1 and g.fighters[1].alpha,"challenge resets on infection")
		key(KEY_Z)
		expect(not g.rush_drill and not g.fighters[1].alpha,"back to regular sparring")
		g.go_menu()
	g.start()
	expect(not g.rush_drill and g.cuts_stopped==0,"no challenge state in live match")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
