extends "res://tests/trials.gd"

# Isolate the movement test from AI fire and knockback. Use the actual
# alpha opening and local motor, including ability, acceleration and grace.
func local(frames:int=1):
	for i in frames:
		g.clock+=DT
		g.player.tick(DT)
		g._local(DT)

func cross_hall(runup:int,brake:int,angle:float=0.,dash:bool=true,change:bool=true):
	g.final_start.rotation["city"]=1
	g.start()
	var p=g.player
	var roster=g.fighters
	g.fighters=[p]
	local(8)
	if change: tap(KEY_E)
	g.yaw+=angle
	local(35)
	hold(KEY_S,true)
	local(11)
	hold(KEY_S,false)
	local(7)
	if dash: tap(KEY_F)
	hold(KEY_W,true)
	local(runup)
	var src=p.position
	tap(KEY_SPACE)
	var high=-INF
	var up=false
	var landing=Vector3.ZERO
	for i in 87:
		if i==brake:
			hold(KEY_W,false)
		local()
		up=up or p.launched
		high=maxf(high,p.position.y)
		if i>35 and p.has_footing() and landing==Vector3.ZERO:landing=p.position
	hold(KEY_W,false)
	var ok=absf(p.position.y-5.50)<.08 and p.has_footing() and p.position.distance_to(g.Astral.PALACE_POST)<3.65
	var touched=landing.distance_to(g.Astral.PALACE_POST)<3.3
	var result=[ok and up and touched and high>6.66 and src.y<3.7,landing.y]
	g.fighters=roster
	g.go_menu()
	return result

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.ultimate=true
	g.final_start.selected=true
	g.initial_team=1
	await _sync_navigation()
	for n in range(6,22):
		check(cross_hall(n,21)[0],"charged roof jump, run-up %d ticks"%n)
		await physics_frame
	for angle in [-.075,0.,.075]:
		for release in [14,18,22]:
			check(cross_hall(13,release,angle)[0],"turn %.3f, release %d ticks after jumping"%[angle,release])
			await physics_frame
	check(cross_hall(22,21)[1]<.1,"too late after leaving the edge")
	await physics_frame
	var slow=cross_hall(13,21,0.,false)
	# At walking pace the mother lands on the lower awning, below the roof.
	check(not slow[0] and absf(slow[1]-2.78)<.08,"without rush the lower ledge catches the jump")
	await physics_frame
	check(cross_hall(13,21,0.,true,false)[1]<.1,"unevolved mother cannot use this line")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
