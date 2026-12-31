extends "res://tests/astral.gd"

func frames(n):
	for i in n: await physics_frame

func hp_snapshot(target):
	var before=target.hp
	target.push=Vector3.ZERO
	g.strike(g.player,target,100.,false)
	check(target.shield==80. and target.hp==before and target.push.is_zero_approx(),"shield intercepts damage and knockback")
	g.strike(g.player,target,90.,false)
	check(target.shield==0. and target.hp==before-10.,"breaking hit carries excess damage")
	target.safe_time=8.95
	target.tick(.1)
	check(target.shield==0.,"no automatic ward after nine seconds")

func run():
	await frames(4)
	seed(173)
	g.ballistics.rng.seed=173
	g.change_map(false)
	await _sync_navigation()
	check(g.state=="menu","title screen")
	g.initial_team=0
	g.bags=g.Kit.BASES.duplicate(true)
	g.equip(2)
	g.primary="carbine"
	g.sidearm="pistol"
	g.blade="knife"
	g.ultimate=true
	g.start()
	await frames(6)
	check(g.fighters.size()==12 and g.humans==12 and g.supply.size()==6,"12 participants and 6 supply points")
	var map=g.get_world_3d().navigation_map
	for dest in [Vector3(-8.4,3.25,4),Vector3(11,2.6,5),Vector3(1,2.35,-15.5),Vector3(18,0,-12),Vector3(-4.55,4.65,-2.7),Vector3(-2.5,3.5,-9.3),Vector3(-9.,3.1,21.9)]:
		var path=NavigationServer3D.map_get_path(map,g.player.position,dest,true)
		check(path.size()>=2 and path[-1].distance_to(dest)<.42,"connected route to "+str(dest))
	g.set_physics_process(false)
	var start=g.player.position
	for ladder in g.map.ladders:
		g.player.position=ladder.foot+ladder.normal*.44
		g.player.velocity=Vector3.ZERO
		for step in ceili(ladder.top*60./4.15)+14:
			g.player.simulate(1./60.,-ladder.normal,4.92,false)
		check(g.player.position.y>=ladder.top-.05 and (g.player.position-ladder.foot).dot(ladder.normal)<0.,"climb and exit ladder "+str(ladder.foot))
	g.player.position=start
	g.player.velocity=Vector3.ZERO
	g.set_physics_process(true)
	await frames(4)
	g.jumping=true
	await frames(19)
	check(g.player.position.y>1.2,"vault height")
	await frames(36)
	g.countdown=.01
	await frames(3)
	check(g.humans==11 and g.mutants==1 and g.phased,"infection begins with one alpha")
	for h in [.17,1.4]:
		var hit=g.torso_hit(Vector3(-3,h,0),Vector3(3,h,0),Vector3.ZERO,1.)
		check(not hit.is_empty() and is_equal_approx(hit[0].y,h),"upright hit volume at height "+str(h))
	check(g.torso_hit(Vector3(-3,.8,.6),Vector3(3,.8,.6),Vector3.ZERO,1.).is_empty(),"near miss behind torso")
	var target=g.fighters.filter(func(actor): return actor.alpha)[0]
	target.protection=0
	target.position=g.player.position+Vector3.FORWARD*6
	target.rotation.y=PI
	g.pitch=-.116
	g._camera(0.)
	g.shoot()
	check(target.hp<target.max_hp and not g.hit_crit and g.mag[0]==35,"rifle damage to torso")
	check(target.mobility()<1. and target.push.is_zero_approx(),"unshielded mutant slows in place")
	target.shield=180.
	hp_snapshot(target)
	# The regeneration tick advances the target's pursuit by a tenth of
	# a second. Return it to the firing line before the critical hit.
	target.position=g.player.position+Vector3.FORWARD*6
	target.rotation.y=PI
	target.shield=0.
	g.pitch=.049
	g._camera(0.)
	g.shoot()
	check(g.hit_crit and g.last_damage>160,"headshot critical")
	target.position=Vector3(-4.86,0,4.5)
	g.cam.look_at(target.position+Vector3.UP,Vector3.UP)
	g.yaw=g.cam.rotation.y
	g.pitch=g.cam.rotation.x
	var hp=target.hp
	g.shoot()
	check(is_equal_approx(target.hp,hp),"cargo blocks bullets")
	g.yaw=0.
	g.pitch=-.08
	g.reload_gun()
	await frames(95)
	check(g.mag[0]==36 and g.reserve[0]==249,"reload moves ammunition")
	g.select_weapon(g.previous)
	check(g.weapon==2,"quick switch to blade")
	g.select_weapon(g.previous)
	check(g.weapon==0,"quick switch back to primary")
	g.select_weapon(1)
	g.shoot()
	check(g.mag[1]==13 and g.mag[0]==36,"sidearm")
	g.select_weapon(2)
	target.position=g.player.position+Vector3.FORWARD*1.35
	target.protection=0
	# Retain a runner after the sole mother is eliminated. Otherwise the
	# victory screen correctly stops the subsequent pickup exercise.
	for bot in g.fighters:
		if bot!=g.player and bot!=target:
			bot.change(true)
			bot.respawn=3.
			break
	target.hp=800.
	g.swipe(true)
	check(target.hp==800. and g.windup>0.,"heavy hit waits for downswing")
	g._local(.31)
	check(g.heavy and g.melee_length>.5 and g.last_damage==800,"heavy melee swing")
	check(target.respawn>0. and g.player.stats[0]>0,"knife and mutant elimination")
	target.respawn=.01
	await frames(2)
	check(target.hp<=0 and target.eliminated and target.respawn>0,"no revival after slash")
	target.change(true)
	g.player.hp=24
	g.power()
	check(g.boost>0 and g.player.hp>24,"human healing skill")
	g.player.position=g.supply[0].pos
	await frames(2)
	check(g.reserve[0]==252 and g.supply[0].delay>0,"ammunition pickup")
	g.strike(target,g.player,1000.,false)
	check(g.player.infected and g.weapon==3,"infection changes player faction")
	g.power()
	check(g.player.run_time>0,"mutant sprint")
	var victim=g.fighters.filter(func(actor): return not actor.infected)[0]
	victim.protection=0
	victim.position=g.player.position+Vector3.FORWARD*1.4
	g._camera(0.)
	g.swipe()
	g._local(.10)
	check(victim.infected and g.serum>0,"infection earns serum")
	g.use_action()
	check(g.cure_time>0 and g.player.infected,"serum is not instantaneous")
	g.set_physics_process(false)
	g._local(2.02)
	g.set_physics_process(true)
	check(g.cured and not g.player.infected and g.weapon==0,"serum returns player to humans")
	g.pause()
	var old=g.clock
	await frames(4)
	check(is_equal_approx(old,g.clock),"pause stops timer")
	g.resume()
	g.remain=49.96
	await frames(2)
	check(g.warning and not g.finale,"advance warning")
	g.remain=44.96
	await frames(3)
	check(g.finale and not g.player.hero,"hold final transformation")
	g.use_action()
	check(g.player.hero and g.player.ascended,"manual human evolution")
	g.player.hp=127.
	g.use_action()
	check(g.player.hp==127.,"evolution cannot be repeated")
	g.remain=41.
	await frames(3)
	check(victim.infected and victim.ascended and not victim.alpha,"ordinary bot gains final stats without becoming an alpha")
	g.remain=.01
	await frames(3)
	check(g.state=="end" and g.human_win,"successful defense ends the round")
	g.initial_team=1
	g.start()
	g.countdown=.001
	await frames(3)
	check(g.player.alpha and g.weapon==3 and g.mutants==1,"start on infected side")
	g.remain=44.9
	await frames(3)
	g.use_action()
	check(g.player.ascended and g.player.shield==0. and g.player.hp>1500.,"manual alpha evolution")
	g.initial_team=0
	g.primary="rifle"
	g.ultimate=false
	g.start()
	await frames(3)
	g.countdown=.001
	g.remain=20
	await frames(3)
	check(not g.finale and not g.player.hero,"classic has no final transformation")
	g.shoot()
	check(g.mag[0]==35 and g.shoot_time<.1,"alternate rifle fires faster")
	g.player.change(true)
	g.fighters[2].protection=0
	g.strike(g.player,g.fighters[2],1000,false)
	check(g.serum==0,"no serum in classic")
	for f in g.fighters: f.change(true)
	await frames(3)
	check(g.state=="end" and not g.human_win,"infection victory")
	g.go_menu()
	await frames(3)
	g.start()
	g.set_physics_process(false)
	var all_fighters=g.fighters
	for index in [2,3]:
		var hunter=all_fighters[index]
		g.fighters=[g.player,hunter]
		for finish in [Vector3(-3.,3.1,22.),Vector3(-3.55,4.65,-2.25),Vector3(6.5,4.65,-2.5)]:
			g.player.change(false)
			g.player.position=finish
			g.player.protection=0.
			hunter.change(true,true)
			hunter.position=Vector3(19.,0,-14) if finish.x>0 else Vector3(.3,0,13.8)
			hunter.velocity=Vector3.ZERO
			seed(15)
			for step in 1200:
				hunter.tick(1./60.)
				if g.player.infected: break
			check(g.player.infected,("ladder" if index==2 else "flank")+" pursuit to "+str(finish))
	g.fighters=all_fighters
	g.go_menu()
	await frames(3)
	check(g.state=="menu" and g.fighters.is_empty() and g.supply.is_empty(),"clean return")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
