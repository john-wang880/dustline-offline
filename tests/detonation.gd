extends "res://tests/arsenal16.gd"

# Exercise the actual timer/input path as well as independent impact sites.
const UP=Vector3.UP
const SIDE=Vector3.RIGHT

func barrier(center,size):
	var body=StaticBody3D.new()
	var part=CollisionShape3D.new()
	var box=BoxShape3D.new()
	box.size=size
	part.shape=box
	body.add_child(part)
	g.add_child(body)
	body.position=center
	return body

func overhand():
	var before=g.field_animation
	for button in [L,R]:
		for id in ["D001","D002","D011","D015","D019"]:
			var reference=[]
			for detailed in [false,true]:
				g.field_animation=detailed
				ready_for(id)
				mouse(button,true)
				advance(10)
				g._camera(.17)
				mouse(button,false)
				advance(15)
				g._camera(DT)
				check(g.ordnance.live.is_empty() and g.windup>0.,"armed until release "+id)
				if detailed: check(g.hands.visible and g.hands.segment=="throw","overhand "+id)
				var distance=INF
				for i in 11:
					advance(1)
					g._camera(DT)
					check(g.ordnance.live.size()==1,"single projectile "+id)
					if g.ordnance.live.is_empty(): continue
					var shot=g.ordnance.live[0]
					var offset=shot.shell.position.length()
					if not detailed:
						check(offset==0.,"classic arc "+id)
						reference.append([shot.node.position,shot.velocity,shot.time])
					else:
						var sample=reference[i]
						check(shot.node.position.is_equal_approx(sample[0]) and shot.velocity.is_equal_approx(sample[1]) and shot.time==sample[2],"same trajectory and fuse "+id)
						check(offset<=distance and (offset>.1 if i==0 else offset==0. if i>=7 else true),"converges to physical arc "+id)
						distance=offset
					if id=="D019":
						check(shot.beacon.position.distance_to(shot.shell.global_position+UP*.032)<.0001,"beacon on visible shell")
	g.field_animation=before
	g.ordnance.clear()

func wait_fuse():
	for button in [L,R]:
		for latch in [0.,.17]:
			ready_for("D019")
			g.shoot_time=latch+.55
			mouse(button,true)
			advance(33)
			check(g.pin_down and g.ordnance.live.is_empty(),"holding pin is not cooking")
			mouse(button,false)
			var when=g.clock
			advance(8)
			g.pause()
			for i in 15: g._physics_process(DT)
			g.resume()
			# If a delayed throw was not yet committed, pause clears that
			# buffered input. Release it a second time to commit the new one.
			if latch>0.:
				check(not g.toss_requested and g.windup==0.,"pause cancels buffered input")
				mouse(button,true)
				mouse(button,false)
				when=g.clock
			while g.clock-when<.54: advance(1)
			check(g.ordnance.live.size()==1,"throws after draw lock")
			if g.ordnance.live.is_empty(): continue
			var shot=g.ordnance.live[0]
			check(absf(g.clock-when+shot.time-3.2)<.00001,"timer includes draw lock and animation")
			check(shot.beacon.is_inside_tree() and shot.beacon.position.distance_to(shot.shell.global_position+UP*.032)<.0001,"live fuse ring follows projectile")
			g.pause()
			var remaining=shot.time
			for i in 60: g._physics_process(DT)
			check(shot.time==remaining,"pause freezes fuse")
			g.resume()
			advance(191-roundi((g.clock-when)/DT))
			check(g.ordnance.live.size()==1 and absf(shot.time-DT)<.00001,"still live 191 frames after release")
			advance(1)
			check(g.ordnance.live.is_empty() and shot.node.is_queued_for_deletion(),"blows on frame 192 including after return to rifle")
	ready_for("D019")
	mouse(L,true)
	mouse(L,false)
	g.select_weapon(1)
	advance(214)
	check(g.grenades==1 and g.ordnance.live.is_empty(),"swap before launch cancels")
	g.select_weapon(4)
	advance(38)
	tap(L)
	advance(15)
	check(g.ordnance.live.size()==1 and absf(g.ordnance.live[0].time-(3.2-16.*DT))<.00001,"fresh latch after interrupted throw")

func hop():
	ready_for("D011")
	g.yaw=PI*.5
	mouse(L,true)
	mouse(L,false)
	g.yaw=0.
	advance(20)
	var ord=g.ordnance
	var shot=ord.live[0]
	check(shot.side.is_equal_approx(Vector3.FORWARD),"axis from mouse release, not later camera yaw")
	var at=home+UP*.105
	shot.node.position=at
	shot.rest=true
	reset(primary,12.)
	reset(rear,15.)
	advance(33)
	g.select_weapon(2)
	ord.tick(g,shot.time)
	check(ord.live.is_empty() and ord.echoes.size()==1 and primary.hp==9000. and rear.hp==9000.,"empty first impact still arms second")
	var echo=ord.echoes[0]
	var delta=echo.target-at
	check(absf(delta.x)<.001 and absf(delta.z)>=.9 and absf(delta.z)<=3.6,"hops sideways to original line")
	ord.tick(g,.21)
	check(echo.point.y>at.y+.6 and echo.node.position.is_equal_approx(echo.point),"new shell shows halfway up")
	primary.position=at-delta.normalized()*4.1
	primary.position.y=home.y
	rear.position=echo.target
	rear.position.y=home.y
	ord.tick(g,.209)
	check(rear.hp==9000. and ord.echoes.size()==1,"no damage until second blast")
	ord.tick(g,.001)
	check(ord.echoes.is_empty() and echo.node.is_queued_for_deletion(),"second consumed")
	check(primary.hp==9000. and absf(9000.-rear.hp-352.*.65)<.001,"only current position near the new site takes damage")
	ord.tick(g,7.)
	check(ord.echoes.is_empty() and absf(9000.-rear.hp-352.*.65)<.001,"no third explosion")
	reset(primary,20.)
	reset(rear,21.)
	var signs={}
	for j in 12:
		ord.detonate(g,at,"D011",false,SIDE)
		var b=ord.echoes[0]
		var offset=b.target-at
		check(absf(offset.z)<.001 and absf(offset.x)>=.9 and absf(offset.x)<=3.6,"lateral "+str(j))
		signs[signf(offset.x)]=true
		ord.clear()
		check(b.node.is_queued_for_deletion() and ord.echoes.is_empty(),"clear second shell")
	check(signs.size()==2,"both left and right")

func cover_hop():
	ready_for("D011")
	var ord=g.ordnance
	var center=home+UP*.104
	var wall_a=barrier(home+SIDE*.61,Vector3(.12,5.,4.))
	var wall_b=barrier(home-SIDE*.61,Vector3(.12,5.,4.))
	await physics_frame
	primary.position=home+SIDE*.97
	for i in 4:
		ord.detonate(g,center,"D011",false,SIDE)
		var b=ord.echoes[0]
		check(absf(b.target.x-home.x)<.454,"trims at wall")
		ord.tick(g,.48)
		check(absf(b.point.x-home.x)<.454 and primary.hp==9000.,"cannot hit through solid cover")
	wall_a.queue_free()
	wall_b.queue_free()
	var roof=barrier(home+UP*.6,Vector3(15.,.1,8.))
	await physics_frame
	await physics_frame
	ord.detonate(g,center,"D011",false,SIDE)
	var echo=ord.echoes[0]
	ord.tick(g,.42)
	check(echo.stopped and echo.point.y-home.y<=.56 and echo.point.y-home.y>.25,"low ceiling intersects the rising arc")
	roof.queue_free()
	await physics_frame

func range_damage():
	for row in [[1.09,1.],[1.11,.7],[2.49,.7],[2.51,.31],[4.,.31],[4.01,0.]]:
		ready_for("D011")
		primary.position=home+SIDE*row[0]
		g.ordnance.detonate(g,home+UP*.98,"D011")
		check(absf(9000.-primary.hp-352.*row[1])<.001,"first range "+str(row))
	for row in [["D013",false,360],["D015",false,1300],["D015",true,342]]:
		ready_for(row[0])
		g.low_football=row[1]
		tap(L)
		advance(16)
		var charge=g.ordnance.live[0]
		charge.node.position=primary.position+UP*.105
		charge.rest=true
		g.low_football=not row[1]
		g.ordnance.tick(g,charge.time)
		check(primary.hp==9000.-row[2],"foot damage retained through setting changes "+str(row))
	g.low_football=false

func effects():
	ready_for("D001")
	await process_frame
	var parent=g.FX.size()
	var at=home+UP*.11
	var state=g.ballistics.rng.state
	seed(4523)
	var next=randf()
	seed(4523)
	g.Blast.burst(g,at,Color("ffa437"))
	check(is_equal_approx(next,randf()) and state==g.ballistics.rng.state,"visuals do not consume shot or AI random stream")
	check(g.FX.size()==parent+1,"effects grouped for cleanup")
	var fx=g.FX.back()
	check(fx.node.get_child_count()==4 and fx.halo!=null and fx.trails!=null,"one floor wave, two batches and one dynamic light")
	var body=fx.node.get_child(1)
	check(body.mesh.surface_get_array_index_len(0)==48,"eight independent rolling clouds")
	advance(6)
	check(is_equal_approx(fx.fire.get_shader_parameter("seconds"),.1),"puff time")
	check(is_equal_approx(fx.trails.get_shader_parameter("seconds"),.1),"debris time")
	g.pause()
	for i in 48: g._physics_process(DT)
	check(is_equal_approx(fx.fire.get_shader_parameter("seconds"),.1) and fx.light.visible,"pause preserves light and smoke")
	g.resume()
	advance(11)
	check(not fx.light.visible and not fx.halo.visible,"short light, trailing smoke")
	advance(26)
	check(fx.node.is_queued_for_deletion(),"entire blast expires")
	g.Blast.burst(g,at+UP*4.,Color("8ce6ff"),true,true)
	var high=g.FX.back()
	check(high.halo==null,"midair bursts do not float a floor wave")
	advance(27)
	check(high.node.is_queued_for_deletion(),"compact effect expires before a standard blast")

func launcher():
	# A direct contact close to the crown, chest or knee is exactly one
	# chest hit, with a separate radial effect on the other mutant.
	var spec=Kit.GUNS.A083.attachment
	for height in [.63,1.14,1.79]:
		ready_for("A083")
		reset(primary,3.55)
		reset(rear,11.02)
		g.missiles.launch_human(g,"A083",home+UP*height,Vector3.FORWARD,spec.damage,-1.,true)
		for i in 19: g.missiles.tick(g,DT)
		check(primary.hp==9000.-391.,"A083 direct single hit at "+str(height)+" hp "+str(primary.hp))
		check(rear.hp<9000. and rear.hp>8900.,"splash beyond former radius")
	ready_for("A083")
	reset(primary,3.55)
	reset(rear,12.78)
	g.missiles.launch_human(g,"A083",home+UP*1.2,Vector3.FORWARD,spec.damage,-1.,true)
	for i in 19: g.missiles.tick(g,DT)
	check(rear.hp==9000.,"beyond nine metres")
	check(Kit.GUNS.A051.attachment.get("radius",5.75)==5.75,"other launcher untouched")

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
	home=Vector3(1.,42.01,4.65)
	var deck=barrier(home-UP*.51,Vector3(72.,1.,72.))
	await physics_frame
	await physics_frame
	overhand()
	wait_fuse()
	hop()
	await cover_hop()
	range_damage()
	launcher()
	await effects()
	deck.queue_free()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
