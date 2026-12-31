extends SceneTree

var g
var failures=0
var checks=0

func expect(ok:bool,label:String):
	checks+=1
	if ok: print("OK ",label)
	else:
		failures+=1
		printerr("FAIL ",label)

func _initialize():
	g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child.call_deferred(g)
	run.call_deferred()

func key(code):
	var input=InputEventKey.new()
	input.pressed=true
	input.keycode=code
	input.physical_keycode=code
	g._input(input)

func target(f,dist):
	f.change(true)
	f.protection=0.
	# Where shot sequences below are calibrated against legacy weapons,
	# keep the same intermediate health as their original practice targets.
	if not g.duel:
		f.hp=690.
		f.max_hp=690.
	f.position=g.player.position+Vector3.FORWARD*dist
	f.velocity=Vector3.ZERO
	f.rotation.y=PI
	g.pitch=-.116
	g.yaw=0.
	g.kick=0.
	g._camera(0.)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	seed(32)
	g.change_map(true)
	g.bags=g.Kit.BASES.duplicate(true)
	g.equip(0)
	g.ultimate=true
	g.initial_team=0
	expect(g.Kit.read_bags([["bad",0,"test"],[],null])==g.Kit.BASES,"unknown gear falls back safely")
	key(KEY_B)
	expect(g.panel=="locker" and g.pending_bag==0,"open locker from menu")
	g.hud.activate("cat1")
	g.hud.activate("gear2")
	key(KEY_ESCAPE)
	expect(g.bags[0][1]=="B036","preview changes discarded on escape")
	key(KEY_B)
	key(KEY_3)
	g.hud.activate("cat0")
	g.hud.activate("gear3")
	g.hud.activate("equip")
	expect(g.bag==2 and g.primary=="A004" and g.stock==[35,7],"equip custom bag")
	# Regression fixtures for the old blade windup, spin, penetration and
	# ammo counters. Separate weapons/arsenal16 suites operate live gear.
	g.bags=[["ember","comet","thunder","grenade"],["frost","jade","axe","grenade"],["carbine","pistol","knife","grenade"]]
	g.equip(0)
	g.hud.activate("duel")
	await physics_frame
	var z=g.fighters[1]
	expect(g.duel and g.weapon_id()=="thunder" and z.infected and g.humans==1,"melee practice starts with a live target")
	g.player.hp=37.
	target(z,3.04)
	g.swipe(true)
	g._local(.23)
	expect(z.hp==690. and g.slash_time<0,"blade cannot hit before the downswing")
	g._local(.08)
	expect(z.respawn==4. and g.knife_kills==1 and g.slash_time==g.clock,"blade finish triggers slash and four second respawn")
	expect(g.player.hp==62. and g.attack_percent==120,"blade heals and adds twenty attack points")
	z.tick(3.9)
	expect(z.respawn>0,"no early respawn")
	z.tick(.101)
	expect(z.infected and z.hp==690. and z.protection==0. and z.respawn<=0,"practice target immediately accepts damage")
	g._local(.6)
	g.player.protection=0.
	g.strike(z,g.player,1000.,false)
	expect(g.defeats==1 and not g.player.infected and g.player.hp==100.,"practice defeat resets the duel")
	g.go_menu()
	g.start()
	await physics_frame
	g.player.position=Vector3(1,0,4.6)
	z=g.fighters[10]
	target(z,5.)
	z.hp=9999.
	z.max_hp=9999.
	for i in 5:
		g.kick=0.
		g.shoot()
		if i==0: expect(g.last_damage==108,"ember baseline")
	expect(g.last_damage==216 and g.mag[0]==37,"fifth shot doubles damage")
	key(KEY_B)
	expect(g.panel=="locker" and g.state=="paused","a loadout change pauses the offline match")
	key(KEY_2)
	key(KEY_ENTER)
	expect(g.weapon_id()=="frost" and g.mag==[80,24] and g.state=="active","switch bag and resume")
	g.shoot()
	var first=g.shoot_time
	for i in 7: g.shoot()
	expect(g.shoot_time<first*.75 and z.chill>0.,"frost spins up and slows targets")
	g.fire=false
	g._local(.53)
	expect(g.spin==0,"spin decays when trigger released")
	g.select_weapon(1)
	z.hp=1.
	g.mag[1]=16
	g.shoot()
	expect(g.mag[1]==20 and g.attack_percent==110 and g.knife_kills==0,"jade kill refunds ammo and credits firearm damage")
	g.select_weapon(2)
	target(z,2.4)
	z.change(true,true)
	z.shield=180.
	z.hp=1700.
	g.swipe(true)
	g._local(.22)
	expect(z.hp<800 and z.chill>1.,"ice axe sweep damages shield and applies slow")
	g._local(.6)
	g.equip(0)
	expect(g.mag[0]==37 and g.mag[1]==9,"switching back preserves each firearm magazine")
	g.select_weapon(1)
	target(z,3.6)
	var second=g.fighters[8]
	target(second,6.1)
	g.shoot()
	expect(z.hp<690. and second.hp<690.,"heavy pistol passes through two targets")
	var original_ray=g.cam.basis.z
	var move=InputEventMouseMotion.new()
	move.screen_relative=Vector2(15,-9)
	g.mouse_capture_frame=-10
	g._input(move)
	g._camera(.015)
	expect(not g.sway.is_zero_approx() and not g.cam.basis.z.is_equal_approx(original_ray),"mouse motion steers and produces weapon lag")
	g.motion=false
	g._camera(.015)
	expect(g.arms.rotation.is_zero_approx() and g.arms.position.is_zero_approx(),"motion toggle disables camera accents")
	g.motion=true
	g.select_weapon(4)
	g.shoot_time=0.
	g.fire=true
	g._local(.016)
	expect(g.windup>0. and g.ordnance.live.is_empty(),"grenade has a windup")
	g.select_weapon(2)
	expect(g.weapon==4,"a throw cannot be cancelled after arming")
	g._local(.26)
	expect(g.grenades==0 and g.ordnance.live.size()==1,"one grenade leaves hand")
	g._local(.47)
	expect(g.weapon==1 and not g.fire,"return to previous weapon after release")
	g.equip(1)
	expect(g.grenades==0,"bag change does not duplicate grenades")
	g.select_weapon(4)
	expect(g.weapon!=4,"empty grenade slot is blocked")
	for i in 97: g.ordnance.tick(g,1./60.)
	expect(g.ordnance.live.is_empty(),"fuse expires")
	g.player.position=g.supply[0].pos
	g._update_items(.01)
	expect(g.grenades==1,"supply box restores grenade")
	g.player.position=Vector3(1,0,4.6)
	z.change(true)
	z.protection=0.
	z.hp=690.
	z.position=Vector3(.0,0,17.6-1.9)
	second.change(true)
	second.protection=0.
	second.hp=690.
	second.position=Vector3(.0,0,19.8)
	var knife_score=g.knife_kills
	g.weapon=2
	g.ordnance.detonate(g,Vector3(0,.32,19.3))
	expect(z.hp==690. and second.respawn>0.,"solid box occludes blast")
	expect(g.knife_kills==knife_score and g.attack_percent==120,"delayed blast does not count as a knife kill")
	for i in 10:
		z.change(true)
		z.protection=0.
		g.strike(g.player,z,z.max_hp,false,"knife")
	expect(g.attack_percent==250,"attack growth capped at 250 percent")
	g.ordnance.launch(g,true)
	var fuse=g.ordnance.live[0].time
	g.pause()
	g._physics_process(2.)
	expect(is_equal_approx(fuse,g.ordnance.live[0].time),"pause freezes grenade timer")
	g.resume()
	g.go_menu()
	await physics_frame
	expect(g.ordnance.live.is_empty() and g.FX.is_empty(),"no projectile survives a round reset")
	for id in g.Kit.LABELS:
		g.arms.update_view(0.,.4,id,0.,0.,0.,0.,0.,0.)
		expect(g.arms._weapons.has(id) and g.arms._weapons[id].visible,"view model "+id)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
