extends "res://tests/trials.gd"

var p
var f
var all

func _settle(tuck:bool):
	for i in 15: p.simulate(DT,Vector3.ZERO,0.,false,tuck)

func _corner():
	# The first 1.22 m box at the weaving house. See across its short side,
	# crouch, then stand again without moving either actor in the plane.
	p.change(false)
	f.change(true)
	f.protection=0.
	p.protection=0.
	p.position=Vector3(-8.64,.02,17.63)
	f.position=Vector3(-4.04,.02,17.63)
	_settle(false)
	var head=g._eye()
	var feet=p.position
	f._plan()
	check(f.aim and f.foe==p and g.clear(f.upper(1.42),p.upper()),"can see a standing human over the box")
	_settle(true)
	f._plan()
	check(not f.aim and not g.clear(f.upper(1.42),p.upper()),"cover conceals a lowered torso")
	check(p.position.distance_to(feet)<.006 and absf(head.y-g._eye().y-p.TUCK_HEIGHT)<.005,"crouching lowers the camera, not the floor")
	_settle(false)
	f._plan()
	check(f.aim and head.distance_to(g._eye())<.005,"stand up and restore line of sight")
	f.change(false)
	p.change(true)
	f.position=Vector3(-8.64,.02,17.63)
	p.position=Vector3(-4.04,.02,17.63)
	check(g.hud.chart.known(g,f),"standing guard on radar")
	for i in 7: f._set_tuck(DT,true,true)
	check(not g.hud.chart.known(g,f),"concealed guard off radar")

func _jump():
	p.change(false)
	f.change(false)
	p.position=Vector3(1.,.02,20.3)
	f.position=Vector3(-1.,.02,20.3)
	p.velocity=Vector3.ZERO
	f.velocity=Vector3.ZERO
	for i in 46:
		p.simulate(DT,Vector3.ZERO,0.,i==8,i>=13)
		f.simulate(DT,Vector3.ZERO,0.,i==8,false,true)
		if i<13: continue
		check(absf(p.upper(1.65).y-f.upper(1.65).y)<.005,"continuous head height frame %d"%i)
		check(absf(p.upper().y-f.upper().y)<.005,"continuous chest path frame %d"%i)
		if i==28:check(absf(p.position.y-f.position.y-p.TUCK_HEIGHT)<.005,"raised soles gain the intended clearance")

func _spore(tuck:bool,height:float,hit:bool):
	g.missiles.clear()
	p.change(false,true,true)
	p.position=Vector3(0.,.021,20.3)
	p.velocity=Vector3.ZERO
	p.protection=0.
	f.change(true,true,true)
	f.position=Vector3(-3.,.021,20.3)
	f.protection=0.
	_settle(tuck)
	var original=p.hp
	var at=f.position+UP*height
	g.missiles._launch(g,f,at,Vector3.RIGHT,g.missiles._seed(g,at))
	for i in 16: g.missiles.tick(g,DT)
	check((p.hp<original)==hit,"spore at %.2f m against %s"%[height,"crouching" if tuck else "standing"])
	g.missiles.clear()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	g.initial_team=0
	g.start()
	g.phased=true
	all=g.fighters
	p=all[0]
	f=all[1]
	g.fighters=[p,f]
	_corner()
	_jump()
	for tucked in [false,true]:
		_spore(tucked,1.795,not tucked)
		_spore(tucked,1.04,true)
		_spore(tucked,.17,true)
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
