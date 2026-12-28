extends "res://tests/trials.gd"

# Compare the markers used for the pre-match board with the first physics
# positions. Never rely on a screenshot or the order of a previous match.
func _check_group(at:int,side:int):
	var sys=g.final_start
	var defenders=sys.formations(g)[at]
	var attackers=sys.entries(g,defenders,at)
	var expected=defenders+attackers
	var label="%s %s / %d "%[g.map_title,sys.lanes(g)[at][0],side]
	var previous=sys.rotation.duplicate()
	g.initial_team=side
	tap(KEY_ENTER)
	check(g.state=="active" and g.panel=="" and sys.active and sys.station==at and g.remain==45.,label+"enter")
	check(sys.rotation==previous,label+"fixed start leaves rotation intact")
	var placed=true
	var offset=1 if side==1 else 0
	for k in expected.size():
		var i=k+offset if k<4 else (0 if side==1 and k==4 else k)
		var f=g.fighters[i]
		if f.position.distance_to(expected[k]+UP*.045)>.001 or f.infected!=(k>=4) or f.alpha!=(k in [4,5]):placed=false
	check(placed,label+"all twelve markers")
	check(g.player.infected==(side==1) and g.player.alpha==(side==1),label+"correct viewpoint")
	step(12)
	tap(KEY_M)
	check(not g.map_open and g.panel=="",label+"release live map")
	g.go_menu()
	tap(KEY_M)
	check(sys.choice(g)==at and sys.upcoming(g)==at and g.panel=="briefing",label+"repeat station")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.ultimate=true
	var sys=g.final_start
	for i in 8:await physics_frame
	tap(KEY_M)
	check(g.panel=="","regular menu leaves M available")
	g.hud.activate("period")
	g.hud.activate("briefing")
	check(g.panel=="briefing" and sys.choice(g)==-1,"mouse opens station board")
	tap(KEY_M)
	check(g.panel=="","M closes board")
	tap(KEY_M)
	tap(KEY_TAB)
	check(g.initial_team==1 and g.panel=="briefing","switch attacker on board")
	tap(KEY_TAB)
	check(g.initial_team==2,"random side")
	tap(KEY_TAB)
	check(g.initial_team==0,"switch back to defender")
	tap(KEY_ESCAPE)
	check(g.panel=="","escape without joining")
	for arena in g.MAPS.size():
		await _sync_navigation()
		var count=sys.formations(g).size()
		check(count==sys.lanes(g).size() and sys.choice(g)==-1,"fresh list matches positions")
		tap(KEY_M)
		tap(KEY_UP)
		check(sys.choice(g)==count-1,"backward wrap")
		tap(KEY_RIGHT)
		check(sys.choice(g)==-1,"forward wrap")
		tap(KEY_9)
		check(sys.choice(g)==-1,"unknown number ignored")
		for i in count:
			tap(KEY_1+i)
			check(sys.choice(g)==i and sys.upcoming(g)==i,"keyboard chooses "+sys.lanes(g)[i][0])
			for side in 2:
				_check_group(i,side)
				await physics_frame
		tap(KEY_0)
		check(sys.choice(g)==-1 and sys.upcoming(g)==0,"rotation resumes")
		g.hud.activate("play")
		check(sys.station==0 and sys.upcoming(g)==1,"rotation advances only on play")
		g.go_menu()
		g.hud.activate("briefing")
		g.hud.activate("post_2")
		g.hud.activate("close")
		check(sys.choice(g)==1 and g.panel=="","mouse chooses station")
		g.next_map()
		# Queue play immediately after replacing the map. A stale region must
		# not consume a tick or make a bot move on the old navigation mesh.
		sys.choose(g,1)
		g.start()
		var start=g.player.position
		step()
		check(g.clock==0. and g.remain==45. and g.player.position==start,"no simulation on a stale region")
		await _sync_navigation()
		step()
		check(g.clock==DT and g.remain<45. and sys.waiting==0.,"exact first tick after map sync")
		g.go_menu()
		if arena<g.MAPS.size()-1: sys.choose(g,-1)
	check(sys.choice(g)==1 and sys.upcoming(g)==1,"pinned choice restored per arena")
	g.cycle_light()
	check(sys.choice(g)==1,"night keeps city choice")
	g.hud.activate("classic")
	tap(KEY_M)
	check(not sys.selected and g.panel=="","classic menu ignores final shortcut")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
