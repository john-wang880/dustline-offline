extends "res://tests/astral.gd"

func fight(mode):
	g.ultimate=mode
	g.series.length=5
	g.initial_team=0
	g.start()
	await physics_frame
	g.phased=true
	g.countdown=0.
	g.clock=19.
	g.block_ready=false
	g.finale=false
	var p=g.player
	var enemy=g.fighters[1]
	var ally=g.fighters[2]
	var third=g.fighters[3]
	p.change(false)
	p.protection=0.
	enemy.change(true)
	enemy.protection=0.
	g.strike(p,enemy,99000.,false,"A033")
	check(g.round_chain(p)==1 and g.feed[0].combo==1,"one shot")
	enemy.tick(4.)
	g.clock+=37.
	enemy.protection=0.
	g.strike(p,enemy,99000.,false,"mounted",Vector3.ZERO,"A080")
	check(g.combo==2 and g.blade_streak==1 and g.sfx.pending_call==g.sfx.CALLS[2],"stock 37 seconds later is a double")
	third.change(true)
	third.protection=0.
	g.strike(third,p,99000.,false,"claws")
	check(g.combo==2 and g.blade_streak==1 and p.infected,"infection cannot erase either total")
	ally.change(false)
	ally.protection=0.
	p.protection=0.
	g.strike(ally,p,99000.,false,"A003")
	check(p.respawn>0. and g.round_chain(p)==2,"shot death holds the count")
	p.tick(g.respawn_delay)
	g.clock+=9.
	check(p.respawn==0. and p.infected and g.combo==2,"respawn holds the count")
	p.protection=0.
	g.strike(p,ally,99000.,false,"claws")
	check(ally.infected and g.combo==3 and g.round_chain(ally)==1 and g.sfx.pending_call==g.sfx.CALLS[3],"infecting a survivor adds one, both sides retain totals")
	if mode:
		g.use_action()
		for i in 120: g._local(DT)
		check(not p.infected and g.cures_this_round==1 and g.combo==3,"serum keeps three")
	else:
		p.change(false)
	for n in range(4,13):
		enemy.change(true)
		enemy.protection=0.
		g.clock+=8.
		g.strike(p,enemy,99000.,false,"A033")
		check(g.combo==n and g.feed[0].combo==n and g.sfx.pending_call==g.sfx.CALLS[mini(n,11)],"display and speech "+str(n))
	g.pause()
	g.resume()
	check(g.combo==12 and p.stats[0]+p.stats[1]==12,"pause preserves twelve")
	g.series.finish(g)
	g.state="end"
	g.next_round()
	check(g.series.number==2 and g.combo==0 and g.blade_streak==0 and g.chains.is_empty(),"new round alone clears round totals")
	check(g.feed.is_empty() and not g.sfx.pending_call and g.series.score(g.player)[0]==11,"new round clears transient UI and retains match stats")
	g.go_menu()

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	for mode in [false,true]: await fight(mode)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
