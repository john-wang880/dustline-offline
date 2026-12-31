extends "res://tests/arsenal16.gd"

var motor
var audible

func live():
	return g.sfx._motor.playing

func start_saw():
	mouse(L,true)
	advance(1)
	check(motor.active and motor.winding() and not g.heavy,"armed starter")
	if audible: check(live(),"starter audible")
	advance(34)
	check(motor.strikes==0 and primary.hp==9000.,"no early contact at 35 frames")
	advance(1)
	check(motor.strikes==1 and not motor.winding(),"active on tick 36")
	check(is_equal_approx(primary.hp,9000.-121.5),"one frontal torso contact")
	check(rear.hp==9000.,"chain does not reach through the first target")
	g._camera(.025)
	check(g.hands.current=="C032" and g.hands.segment=="slash","mounted slash clip")
	check(absf(g.hands.progress-.4667)<.06,"working position is at contact")
	var pose=g.hands.pose
	var count=0
	for i in pose._graph.extras.size():
		if int(pose._graph.extras[i][2])==2:
			check(not pose._mounts[pose._graph.parts.size()+i][0].visible,"no fixed arc during sustained drive")
			count+=1
	check(count>0,"mounted rig has a sweep")

func interruptions():
	ready_for("C032")
	tap(L)
	advance(21)
	check(not motor.active and motor.strikes==0 and primary.hp==9000.,"tap cannot queue a full swing")
	reset(primary,2.)
	reset(rear,2.3)
	start_saw()
	advance(7)
	check(motor.strikes==1,"7.5-tick gap has not elapsed")
	advance(1)
	check(motor.strikes==2,"second contact")
	advance(7)
	check(motor.strikes==3,"third contact retains the fractional tick")
	mouse(L,false)
	advance(1)
	check(not motor.active and not live(),"release cancels power and voice")
	var stopped=primary.hp
	advance(42)
	check(primary.hp==stopped and motor.strikes==3,"no buffered extra contact")
	mouse(L,true)
	advance(32)
	var ammo=g.mag[0]
	g.select_weapon(0)
	advance(13)
	check(g.mag[0]==ammo and not g.fire,"holstering a running motor cannot fire the rifle")
	check(not motor.active and not live() and motor.strikes==3,"interrupted by weapon switch")
	mouse(L,true)
	g.select_weapon(2)
	advance(18)
	check(not motor.active and not g.fire,"hold on the rifle cannot start the motor")
	mouse(L,true)
	advance(28)
	g.pause()
	check(not motor.active and not live() and not g.fire,"no starter while paused")
	g.resume()
	advance(15)
	check(not motor.active and not live() and motor.strikes==3,"resume needs a fresh trigger")
	mouse(L,true)
	advance(40)
	mouse(R,true)
	advance(1)
	mouse(R,false)
	mouse(L,false)
	check(g.heavy and g.windup>0. and not motor.active and not live(),"right click cuts the motor before the uppercut")
	var contacts=motor.strikes
	advance(18)
	check(primary.velocity.is_zero_approx() and primary.push.is_zero_approx() and primary.stagger>0. and contacts==motor.strikes,"uppercut without another powered hit")

func drain():
	ready_for("C032")
	reset(primary,2.,500000.)
	reset(rear,2.35)
	mouse(L,true)
	advance(36)
	for second in 16:
		advance(59)
		check(motor.strikes==(second+1)*8,"eight contacts each second at %d"%second)
		check(motor.active,"motor running before exact boundary %d"%second)
		if audible: check(live(),"sustained motor")
		advance(1)
	check(motor.strikes==128 and motor.energy==0. and motor.locked,"stops after 16 seconds exactly")
	check(not live() and not motor.active,"empty battery stops voice and blade")
	check(is_equal_approx(primary.hp,500000.-128.*121.5),"cumulative damage matches 128 contacts")
	check(rear.hp==9000.,"one target along the entire run")
	advance(63)
	check(motor.energy>.2 and motor.locked and not motor.active,"recovered motor cannot auto-restart")
	mouse(L,false)
	advance(1)
	mouse(L,true)
	advance(36)
	check(motor.strikes==129,"restart after releasing and re-arming")
	mouse(L,false)
	advance(1)
	motor.energy=0.
	advance(58)
	mouse(L,true)
	advance(1)
	check(not motor.active and motor.energy<.2,"not enough charge on tick 59")
	mouse(L,false)
	advance(1)
	mouse(L,true)
	advance(1)
	check(motor.active and motor.winding(),"20 percent threshold is available")
	mouse(L,false)
	advance(1)
	motor.energy=0.
	tap(R)
	check(g.heavy and not motor.active,"heavy attack does not depend on charge")
	advance(20)
	check(primary.velocity.is_zero_approx() and primary.push.is_zero_approx() and primary.stagger>0.,"heavy hit while charging")
	var battery=motor.energy
	g.select_weapon(0)
	advance(20)
	check(motor.energy>battery and motor.energy<1.,"recovery continues while holstered")
	g.select_weapon(2)
	advance(258)
	check(motor.energy<1.,"not fully charged at tick 299")
	advance(1)
	check(motor.energy==1.,"full recharge at tick 300")
	motor.energy=.2
	g.skills.reset(g)
	check(motor.energy==1. and not motor.active and not motor.locked and motor.strikes==0,"reset between rounds")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	seed(54899)
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	g.field_animation=true
	motor=g.skills.saw
	audible=DisplayServer.get_name()!="headless"
	var clip=g.sfx.SAW
	check(clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and clip.loop_begin==13230 and clip.loop_end==44982,"loop points survived import")
	check(is_equal_approx(float(clip.loop_begin)/clip.mix_rate,motor.spec.warm),"starter synchronized")
	interruptions()
	drain()
	g.fighters=all
	g.go_menu()
	check(not live(),"no motor in menu")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
