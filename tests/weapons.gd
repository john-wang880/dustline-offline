extends SceneTree
const DT=1./60.
const Kit=preload("res://loadouts.gd")
var g
var primary
var rear
var checks=0
var failures=0
var all=[]
var home=Vector3(1,.012,4.65)

func check(ok,label):
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func _initialize():
	g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child.call_deferred(g)
	run.call_deferred()

func setup(slot,id):
	g.ordnance.clear()
	g.missiles.clear()
	g.ballistics.reset(g)
	g.kickback.clear()
	g.skills.reset(g)
	g.pin_down=false
	g.toss_requested=false
	g.bags[0][slot]=id
	g.equip(0)
	g.weapon=[0,1,2,4][slot]
	g.shoot_time=0.
	g.melee=0.
	g.windup=0.
	g.kick=0.
	g.fire=false
	g.zoom=false
	g.ads=0.
	g.recoil=0.
	g.attack_percent=100
	g.grenades=1
	g.mag=g.stock.duplicate()
	g.player.position=home
	g.player.velocity=Vector3.ZERO
	g.player.protection=0.
	g.pitch=-.178
	g.yaw=0.
	reset(primary,3.1)
	reset(rear,6.22)
	g._camera(.54)

func reset(target,distance,health=9000.):
	target.hp=health
	target.max_hp=health
	target.shield=0.
	target.protection=0.
	target.respawn=0.
	target.velocity=Vector3.ZERO
	target.position=home+Vector3.FORWARD*distance
	target.rotation.y=PI
	target.stunned=0.
	target.chill=0.
	target.push=Vector3.ZERO

func advance(frames):
	for i in frames:
		g.clock+=DT
		g._local(DT)
		g._update_items(DT)

func mouse(button,down):
	var e=InputEventMouseButton.new()
	e.button_index=button
	e.pressed=down
	g._input(e)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	seed(5129)
	g.ballistics.rng.seed=63
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	for slot in 2:
		for id in Kit.OPTIONS[slot]:
			setup(slot,id)
			var n=g.mag[slot]
			var before=primary.hp
			if id=="B034": mouse(MOUSE_BUTTON_RIGHT,true)
			g.shoot()
			if id=="B034": mouse(MOUSE_BUTTON_RIGHT,false)
			check(g.mag[slot]==n-1,"one round "+id)
			check(g.shoot_time>0. and g.recoil>0.,"report and cooldown "+id)
			var spec=Kit.GUNS[id]
			if spec.effect in ["arrow","stone","snow","mortar"]:
				check(not g.missiles.active.is_empty() and primary.hp==before,"flight time "+id)
				for j in 15: g.missiles.tick(g,DT)
				check(g.missiles.active.is_empty(),"physical impact "+id)
			check(primary.hp<before,"centre hit "+id)
			check(g.arms._current==id,"equipped rig "+id)
			if spec.pellets>2: check(before-primary.hp>spec.damage*2.,"grouped pellet damage "+id)
			g.reload_gun()
			if spec.get("feed","")=="stream":
				check(g.reload_time==0. and g.mag[slot]==n-1,"automatic refill only on empty "+id)
				continue
			if spec.effect=="cell":
				check(g.reload_time<=0. and g.reserve[slot]==0,"single ammo pool "+id)
				g.player.position=g.supply[0].pos
				g._update_items(DT)
				check(g.mag[slot]==g.stock[slot],"continuous feed restored on pickup")
				continue
			check(g.reload_time>0.,"reload starts "+id)
			g._local(spec.reload*.445)
			g._camera(.033)
			g._local(spec.reload*.59)
			check(g.mag[slot]==g.stock[slot],"reload completes "+id)
			if checks%64<7: await process_frame
	print("Fired ",Kit.OPTIONS[0].size()+Kit.OPTIONS[1].size()," guns")
	for id in Kit.OPTIONS[2]:
		setup(2,id)
		var spec=Kit.EDGES[id]
		var hp=float(Kit.ENTRIES[id].impact.heavy[0])
		reset(primary,1.81,hp)
		reset(rear,2.14,hp)
		rear.position.x+=.81
		var before=g.knife_kills
		mouse(MOUSE_BUTTON_RIGHT,true)
		advance(1)
		mouse(MOUSE_BUTTON_RIGHT,false)
		check(g.heavy and is_equal_approx(g.windup,spec.wind),"heavy cue "+id)
		g._local(spec.wind-.002)
		check(primary.hp==hp,"no early contact "+id)
		g._local(.003)
		g._camera(.016)
		check(primary.respawn>0. and g.knife_kills>before,"heavy lethal and respawn "+id)
		check(g.edge.result==g.Blade.FINISH and g.stamp_age()<0,"stamp trails impact "+id)
		if spec.style in ["pair","point"]: check(rear.hp==hp and g.knife_kills==before+1,"single contact "+id)
		if spec.style=="wide": check(rear.hp<=0.,"sweep multi hit "+id)
		if spec.effect=="push": check(primary.push.length()>8.61,"extra knockback "+id)
		if spec.effect=="pull": check(primary.push.z>0.,"reel victim "+id)
		if spec.effect=="chill": check(primary.chill>0.,"slow "+id)
		if spec.effect=="stun": check(primary.stunned>0.,"stun "+id)
		primary.tick(4.001)
		check(primary.respawn==0. and primary.protection>0.,"alive and protected "+id)
		if checks%32<8: await process_frame
	print("Struck with ",Kit.OPTIONS[2].size()," melee choices")
	for id in Kit.OPTIONS[3]:
		setup(3,id)
		g.previous=2
		g.grenade_back=0
		mouse(MOUSE_BUTTON_LEFT,true)
		advance(1)
		check(g.pin_down and g.windup==0. and g.grenades==1,"hold grenade "+id)
		mouse(MOUSE_BUTTON_LEFT,false)
		advance(1)
		check(g.windup>0.,"throw starts "+id)
		advance(15)
		check(g.grenades==0 and g.ordnance.live.size()==1,"release "+id)
		if g.ordnance.live.is_empty(): continue
		var charge=g.ordnance.live[0]
		var age=16*DT if Kit.UTILITY[id].get("from_release",false) else DT
		check(charge.id==id and absf(Kit.UTILITY[id].fuse-charge.time-age)<.0001,"fuse snapshot "+id)
		g.payload="grenade" if id!="grenade" else "mint"
		charge.node.position=primary.position+Vector3.UP*.7
		charge.rest=true
		g.player.hp=20.
		g.ordnance.tick(g,charge.time+.002)
		check(g.ordnance.live.is_empty(),"expires "+id)
		if Kit.UTILITY[id].damage>0: check(primary.hp<9000.,"impact "+id)
		match id:
			"D009","D017": check(primary.stunned>0.,"stun grenade")
			"D016","ice","mint": check(primary.chill>0.,"ice effect")
			"D002","flash": check(primary.stunned>2. and primary.hp==9000.,"flash disables without damage")
			"smoke": check(g.ordnance.obscured(g._eye(),rear.position+Vector3.UP),"smoke breaks sight")
			"heart": check(g.player.hp==65.,"heal restores hp")
			"sugar":
				g.ordnance.tick(g,.45)
				check(primary.chill>0.,"syrup")
			"D011","double","jacko":
				var before=primary.hp
				g.ordnance.tick(g,.48)
				check(primary.hp<before,"secondary effect "+id)
		g.ordnance.tick(g,7.01)
		check(g.ordnance.clouds.is_empty() and g.ordnance.echoes.is_empty(),"no residual field "+id)
		await process_frame
	print("Threw ",Kit.OPTIONS[3].size()," utility choices")
	for id in ["famas","an94","mauser","g11"]:
		var slot=1 if id=="mauser" else 0
		setup(slot,id)
		mouse(MOUSE_BUTTON_LEFT,true)
		mouse(MOUSE_BUTTON_LEFT,false)
		advance(18)
		check(g.mag[slot]==g.stock[slot]-(2 if id=="an94" else 3),"single tap finishes burst "+id)
	setup(0,"g11")
	mouse(MOUSE_BUTTON_LEFT,true)
	advance(1)
	mouse(MOUSE_BUTTON_LEFT,false)
	g.select_weapon(1)
	var previous=g.mag.duplicate()
	advance(27)
	check(g.mag==previous,"switch cancels unfinished burst")
	setup(0,"fmg")
	mouse(MOUSE_BUTTON_LEFT,true)
	advance(1)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(g.arms.hand_fired==-1 and g.mag[0]==69,"left gun")
	advance(8)
	mouse(MOUSE_BUTTON_RIGHT,true)
	advance(1)
	mouse(MOUSE_BUTTON_RIGHT,false)
	check(g.arms.hand_fired==1 and g.mag[0]==68 and g.ads==0.,"right gun")
	advance(8)
	mouse(MOUSE_BUTTON_LEFT,true)
	mouse(MOUSE_BUTTON_RIGHT,true)
	advance(1)
	check(g.arms.hand_fired==0 and g.mag[0]==66,"simultaneous fire")
	advance(8)
	g.mag[0]=1
	g.shoot_time=0.
	advance(1)
	check(g.mag[0]==0,"last round never duplicates")
	for id in ["barrett","awm","m14","m500"]:
		setup(1 if id=="m500" else 0,id)
		g.pitch=-.095
		g.ads=1.
		g._camera(.21)
		g.shoot()
		check(rear.hp<9000.,"penetrating shot "+id)
		if id in ["barrett","awm"]: check(g.cam.fov<20. and not g.arms._weapons[id].visible,"scope "+id)
	setup(0,"barrett")
	g.shoot()
	g.select_weapon(1)
	advance(12)
	g.select_weapon(0)
	check(g.shoot_time>.72,"switch cannot bypass heavy cooldown")
	setup(0,"lancer")
	for i in 4: g.shoot()
	check(rear.hp<9000.,"chain lightning")
	setup(0,"ak_ash")
	g.shoot()
	var hp=primary.hp
	advance(21)
	check(primary.hp<hp,"burn after impact")
	setup(0,"gatling")
	var intervals=[]
	for i in 18:
		g.shoot()
		intervals.append(g.shoot_time)
	check(intervals[-1]<intervals[0]*.71,"minigun acceleration")
	for id in ["m3","m107","mgl","crossbow","sling","snow","solar","arc"]:
		if id=="m107": id="barrett"
		setup(1 if id in ["sling","snow"] else 0,id)
		var wall=StaticBody3D.new()
		g.add_child(wall)
		var shape=CollisionShape3D.new()
		shape.shape=BoxShape3D.new()
		shape.shape.size=Vector3(6.,4.,.117)
		wall.add_child(shape)
		wall.position=home+Vector3(0,1.2,-1.59)
		await physics_frame
		g.shoot()
		advance(19)
		check(primary.hp==9000.,"wall occlusion "+id)
		if id=="solar":
			for step in 17:
				g.pitch=-.22+.023*step
				g.yaw=-.45+.058*step
				g.kick=0.
				g.mag[0]=1
				g.shoot()
				check(primary.hp==9000.,"blast stays in front of thin wall "+str(step))
		for kind in Kit.OPTIONS[3]:
			g.ordnance.detonate(g,home+Vector3(0,.57,-.516),kind)
			g.ordnance.tick(g,.5)
			check(primary.hp==9000. and primary.stunned<=0. and primary.chill<=0.,"wall blocks "+kind)
		wall.queue_free()
		await physics_frame
	g.fighters=all
	g.go_menu()
	await process_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
