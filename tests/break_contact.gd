extends "res://tests/squad.gd"

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.initial_team=0
	g.ultimate=true
	g.change_map(true)
	g.start()
	await physics_frame
	g.countdown=0.
	g.phased=true
	g.clock=20.
	var actors=g.fighters
	var p=g.player
	var f=actors[1]
	g.fighters=[p,f]
	for alpha in [false,true]:
		for skill in [0,1,2]:
			g.series.mutant_ai=skill
			floor_actor(p,Vector3(1.,.01,1.),false)
			floor_actor(f,Vector3(1.,.01,-.25),true)
			if alpha:
				f.change(true,true)
				f.protection=0.
			f.time_alive=4.
			f.foe=p
			f.aim=true
			f.rotation.y=PI
			f.cooldown=0.
			f.rush()
			g.block_enabled=true
			g.block_left=5
			for i in 13:
				f.tick(DT)
				if f.claw_recovery>0.: break
			check(f.claw_recovery>0. and f.run_time==0. and not p.infected,"claw commits and releases target")
			check(g.block_left==4 and p.hp==p.max_hp,"one serum block")
			var initial=p.position.distance_to(f.position)
			for i in 32:
				g.clock+=DT
				p.simulate(DT,Vector3.BACK,p.RIFLE_PACE,false)
				f.tick(DT)
			var end=p.position.distance_to(f.position)
			print("RETREAT alpha=",alpha," skill=",skill," from ",initial," to ",end)
			check(end>f.CLAW_RANGE+.40 and end>initial+1.27,"walk beyond the next swipe in half a second")
			check(g.block_left==4,"no second contact")
			f.claw_recovery=0.
			f.run_time=0. if alpha else 2.
			f.cooldown=1.
			f.stagger=0.
			f.velocity=Vector3.BACK*6.9
			g.strike(p,f,950.,true,"A033")
			var start=f.position
			for i in 26:
				f.tick(DT)
				g.clock+=DT
			var gap=f.position.distance_to(start)
			print("SLOW ",gap," after 26 ticks, ratio ",f.mobility())
			check(gap<.89 and f.mobility()<=.201 and f.push.is_zero_approx(),"shot beats dash without knockback")
	g.fighters=actors
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
