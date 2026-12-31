extends "res://tests/astral.gd"

const H=preload("res://hero_tactics.gd")
const HIT_FRAME=ceili(H.CUT_HIT/DT)
var a
var p
var all
var h
var body

func _setup(distance:float):
	g.missiles.clear()
	g.ordnance.clear()
	g.fighters=[p,a]
	g.ultimate=true
	g.finale=true
	g.phased=true
	g.remain=32.
	g.clock=65.
	a.change(false,true,true)
	a.protection=0.
	a.stats=[0,0,0]
	a.velocity=Vector3.ZERO
	a.position=Vector3(1.,.01,-distance*.5)
	a.guard=a.position
	a.rotation.y=PI
	p.change(true,true,true)
	p.protection=0.
	p.velocity=Vector3.ZERO
	p.stats=[0,0,0]
	p.position=Vector3(1.,.01,distance*.5)

func _step(count:int=1):
	for i in count:
		g.clock+=DT
		a.tick(DT)
		g.missiles.tick(g,DT)

func _wait_action(action:int):
	for i in 170:
		if h.action==action: return true
		_step()
	return false

func warning():
	return g.hud.incoming(p,root.get_visible_rect().size)

func _approach():
	for ultimate in [false,true]:
		_setup(10.)
		g.ultimate=ultimate
		var rounds=a.ammo
		_step(45)
		check(h.mode==H.SWORD and h.action!=H.SIGHT and not h.carries,"hero takes only sword into battle")
		check(a.ammo==rounds and g.missiles.active.is_empty() and h.shots==0,"out of reach, no gun or launcher")
		check(h.threat(a,p)<0. and p.hp==p.max_hp,"no damage at distance")
		check(_wait_action(H.CUT) and p.position.distance_to(a.position)<H.STRIKE_RADIUS+.1,"close to real sword range")
		g.cam.position=g._eye()
		g.cam.look_at(a.position+UP*1.2)
		_step(8)
		check(not warning().is_empty(),"sword warning during visible wind-up")
		g.cam.rotation.y+=PI
		check(warning().is_empty(),"no warning behind player")
		g.cam.look_at(a.position+UP*1.2)
		g.ordnance.detonate(g,(a.position+p.position)*.5,"smoke")
		g.ordnance.tick(g,.26)
		check(warning().is_empty(),"no cue through smoke")
		var facing=h.face
		p.position+=Vector3.RIGHT*5.6
		_step(24)
		check(h.face==facing and p.hp==p.max_hp and a.ammo==rounds,"evade fixed sword arc")

func _interruptions():
	_setup(2.74)
	check(_wait_action(H.CUT),"draw sword on close threat")
	a.interrupt(.73)
	_step(39)
	check(p.hp==p.max_hp and p.shield==180. and h.action==H.IDLE,"cancel sword before contact")
	_setup(2.78)
	check(_wait_action(H.CUT),"commit a second cut")
	a.change(true)
	_step(41)
	check(p.hp==p.max_hp and p.shield==180. and not a.hero and h.mode==H.RIFLE,"infection cancels melee")

func _blade():
	_setup(2.78)
	check(is_equal_approx(H.CUT_HIT,g.Kit.EDGES.claymore.wind),"same heavy contact time as the player's sword")
	var count=h.connects
	check(_wait_action(H.CUT) and h.mode==H.SWORD,"blade drawn in time")
	_step(HIT_FRAME-1)
	check(p.hp==p.max_hp and p.shield==180.,"no damage before impact")
	check(h.threat(a,p)>.9,"sword cue leads impact")
	g.cam.position=g._eye()
	g.cam.look_at(a.position+UP*1.2)
	var cue=warning()
	check(cue.size()==3 and cue[0] and cue[1]>.9,"visible blade cue")
	p.position.z-=1.8
	g.cam.position=g._eye()
	g.cam.look_at(a.position+UP*1.2)
	check(g.cam.unproject_position(a.position+UP*2.24).y<0. and warning().size()==3,"cue visible even when the head marker is offscreen")
	p.position.z+=1.8
	g.cam.position=g._eye()
	g.cam.look_at(a.position+UP*1.2)
	_step()
	check(h.threat(a,p)<0. and warning().is_empty(),"no stale warning after contact")
	var after=p.hp
	check(p.shield==0. and after<p.max_hp and count+1==h.connects and p.push.is_zero_approx() and p.mobility()<1.,"physical frontal cut")
	_step(34)
	check(h.connects==count+1 and p.hp==after,"only one damage event per target per swing")
	_setup(2.78)
	check(_wait_action(H.CUT),"evade cut")
	var facing=h.face
	for i in 29:
		p.simulate(DT,Vector3.RIGHT,5.95,false)
		_step()
	check(h.face==facing and p.position.x>3. and p.hp==p.max_hp and p.shield==180.,"strafe on foot during wind-up")
	_setup(2.78)
	check(_wait_action(H.CUT),"protected target")
	p.protection=1.
	_step(36)
	check(p.hp==p.max_hp and p.shield==180.,"spawn protection during cut")
	_setup(2.78)
	check(_wait_action(H.CUT),"test lateral reach")
	var b=all[2]
	b.position=p.position+Vector3.LEFT*1.12
	b.change(true)
	b.hp=3000.
	b.protection=0.
	g.fighters.append(b)
	var old=h.slays
	count=h.connects
	var score=a.merit()
	_step(29)
	check(h.connects==count+2 and h.slays==old+1 and b.respawn==4.,"single arc catches two exposed targets")
	check(a.merit()>=score+40 and g.knife_kills==0 and g.attack_percent==100,"score remains local to the sword user")
	b.tick(4.01)
	check(b.hp<=0. and b.infected and b.eliminated and b.respawn>0.,"AI slash eliminates for the round")

func _rush(distance:float,velocity:Vector3,behind:bool=false):
	_setup(distance)
	if behind: a.rotation.y=0.
	for i in 4:
		a.simulate(DT,Vector3.ZERO,0.,false)
		p.simulate(DT,Vector3.ZERO,0.,false)
	a.time_alive=1.
	a.cooldown=0.
	p.velocity=velocity
	_step()

func _countercharge():
	for motion in [Vector3.RIGHT*6.,Vector3.BACK*6.,Vector3.FORWARD*2.]:
		_rush(4.38,motion)
		check(h.action==H.IDLE,"wait for an approaching threat "+str(motion))
	_rush(4.93,Vector3.FORWARD*12.)
	check(h.action==H.IDLE,"a sprint cannot trigger a distant swing")
	_rush(2.74,Vector3.ZERO,true)
	check(h.action==H.IDLE and h.threat(a,p)<0.,"turn before warning a threat behind the hero")
	check(_wait_action(H.CUT) and h.face.dot(-a.basis.z)>=H.SWEEP_MIN_DOT,"swing only after facing the new threat")
	_step(HIT_FRAME)
	check(p.hp<p.max_hp,"complete the turn and strike")
	for advance in [true,false]:
		_rush(4.38,Vector3.FORWARD*6.)
		check(h.action==H.CUT and h.threat(a,p)==0.,"warn on a charge before it enters sword range")
		var start=a.position
		for i in HIT_FRAME:
			p.simulate(DT,Vector3.FORWARD if advance else Vector3.ZERO,6.,false)
			_step()
		if advance:
			check(h.contact and p.hp<p.max_hp and a.position.distance_to(p.position)>a.CLAW_RANGE,"meet the charge outside claw range")
			check((a.position-start).dot(h.face)<-.15 and a.velocity.dot(h.face)<-4.,"backpedal through contact")
		else:
			check(h.contact and p.hp==p.max_hp and p.shield==180.,"braking outside reach baits a miss")
	var direction=Vector3(.36,0.,-1.).normalized()
	_rush(1.88,direction*12.)
	var facing=h.face
	for i in HIT_FRAME:
		p.simulate(DT,direction,12.,false)
		_step()
	var gap=p.position-a.position
	check(gap.dot(facing)<0. and absf(gap.cross(facing).y)<H.SWEEP_HALF_WIDTH,"run past the shoulder into the hero's blind spot")
	check(h.contact and h.face==facing and p.hp==p.max_hp and p.shield==180.,"committed stroke misses behind the hero")

func _squad():
	_setup(9.)
	var b=all[2]
	b.position=a.position+Vector3.RIGHT*1.45
	b.change(false,true,true)
	g.fighters.append(b)
	var rounds=[a.ammo,b.ammo]
	for i in 65:
		_step()
		b.tick(DT)
	check(h.mode==H.SWORD and b.tactics.mode==H.SWORD,"multiple heroes use swords")
	check(h.shots+b.tactics.shots==0 and [a.ammo,b.ammo]==rounds and g.missiles.active.is_empty(),"squad never fires")
	a.change(true)
	_step(14)
	b.tick(DT)
	check(b.tactics.mode==H.SWORD and not a.hero,"infecting one hero grants no gun to the other")

func _cover():
	_setup(2.8)
	check(_wait_action(H.CUT),"start swing before cover")
	# A solid wall enters the arc before the physical hit frame.
	body=StaticBody3D.new()
	var c=CollisionShape3D.new()
	c.shape=BoxShape3D.new()
	c.shape.size=Vector3(5.,3.,.32)
	body.add_child(c)
	body.position=Vector3(1.,1.,0.)
	root.add_child(body)
	await physics_frame
	await physics_frame
	g.cam.position=g._eye()
	g.cam.look_at(a.position+UP*1.2)
	check(h.threat(a,p)>=0. and warning().is_empty(),"no cue through a solid wall")
	_step(40)
	check(not g.clear(p.position+UP,a.position+UP) and p.hp==p.max_hp and p.shield==180.,"wall blocks sword")
	_setup(2.)
	a.position.z=.8
	a.guard=a.position
	p.position.z=2.8
	check(_wait_action(H.CUT),"swing with back to cover")
	_step(HIT_FRAME)
	check(is_equal_approx(a.position.z,.8) and p.hp<p.max_hp,"hold ground when the retreat is blocked")
	_setup(10.)
	_step(137)
	check(h.action==H.IDLE and g.missiles.active.is_empty() and p.hp==p.max_hp,"wall blocks target acquisition")
	body.queue_free()
	await physics_frame

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.start()
	for i in 5: await physics_frame
	p=g.player
	all=g.fighters
	a=all[3]
	h=a.tactics
	_approach()
	_interruptions()
	_blade()
	_countercharge()
	_squad()
	await _cover()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
