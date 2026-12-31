extends "res://tests/astral.gd"

func local_training():
	var m=g.pursuit_model
	var p=g.player
	var history={}
	var pos=p.position
	var old=m.weights[0]
	p.velocity=Vector3.RIGHT*4.
	for i in 18:
		p.position.x+=.6
		m.lead(p,Vector3.RIGHT,history,i*.15)
	p.velocity=Vector3.ZERO
	p.position=pos
	check(m.counts[0]==17 and m.counts[1]==0 and old!=m.weights[0],"local predictor learns separate visible player movement")
	var cfg=ConfigFile.new()
	m.write(cfg)
	var n=preload("res://pursuit_model.gd").new()
	n.read(cfg)
	check(n.weights==m.weights and n.counts==m.counts,"model reload")
	n.enabled=false
	n.update(0,Vector3.RIGHT,-1.)
	check(n.weights==m.weights and n.counts==m.counts,"training opt-out freezes coefficients")

func field():
	var p=g.player
	var b=g.fighters[1]
	var c=g.fighters[2]
	g.phased=true
	g.clock=25.
	g.countdown=0.
	g.remain=130.
	g.lethal_claws=true
	b.change(true)
	p.protection=0.
	g.hud.activate("block")
	check(g.block_enabled and g.block_ready,"cannot change personal serum in play")
	g.strike(b,p,350.,false,"claws")
	check(not p.infected and p.hp==100. and g.block_left==4 and b.stats[1]==0,"first lethal claw blocked")
	g.equip(1)
	check(g.block_left==4,"no free shield from changing bag")
	c.protection=0.
	g.strike(b,c,350.,false,"claws")
	check(c.infected and b.antidote>0. and g.serum==0.,"AI earns its own antidote without consuming personal serum")
	for i in 4:
		g.strike(b,p,350.,false,"claws")
		check(not p.infected and p.hp==100. and g.block_left==3-i,"shield count "+str(3-i))
	g.strike(b,p,350.,false,"claws")
	check(p.infected and g.block_left==0,"sixth claw converts")
	g.lethal_claws=false
	for attempt in range(1,4):
		if attempt>1:
			p.protection=0.
			g.strike(b,p,350.,false,"claws")
		var target=g.fighters[3]
		target.protection=0.
		g.strike(p,target,10.,false,"claws")
		check(not target.infected and g.serum==15.,"nonlethal scratch grants dose %d"%attempt)
		g._local(.25)
		g.strike(p,target,10.,false,"claws")
		check(g.serum==15.,"claw refreshes timer")
		g.use_action()
		g._local(1.9)
		check(p.infected and g.cure_time>0. and g.serum==0.,"injection consumes one dose")
		g._local(.11)
		check(not p.infected and not g.block_ready and g.cures_this_round==attempt,"repeat cure without replenishing shield")
	hold(KEY_W,true)
	hold(KEY_SHIFT,true)
	for i in 16: g._local(DT)
	check(g.sprint==0.,"no shift sprint")
	hold(KEY_SHIFT,false)
	hold(KEY_W,false)
	p.change(true)
	p.protection=0.
	var h=g.fighters[4]
	h.change(false,true,true)
	g.strike(h,p,1e5,false,"hero_cut")
	p.tick(50.)
	g._camera(DT)
	check(p.eliminated and p.hp<=0. and p.respawn>0. and not g.hands.visible and g.watching>0,"knifed player observes instead of respawning")
	var watched=g.watching
	g.watch_next(1)
	check(g.watching>0 and g.watching!=watched,"cycle surviving allies")
	for f in [b,c]:
		f.protection=0.
		g.strike(h,f,1e5,false,"hero_cut")
	g._physics_process(DT)
	check(g.state=="end" and g.human_win and g.out_count==3 and g.mutants==0,"round ends on last execution")
	g.next_round()
	check(g.state=="active" and g.block_left==5 and g.out_count==0 and g.cures_this_round==0 and g.watching<0,"round refreshes shield and roster")
	g.phased=true
	g.clock=34.
	b=g.fighters[1]
	b.change(true)
	b.protection=0.
	g.strike(g.player,b,1e5,false,g.blade)
	g._physics_process(DT)
	check(g.state=="end" and g.finishing(),"last execution retains seal before result")
	g.t+=2.6
	check(g.finishing(),"seal held after the old fade window")
	g.t+=.46
	check(g.finishing(),"last cut still visible just before the three-second fade completes")
	g.t+=.06
	check(not g.finishing(),"result after seal")

func run():
	await physics_frame
	seed(181)
	g.set_physics_process(false)
	g.set_process(false)
	g.ultimate=true
	g.start()
	await _sync_navigation()
	local_training()
	field()
	g.go_menu()
	g.hud.activate("block")
	g.hud.activate("learn")
	check(not g.options.get_value("game","personal_serum") and not g.options.get_value("game","local_learning"),"preferences stored")
	g.start()
	check(not g.block_ready and not g.pursuit_model.enabled,"personal opt-out retained")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
