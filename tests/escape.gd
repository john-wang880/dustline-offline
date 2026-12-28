extends "res://tests/outpost.gd"

const MASK=Vector3(1,0,1)
var p
var f
var ally
var all
var a=Vector3(-2.986,3.65,7.414)
var b=Vector3(1.174,4.24,7.414)

func _setup(start:Vector3,face:Vector3,distance:float=.99,side:float=0.):
	g.ordnance.clear()
	g.fighters=[p,f]
	f.change(false)
	f.hp=41.
	f.protection=0.
	f.velocity=Vector3.ZERO
	f.position=start-face*distance+face.cross(UP)*side+UP*.023
	p.change(true)
	p.protection=0.
	p.position=f.position-face*3.66
	for i in 10: f.simulate(DT,Vector3.ZERO,0.,false)
	f.guard=f.position
	f.foe=p
	f.aim=true
	f.think=1.
	return f.position.y>start.y-.06 and f.has_footing()

func _cross(start:Vector3,goal:Vector3,face:Vector3,depth:float,side:float)->bool:
	if not _setup(start,face,depth,side): return false
	var e=f.escape
	var before=e.arrived
	var launches=e.launched
	if not e.drive(f,DT) or e.exit.distance_to(goal)>.1: return false
	var highest=f.position.y
	var raised=0.
	var speed=0.
	var fastest=0.
	for t in 165:
		if not e.state: break
		var last=f.position
		e.drive(f,DT)
		highest=maxf(highest,f.position.y)
		raised=maxf(raised,f.tuck_ratio)
		fastest=maxf(fastest,last.distance_to(f.position))
		speed=maxf(speed,((last-f.position)*MASK).length()/DT)
	var rise=f.jump_speed()*f.jump_speed()/(2.*f.GRAVITY)
	var need=goal.y-start.y>rise
	var expect=rise+(f.TUCK_HEIGHT if need else 0.)
	var plausible=absf(highest-start.y-expect)<.025 and fastest<.23 and speed<f.RIFLE_PACE*1.38+.01
	plausible=plausible and is_equal_approx(raised,float(need)) and f.tuck_ratio<=.001
	return plausible and e.arrived==before+1 and e.launched==launches+1 and f.has_footing() and f.guard.distance_to(f.position)<.65 and absf(f.position.y-goal.y)<.03

func _directions():
	var count=0
	var total=0
	# Isolate the decision at a fork so both branches can be exercised.
	# Colliders, acceleration, crouch and available ground stay intact.
	var routes=g.map.connections
	for link in routes.values():
		if link.kind!="gap": continue
		g.map.connections={1:link}
		for forward in [true,false]:
			var start=link.a if forward else link.b
			var goal=link.b if forward else link.a
			var face=((goal-start)*MASK).normalized()
			var route="%s to %s"%[start,goal]
			var attempts=0
			var successes=0
			var prev=f.escape.launched
			for d in [.35,.99,1.59]:
				for side in [-.49,0.,.49]:
					attempts+=1
					if _cross(start,goal,face,d,side): successes+=1
			count+=1
			total+=successes
			check(successes>=3 and successes==f.escape.launched-prev,route+" controlled landings %d/%d"%[successes,attempts])
	g.map.connections=routes
	check(count==26 and total>=217,"roof crossings in both directions %d"%total)

func _hero_tuck():
	var start=Map.Sundial.PATHS[0][0]
	_setup(start,Vector3.FORWARD)
	p.position.y=3.65
	var e=f.escape
	var before=e.arrived
	for i in 72:
		f.tick(DT)
		if e.state==e.AIRBORNE and f.tuck_ratio>.95: break
	var height=f.position.y
	check(e.retract and e.state==e.AIRBORNE and f.tuck_ratio>.95,"midair tuck on the tall canopy")
	f.evolve()
	check(f.hero and e.state==e.AIRBORNE and f.tuck_ratio>.95 and is_equal_approx(f.position.y,height),"no pop when the guard evolves")
	for i in 64:
		f.tick(DT)
		if not e.state: break
	check(e.arrived==before+1 and f.has_footing() and absf(f.position.y-Map.Sundial.SHADE.y)<.04 and f.tuck_ratio<.01,"stand on the upper deck")

func _guards():
	var e=f.escape
	var east=Vector3.RIGHT
	_setup(a,east)
	f.hp=f.max_hp
	p.position.x-=1.6
	check(not e.drive(f,DT),"single threat outside pressure range")
	f.cooldown=1.39
	e.next=0.
	check(e.drive(f,DT) and e.state==e.LINE_UP,"move while reloading")
	_setup(a,east)
	ally.change(false)
	ally.position=b+east*.3
	g.fighters.append(ally)
	check(not e.drive(f,DT),"does not land on teammate")
	ally.position+=east*1.38
	ally.change(true)
	e.next=0.
	check(not e.drive(f,DT),"visible hostile on landing")
	_setup(a,east)
	var screen=p.position.lerp(f.position,.5)+UP*1.33
	g.ordnance.detonate(g,screen,"smoke")
	g.ordnance.tick(g,.25)
	check(not e.drive(f,DT),"no response to an unseen target")
	_setup(a,east)
	f.change(false,true,true)
	f.protection=0.
	f.hp=75.
	f.foe=p
	f.aim=true
	f.tactics.action=f.tactics.CUT
	check(not e.drive(f,DT),"keep a committed heavy swing")
	_setup(a,east)
	check(e.drive(f,DT),"line up")
	f.interrupt(.24)
	check(not e.state and f.stunned>0.,"interrupt on foot")
	_setup(a,east)
	for i in 60:
		e.drive(f,DT)
		if e.state==e.SPRINT: break
	ally.change(true)
	ally.position=b+east*.3
	g.fighters.append(ally)
	for i in 28:
		if not e.state:break
		e.drive(f,DT)
	check(not e.state and f.has_footing() and e.next>0.,"recheck landing before takeoff")
	_setup(a,east)
	var before=e.arrived
	for i in 76:
		f.tick(DT)
		if e.state==e.AIRBORNE: break
	var velocity=f.velocity
	check(e.state==e.AIRBORNE and velocity.y>7.,"ordinary bot commits to a jump")
	f.evolve()
	check(f.hero and e.state==e.AIRBORNE and f.velocity==velocity,"retain trajectory on hero change")
	for i in 90:
		f.tick(DT)
		if e.state==0: break
	check(e.arrived==before+1 and f.has_footing() and f.guard.distance_to(b)<.5 and e.next>4.,"new post and cooldown")
	_setup(a,east)
	for i in 80:
		e.drive(f,DT)
		if e.state==e.AIRBORNE: break
	f.change(true)
	check(f.infected and not e.state,"infection cancels a guard's plan")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	g.initial_team=0
	g.start()
	g.phased=true
	all=g.fighters
	p=g.player
	f=all[1]
	ally=all[2]
	_directions()
	_guards()
	_hero_tuck()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
