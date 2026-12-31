extends "res://tests/ground_contact.gd"

# The same ground path sampled at different rendering rates must yield
# identical contacts, even while the game continues physics at 60 Hz.
func travel(code,rate,direction,pace):
	var f=create(code,RUNS.jog)
	var gait=f.model.gait
	var contacts=0
	for i in 120:
		g.clock+=DT
		f.position+=direction*DT*pace
		f.velocity=direction*pace
		if (i+1)%rate==0:
			f.draw_actor(g.clock)
			if gait.footfall: contacts+=1
	var snapshot=Vector2(gait.cycle,contacts)
	check(gait.direction.dot(direction)>.99,"steps follow movement in local space")
	var phase=gait.cycle
	for i in 12:
		g.clock+=DT
		f.draw_actor(g.clock)
	check(gait.cycle==phase and gait.drive==0.,"wall stops leg cycle despite velocity")
	f.position+=Vector3.RIGHT*7.
	g.clock+=DT
	f.draw_actor(g.clock)
	check(gait.cycle==phase and not gait.footfall,"no footfall on reposition")
	f.climbing=true
	f.velocity=UP*4.15
	for i in 18:
		g.clock+=DT
		f.position+=f.velocity*DT
		f.draw_actor(g.clock)
	check(gait.cycle!=phase and gait.climb==1. and gait.air==0.,"ladder uses vertical travel")
	f.free()
	return snapshot

func _run():
	root.add_child(g)
	g.add_child(g.map)
	g.add_child(g.cam)
	await physics_frame
	await physics_frame
	var jog=travel("mutant",1,Vector3.FORWARD,4.5)
	var coarse=travel("mutant",4,Vector3.FORWARD,4.5)
	check(jog.distance_to(coarse)<.0001,"same path at 60 and 15 fps")
	var slow=travel("mutant",2,Vector3.BACK,1.45)
	var fast=travel("mutant",2,Vector3.RIGHT,7.2)
	var alpha=travel("alpha",1,Vector3.LEFT,4.5)
	check(slow.y<jog.y and jog.y<fast.y and alpha.y<jog.y,"cadence responds to speed and leg length")
	var f=create("alpha",RUNS.jump)
	var gait=f.model.gait
	var airborne=0
	var compressed=false
	for i in 99:
		var phase=gait.cycle
		g.clock+=DT
		f.simulate(DT,Vector3.FORWARD,5.,i==12)
		f.draw_actor(g.clock)
		if not f.has_footing():
			airborne+=1
			check(gait.cycle==phase and not gait.footfall,"no steps in flight")
		elif airborne>0 and gait.compress>.25:
			compressed=true
	check(airborne>8 and compressed and gait.air==0.,"compression and recovery after landing")
	print("Footfalls in two seconds ",[slow.y,jog.y,fast.y,alpha.y]," flight frames ",airborne," failures ",failures)
	quit(1 if failures else 0)
