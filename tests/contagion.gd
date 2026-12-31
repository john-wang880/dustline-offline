extends "res://tests/astral.gd"

func apply_attack(attacker,defender):
	attacker._claw_target=defender
	attacker._claw_face=Vector3.FORWARD
	attacker._claw_form=defender._form
	attacker._resolve_claw()

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.lethal_claws=false
	g.hud.activate("claw_rule")
	check(g.lethal_claws and g.options.get_value("game","lethal_claws"),"menu persists lethal claws")
	for ultimate in [true,false]:
		g.ultimate=ultimate
		g.start()
		await physics_frame
		g.countdown=0.
		g.phased=true
		var p=g.player
		var a=g.fighters[1]
		p.position=g.DUEL_POS[0]
		a.position=p.position+Vector3.BACK*1.5
		a.change(true,true)
		p.protection=1.
		apply_attack(a,p)
		check(not p.infected and p.hp==100.,"spawn protection takes priority")
		p.protection=0.
		p.position.x+=.91
		apply_attack(a,p)
		check(not p.infected and p.hp==100.,"sidestep avoids infection")
		p.position.x-=.91
		g.strike(a,p,10.,false,"spore")
		check(not p.infected and p.hp==90.,"ranged damage unaffected")
		apply_attack(a,p)
		check(not p.infected and p.hp==90. and g.block_left==4,"personal serum absorbs the first real claw hit")
		for i in 4: apply_attack(a,p)
		check(not g.block_ready and p.hp==90.,"remaining four claw hits absorbed")
		p.change(false,true,true)
		p.protection=0.
		apply_attack(a,p)
		check(p.hero and p.hp==g.Fighter.HERO_LIFE-a.claw_damage(false),"hero takes ordinary damage")
		p.change(false)
		p.protection=0.
		a.change(true,false)
		apply_attack(a,p)
		check(p.infected and not p.alpha and a.stats[1]==1,"a committed close claw converts one survivor")
		check(p.protection==0. and g.weapon==3,"infection exposes the new mutant immediately and switches to claws")
		g.hud.activate("claw_rule")
		check(g.lethal_claws,"cannot change rules mid-match")
		g.go_menu()
	g.start(false,0,true)
	await physics_frame
	var p=g.player
	var a=g.fighters[1]
	a.change(true,true)
	a.position=p.position+Vector3.BACK*1.5
	p.protection=0.
	apply_attack(a,p)
	check(not p.infected and g.defeats==0 and p.hp==47.,"training keeps its hit windows")
	g.go_menu()
	g.hud.activate("claw_rule")
	g.hud.activate("block")
	g.start()
	await physics_frame
	p=g.player
	a=g.fighters[2]
	p.position=g.DUEL_POS[0]
	a.position=p.position+Vector3.BACK*1.5
	a.change(true)
	p.protection=0.
	apply_attack(a,p)
	check(not p.infected and p.hp==57.,"original nonlethal AI recovered")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
