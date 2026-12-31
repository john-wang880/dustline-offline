extends "res://tests/outpost.gd"

func _enter(at:int,side:int=0):
	g.go_menu()
	g.initial_team=side
	g.final_start.selected=true
	tap(KEY_M)
	tap(KEY_1+at)
	tap(KEY_J)
	check(g.intercept.active and g.duel and g.finale and not g.final_start.active and not g.outpost.active,"single combat from board")
	check(g.initial_team==side and g.intercept.attacking==(side==1) and g.intercept.station==at,"formation and side")
	check(g.player.ascended and g.player.infected==(side==1) and g.fighters[1].ascended,"both final forms")

func _defend(at:int):
	_enter(at)
	var mode=g.intercept
	var f=g.fighters[1]
	var p=g.player
	check(g.weapon==2 and g.blade=="claymore" and g.hero_kit and p.hero,"sword in hand")
	step(45)
	check(f.pounce.state>=f.pounce.SET,"anticipation or run")
	g.cam.position=g._eye()
	g.cam.look_at(f.position+UP,UP)
	check(not g.hud.incoming(p,root.get_visible_rect().size).is_empty(),"incoming jump in view")
	g.cam.look_at(g.cam.position+(g.cam.global_basis.z),UP)
	check(g.hud.incoming(p,root.get_visible_rect().size).is_empty(),"no marker behind the camera")
	g.pause()
	var frozen=[f.position,f.pounce.elapsed,g.clock]
	step(78)
	check(frozen==[f.position,f.pounce.elapsed,g.clock],"frozen approach")
	g.resume()
	for repetition in [1,2]:
		var old=f.position
		var peak=0.
		var fastest=0.
		for i in 175:
			if mode.hint(g)=="右键重击":_right_click()
			step()
			fastest=maxf(fastest,f.position.distance_to(old))
			old=f.position
			peak=maxf(peak,old.y)
			if f.respawn>0.:break
		check(f.respawn==4. and g.knife_kills==repetition and mode.counters==repetition,"right click slays in midair")
		check(p.hp==260. and fastest<.35 and peak>mode.entry.y+2.92 and not f.has_footing(),"physical interception above target")
		check(g.stamp_age()<0. and f.respawn>0.,"clean strike before delayed emblem")
		step(8)
		check(g.stamp_age()>0. and f.respawn>3.84,"mark after contact")
		step(231)
		check(f.respawn>0. and f.respawn<.02,"no early revival")
		step()
		check(f.position.distance_to(mode.entry)<.08 and f.protection==0. and f.respawn<=0.,"revives back at physical approach")
	tap(KEY_J)
	check(not mode.hints,"toggle the coach")
	tap(KEY_Y)
	var replacement=g.blade
	tap(KEY_T)
	check(g.blade==replacement and mode.counters==2 and g.knife_kills==2 and not mode.hints,"retain scores and selected blade")
	for i in 440:
		step()
		if g.intercept.reset_delay>0.: break
	check(g.player.infected and g.defeats==1 and g.intercept.reset_delay>0.,"unguarded defender infected")
	_right_click()
	check(not g.edge.pending,"no input held through infection")
	step(112)
	check(not g.player.infected and g.blade==replacement and not g.intercept.hints and g.defeats==1,"retry after infection preserves selected knife")
	tap(KEY_Z)
	check(mode.station!=at and g.final_start.choice(g)==at and mode.counters==0,"swap without changing pinned final")
	tap(KEY_C)
	check(mode.attacking and g.weapon==3 and g.player.alpha and g.fighters[1].hero,"swap sides")
	tap(KEY_C)
	check(not mode.attacking and g.player.hero and g.blade=="claymore","back to defender")

func _attack(at:int):
	_enter(at,1)
	var mode=g.intercept
	var p=g.player
	var f=g.fighters[1]
	step(85)
	check(mode.waiting and f.protection<=0. and f.tactics.shots==0,"waits without extending protection")
	if at==1:
		hold(KEY_S,true)
		step(11)
		hold(KEY_S,false)
		step(8)
	tap(KEY_F)
	hold(KEY_W,true)
	step(13)
	tap(KEY_SPACE)
	var landing=Vector3.ZERO
	for n in 116:
		if n==16:
			hold(KEY_W,false)
		if n==34:
			var r=f.position+UP*1.26-g._eye()
			g.yaw=atan2(-r.x,-r.z)
			g.pitch=asin(r.normalized().y)
			_right_click()
			check(g.edge.pending==2 and not g.zoom,"short right click survived")
		step()
		if n==34: check(g.heavy and g.edge.pending==0 and g.windup>0.,"start just one strike")
		if p.has_footing() and landing==Vector3.ZERO:landing=p.position
		if f.infected:break
	check(mode.peak>6.7 and mode.first_jump>0. and p.position.distance_to(mode.perch)<3.34,"fly within claw range")
	check(mode.captures==1 and f.infected and p.stats[1]==1,"single heavy claw finishes the defender")
	step(100)
	check(g.fighters[1].hero and not g.fighters[1].infected and g.player.alpha and mode.waiting and mode.captures==1,"back to opening after infection")
	step(20)
	_right_click()
	tap(KEY_2)
	check(g.weapon==5 and not g.edge.pending,"cancel queued claw when casting")
	tap(KEY_3)
	step(15)
	check(g.weapon==3 and g.windup==0. and g.melee==0.,"no phantom swipe after returning")
	_right_click()
	g.pause()
	check(g.edge.pending==0,"pause clears the buffered click")
	g.resume()

func _counters(at:int):
	_enter(at)
	step(41)
	var p=g.player
	var enemy=g.fighters[1]
	var screen=p.position.lerp(enemy.position,.5)+UP*1.33
	g.ordnance.detonate(g,screen,"smoke")
	g.ordnance.tick(g,.25)
	step(2)
	check(enemy.pounce.state==0 and not enemy.pounce.launches,"smoke before commitment cancels leap")
	tap(KEY_T)
	enemy=g.fighters[1]
	step(45)
	enemy.chill=.49
	step()
	check(enemy.pounce.state==0 and enemy.pounce.cooldown>0.,"freeze stops the approach")
	tap(KEY_T)
	enemy=g.fighters[1]
	for i in 100:
		step()
		if enemy.pounce.state==enemy.pounce.FLIGHT:break
	var dir=enemy.pounce.heading
	var takeoff=enemy.position
	check(enemy.pounce.launches==1 and enemy.launched and enemy.guard_time>0.,"real dash and leap")
	hold(KEY_D,true)
	step(16)
	hold(KEY_D,false)
	check(dir==enemy.pounce.heading and absf((enemy.position-takeoff).cross(dir).y)<.04,"no retargeting during flight")
	step(16)
	check(enemy.pounce.state==enemy.pounce.FLIGHT,"continues on a committed course")
	g.heavy=true
	var left=enemy.guard_time
	g.strike(g.player,enemy,64.,false,g.blade)
	check(enemy.pounce.state and enemy.guard_time==left and enemy.stunned==0.,"heavy hit cannot cancel the rush")
	tap(KEY_T)
	step(20)
	g.pause()
	g.hud.activate("again")
	check(g.intercept.active and g.intercept.station==at and g.clock==0.,"pause menu restarts same drill")
	g.go_menu()
	check(not g.intercept.active and not g.duel and not g.hero_kit and g.blade==g.bags[g.bag][2],"no training state in loadout")
	g.start()
	check(g.final_start.active and g.fighters.size()==12 and not g.intercept.active and not g.duel,"regular final still uses twelve bodies")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	g.ultimate=true
	g.initial_team=0
	g.final_start.selected=true
	tap(KEY_M)
	tap(KEY_J)
	check(not g.intercept.active and g.panel=="briefing","J only on a compatible station")
	for lane in [1,5]:
		_defend(lane)
		await physics_frame
		_attack(lane)
		await physics_frame
		_counters(lane)
		await physics_frame
	for key in ["pass","quarry","harbor"]:
		g.select_arena(key)
		await _sync_navigation()
		for lane in g.frontier.LEAPS.size():
			print("Station ",key," ",lane)
			_defend(lane)
			await physics_frame
			_counters(lane)
			await physics_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
