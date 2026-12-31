extends "res://tests/astral.gd"

# Use the live level, baked navigation, collision hulls and full pilot code.
# No teleport on a test leg. Set only the start point and the defender.
func _settle(f,p:Vector3,mutant:bool):
	f.position=p+UP*.045
	f.velocity=Vector3.ZERO
	f.change(mutant,mutant)
	f.protection=0.
	for i in 10: f.simulate(DT,Vector3.ZERO,0.,false)
	f.time_alive=3.

func _try_run(n,from:Vector3,b,tag:String):
	_settle(n,from,true)
	var nearest=INF
	var best_y=n.position.y
	var on_bridge=false
	var contact=false
	var trace=[]
	for i in 1020:
		g.clock+=DT
		n.tick(DT)
		if i%120==0: trace.append(n.position.snapped(Vector3.ONE*.1))
		nearest=minf(nearest,n.position.distance_to(g.player.position))
		best_y=maxf(best_y,n.position.y)
		on_bridge=on_bridge or b.lane_contains(n.position,.08)
		if n.position.distance_to(g.player.position)<1.82 and g.clear(n.upper(),g.player.upper()):
			contact=true
			break
		if i%120==119: await physics_frame
	check(contact,"%s %s bot reached defender at %.2f after real movement"%[b.title,tag,nearest])
	if not contact: print("TRACE ",b.title," ",tag," top ",best_y," lane ",on_bridge," ",trace)

func _sync_site():
	var nav=g.get_world_3d().navigation_map
	var region=g.map.region.get_rid()
	for tick in 90:
		await physics_frame
		if NavigationServer3D.map_get_iteration_id(nav)>0 and NavigationServer3D.map_get_closest_point_owner(nav,g.player.position)==region:
			return
	check(false,"live navigation region")

func _closed_sides(b):
	# Sweep the smallest legal collision cylinder from the interior so
	# unrelated scenery outside the nest cannot accidentally pass this check.
	var space=g.get_world_3d().direct_space_state
	var probe=PhysicsShapeQueryParameters3D.new()
	probe.shape=CylinderShape3D.new()
	probe.shape.height=g.Fighter.BODY_HEIGHT-g.Fighter.TUCK_HEIGHT
	probe.shape.radius=.325
	probe.collision_mask=1
	var free=true
	var exit=false
	for direction in [-b.side,b.side,b.forward]:
		var tangent=direction.cross(UP)
		for part in [-.62,-.32,0.,.32,.62]:
			for lift in [.04,.25,.54,.73,.98,1.23]:
				var here=b.center+tangent*part*1.86+UP*(probe.shape.height*.5+lift)
				probe.transform=Transform3D(Basis.IDENTITY,here)
				if not space.intersect_shape(probe,1).is_empty(): free=false
				probe.motion=direction*4.5
				if space.cast_motion(probe)[0]>.94: exit=true
				probe.motion=Vector3.ZERO
	check(free,b.title+" inside is unobstructed")
	check(not exit,b.title+" sides and back stop even a tucked jumper")
	probe.transform=Transform3D(Basis.IDENTITY,b.center+UP*.95)
	probe.motion=UP*4.
	check(space.cast_motion(probe)[0]<.85,b.title+" no rooftop drop")
	probe.transform=Transform3D(Basis.IDENTITY,b.center-b.side*b.offset+UP*1.05)
	probe.motion=-b.forward*(b.depth*.5+1.)
	check(space.cast_motion(probe)[0]==1.,b.title+" open front door")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.ultimate=true
	g.initial_team=0
	g.series.mutant_ai=1
	for arena in g.MAPS:
		seed(31996)
		g.select_arena(arena)
		g.start()
		await _sync_site()
		var origin=g.player.position
		for b in g.map.strongpoints:
			g.player.position=origin
			await _verify(b,arena+" "+b.title)
		g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func _verify(b,arena:String):
	var saved=g.fighters
	var p=g.player
	var n=saved[1]
	var spawn=p.position
	g.fighters=[p,n]
	g.phased=true
	var nav=g.get_world_3d().navigation_map
	var path=NavigationServer3D.map_get_path(nav,spawn,b.center,true,3 if g.high_routes else 1)
	check(path.size()>1 and path[-1].distance_to(b.center)<.45,arena+" has stairs from spawn to deck")
	if path.size()>0: print(arena," ROUTE ",path)
	# An ordinary walking character must climb the bridge without jumping.
	_settle(p,b.entry(),false)
	var rear=0.
	for tick in 210:
		p.simulate(DT,b.forward,4.8,false)
		rear=(p.position-b.start).dot(b.forward)
		if rear>b.span+b.depth*.45:break
	check(b.deck_contains(p.position,.05) and absf(p.position.y-b.center.y)<.15,arena+" player walks onto deck "+str(p.position))
	for tick in 210:
		p.simulate(DT,-b.forward,4.8,false)
		if (p.position-b.start).dot(b.forward)<-.6: break
	check(p.position.distance_to(b.entry())<.16 and p.has_footing(),arena+" player walks back to the roof "+str(p.position)+" expected "+str(b.entry()))
	for i in 3:
		_settle(p,b.guard(i),false)
		check(b.deck_contains(p.position) and p.has_footing(),arena+" guard "+str(i)+" clear and supported")
	_settle(p,b.guard(1),false)
	check(g.clear(p.upper(1.58),b.entry()+UP*1.20),arena+" sight along raised approach")
	check(b.lane>=1.5 and b.lane<=2.0 and b.width>4.5,arena+" narrow choke with team room")
	for part in g.map.body.get_children():
		if not part.has_meta("strongpoint"):continue
		var drop=(part.basis.y.abs()*part.shape.size.y+part.basis.z.abs()*part.shape.size.z)*.5
		check(part.position.y-drop.y>=2.6,arena+" walkable structure clears the road")
	if b.index>0: _closed_sides(b)
	await _try_run(n,b.entry(),b,"entry")
	await _try_run(n,spawn,b,"spawn")
	g.fighters=saved
