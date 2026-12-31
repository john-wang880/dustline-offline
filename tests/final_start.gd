extends "res://tests/trials.gd"
const UPWARD=Vector3.UP
var system
var space
var capsule=PhysicsShapeQueryParameters3D.new()
var boot=PhysicsShapeQueryParameters3D.new()

func clear_position(pos,shape):
	shape.transform=Transform3D(Basis.IDENTITY,pos+UPWARD*.89)
	return space.intersect_shape(shape,1).is_empty() and not g.clear(pos+UPWARD*.11,pos-UPWARD*.19)

func _opening(m:int,station:int,team:int):
	g.initial_team=team
	g.hud.activate("play")
	var p=g.player
	var prefix="%s / %d / %d "%[g.map_title,station,team]
	check(g.ultimate and g.finale and g.phased and g.countdown==0. and system.active and system.station==station and g.remain==45.,prefix+"immediate final phase")
	check(g.fighters.size()==12 and g.humans==4 and g.mutants==8 and g.supply.size()==(g.frontier.AMMO.size() if g.frontier else g.Astral.AMMO.size() if g.city else g.Depot.AMMO.size() if g.depot else 6),prefix+"all players and items")
	var valid=true
	var nearest=INF
	var smallest=INF
	var alpha=0
	for f in g.fighters:
		if f.alpha:alpha+=1
		if not clear_position(f.position,capsule) or not clear_position(f.position,boot):
			valid=false
			print("obstruction ",f.position)
		for other in g.fighters:
			if other==f:continue
			var gap=other.position.distance_to(f.position)
			smallest=minf(smallest,gap)
			if other.infected!=f.infected: nearest=minf(nearest,gap)
	check(valid and alpha==1 and not p.ascended and p.alpha==(team==1),prefix+"both hitboxes, one mother and correct team")
	check(nearest>=8. and smallest>=3.,prefix+"spawn spacing %.2f / %.2f"%[nearest,smallest])
	var enemy=g.fighters[1 if team==1 else 4]
	var focus=enemy.position+UPWARD*1.31-g._eye()
	var exposing=g.sightline(g._eye(),enemy.position+UPWARD*1.31)
	check(exposing and focus.length()<19. and -g.sight_pose().basis.z.dot(focus.normalized())>.985,prefix+"visible front %.2f"%focus.length())
	var spawn=p.position
	step(9)
	check(g.humans==4 and p.has_footing() and absf(p.position.y-spawn.y)<.1,prefix+"solid footing")
	tap(KEY_E)
	if team==0:
		tap(KEY_V)
		check(p.hero and g.hero_kit and g.primary==g.bags[g.bag][0] and g.blade=="claymore",prefix+"hero loadout")
		tap(KEY_1)
		check(g.weapon==2 and g.weapon_id()=="hero_knife",prefix+"hero knife")
	else:
		tap(KEY_2)
		check(p.alpha and p.ascended and g.weapon==5,prefix+"ascended mother projectile")
		tap(KEY_3)
		check(g.weapon==3,prefix+"claws")
	hold(KEY_M,true)
	var left=g.remain
	step(11)
	hold(KEY_M,false)
	check(g.remain<left and g.seconds_left()==45,prefix+"map leaves game time running")
	g.pause()
	left=g.remain
	step(30)
	check(g.remain==left,prefix+"pause stops time")
	g.resume()
	g.go_menu()
	check(not system.active and not g.hero_kit,prefix+"reset after leaving")

func _clocks():
	for full in [15.,45.,165.,180.]:
		var remaining=full
		var exact=true
		for frame in range(1,int(full*60)+1):
			remaining=g.after_tick(remaining,DT)
			if frame%60==0 and remaining!=full-float(frame)/60.: exact=false
		check(exact and remaining==0.,"exact timer for %.0f seconds"%full)
	check(absf(g.after_tick(.012345,.002)-.010345)<.0000001,"fractional times not truncated")
	g.initial_team=0
	g.ultimate=true
	system.selected=false
	g.start()
	# Keep the booked carrier present but on a long revive timer. Both
	# factions must exist for the timer to run the full 180 seconds.
	var full=g.fighters
	var carrier=g.fighters[g.outbreak.booked[0]]
	g.fighters=[g.player,carrier]
	step(899)
	check(not g.phased and g.countdown>0.,"before outbreak")
	step()
	check(g.phased and g.countdown==0. and g.remain==165.,"exact 15 s of 180")
	carrier.respawn=240.
	step(6899)
	check(not g.warning and not g.finale and g.seconds_left()==51,"before warning")
	step()
	check(g.warning and not g.finale and g.seconds_left()==50,"warning")
	step(299)
	check(not g.finale and g.seconds_left()==46,"before final phase")
	step()
	check(g.finale and g.seconds_left()==45 and not system.active,"normal route enters final phase")
	step(2699)
	check(g.state=="active" and g.seconds_left()==1,"last playable tick")
	step()
	check(g.state=="end" and g.remain==0. and g.human_win and absf(g.clock-180.)<.00001,"180 s including warmup")
	g.fighters=full
	g.go_menu()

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
	for i in 4:await physics_frame
	space=g.get_world_3d().direct_space_state
	check(g.ultimate and not system.selected and not system.active,"full round by default")
	g.hud.activate("period")
	check(system.selected and not system.active,"explicit shortcut selected")
	for m in 7:
		g.select_arena(["city","depot","fort","pass","quarry","harbor","city"][m])
		if m==6: g.cycle_light()
		await _sync_navigation()
		var count=system.formations(g).size()
		for team in 2:
			for i in count:
				_opening(m,i,team)
				await physics_frame
		g.initial_team=2
		g.start()
		check(g.humans==4 and g.mutants==8 and g.player.infected==g.player.alpha,"random start has four defenders")
		system.rotation.clear()
		g.go_menu()
	g.start(true,7)
	check(not system.active and g.practice and not g.finale and g.circuit.active,"solo unaffected")
	tap(KEY_C)
	check(not system.active and g.duel and not g.finale and g.circuit.active,"pursuit unaffected")
	g.go_menu()
	g.hud.activate("classic")
	check(not system.selected and not g.ultimate,"classic disables shortcut")
	g.hud.activate("period")
	g.start()
	check(not g.finale and not system.active and g.countdown==15. and g.remain==180.,"classic opening")
	g.go_menu()
	_clocks()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
