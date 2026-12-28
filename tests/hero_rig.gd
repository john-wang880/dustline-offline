extends "res://tests/astral.gd"

const Human=preload("res://infantry.gd")
const C=preload("res://loadouts.gd")

func roster(f):
	var codes={}
	for round_no in 5:
		for hero in [false,true]:
			for k in range(1,16):
				var id=Human.pick(k,1+round_no,hero)
				codes[id]=true
	check(codes.size()==39 and Human.Roster.NAMES.keys().all(func(id): return id in codes),"39 playable human models, including three distinct heroes")
	var m=f.model
	var arms=g.BotArms.RACKS[0]+g.BotArms.RACKS[1]+g.BotArms.RACKS[2]
	var k=0
	for id in codes:
		var hero=id in ["P035","P036","P039"]
		var item=arms[k%arms.size()]
		m.setup(1,1,item,hero,id)
		check(m._skeleton.get_bone_count()==55 and m._renderer.skin.get_bind_count()==55,"skeleton and skin "+id)
		check(m.armament==("E007" if hero else item) and m._parts.has("body"),"issued geometry "+id)
		check(m._renderer.mesh.surface_get_array_len(0)>20000 and m._renderer.mesh.surface_get_array_index_len(0)>85000,"high-detail model "+id)
		var grip=m._global[m.HAND]
		check(grip.origin.distance_to(m._carrier.position)<.02,"right hand attachment "+id)
		check(absf(m.sole_y()+m._skeleton.position.y)<.006,"standing on ground "+id)
		if not hero:
			check(absf(m._carrier.basis.x.z)>.88,"barrel in line with target "+id)
			m._shot=.124
			m.animate(.223,.42,.13,0.,0.)
			check(m._flash.visible,"visible discharge "+id)
			m._reload=.44
			m._shot=0.
			m.animate(.36,0.,0.,0.,0.)
			check(not m._flash.visible,"no muzzle during reload "+id)
			if m._parts.has("mag"):
				check(m._parts.mag.transform.origin.distance_to(m._stock.origin)>.16,"visible detached magazine "+id)
		k+=1
		if k%4==0: await process_frame

func run():
	g.set_physics_process(false)
	g.set_process(false)
	g.start()
	for i in 4: await physics_frame
	var f=g.fighters[1]
	await roster(f)
	f.change(false,true,true)
	var m=f.model
	var h=f.tactics
	m.carry(h)
	var sk=m._skeleton
	check(m.armament=="E007" and m._flash==null,"unarmed by firearms")
	var error=0.
	var max_step=0.
	var previous=Vector3.ZERO
	h._begin(h.CUT,h.CUT_LENGTH)
	for n in 101:
		h.elapsed=n*.01*h.CUT_LENGTH
		m.animate(h.elapsed,0.,0.,0.,0.)
		var palm=sk.get_bone_global_pose(m.L_HAND)
		var socket=m._carrier.transform*Vector3(-.121,0.,0.)
		error=maxf(error,palm.origin.distance_to(socket))
		var grip=sk.get_bone_global_pose(m.HAND).origin
		error=maxf(error,grip.distance_to(m._carrier.position))
		var tip=sk.transform*(m._carrier.transform*Vector3(1.52,0.,0.))
		if n>0:max_step=maxf(max_step,tip.distance_to(previous))
		previous=tip
	check(error<.036,"wrists on sword at every frame, maximum error %.4f"%error)
	check(max_step<.26,"no abrupt sword change %.3f"%max_step)
	h.elapsed=h.CUT_HIT
	m.animate(1.5,0.,0.,0.,0.)
	var tip=sk.transform*(m._carrier.transform*Vector3(1.52,0,0))
	check(absf(tip.x)<.41 and tip.z< -1.91 and tip.y>.89 and tip.y<1.55,"blade passes chest at contact "+str(tip))
	f.change(true)
	check(f.model!=m and not m.visible and f.model.get_script()==f.Model,"discard weapon and human rig on infection")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
