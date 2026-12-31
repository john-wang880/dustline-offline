extends "res://tests/settings_round.gd"

func panel():
	var r=g.rules
	check(r.cooldown==30 and r.duration==3 and r.infection_bonus==25 and r.teamwork==0 and r.squad_size==2,"fresh room defaults")
	press(KEY_F2)
	press(KEY_TAB)
	check(g.panel=="settings" and g.tuning.battle_page,"F2 and Tab open rules")
	g.hud.activate("hunter_困难")
	g.hud.activate("cooperate_就近配合")
	check(r.teamwork==1 and g.series.mutant_ai==2,"separate skill and teamwork")
	drag_speed("squad_size",190,0)
	check(r.squad_size==1,"single patrol")
	drag_speed("squad_size",182,830)
	check(r.squad_size==4,"team ceiling")
	g.hud.activate("squad_size-")
	check(r.squad_size==3 and g.options.get_value("mutation","squad_size")==3,"save room team limit")
	drag_speed("duration",120,800)
	drag_speed("cooldown",350,-50)
	drag_speed("infection_bonus",156,453)
	check(r.duration==5 and r.cooldown==5 and r.infection_bonus==100,"sliders clamp at both ends")
	drag_speed("duration",195,95)
	drag_speed("cooldown",236,591)
	drag_speed("infection_bonus",183,79)
	check(r.duration==1 and r.cooldown==90 and r.infection_bonus==0,"room limits")
	for key in ["duration+","duration+","cooldown-","infection_bonus+"]: g.hud.activate(key)
	var reloaded=g.rules.get_script().new()
	reloaded.read(g.options)
	check(reloaded.duration==3 and reloaded.cooldown==89 and reloaded.infection_bonus==1 and reloaded.teamwork==1 and reloaded.squad_size==3,"serialized room matches steppers")
	var malformed=ConfigFile.new()
	for k in ["duration","teamwork","cooldown","infection_bonus","squad_size"]: malformed.set_value("mutation",k,"bad")
	reloaded.read(malformed)
	check(reloaded.duration==3 and reloaded.cooldown==30 and reloaded.infection_bonus==25 and reloaded.teamwork==0 and reloaded.squad_size==2,"reject malformed room preferences")
	malformed.set_value("mutation","duration",999)
	reloaded.read(malformed)
	check(reloaded.duration==5,"an edited profile cannot extend duration past five seconds")
	g.hud.activate("rule_reset")
	g.hud.activate("hunter_标准")
	press(KEY_ESCAPE)
	check(g.panel=="" and r.cooldown==30 and r.duration==3 and r.infection_bonus==25 and r.teamwork==0 and r.squad_size==2,"reset and dismiss")

func guards():
	var p=g.player
	var m=g.fighters[1]
	for f in [p,m]:
		f.change(true,true)
		f.tagged(800.,true)
		var slowed=f.mobility()
		f.rush()
		check(is_equal_approx(slowed,.2) and is_equal_approx(f.mobility(),slowed),"opening the ward does not clear an existing slowdown")
		check(f.guard_time==3. and f.run_time==0. and f.special==30.,"default ward and recovery "+str(f.id))
		g.rules.duration=2
		g.rules.cooldown=9
		for step in 179: f.tick(DT)
		check(f.guard_time>0. and f.ward_length==3.,"changes apply to the next cast")
		f.tick(DT)
		check(f.guard_time==0. and f.special==27.,"three protected seconds count toward the thirty")
		f.tick(26.99)
		f.rush()
		check(f.guard_time==0.,"no early reuse")
		f.tick(.01)
		f.rush()
		check(f.guard_time==2. and f.run_time==0. and f.special==9.,"second cast uses new settings")
		g.rules.reset(g)
		f.change(false)

func ward_cycle():
	g.ultimate=true
	# Use the player clock for exact boundaries. guards() also checks the
	# bot at the same boundaries with no manual changes to its timers.
	for f in [g.player,g.fighters[1]]:
		f.change(false)
		f.special=15.
		f.change(true,true)
		f.rush()
		f.tick(.75)
		f.evolve()
		check(f.alpha and f.ascended and f.shield==0. and f.guard_time==0. and is_equal_approx(f.special,29.25),"evolution cannot buy a new ward")
		f.rush()
		check(f.guard_time==0.,"blocked after change of form")
		f._recover(20.)
		check(f.shield==0.,"out of combat never adds a passive shield")
		f.change(false)
	var p=g.player
	p.change(true,true,true)
	p.rush()
	var gunner=g.fighters[1]
	var hp=p.hp
	g.strike(gunner,p,200.,false,"bot_round")
	check(p.shield==0. and p.hp==hp-100.,"ultimate ward only halves an incoming hit")
	for step in 179: p.tick(DT)
	check(p.shield==0. and p.guard_time>0.,"active for 179 ticks")
	p.tick(DT)
	check(p.shield==0. and p.guard_time==0. and p.special==27.,"guard expires on tick 180")
	g.strike(gunner,p,200.,false,"bot_round")
	check(p.hp==hp-300.,"full damage resumes on the expiry frame")
	g.strike(gunner,p,100000.,false,"bot_round")
	var dead_time=p.respawn
	check(dead_time>0. and not p.eliminated,"round permits a bullet respawn")
	for step in ceili(dead_time*60.): p.tick(DT)
	check(p.respawn<=0. and p.alpha and p.shield==0. and absf(p.special-27.+dead_time)<.02,"resurrection preserves remaining cooldown")
	while p.special>DT+.001: p.tick(DT)
	p.rush()
	check(p.guard_time==0.,"cannot refresh at tick 1799")
	p.tick(DT)
	p.rush()
	check(p.guard_time==3. and p.shield==0. and p.special==30.,"exactly 1800 ticks between casts")
	g.strike(gunner,p,1000000.,false,"bot_round")
	check(p.respawn>0. and p.shield==0. and p.guard_time==0. and p.special==30.,"lethal hit removes the ward without refund")
	p.change(false)

func bonus(mode):
	g.ultimate=mode
	g.start()
	g.phased=true
	g.remain=151.
	g.clock=29.
	var m=g.fighters[1]
	var buddy=g.fighters[2]
	var p=g.player
	m.change(true,true)
	m.hp=71.
	p.protection=0.
	g.strike(m,p,400.,false,"claws")
	check(g.block_left==4 and g.attack_percent==100 and m.hp==71. and m.antidote==0.,"no credit or mother healing for a blocked claw")
	var target=g.fighters[3]
	target.protection=0.
	g.strike(m,target,20.,false,"claws")
	check(g.attack_percent==100 and not target.infected and target.hp==80.,"nonlethal scratch gives no bonus")
	g.strike(m,target,120.,false,"claws")
	check(target.infected and g.attack_percent==125 and g.attack_added==25 and g.attack_multiplier()==1.25,"confirmed infection grants 25 points")
	check(m.hp==71. and m.antidote==0. and target.infected and not buddy.infected and g.attack_multiplier()==1.25,"only survivors have the bonus")
	g.strike(m,target,2000.,false,"claws")
	check(g.attack_percent==125,"second contact cannot duplicate infection")
	g.rules.infection_bonus=0
	target.hp=31.
	g.fighters[4].protection=0.
	g.strike(target,g.fighters[4],500.,false,"claws")
	check(g.attack_percent==125 and target.hp==3000.,"disabled grant does not change runner recovery")
	g.rules.infection_bonus=37
	for i in [5,6,7,8]:
		var victim=g.fighters[i]
		victim.protection=0.
		g.strike(m,victim,500.,false,"claws")
		var amount=mini(250,125+37*(i-4))
		check(g.attack_percent==amount and is_equal_approx(g.attack_multiplier(),amount*.01),"additive custom grant "+str(amount))
	check(g.can_evolve()!=mode,"full meter grants normal-mode hero only")
	g.rules.reset(g)
	g.go_menu()

func returns():
	g.ultimate=true
	g.initial_team=0
	g.start()
	g.phased=true
	g.remain=115.
	g.countdown=0.
	var p=g.player
	var runner=g.fighters[1]
	var ally=g.fighters[2]
	var saved=g.fighters
	g.fighters=[p,runner,ally]
	floor_actor(p,Vector3(1.,.01,5.),false)
	floor_actor(runner,Vector3(1.,.01,2.),true)
	floor_actor(ally,Vector3(1.,.01,1.),false)
	g.lethal_claws=false
	g.strike(runner,ally,1.,false,"claws")
	runner.cooldown=2.
	for i in 55: runner.tick(DT)
	check(ally.hp==99. and runner.infected and runner.antidote>0. and not runner.secured_infection and runner.injection==0.,"a scratch earns a dose without deleting a runner")
	g.strike(runner,ally,120.,false,"claws")
	check(ally.infected and runner.secured_infection,"infecting someone permits autonomous use")
	# A wounded runner uses the earned dose even if it still sees a rival.
	g.strike(p,runner,2200.,false,"bot_round")
	for i in 55:
		runner.tick(DT)
		if runner.injection>0.: break
	check(runner.injection>0. and runner.antidote==0. and g.block_left==5,"AI initiates its own dose after converting a defender")
	g.strike(p,runner,1e5,false,"C002")
	check(not runner.eliminated and runner.respawn>0. and runner.injection>0.,"AI injection survives execution")
	for i in 120: runner.tick(DT)
	check(not runner.infected and runner.returning and runner.conversions==1 and runner.respawn==0.,"AI returns human on schedule")
	ally.change(false)
	ally.protection=0.
	p.change(true)
	p.earn_antidote()
	g.use_action()
	g.strike(ally,p,10000.,false,"hero_cut")
	check(p.respawn>0. and not p.eliminated and g.cure_time==2.,"hero execution does not cancel committed dose")
	ally.change(true,true)
	runner.change(true)
	g.remain=45.+DT*10
	for i in 119: g._physics_process(DT)
	check(g.state=="active" and g.finale and g.cure_time>0. and p.infected and g.humans==0,"pending death recovery prevents premature ending")
	g._physics_process(DT)
	check(g.state=="active" and not p.infected and g.humans==1 and p.protection>0. and g.cures_this_round==1,"last human returns on frame 120")
	g.fighters=saved
	g.go_menu()

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.initial_team=0
	g.start()
	await _sync_navigation()
	panel()
	guards()
	ward_cycle()
	g.go_menu()
	for mode in [true,false]: bonus(mode)
	returns()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
