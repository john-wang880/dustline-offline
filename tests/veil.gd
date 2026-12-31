extends "res://tests/astral.gd"

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.start()
	for i in 8: await physics_frame
	var all=g.fighters
	var p=g.player
	var a=all[3]
	g.fighters=[p,a]
	p.change(true)
	p.protection=0.
	p.position=Vector3(1.,0,5.)
	a.position=Vector3(1.,0,-5.)
	a.guard=a.position
	a.change(false)
	a.protection=0.
	a.cooldown=0.
	a._plan()
	check(a.aim and a.foe==p,"rifleman acquired exposed player")
	var center=Vector3(1.,.14,0.)
	g.ordnance.detonate(g,center,"smoke")
	g.ordnance.tick(g,.25)
	var eyes=p.position+UP*1.48
	var chest=a.position+UP*1.2
	check(g.clear(eyes,chest) and not g.sightline(eyes,chest),"opaque for eyes, transparent for bullets")
	check(not g.hud.chart.known(g,a),"regular player loses the map dot")
	check(g.sightline(eyes+UP*3.65,chest+UP*3.65),"smoke on the street does not hide elevated defenders")
	check(g.sightline(eyes+Vector3.LEFT*5.3,chest+Vector3.LEFT*5.3),"open flank stays visible")
	var ammo=a.ammo
	a.tick(DT)
	check(not a.aim and a.ammo==ammo,"screen arrives after target acquisition, before shot")
	for i in 102: a.tick(DT)
	check(a.ammo==ammo and p.hp==p.max_hp,"no tracking the player through the cloud")
	g.ordnance.tick(g,5.76)
	for i in 20: a.tick(DT)
	check(a.ammo<ammo and a.aim and g.hud.chart.known(g,a),"fire resumes when the cloud clears")

	p.change(false)
	p.protection=0.
	a.change(true)
	a.protection=0.
	a.position=Vector3(1.,0,-5.)
	a._plan()
	var seen=p.position
	g.ordnance.detonate(g,center,"smoke")
	p.position.x-=2.
	a.tick(DT)
	check(a.foe==null and a.destination==seen,"last sighting retained, hidden motion not revealed")
	a.time_alive+=1.8
	a._plan()
	check(a.destination==center and a.foe==null,"contact expires and mutant searches smoke")
	a.change(true,true,true)
	a.time_alive=8.
	a.protection=0.
	a._plan()
	g.missiles.prepare(g,a)
	check(a.destination==p.position and not a.aim and g.missiles.casting.is_empty(),"mother retains radar but no ranged lock")
	check(g.hud.chart.known(g,a),"mother radar keeps its exception")
	g.ordnance.clear()
	a._plan()
	g.missiles.prepare(g,a)
	check(a in g.missiles.casting,"reacquisition allows charging")
	g.ordnance.detonate(g,center,"smoke")
	g.missiles._casts(g)
	check(g.missiles.casting.is_empty(),"smoke also interrupts charge")
	a.change(true)
	p.position=Vector3(1.,0,.72)
	a.position=Vector3(1.,0,-.72)
	a.velocity=Vector3.ZERO
	a.protection=0.
	a.cooldown=0.
	for i in 11: a.tick(DT)
	check(p.hp<100. or g.block_left<g.PERSONAL_CHARGES,"claws work at physical contact in smoke")
	g.fighters=all
	g.go_menu()
	check(g.ordnance.clouds.is_empty(),"out of match all screens are gone")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
