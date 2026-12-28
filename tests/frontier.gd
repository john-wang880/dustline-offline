extends "res://tests/trials.gd"

var site
var level
var p
var other
var all

func _placement():
	var shape=PhysicsShapeQueryParameters3D.new()
	shape.collision_mask=1
	var points=level.START+level.RESERVES+level.POSTS+level.AMMO+level.CACHE+g.DUEL_POS
	for rotation in level.OPENINGS: points.append_array(rotation.values())
	for pair in level.GAPS: points.append_array(pair)
	for a in level.STATIONS: points.append_array([a[1],a[3],a[5]])
	points.append_array(level.FIRST)
	for group in level.TEAMS: points.append_array(group)
	for at in points:
		var valid=not g.clear(at+UP*.105,at-UP*.152)
		for collider in [p._collider.shape,other._collider.shape]:
			shape.transform=Transform3D(Basis.IDENTITY,at+UP*.901)
			shape.shape=collider
			valid=valid and g.get_world_3d().direct_space_state.intersect_shape(shape,1).is_empty()
		check(valid,level.TITLE+" markers "+str(at))
	for stair in level.Shape.STAIRS:
		p.position=Vector3(stair[0],stair[6]+stair[4]*.5+.012,stair[1])
		check(g.steps.surface(g,p)==stair[7],"footstep "+stair[7]+" on "+str(p.position))

func _ladders():
	g.fighters=[p]
	for ladder in site.ladders:
		for offset in [-.39,0.,.39]:
			var dir=-ladder.normal
			p.position=ladder.foot-dir*1.06+dir.cross(UP)*offset+UP*.045
			p.velocity=Vector3.ZERO
			p.reset_motion()
			var climbed=false
			var end=false
			for i in 154:
				p.simulate(DT,dir,4.78,false)
				if p.climbing: climbed=true
				if p.position.y>ladder.top-.1 and p.has_footing():
					end=true
					break
			check(climbed and end,"%s ladder %s offset %.2f ended %s"%[level.TITLE,ladder.foot,offset,p.position.snappedf(.01)])
	g.fighters=all

func _drain():
	var tunnel=level.CRAWL
	g.fighters=[p]
	for side in [-1.,1.]:
		var dir=tunnel[1]*side
		var length=tunnel[2]
		var mouth=tunnel[0]-dir*length
		p.position=mouth-dir*1.07+UP*.028
		p.reset_motion()
		p.velocity=Vector3.ZERO
		for i in 30: p.simulate(DT,dir,5.55,false)
		check((p.position-mouth).dot(dir)<-.28,"standing body stops outside")
		for i in 88: p.simulate(DT,dir,5.55,false,true)
		check(absf((p.position-tunnel[0]).dot(dir))<1.36,"crouch enters passage "+str(p.position))
		for i in 15: p.simulate(DT,Vector3.ZERO,0.,false)
		check(p.tuck_ratio>.5 and p._collider.shape.height<=tunnel[4],"releasing crouch under a ceiling never clips")
		for i in 102: p.simulate(DT,dir,5.55,false)
		check((p.position-tunnel[0]).dot(dir)>length+.43 and p.tuck_ratio<.001,"automatically stand on exit")
	g.fighters=all

func _hunt():
	var tunnel=level.CRAWL
	g.fighters=[p,other]
	for role in [false,true]:
		for side in [-1.,1.]:
			for lateral in [-.58,0.,.58]:
				p.position=tunnel[0]+UP*.03+tunnel[1].cross(UP)*lateral
				p._set_tuck(1.,true,true)
				p.velocity=Vector3.ZERO
				p.hp=100.
				p.protection=0.
				other.change(true,role)
				other.position=tunnel[0]+tunnel[1]*side*(tunnel[2]+1.142)+UP*.02
				other.velocity=Vector3.ZERO
				seed(14)
				var lowered=false
				for i in 361:
					g.clock+=DT
					other.tick(DT)
					if other.tuck_ratio>.8: lowered=true
					if p.hp<100.: break
				check(lowered and p.hp<100.,"%s low chase %s/%s/%s at %s"%[level.TITLE,role,side,lateral,other.position.snappedf(.01)])
				p.position=level.START[0]+UP*.02
				p.reset_motion()
	g.fighters=all

# Follow a moving guard in each direction. They release the crouch key
# under the lintel. Both must clear the far end and regain full height.
func _emerge():
	var t=level.CRAWL
	g.fighters=[p,other]
	for side in [-1.,1.]:
		for role in [0,1,2]:
			var dir=t[1]*side
			var offset=dir.cross(UP)*.48
			p.position=level.START[0]+UP*.02
			p.change(false)
			p.position=t[0]+dir*.96+offset+UP*.02
			p.velocity=Vector3.ZERO
			p.protection=0.
			p._set_tuck(1.,true,true)
			other.position=level.START[1]+UP*.02
			other.change(true,role>0,role==2)
			other.position=t[0]-dir*(t[2]+1.16)-offset+UP*.02
			other.velocity=Vector3.ZERO
			seed(2411+role)
			var entered=false
			var regained=false
			for i in 402:
				g.clock+=DT
				var advance=(p.position-t[0]).dot(dir)<t[2]+2.32
				var moving=advance and (entered or i>114)
				p.simulate(DT,dir if moving else Vector3.ZERO,5.55,false,not moving and not entered)
				other.tick(DT)
				if site._inside(other.position) and other.tuck_ratio>.5: entered=true
				if entered and (other.position-t[0]).dot(dir)>t[2]+.32 and other.tuck_ratio<.001:
					regained=true
					break
			check(entered and regained and p.tuck_ratio<.001,"%s crawl exit %s form %s guard %s pursuer %s"%[level.TITLE,side,role,p.position.snappedf(.01),other.position.snappedf(.01)])
	g.fighters=all

# The west half of the garage roof drains towards a ladder. Momentum
# can take the runner several metres past its foot, up against a crate.
# A completed drop must not keep steering forwards until the link expires.
func _garage():
	g.fighters=[p,other]
	var traversed=0
	for x in [11.88,12.57,13.19]:
		for j in 3:
			p.position=level.START[0]+UP*.01
			p.change(false)
			p.protection=0.
			other.position=Vector3(x,4.12,7.35)
			other.change(true,j>0,j==2)
			other.velocity=Vector3.ZERO
			seed(45+j)
			var falling=false
			var landing=-1
			var free=-1
			for i in 248:
				g.clock+=DT
				other.tick(DT)
				var link=other.pursuit
				var dropping=link.timer>0. and link.kind=="drop"
				if dropping and other.position.y<3.8: falling=true
				if falling and landing<0 and other.has_footing(): landing=i
				if landing>=0 and not dropping:
					free=i
					break
			if not falling: continue
			traversed+=1
			check(landing>=0 and free>=landing and free<=landing+2,"garage drop %.2f role %d down %d free %d"%[x,j,landing,free])
	check(traversed==9,"garage drop candidates %d"%traversed)
	g.fighters=all

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.initial_team=0
	for name in ["pass","quarry","harbor"]:
		g.select_arena(name)
		await _sync_navigation()
		g.start()
		all=g.fighters
		p=g.player
		other=all[1]
		site=g.map
		level=g.frontier
		_placement()
		_ladders()
		_drain()
		_hunt()
		_emerge()
		if name=="quarry": _garage()
		g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
