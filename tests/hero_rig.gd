extends "res://tests/astral.gd"

func run():
	g.set_physics_process(false)
	g.set_process(false)
	g.start()
	for i in 4: await physics_frame
	var f=g.fighters[1]
	f.change(false,true,true)
	var m=f.model
	var joint=m.Joint
	var h=f.tactics
	var rifle=m._renderer.mesh
	h.mode=h.SWORD
	m.carry(h)
	var sword=m._renderer.mesh
	var sk=m._skeleton
	var max_error=0.
	var worst_roll=0.
	for stage in [h.CHANGE,h.CUT]:
		h._begin(stage,1.)
		for n in 101:
			h.elapsed=n*.01
			m.animate(h.elapsed,0.,0.,0.,0.)
			var rig=sk.get_bone_global_pose(joint.RIG)
			for hand in [joint.L_HAND,joint.R_HAND]:
				var wrist=sk.get_bone_global_pose(hand)
				var socket=rig*Vector3(0,0,(1. if hand==joint.L_HAND else -1.)*.091)
				max_error=maxf(max_error,socket.distance_to(wrist.origin))
				worst_roll=maxf(worst_roll,(wrist.basis.y-rig.basis.y).length())
	check(max_error<.001 and worst_roll<.001,"two hands track both grips, worst error %.6f m"%max_error)
	h._begin(h.CUT,h.CUT_LENGTH)
	h.elapsed=h.CUT_HIT
	m.animate(h.elapsed,0.,0.,0.,0.)
	var blade=sk.get_bone_global_pose(joint.RIG)
	var tip=sk.transform*(blade*Vector3.FORWARD*1.564)
	check(absf(tip.x)<.22 and tip.z< -2. and tip.y>.89 and tip.y<1.45,"blade reaches the opponent at chest level "+str(tip))
	h.mode=h.MORTAR
	m.carry(h)
	check(m._renderer.mesh!=sword and m._renderer.mesh!=rifle and rifle!=sword,"equipped third person geometry")
	h._begin(h.SIGHT,h.AIM_TIME)
	h.elapsed=h.AIM_TIME*.93
	m.animate(3.,0.,0.,0.,0.)
	check(sk.get_bone_pose_scale(joint.CUE).x>.5 and sk.get_bone_pose_scale(joint.FLASH).x<.01,"charging light before muzzle flash")
	h._begin(h.RECOIL,.4)
	h.rounds=5
	m.animate(3.1,0.,0.,0.,0.)
	check(sk.get_bone_pose_scale(joint.CUE).x<.01 and sk.get_bone_pose_scale(joint.FLASH).x>.9,"ignition at discharge")
	h.elapsed=.396
	m.animate(3.5,0.,0.,0.,0.)
	var expected=Quaternion(Vector3.BACK,PI/3.)
	check(sk.get_bone_pose_rotation(joint.DRUM).angle_to(expected)<.0001,"one turn of sixty degrees")
	h.mode=h.RIFLE
	m.carry(h)
	check(m._renderer.mesh==rifle,"rifle after cylinder is empty")
	f.change(true)
	check(m._order==null and m._renderer.mesh!=sword,"no weapon state on infection")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
