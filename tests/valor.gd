extends "res://tests/astral.gd"

func award_case(amount,wait):
	g.start()
	g.phased=true
	g.clock=20.
	var p=g.player
	var f=g.fighters[1]
	var a=g.fighters[2]
	f.change(true)
	f.protection=0.
	g.strike(p,f,amount*.5,false,"A033")
	g.strike(p,f,amount*.5,false,"B009")
	g.clock+=wait
	g.strike(a,f,8000.,false,a.gun)
	check(g.attack_percent==100 and a.stats[0]==1,"assist %d after %.2f seconds"%[amount,wait])
	check(p.stats[0]==0 and g.combo==0 and g.feed.is_empty() and g.reports.size()==1 and g.reports[0].killer==a.title,"no extra kill or combo for assisting")
	f.change(true)
	f.protection=0.
	g.strike(a,f,5000.,false,a.gun)
	check(g.attack_percent==100,"bot kills never change team attack")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.ultimate=false
	await physics_frame
	# Exactly 25% of the default runner's 3000 hit points.
	award_case(750.,7.99)
	award_case(748.,1.)
	award_case(750.,8.01)
	g.start()
	g.phased=true
	g.clock=21.
	var p=g.player
	var f=g.fighters[2]
	f.change(true)
	f.protection=0.
	g.strike(p,f,2249.,false,"A033")
	g.strike(p,f,1.,false,"A033")
	check(g.attack_percent==100,"2250 damage no longer awards power")
	g.strike(p,f,50000.,false,g.blade)
	check(g.attack_percent==100 and g.knife_kills==1,"knife grants points only")
	f.change(true,true)
	f.protection=0.
	g.strike(p,f,4500.,false,"A033")
	check(g.attack_percent==100 and not g.can_evolve(),"no hidden damage awards")
	for idx in [1,3,4,5,6,7]:
		var victim=g.fighters[idx]
		victim.change(false)
		victim.protection=0.
		g.strike(f,victim,300.,false,"claws")
		check(victim.infected and g.attack_percent==100+25*f.stats[1],"one conversion per step "+str(f.stats[1]))
	check(g.attack_percent==250 and g.can_evolve(),"six infections fill the meter")
	g.use_action()
	p.hp=1500.
	var start=p.hp
	g.heavy=true
	g.strike(p,f,550.,false,g.blade)
	check(p.hero and p.hp==start+g.Valor.DRAIN and f.stunned>0.,"hero knife drains health and interrupts a swipe")
	g.switch_hero_kit(1)
	g.strike(p,f,600.,false,g.blade)
	check(p.hp==start+g.Valor.DRAIN,"only the knife has on-hit recovery")
	g.strike(p,f,30000.,false,g.blade)
	check(p.hp==start+g.Valor.DRAIN+g.Valor.HERO_FINISH and g.attack_percent==250,"execution restores health and gauge is capped")
	g.go_menu()
	g.ultimate=true
	award_case(1000.,2.)
	g.start()
	p=g.player
	f=g.fighters[1]
	f.change(true,true)
	f.protection=0.
	g.phased=true
	g.strike(p,f,5500.,false,"A033")
	check(g.attack_percent==100 and not g.can_evolve(),"ultimate preserves the final-phase rule")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
