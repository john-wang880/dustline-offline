extends "res://tests/finale.gd"

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.start()
	for n in 5: await physics_frame
	var p=g.player
	var a=g.fighters[1]
	var steps=g.steps
	for site in [[Vector3(.31,0,20.83), "step"],[Vector3(-6.4,1.22,17.63),"plank"],[Vector3(-6.53,3.65,0),"plank"],[Vector3(15.,4.85,6.9),"step"]]:
		p.position=site[0]
		check(steps.surface(g,p)==site[1],"material beneath feet %s"%p.position)
	p.climbing=true
	check(steps.surface(g,p)=="rung","metal ladder override")
	p.climbing=false
	a.change(true)
	p.position=Vector3(1.,0,3.)
	g.yaw=0.
	a.position=Vector3(3.6,0,3.)
	var right=steps.placement(g,a)
	check(right.x>.7 and right.y>.86,"right side nearby")
	g.yaw=PI
	var left=steps.placement(g,a)
	check(left.y<-.86 and is_equal_approx(right.x,left.x),"pan changes with look")
	g.yaw=0.
	a.position=Vector3(1.,0,5.6)
	check(steps.placement(g,a).z<.9,"rear tone")
	a.position=Vector3(1.,0,-17.)
	check(steps.placement(g,a).is_zero_approx(),"far sounds excluded")
	p.position=Vector3(-6.41,0,5.89)
	a.position=Vector3(-6.41,0,8.735)
	check(steps.placement(g,a).x<.25,"wall muffles sound")
	var reference=0.
	for id in ["step","rung","plank"]:
		var clip=g.sfx._bank[id]
		var pcm=clip.data
		var peak=0
		var energy=0.
		for j in pcm.size()/2:
			var x=pcm.decode_s16(2*j)
			peak=maxi(peak,absi(x))
			energy+=x*x
		var rms=sqrt(energy*2./pcm.size())
		if id=="step": reference=rms
		check(peak<11500 and rms>1200. and absf(linear_to_db(rms/reference))<3. and clip.get_length()<.3,id+" within 3 dB of baseline, no clipping")
	check(g.sfx._bank.reform.get_length()>.45 and g.sfx._bank.reform.get_length()<.55,"short respawn breath")
	g.go_menu()
	g.start(false,0,true)
	await physics_frame
	a=g.fighters[1]
	a.position=g.player.position+Vector3.FORWARD*1.6
	a.protection=0.
	g.strike(g.player,a,2200.,false,"knife")
	for i in 239: g._physics_process(DT)
	check(a.respawn>0. and g.FX.is_empty(),"no early respawn pulse")
	g._physics_process(DT)
	check(a.position.distance_to(g.DUEL_POS[1])<.015 and a.protection==0. and g.FX.size()==12,"revive effects at the new spawn point")
	for mote in g.FX:
		check(mote.node.position.distance_to(a.position)<.75,"shard stays near spawn")
	for i in 26:g._physics_process(DT)
	check(g.FX.is_empty() and a.protection==0.,"pulse is purely visual after revival")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
