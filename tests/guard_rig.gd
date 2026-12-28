extends "res://tests/escape.gd"

# Outer tread corners in the local foot frame. A pose can be correct at
# the ankle while the front of the sole still goes through the wood.
func _boot(m,idx:int):
	var sk=m._skeleton
	var foot=sk.transform*sk.get_bone_global_pose(idx)
	var minimum=INF
	for x in [-.058,.058]:
		for z in [-.184,.067]:
			minimum=minf(minimum,(foot*Vector3(x,-.097,z)).y)
	return minimum

func _scene(high:bool,hero:bool,num:int):
	f=all[num]
	var e=f.escape
	var origin=Map.Sundial.PATHS[0][0] if high else a
	var axis=Vector3.FORWARD if high else Vector3.RIGHT
	_setup(origin,axis)
	if hero:
		f.change(false,true,true)
		f.protection=0.
		f.hp=70.
		f.foe=p
		f.aim=true
		f.tactics.mode=f.tactics.SWORD
		f.tactics.last_close=3.
	var before=e.arrived
	var m=f.model
	var sk=m._skeleton
	var joint=m.Joint
	var last=Vector3.ZERO
	var step_max=0.
	var airborne_min=INF
	var air_height=0.
	var planted=INF
	var slide_error=0.
	var lift=0.
	var grip_error=0.
	var n_air=0
	for n in 100:
		g.clock+=DT
		if e.state or e.arrived==before:e.drive(f,DT)
		else:f.simulate(DT,Vector3.ZERO,0.,false)
		f.draw_actor(g.clock)
		var y=minf(_boot(m,joint.L_FOOT),_boot(m,joint.R_FOOT))
		var eye=sk.transform*sk.get_bone_global_pose(joint.HEAD).origin
		var corrected=eye+UP*f.tuck_ratio*f.TUCK_HEIGHT
		if n>0:step_max=maxf(step_max,corrected.distance_to(last))
		last=corrected
		if hero:
			var rig=sk.get_bone_global_pose(joint.RIG)
			for hand in [joint.L_HAND,joint.R_HAND]:
				var wrist=sk.get_bone_global_pose(hand)
				var socket=rig*Vector3(0.,0.,(.091 if hand==joint.L_HAND else -.091))
				grip_error=maxf(grip_error,socket.distance_to(wrist.origin))
		if f.has_footing():
			planted=minf(planted,y)
			if e.arrived>before: slide_error=maxf(slide_error,absf(y))
		else:
			n_air+=1
			airborne_min=minf(airborne_min,y)
			air_height=maxf(air_height,y+f.tuck_ratio*f.TUCK_HEIGHT)
			lift=maxf(lift,f.tuck_ratio)
	check(n_air>26 and e.arrived==before+1,"complete visible flight for guard %d"%num)
	check(step_max<.14,"no abrupt head offset from takeoff or landing %.3f"%step_max)
	check(airborne_min>-.035 and planted>-.035,"boot stays above physical feet %.3f %.3f"%[airborne_min,planted])
	check(air_height>(.335 if high else .195) and lift==(1. if high else 0.),"legs lift during flight")
	check(slide_error<.035 and f.tuck_ratio==0. and f.has_footing(),"lead foot plants on landing")
	if hero:check(grip_error<.001,"both wrists stay on the sword through flight")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	g.start()
	g.phased=true
	all=g.fighters
	p=all[0]
	for id in [1,2,3,4]:
		for high in [true,false]:
			for hero in [false,true]: _scene(high,hero,id)
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
