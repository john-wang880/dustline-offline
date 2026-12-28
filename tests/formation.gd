extends "res://tests/astral.gd"

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.initial_team=0
	g.ultimate=true
	g.start()
	for _i in 6: await physics_frame
	var nav=g.get_world_3d().navigation_map
	var deadline=Time.get_ticks_msec()+3000
	while Time.get_ticks_msec()<deadline and NavigationServer3D.map_get_closest_point_owner(nav,Map.START[0])!=g.map.region.get_rid():
		OS.delay_msec(1)
		await physics_frame
	var tested={}
	seed(7383)
	var previous=g.map.last_opening
	var unique=true
	var street=Vector3(-7.31,.02,-21.11)
	for _round in 80:
		g.start()
		var id=g.map.last_opening
		if previous==id: unique=false
		previous=id
		if id in tested: continue
		tested[id]=true
		var climbed=[]
		var walking=true
		var grounded=true
		var origin=[]
		for f in g.fighters: origin.append(f.position)
		check(origin==Map.START,"same starting streets %d"%id)
		for i in 418:
			g._physics_process(DT)
			for f in g.fighters:
				if f.climbing and f.id not in climbed: climbed.append(f.id)
				if f.position.distance_to(origin[f.id])>.21: walking=false
				if f.pursuit.index>=0 and f.pursuit.kind=="gap": grounded=false
				origin[f.id]=f.position
		check(walking and grounded and not g.phased and g.player.position.distance_to(Map.START[0])<.11,"walk or climb without warps and without moving local player %d"%id)
		check(climbed.size()>=3,"human ladders used by %s"%[climbed])
		for f in g.fighters.slice(1):
			var dist=f.position.distance_to(f.guard)
			var height=absf(f.position.y-f.guard.y)
			check(dist<1.84 and height<.19 and not f.climbing,"opening %d guard %d near post %.2f m at %s, expected %s"%[id,f.id,dist,f.position,f.guard])
		if tested.size()==Map.OPENINGS.size(): break
	check(unique and tested.size()==Map.OPENINGS.size(),"all openings, no immediate repeat")
	g.start(true,5)
	g.start(false,0,true)
	check(g.map.last_opening==previous,"solo practice and sparring do not affect rotation")
	g.start(true,5)
	var p=g.player
	p.position=street
	p.velocity=Vector3.ZERO
	for i in 97: p.simulate(DT,-N,4.92,false)
	check(p.position.z> -14. and p.position.y<.1 and absf(p.position.x-street.x)<.09,"exit below west overhang without snagging or climbing")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
