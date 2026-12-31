extends "res://tests/astral.gd"

const Chart=preload("res://field_map.gd")

func dose():
	var p=g.player
	var m=g.fighters[1]
	var friend=g.fighters[2]
	var pos=p.position
	p.change(true)
	g.serum=15.
	g.clock=42.
	g.phased=true
	g.mag=[0,0]
	g.reserve=[0,0]
	g.use_action()
	for i in 119: g._local(DT)
	check(p.infected and not p.returning and g.serum==0.,"one dose, no cover before the last tick")
	g._local(DT)
	check(not p.infected and p.returning and p.concealed and p.protection==2.,"two full seconds on completion")
	check(p.position.distance_to(pos)>2. and not g.short_on_ammo() and g.weapon==0,"fresh pad and both weapons fully loaded")
	m.change(true,true)
	m.position=p.position+Vector3.RIGHT
	check(p.hidden_from(m) and not p.hidden_from(friend),"even a nearby mother loses the player, allies keep sight")
	m.foe=p
	m._plan()
	check(m.foe!=p,"planner discards concealed contact")
	g.shoot()
	check(not p.concealed and not p.hidden_from(m) and p.returning and g.mag[0]==g.stock[0]-1,"firing reveals but preserves movement and protection")
	for i in 119: p.tick(DT)
	g.strike(m,p,300.,false,"claws")
	check(not p.infected and p.protection>0. and p.returning,"immunity on tick 119")
	p.tick(DT)
	g.strike(m,p,300.,false,"claws")
	check(not p.infected and g.block_left==4 and not p.returning,"shield activates only on tick 120")
	for i in 4: g.strike(m,p,300.,false,"claws")
	check(not g.block_ready and not p.infected,"fifth charge consumed")
	g.strike(m,p,300.,false,"claws")
	check(p.infected and not p.returning and not p.concealed,"susceptible after fifth hit")
	p.redeploy()
	g.select_weapon(2)
	g.swipe(true)
	check(p.returning and not p.concealed,"blade attack breaks concealment")
	p.redeploy()
	p.tick(2.)
	check(not p.returning and not p.hidden_from(m) and not p.concealed,"no shot required for the cloak to expire")
	p.redeploy()
	p.change(false,true,true)
	check(p.hero and not p.concealed and not p.returning,"evolution resets cover")

func sight():
	var p=g.player
	var defector=g.fighters[5]
	p.change(true,true)
	defector.change(true)
	defector.redeploy()
	defector.draw_actor(g.clock)
	check(not defector.visible and not Chart.known(g,defector),"enemy cannot spot concealed bot on screen or tactical map")
	p.change(false)
	defector.draw_actor(g.clock)
	check(defector.visible and Chart.known(g,defector),"ally sees returning bot")
	p.change(true,true)
	g.bot_shot(defector,p,7.)
	defector.draw_actor(g.clock)
	check(not defector.concealed and defector.visible and Chart.known(g,defector),"bot gives itself away when it fires")

func speed():
	var p=g.player
	p.redeploy()
	var start=g.courses()[0].start
	var fighters=g.fighters
	g.fighters=[p]
	var measured=[]
	for attempt in 2:
		p.position=start+UP*4.
		p.velocity=Vector3.ZERO
		for j in 12: p.simulate(DT,Vector3.RIGHT,4.,false)
		measured.append(p.velocity.x)
		p.tick(2.)
	check(is_equal_approx(measured[0],5.) and is_equal_approx(measured[1],4.),"25 percent speed for return only")
	g.fighters=fighters

func run():
	await physics_frame
	seed(1319)
	g.set_physics_process(false)
	g.set_process(false)
	g.ultimate=true
	g.start()
	await _sync_navigation()
	dose()
	sight()
	speed()
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
