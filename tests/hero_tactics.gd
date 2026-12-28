extends "res://tests/astral.gd"

const H=preload("res://hero_tactics.gd")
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

func _mortar():
	_setup(10.)
	var health=p.hp
	var before=h.shots
	check(_wait_action(H.SIGHT) and h.carries and h.mode==H.MORTAR,"surviving hero readies launcher")
	_step(26)
	check(is_zero_approx(p.hp-health) and g.missiles.active.is_empty() and h.rounds==6,"visible wind-up, no hitscan")
	check(h.threat(a,p)>.82,"muzzle warning when aimed at player")
	check(_wait_action(H.RECOIL) and g.missiles.active.size()==1,"one live grenade")
	var grenade=g.missiles.active.front()
	check(grenade.source==a and not grenade.node.visible and grenade.barrel>0.,"initial segment inside weapon still simulated")
	_step()
	check(grenade.node.visible and grenade.barrel<=0.,"appears after clearing muzzle")
	var dy=grenade.velocity.y
	_step(3)
	check(grenade.velocity.y<dy and is_equal_approx(p.hp,health),"gravity before impact")
	_step(32)
	check(h.shots==before+1 and h.rounds==5 and p.hp<health and g.missiles.active.is_empty(),"hits a stationary mutant")
	check(a.stats[2]>400 and p.stats[2]==0 and g.knife_kills==0,"AI gets credit when player is infected")
	var reserve=h.rounds
	var saved=p.hp
	check(_wait_action(H.SIGHT),"second shell lined up")
	g.cam.position=g._eye()
	g.cam.look_at(a.position+UP*1.2)
	var cue=warning()
	check(cue.size()==3 and not cue[0],"visible mortar cue")
	g.cam.rotation.y+=PI
	check(warning().is_empty(),"cannot warn about a hero behind the player")
	g.cam.look_at(a.position+UP*1.2)
	g.ordnance.detonate(g,Vector3(1.,.14,0.),"smoke")
	g.ordnance.tick(g,.25)
	check(warning().is_empty(),"no cue through smoke")
	_step(72)
	check(h.rounds==reserve and h.action!=H.SIGHT and p.hp==saved,"fresh smoke blocks second release")
	g.ordnance.clear()
	check(_wait_action(H.SIGHT),"visible opponent reacquired")
	var aim=h.point
	p.position+=Vector3.RIGHT*5.6
	_step(18)
	check(h.point==aim,"no tracking a sidestep after aim locks")
	check(_wait_action(H.RECOIL),"committed release")
	_step(25)
	check(p.hp==saved,"sidestep avoids direct hit")

func _interruptions():
	_setup(10.)
	check(_wait_action(H.SIGHT),"starts charging")
	a.interrupt(.75)
	_step(37)
	check(h.action==H.IDLE and h.rounds==6 and g.missiles.active.is_empty(),"stun cancels charge")
	check(_wait_action(H.RECOIL),"stun wears off")
	var health=p.hp
	a.change(true)
	g.missiles.tick(g,DT)
	check(g.missiles.active.is_empty() and p.hp==health and not h.carries,"infection invalidates old shot")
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
	var count=h.connects
	check(_wait_action(H.CUT) and h.mode==H.SWORD,"blade drawn in time")
	_step(27)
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
	check(p.shield==0. and after<p.max_hp and count+1==h.connects and p.push.length()>6.,"physical frontal cut")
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
	b.protection=0.
	g.fighters.append(b)
	var old=h.slays
	count=h.connects
	var score=a.merit()
	_step(29)
	check(h.connects==count+2 and h.slays==old+1 and b.respawn==4.,"single arc catches two exposed targets")
	check(a.merit()>=score+40 and g.knife_kills==0 and g.attack_percent==100,"score remains local to the sword user")
	b.tick(4.01)
	check(b.hp>0. and b.infected and b.protection>1. and b.respawn<=0.,"revival after AI slash")

func _squad():
	_setup(10.)
	var b=all[4]
	b.change(false,true,true)
	b.position=Vector3(2.5,.03,-5.)
	b.guard=b.position
	g.fighters.append(b)
	for i in 47:
		_step()
		b.tick(DT)
	check(h.carries and not b.tactics.carries and b.tactics.mode==H.RIFLE,"one launcher, other hero keeps rifle")
	a.change(true)
	for i in 23: b.tick(DT)
	check(b.tactics.carries,"new wielder when launcher hero is infected")
	_setup(11.)
	h.rounds=1
	check(_wait_action(H.RECOIL),"last grenade")
	_step(51)
	check(h.rounds==0 and h.mode==H.RIFLE,"switch to rifle on empty cylinder")
	_setup(10.)
	g.finale=false
	g.ultimate=false
	a.change(false)
	_step(80)
	check(h.mode==H.RIFLE and not h.carries and a.ammo<24,"classic rifle remains intact")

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
	_setup(10.)
	_step(137)
	check(h.rounds==6 and p.hp==p.max_hp,"wall blocks grenade acquisition")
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
	_mortar()
	_interruptions()
	_blade()
	_squad()
	await _cover()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
