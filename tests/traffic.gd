extends "res://tests/outpost.gd"

var all
var p
var f

func _pursuit(at:Vector3,target:Vector3,up:bool)->bool:
	g.fighters=[p,f]
	p.position=target
	p.hp=p.max_hp
	f.change(true)
	f.position=at
	f.protection=0.
	f.velocity=Vector3.ZERO
	if not _clear_spawn(f): return false
	var arrival=-1
	for i in 362:
		f.tick(DT)
		if arrival<0 and (f.position.y>3.6 if up else f.position.y<.15 and f.has_footing()):
			arrival=i
		if p.hp<p.max_hp: break
	var limit=160 if up else 88
	check(arrival>=0 and arrival<limit and p.hp<p.max_hp,("climb" if up else "drop")+" from %s in %d frames"%[at,arrival])
	return true

func _ladders():
	var count=0
	for x in [-19.81,-19.51,-19.21,-18.862]:
		for z in [-.65,-.37,-.12,.08,.22,.35,.421,.522,.71,1.02,1.47,1.82,2.16]:
			if _pursuit(Vector3(x,2.441,z),Vector3(-12.26,.02,-4.91),false): count+=1
	check(count==52,"west ladder drop angles")
	count=0
	for x in [18.21,19.54,19.94,20.13,20.27,20.92,21.44,22.18,22.36,22.7,23.61,25.13]:
		for z in [-9.53,-10.06,-10.56,-10.88,-11.17,-11.46,-11.85,-12.82]:
			if _pursuit(Vector3(x,.022,z),Vector3(14.6,3.651,-9.3),true): count+=1
	check(count>=87,"north platform approaches")

func _dye_rack():
	var count=0
	g.fighters=[p,f]
	for x in [-17.72,-17.696,-17.64,-17.59,-17.5,-17.17,-16.7,-16.21]:
		for z in [-2.63,-1.96,-1.32,-.6,-.32,-.20,.0,.259,.33,.5,.7,1.19,1.61,1.94]:
			for speed in [0.,4.55]:
				p.position=Vector3(-17.12,4.02,-1.24)
				p.hp=p.max_hp
				f.change(true,speed>1.)
				f.position=Vector3(x,.002,z)
				f.protection=0.
				f.velocity=Vector3(-.18,0.,.98)*speed
				if not _clear_spawn(f): continue
				var arrival=-1
				var win=false
				for i in 422:
					f.tick(DT)
					if arrival<0 and f.position.y>=2.4:arrival=i
					if p.hp<p.max_hp:
						win=true
						break
				check(win and arrival>=0 and arrival<117,"round the dye rack support from %s at %.2f in %d frames"%[Vector2(x,z),speed,arrival])
				count+=1
	check(count==216,"west ladder candidates checked from rest and in motion")

func _meeting(z:float,skew:float,count:int):
	# A separate order to each pursuer, as if two teammates spot guards
	# on opposite rooftops. No teleporting or removing the first to arrive.
	g.fighters=all.slice(0,count+1)
	for k in range(1,count+1):
		var bot=g.fighters[k]
		bot.change(true)
		bot.velocity=Vector3.ZERO
		var east=k%2==1
		bot.position=Vector3(4.35 if east else 8.24,.003,minf(8.14,z+(skew if east else -skew)))
		if k>=3: bot.position+=Vector3(-.91 if east else .91,0.,0.)
	var done=false
	var nearest=INF
	for i in 110:
		done=true
		for k in range(1,count+1):
			var bot=g.fighters[k]
			var east=k%2==1
			if (east and bot.position.x<7.98) or (not east and bot.position.x>4.61):
				var dest=Vector3(8.69 if east else 3.90,bot.position.y,z)
				bot.simulate(DT,(dest-bot.position).normalized(),4.55,false)
				done=false
			else: bot.simulate(DT,Vector3.ZERO,0.,false)
			for n in range(1,k):
				nearest=minf(nearest,bot.position.distance_to(g.fighters[n].position))
		if done: break
	check(done and nearest>.64,"pass in the plaza z=%s skew=%s count=%s"%[z,skew,count])

func _decisions():
	var left=all[2]
	var right=all[3]
	g.fighters=[f,left,right]
	f.change(true)
	left.change(false)
	right.change(false)
	f.position=Vector3(0.,.01,20.84)
	left.position=f.position+Vector3.LEFT*5.
	right.position=f.position+Vector3.RIGHT*5.25
	f._plan()
	check(f.foe==left and f.aim,"first visible contact")
	right.position.x=4.78
	f._plan()
	check(f.foe==left,"finish pursuing a similar-distance target")
	right.position.x=1.51
	f._plan()
	check(f.foe==right,"close opportunity takes priority")
	right.change(true)
	f._plan()
	check(f.foe==left,"do not pursue an infected teammate")
	left.change(true)
	f._plan()
	check(not f.foe,"lose target when the last human turns")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	g.initial_team=0
	# This benchmark measures time to actual claw contact. Serum is tested separately.
	g.block_enabled=false
	g.start()
	g.phased=true
	all=g.fighters
	p=all[0]
	f=all[1]
	p.change(false)
	p.protection=0.
	seed(128)
	_ladders()
	_dye_rack()
	p.position=Vector3(-5.53,3.65,10.5)
	for z in [7.42,7.72,8.03]:
		for skew in [0.,.07,.21,.39]:
			for count in [2,3,4]: _meeting(z,skew,count)
	_decisions()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
