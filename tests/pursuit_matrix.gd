extends "res://tests/astral.gd"
# Stress replay. Measure single contact with a stationary, unarmed survivor
# from each reserve and start. -- quick checks the first eight reserves
# with one actor (or all three forms in mixed mode). Use -- filter to
# select destinations by name.
var mixed=false
var crouched=false
var destinations={
"dial":Map.Sundial.POST,"ledge":Map.Sundial.LEDGE,"shade":Map.Sundial.SHADE,
"gate":Vector3(-.42,0,-20.3),"under_red":Vector3(5.167,0,-13.08),
"dial_edge":Vector3(3.12,6.521,-22.52),"arcade_edge":Vector3(6.424,5.332,-12.02),
"ferry":Vector3(2.8,4.24,7.414),"ferry_corner":Vector3(.654,4.24,6.262),
"bell_north":Vector3(12.852,6.171,5.951),"ferry_under":Vector3(3.71,.02,7.14),
"overlook":Vector3(-6.,5.50,-20.284),"wind":Vector3(-18.,4.42,-20.61),
"beam":Vector3(-10.776,4.42,-20.21),"cellar":Vector3(-19.267,0,-20.03),
"wind_near":Vector3(-17.921,1.396,-11.168),"wind_tall":Vector3(-16.,2.994,-13.883),
"blue":Vector3(-17.12,4.02,-1.24),"red":Vector3(-16.645,4.66,-7.443),
"under":Vector3(-17.16,0,-1.864),"dyer":Vector3(-17.04,0,-7.9),
"weave":Vector3(-6.543,3.65,9.545),"weave_crate":Vector3(-3.632,4.99,12.202),
"plank":Vector3(-6.514,3.65,.15),"west":Vector3(-21.465,3.56,1.64),
"bell":Vector3(15.188,4.85,6.426),"bell_crate":Vector3(18.22,6.176,10.894),
"step":Vector3(15.,3.44,13.7),"end":Vector3(8.07,4.85,7.39),
"arch":Vector3(1.406,3.65,-7.952),"tower":Vector3(-3.612,4.94,-6.41),
"east":Vector3(24.546,5.50,5.542),"dye":Vector3(24.,5.50,-4.97),
"side":Vector3(26.021,6.857,.213),"deck":Vector3(21.337,4.454,-10.016),
"branch":Vector3(15.355,3.65,-8.573),"shop":Vector3(24.627,0,1.45),
"box":Vector3(7.4,2.74,11.34),"cross":Vector3(-14,0,6.05),
"court":Vector3(1.623,0,7.15),"far":Vector3(25.,0,-20.172)}
func run():
	g.set_process(false)
	g.set_physics_process(false)
	var args=OS.get_cmdline_user_args()
	for key in g.FIELDS:
		if key in args: g.select_arena(key)
	g.start()
	await _sync_navigation()
	var all=g.fighters
	var test_ids=[2,3] if not "quick" in args else [2]
	var count=0
	var wins=0
	var bases=Map.RESERVES+Map.START
	if g.frontier:
		mixed="mixed" in args
		if mixed: test_ids=[2,3,4]
		var level=g.frontier
		bases=level.RESERVES+level.START
		destinations.clear()
		for i in level.POSTS.size(): destinations["guard%d"%i]=level.POSTS[i]
		for i in level.TEAMS.size(): destinations["team%d"%i]=level.TEAMS[i][0]
		for i in level.STATIONS.size(): destinations["roof%d"%i]=level.STATIONS[i][1]
		for i in level.GAPS.size():
			for side in 2: destinations["gap%d_%d"%[i,side]]=level.GAPS[i][side]
		for i in level.DRILLS.size():
			for j in 2:
				destinations["box%d_%d"%[i,j]]=g.trial.checkpoint(level.DRILLS[i],j)
		for i in level.COURSES.size():
			var d=level.COURSES[i]
			if not "moves" in d: continue
			for j in d.heights.size():
				destinations["transfer%d_%d"%[i,j]]=g.trial.checkpoint(d,j)
		if "crawl" in args:
			# The standing navmesh does not contain the low corridor.
			# Test the approach as well as the decision to crouch.
			destinations.clear()
			crouched=true
			var low=level.CRAWL
			for lane in [-1,0,1]:
				for across in [-1,0,1]:
					var anchor=low[0]+UP*.026+low[1]*(low[2]-.69)*lane
					destinations["crawl%d_%d"%[lane,across]]=anchor+low[1].cross(UP)*.71*across
		elif "cargo" in args:
			destinations.clear()
			var count_crates=0
			var shape=PhysicsShapeQueryParameters3D.new()
			shape.shape=g.player._collider.shape
			shape.collision_mask=1
			var space=g.get_world_3d().direct_space_state
			for b in level.Shape.SOLIDS:
				var y=b[0].y+b[1].y*.5
				if y<.84 or y>4.05 or minf(b[1].x,b[1].z)<1.12: continue
				# A ray starting *inside* an overlying box misses it. Test a
				# standing body and sample the exposed rim of a stack.
				var center=Vector3(b[0].x,y,b[0].z)
				for dir in [Vector3.ZERO,Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD]:
					var spot=center+dir*(b[1]*.5-Vector3.ONE*.52)
					shape.transform=Transform3D(Basis.IDENTITY,spot+UP*(shape.shape.height*.5+.012))
					if not space.intersect_shape(shape,1).is_empty(): continue
					destinations["cargo%d"%count_crates]=spot
					print("CARGO ",count_crates," ",spot)
					break
				count_crates+=1
	for key in destinations:
		if "filter" in args and key not in args:continue
		var point=destinations[key]
		var missed=0
		var mean=0.
		var c=0
		for k in test_ids:
			var a=all[k]
			g.fighters=[g.player,a]
			for num in bases.size():
				if "quick" in args and num>=8: break
				var start=bases[num]
				var r=duration(a,start,point,k*100+num)
				count+=1
				c+=1
				if r>=0:
					wins+=1
					mean+=r
				else:
					missed+=1
					print("MISS ",key," id=",k," n=",num," pos=",a.position.snappedf(.1)," dst=",a.destination.snappedf(.1)," path=",a.path.size()," j=",a.path_index," next=",a.path[a.path_index] if a.path_index<a.path.size() else "END")
				if count%45==0:await physics_frame
		print("RESULT ",key," ",c-missed,"/",c," avg=",snappedf(mean/maxi(1,c-missed),.1))
	print("TOTAL ",wins,"/",count)
	g.fighters=all
	g.go_menu()
	quit(0 if count>0 and wins==count else 1)
func duration(a,start,point,k):
	var p=g.player
	p.change(false)
	p.position=point
	if crouched: p._set_tuck(1.,true,true)
	p.protection=0.
	p.hp=1.
	a.change(true,not mixed or a.id!=3,mixed and a.id==4)
	a.position=start
	a.velocity=Vector3.ZERO
	a.stuck=0.
	g.clock=0.
	seed(k)
	# The farthest pair in the dock is over 95 m apart. Budget the
	# unboosted running time plus corners and climbs for long crossings.
	# Keep the original 18 s limit for existing maps and close chases.
	var ticks=1080
	if g.arena=="harbor":
		ticks=maxi(ticks,ceili(60.*(start.distance_to(point)/4.55+9.5)))
	for i in ticks:
		g.clock+=DT
		a.tick(DT)
		if p.infected:return i*DT
	return -1.
