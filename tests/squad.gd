extends "res://tests/astral.gd"

# Test the actual bot trigger and damage path against the same body. Use
# game seconds, including burst pauses and magazine changes, not wall time.
func sustained(f,target):
	seed(730+f.id)
	target.protection=0.
	target.hp=2e6
	target.max_hp=2e6
	f.stats=[0,0,0]
	f.ammo=g.Kit.GUNS[f.gun].stock
	var remaining=31.
	var cycles=0
	while remaining>0.:
		g.bot_shot(f,target,9.)
		remaining-=maxf(DT,f.cooldown)
		if f.reload_time>0.:
			f.reload_time=0.
			f.ammo=g.Kit.GUNS[f.gun].stock
			cycles+=1
		f.cooldown=0.
		for fx in g.FX: fx.node.free()
		g.FX.clear()
	check(cycles>0 and f.stats[2]>0 and f.ammo>=0,"bot fires and refills "+f.gun)
	return float(f.stats[2])/31.

func tiers():
	g.hud.activate("players_16")
	var scores=[]
	for rank in g.series.TIERS.size():
		var label=g.series.TIERS[rank]
		g.hud.activate("bot_"+label)
		var cfg=ConfigFile.new()
		g.series.save_rules(cfg)
		var fresh=load("res://series.gd").new()
		fresh.load_rules(cfg)
		check(fresh.arsenal==rank and fresh.size==16,"persist "+label)
		g.start()
		await _sync_navigation()
		var t=g.fighters[15]
		t.position=Vector3(1.,.01,4.5)
		t.change(true)
		var rate=0.
		for n in range(1,16):
			var f=g.fighters[n]
			check(f.gun==g.BotArms.issue(n,1,rank) and f.ammo==g.Kit.GUNS[f.gun].stock,"equipped member %s in %s"%[n,label])
			if n>10: continue
			f.position=Vector3(1.,.01,-4.5)
			f.rotation.y=PI
			rate+=sustained(f,t)
		print("sustained ",label," ",rate/10.)
		scores.append(rate/10.)
		g.go_menu()
		await physics_frame
	check(scores[0]*1.1<scores[1] and scores[1]*1.1<scores[2],"different damage from actual equipment %s"%str(scores))
	var cfg=ConfigFile.new()
	cfg.set_value("game","bot_arsenal",8)
	g.series.load_rules(cfg)
	check(g.series.arsenal==1,"invalid setting returns to standard")

func floor_actor(f,where:Vector3,mutant:bool):
	f.change(mutant)
	f.position=where
	f.velocity=Vector3.ZERO
	for tick in 9: f.simulate(DT,Vector3.ZERO,0.,false)
	f.protection=0.
	f.time_alive=4.

func coordination():
	var p=g.player
	var leader=g.fighters[1]
	var wing=g.fighters[2]
	var helper=g.fighters[3]
	var all=g.fighters
	g.fighters=[p,leader,wing,helper]
	g.phased=true
	floor_actor(p,Vector3(1.,.01,5.),false)
	floor_actor(leader,Vector3(1.,.01,-6.),true)
	floor_actor(wing,Vector3(1.72,.01,-6.),true)
	floor_actor(helper,Vector3(1.,.01,18.),false)
	check(g.rules.teamwork==0,"default pursuit is independent")
	leader._plan()
	wing._plan()
	check(not wing.squad.crossing and not wing.squad.support,"no default wing assignment")
	g.rules.coordinate(g,2)
	leader._plan()
	wing._plan()
	check(leader.foe==p and not leader.squad.crossing,"front runner applies direct pressure")
	check(wing.foe==p and wing.squad.crossing and wing.squad.flank.distance_to(p.position)>2.,"second pursuer takes reachable lateral route")
	g.rules.coordinate(g,1)
	check(not wing.squad.crossing and wing.think==0. and wing.destination==p.position,"switch discards old flank")
	wing._plan()
	check(not wing.squad.crossing and g.rules.partner(wing,leader),"nearby allies cooperate without wide flanks")
	wing.position=Vector3(1.,0.,.3)
	check(not g.rules.partner(wing,leader),"limited coordination excludes distant allies")
	g.rules.coordinate(g,0)
	p.velocity=Vector3.RIGHT*4.1
	wing._plan()
	check(not wing.squad.crossing and wing.squad.drift.x>.12,"visible sidestep produces a short lead")
	wing.foe=null
	wing.squad.hunt(wing)
	check(wing.squad.drift==Vector3.ZERO,"lost contact clears lead")
	floor_actor(helper,Vector3(-5.72,3.66,10.96),false)
	helper.foe=leader
	var direction=helper.squad.dodge(helper,Vector3.RIGHT,4.)
	check(direction!=Vector3.ZERO and helper.squad._room(helper,direction,1.21),"short retreat stays on rooftop")
	g.fighters=all

func serum():
	var f=g.fighters[2]
	var victim=g.fighters[3]
	g.ultimate=true
	g.finale=false
	g.mutants=10
	g.humans=g.series.size-g.mutants
	floor_actor(f,Vector3(1.,.01,1.),true)
	victim.change(false)
	victim.protection=0.
	g.lethal_claws=false
	g.strike(f,victim,11.,false,"claws")
	check(f.antidote>0. and not victim.infected,"glancing hit grants a dose but no team change")
	for i in 240: f._bot_remedy(DT)
	check(f.infected and not f.secured_infection and f.injection==0. and f.conversions==0,"AI will not switch teams for a scratch")
	var next=g.fighters[4]
	next.change(true)
	g.strike(next,victim,200.,false,"claws")
	for i in 180: f._bot_remedy(DT)
	check(victim.infected and f.infected and f.conversions==0 and next.secured_infection,"an ally's infection cannot pay for this bot's dose")
	victim.change(false)
	victim.protection=0.
	f.hp=1.
	g.strike(f,victim,200.,false,"claws")
	check(f.hp==f.max_hp and victim.infected and f.stats[1]>0,"bot infection restores health")
	check(g.serum==0. and g.block_ready,"AI cannot take or consume personal serum")
	for i in 360:
		if not f.infected: break
		f._bot_remedy(DT)
	check(not f.infected and f.conversions==1 and g.block_left==5,"bot spends its own cure, player shield intact (returns %d, dose %.2f, injection %.2f, shield %d)"%[f.conversions,f.antidote,f.injection,g.block_left])
	g.ultimate=false

func run():
	g.set_process(false)
	g.set_physics_process(false)
	seed(456)
	await tiers()
	g.start()
	await _sync_navigation()
	coordination()
	serum()
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
