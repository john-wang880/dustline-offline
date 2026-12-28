extends "res://tests/final_start.gd"

# A high opening is available from either side. Check the preview, the
# first steps and an entire flight in the real twelve-player final phase.
func _deployment(lane:int,side:int):
	var tag="%s %d side %d "%[g.arena,lane,side]
	g.initial_team=side
	var fixed=system.choice(g)
	var before=system.rotation.duplicate()
	var team=system.formations(g)[lane]
	var attack=system.entries(g,team,lane)
	var expected=team+attack
	var origin=g.frontier.LEAPS[lane].start
	check(attack[0]==origin and team[0]==g.frontier.TEAMS[lane][0],tag+"high route and same post")
	tap(KEY_ENTER)
	var valid=g.fighters.size()==12 and g.finale and system.active and g.humans==4 and g.mutants==8
	var spacing=INF
	var nearest=INF
	for i in 12:
		var index=(i+1 if i<4 else 0 if i==4 else i) if side==1 else i
		var f=g.fighters[index]
		if f.infected!=(i>=4) or f.alpha!=(i in [4,5]): valid=false
		if f.position.distance_to(expected[i]+UP*.045)>.001 or not clear_position(f.position,capsule) or not clear_position(f.position,boot): valid=false
		for other in g.fighters:
			if other==f: continue
			var gap=f.position.distance_to(other.position)
			spacing=minf(spacing,gap)
			if f.infected!=other.infected: nearest=minf(nearest,gap)
	check(valid,tag+"all markers and collision shapes")
	check(nearest>=8. and spacing>=3.,tag+"spacing %.2f / %.2f"%[nearest,spacing])
	var opponent=g.fighters[1 if side==1 else 4]
	var contact=opponent.upper(1.29)
	check(g.sightline(g._eye(),contact) and -g.sight_pose().basis.z.dot((contact-g._eye()).normalized())>.985,tag+"clear view")
	step(9)
	check(g.player.has_footing() and not g.intercept.active and g.remain<45.,tag+"starts live")
	tap(KEY_E)
	if side==0:
		var before_warning=false
		var commanded=false
		var takeoff=Vector3.ZERO
		var high=0.
		var later=Vector3.ZERO
		for tick in 330:
			step()
			var move=opponent.pounce
			if opponent.ascended and move.warning(opponent,g.player)>=0. and move.state<move.FLIGHT: before_warning=true
			if opponent.launched:
				commanded=opponent.run_time>0. and move.state==move.FLIGHT
				takeoff=opponent.position
			if commanded: high=maxf(high,opponent.position.y-takeoff.y)
			if commanded and opponent.has_footing() and later==Vector3.ZERO: later=opponent.position
			if move.arrivals>0:break
		check(before_warning and commanded and high>2.9,tag+"windup and charged launch")
		check(opponent.pounce.arrivals==1 and later.distance_to(team[0])<1.35 and absf(later.y-team[0].y)<.08,tag+"landed on roof")
	else:
		check(g.player.infected and g.player.ascended and g.player.position.distance_to(origin)<.11,tag+"playable mother on the same start")
		tap(KEY_F)
		hold(KEY_SHIFT,true)
		hold(KEY_W,true)
		step(13)
		tap(KEY_SPACE)
		step()
		check(g.player.launched and g.player.run_time>0.,tag+"manual takeoff")
		hold(KEY_W,false)
		hold(KEY_SHIFT,false)
	check(fixed==system.choice(g) and before==system.rotation,tag+"keeps selection")
	g.go_menu()
	tap(KEY_M)

func run():
	g.set_process(false)
	g.set_physics_process(false)
	system=g.final_start
	capsule.shape=CapsuleShape3D.new()
	boot.shape=CylinderShape3D.new()
	for shape in [capsule,boot]:
		shape.shape.height=1.78
		shape.shape.radius=.355
		shape.collision_mask=1
	space=g.get_world_3d().direct_space_state
	g.ultimate=true
	system.selected=true
	for key in ["pass","quarry","harbor"]:
		g.select_arena(key)
		await _sync_navigation()
		tap(KEY_M)
		var baseline=g.frontier.TEAMS.duplicate(true)
		check(not system.from_above(g),"default street on "+key)
		tap(KEY_V)
		check(system.from_above(g) and g.panel=="briefing","keyboard changes approach")
		for i in g.frontier.LEAPS.size():
			tap(KEY_1+i)
			for side in 2:
				seed(4401+i)
				_deployment(i,side)
				await physics_frame
			g.hud.activate("entry")
			var street=system.formations(g)
			check(street==baseline and system.entries(g,street[i])[0]==g.frontier.FIRST[i],"original street preserved")
			g.hud.activate("entry")
		tap(KEY_ESCAPE)
		g.cycle_light()
		check(system.from_above(g),"lighting preserves approach")
		g.cycle_light()
	g.select_arena("city")
	tap(KEY_M)
	tap(KEY_V)
	check(not system.from_above(g) and system.upcoming(g)==0,"other arenas unaffected")
	tap(KEY_ESCAPE)
	g.select_arena("pass")
	check(system.from_above(g) and system.choice(g)==3,"restores route per map")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
