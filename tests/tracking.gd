extends "res://tests/weapons.gd"

func aim_at(point):
	var delta=point-g._eye()
	var yaw=-atan2(delta.x,-delta.z)
	var pitch=atan2(delta.y,Vector2(delta.x,delta.z).length())
	var move=InputEventMouseMotion.new()
	move.screen_relative=Vector2(g.yaw-yaw,g.pitch-pitch)/(.0022*g.sensitivity)
	g._input(move)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	g.ballistics.rng.seed=1552
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	g.motion=false
	g.mouse_capture_frame=-10
	for airborne in [false,true]:
		setup(0,"ak47")
		g.yaw=.87
		g._camera(DT)
		var old=g.cam.transform
		if airborne:
			for k in 17: g.player.simulate(DT,Vector3.RIGHT,4.9,k==0,k>=6)
			check(g.player.position.y>1. and g.player.tuck_ratio>.3,"moving jump with tucked feet")
		for i in 13:
			reset(primary,5.25)
			reset(rear,3.)
			primary.position.x+=1.38+.072*i
			rear.position.x-=1.11
			var hit_head=(i%2)==0
			var target=primary.position+(Vector3.UP*1.65-primary.basis.z*.24 if hit_head else Vector3.UP*.814)
			g.kick=0.
			aim_at(target)
			check(g.cam.transform==old,"no render between mouse and trigger")
			g.shoot()
			check(primary.hp<primary.max_hp and rear.hp==rear.max_hp and g.hit_crit==hit_head,"track moving torso and head "+str(i)+" airborne "+str(airborne))
			g._update_items(DT)
	g.motion=true
	setup(0,"crossbow")
	aim_at(g._eye()+Vector3.RIGHT*4.)
	g.shoot()
	check(g.missiles.active[0].velocity.normalized().dot(Vector3.RIGHT)>.99,"arrow reads updated yaw")
	setup(3,"grenade")
	aim_at(g._eye()+Vector3.LEFT*9.)
	g.ordnance.launch(g,false)
	check(g.ordnance.live[0].velocity.x<-19.,"throw uses release orientation")
	setup(0,"f2k_breach")
	primary.position.x+=1.96
	rear.position.x-=1.6
	aim_at(primary.position+Vector3.UP*1.07)
	mouse(MOUSE_BUTTON_RIGHT,true)
	advance(1)
	check(primary.hp<primary.max_hp and rear.hp==rear.max_hp,"underbarrel blast reads actor input before frame")
	mouse(MOUSE_BUTTON_RIGHT,false)
	setup(0,"m4a1")
	g.kick=.833
	g.blast_kick=.739
	g.lean=.007
	g.player.landing_impact=.747
	g.player.velocity=Vector3.RIGHT*3.9
	g._camera(DT)
	check(g.sight_pose().is_equal_approx(g.cam.transform),"render and physics agree through recoil, lean, head bob and landing")
	g.fighters=all
	g.go_menu()
	await process_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
