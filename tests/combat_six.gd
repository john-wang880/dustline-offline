extends "res://tests/squad.gd"

func pack(p,a,b,c):
	g.rules.coordinate(g,2)
	floor_actor(p,Vector3(1.,.01,5.),false)
	for enemy in [a,b,c]:
		floor_actor(enemy,Vector3(1.,.01,.2),true)
		enemy.foe=p
		enemy.aim=true
	for enemy in [a,b,c]: enemy._plan()
	check(a.squad.lane==0 and b.squad.lane==1 and c.squad.lane==-1,"three runners commit to different lanes")
	check(b.squad.drift.x*c.squad.drift.x<0. and a.squad.drift.is_zero_approx(),"two wings, one direct chaser")
	check(c.squad.can_rush(c,3.2,0.) and not c.squad.can_rush(c,3.2,2.4),"close with support but save dash for high ground")
	p.velocity=Vector3.RIGHT*4.7
	var lead=a.squad.claw_lead(p,Vector3.BACK,a.CLAW_HIT)
	check(lead.x>.3 and lead.x<=.491,"limited anticipation of a crossing target")
	b.aim=false
	b.squad.hunt(b)
	check(b.squad.lane==0 and b.squad.drift.is_zero_approx(),"contact lost resets the flank")
	var rank=a.squad.quarry(a,p,8.)
	g.reload_time=1.
	check(a.squad.quarry(a,p,8.)<rank,"visible reload invites attack")
	g.reload_time=0.
	floor_actor(b,Vector3(1.,.01,-1.),false)
	b.squad.rally(b)
	check(b.squad.regrouping and b.destination==p.position,"isolated guard moves to friend")
	b.position=p.position+Vector3.FORWARD*2.
	g.reload_time=.52
	b.ammo=1
	b.squad.cover(b)
	check(b.reload_time==0.,"keep firing while the other guard reloads")
	g.reload_time=0.
	b.squad.cover(b)
	check(b.reload_time==g.Kit.GUNS[b.gun].reload,"reload with an ally covering")

func melee(a,b):
	a.gun="A033"
	floor_actor(a,Vector3(1.,.01,3.),false)
	a.rotation.y=0.
	floor_actor(b,Vector3(1.,.01,1.),true)
	check(not a.squad.try_finish(a,b,2.),"hold fire on attachment until lethal")
	b.hp=10.
	check(a.squad.try_finish(a,b,2.),"swing committed")
	for i in 17: a.squad.advance_thrust(a,DT)
	check(b.hp==10.,"no pre-contact damage")
	b.position.x+=1.12
	a.squad.advance_thrust(a,DT)
	check(b.hp==10.,"a sidestep evades an AI bayonet")
	b.position.x-=1.12
	a.squad.try_finish(a,b,2.)
	b.change(true)
	b.protection=0.
	b.hp=10.
	a.squad.advance_thrust(a,.31)
	check(b.hp==10.,"new life cannot inherit queued hit")
	a.squad.try_finish(a,b,2.)
	a.squad.advance_thrust(a,.31)
	check(b.eliminated and a.merit()==40 and a.tactics.slays==1,"bot bayonet grants one round elimination and score")
	check(g.reports[0].id==a.gun and g.reports[0].action=="斩杀" and g.feed.is_empty() and not g.sfx.pending_call,"other fighter earns a silent medal")

func ledger(p,a,b,c):
	g.clock+=1.
	floor_actor(c,Vector3(1.,.01,-1.),true)
	g.strike(a,c,99999.,true,a.gun)
	check(g.reports[0].killer==a.title and g.reports[0].combo==2 and g.reports[0].action=="爆头","other fighter's streak, weapon, headshot")
	b.change(true)
	b.protection=0.
	g.strike(b,a,9999.,false,"claws")
	check(g.reports[0].infected and g.reports[0].victim==a.title and g.reports[0].id=="claws" and g.round_chain(a)==2,"infection history and victim round total")
	g.block_left=0
	g.strike(b,p,999.,false,"claws")
	check(g.reports.size()==4 and g.reports[0].mine and g.reports[0].combo==2,"infection of local player remains visible")
	p.change(false)
	p.protection=0.
	for i in 3:
		b.change(true)
		b.protection=0.
		g.strike(p,b,99999.,i==0,"A080")
		if i==0: check(g.sfx.pending_call==g.sfx.CALLS["爆头"],"solo headshot call")
	check(g.combo==3 and g.sfx.pending_call==g.sfx.CALLS[3],"simultaneous contacts coalesce into triple kill")
	check(g.reports.size()==4 and g.feed.size()==1,"dedicated personal slot")
	var badge=g.hud.Medal
	check(badge.active(g) and badge.age(g)==0. and badge.title(g.combo)=="TRIPLE KILL","centre emblem uses the strongest local result")
	check(badge.tier(2)!=badge.tier(3) and badge.tier(4)!=badge.tier(5) and badge.title(22)=="GODLIKE","graduated medal art and title cap")
	g.state="end"
	g.end_at=g.t
	check(g.finishing(),"last kill gets its medal before results")
	g.t+=badge.SPAN+.01
	check(not g.finishing(),"round-end medal expires even while simulation is stopped")
	g.state="active"
	var call=g.sfx.pending_call
	g.pause()
	g.sfx._process(1.)
	check(g.sfx.pending_call==call,"freeze pending voice on pause")
	g.resume()
	g.sfx._process(.32)
	check(not g.sfx.pending_call and g.sfx._caller.stream==call,"one priority line on resume")
	for key in g.sfx.CALLS:
		var length=g.sfx.CALLS[key].get_length()
		if key is int and key==10: check(length>1.8 and length<2.6,"ten kills plus Godlike")
		else: check(length>.6 and length<1.8,"short English call")
	for n in range(7,11):
		check(badge.tier(n)!=badge.tier(n-1),"distinct high medal")
		check(badge.title(n)==["SEVEN KILLS","EIGHT KILLS","NINE KILLS","GODLIKE"][n-7],"title matches count")
		g.sfx.announce(n,"斩杀")
		check(g.sfx.pending_call==g.sfx.CALLS[n] and g.sfx.pending_call!=g.sfx.CALLS[n-1],"spoken high kill count")
	g.clock+=4.21
	g.reward("斩杀","C002",false,true)
	check(g.combo==4 and g.sfx.pending_call==g.sfx.CALLS[4],"next tier after the previous card expired")
	var order=g.series.ranking(g.fighters)
	check(order[0][0]==p and order[0][1][3]==p.merit(),"sorted by total points")
	g.series.totals[c.id]=[0,0,0,9000]
	check(g.series.ranking(g.fighters)[0][0]==c,"total includes previous rounds")
	for down in [true,false]:
		var key=InputEventKey.new()
		key.physical_keycode=KEY_TAB
		key.pressed=down
		g._input(key)
		check(g.scores==down,"hold Tab and release")
	check(badge.active(g) and g.feed[0].combo==4,"fourth kill keeps the round ribbon")
	g.slash_time=g.clock
	g.reward("斩杀","C002",false,true)
	check(badge.active(g) and badge.age(g)<0.,"blade wings wait for contact stamp")
	g.clock+=g.Blade.STAMP_DELAY
	check(badge.age(g)==0. and badge.title(g.combo)=="RAMPAGE","fifth kill stamps together with its medal")
	g.hud.activate("calls")
	g.sfx.announce(4,"斩杀")
	check(not g.sfx.pending_call and not g.options.get_value("audio","calls"),"disable speech independently of other sound")
	g.hud.activate("calls")
	g.sfx.announce(19,"击杀")
	check(g.sfx.pending_call==g.sfx.CALLS[11],"high chains cap at the final call")
	g.sfx.clear_match()
	check(not g.sfx.pending_call,"navigation cancels stale call")
	g.motion=true
	g.weapon=0
	g.ads=0.
	g.impact_pulse=0.
	g.hit_time=0.
	b.change(true,true)
	b.protection=0.
	b.shield=100.
	g.strike(p,b,40.,false,"A080")
	g._camera(0.)
	var sight=g.sight_pose()
	check(g.hit_armor and g.impact_pulse>0. and sight.origin.distance_to(g.cam.position)>.005,"shield contact creates a render-only pulse")
	check(sight.basis.z.is_equal_approx(g.cam.basis.z),"contact preserves shot axis")
	g.motion=false
	g._camera(0.)
	check(g.cam.transform.is_equal_approx(g.sight_pose()),"motion toggle suppresses the pulse")
	g.motion=true
	g.ads=1.
	g._camera(0.)
	check(g.cam.transform.is_equal_approx(g.sight_pose()),"scope remains stable")
	g.select_weapon(1)
	check(g.impact_pulse==0.,"contact does not carry to next gun")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.series.size=16
	g.start()
	await _sync_navigation()
	g.phased=true
	g.countdown=0.
	var all=g.fighters
	g.fighters=all.slice(0,4)
	pack(all[0],all[1],all[2],all[3])
	melee(all[1],all[2])
	ledger(all[0],all[1],all[2],all[3])
	g.fighters=all
	g.go_menu()
	check(g.reports.is_empty() and g.chains.is_empty(),"clear reports for next round")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
