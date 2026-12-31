extends "res://tests/arsenal16.gd"
# Exercise both view-model paths against identical, live weapon state.
const View=preload("res://combat_hands.gd")

func place(id):
	ready_for(id)
	g.clock+=View.raise_time(id)+DT
	g.arms.shot_age=12.
	g._camera(DT)

func identity(id):
	var arm=g.hands
	check(arm.staged and arm.visible and not g.arms.visible,"one animated rig "+id)
	check(arm.current==id and arm.pose.code==id and arm.pose.form==id,"same model "+id)
	check(arm.segment=="aim" and arm.pose.transform.is_finite(),"ready "+id)
	check(arm.pose.is_visible_in_tree(),"visible "+id)
	check(arm._cache.size()<=View.CACHE,"bounded mesh residency "+id)
	var shown=0
	for actor in arm.get_children(): shown+=int(actor.visible)
	check(shown==1,"single pair of arms "+id)

func hands():
	var count=0
	for id in Kit.ENTRIES:
		place(id)
		identity(id)
		var previous=g.hands.pose
		var origin=g.cam.global_transform
		var rounds=g.mag.duplicate()
		var reserve=g.reserve.duplicate()
		g.field_animation=false
		g._camera(0.)
		check(not g.hands.visible and g.arms.visible and g.arms._current==id,"classic fallback "+id)
		g.field_animation=true
		g._camera(0.)
		check(g.cam.global_transform.is_equal_approx(origin) and g.mag==rounds and g.reserve==reserve,"same aim, same ammo "+id)
		check(g.hands.pose==previous and g.hands.visible,"no redecode "+id)
		if g.weapon<2:
			g.ads=1.
			g.zoom=true
			g._camera(DT)
			check(not g.arms.visible and g.hands.visible!=Kit.is_scope(id),"side view "+id)
			if g.hands.visible:
				check(g.hands.pose.sight==float(previous.entry.ads),"secondary camera "+id)
			g.ads=0.
			g.zoom=false
		count+=1
		if count%8==0: await process_frame
	check(count==240,"complete inventory")
	print("Live rigs ",count,", cached ",g.hands._cache.size())

func traces():
	for id in ["A127","B036","A080","A120"]:
		place(id)
		reset(primary,1.78)
		var before=g.mag.duplicate()
		tap(R)
		advance(8)
		g._camera(DT)
		check(g.hands.segment=="alt" and g.hands.visible and primary.hp==9000.,"right-click wind-up "+id)
		advance(contact_ticks(id)-8)
		g._camera(DT)
		check(g.hands.segment=="alt" and g.mag==before and primary.hp<9000.,"one contact without firing "+id)
		g.select_weapon(2)
		g._camera(DT)
		check(g.hands.current==g.blade and g.hands.segment=="draw","cancel on switch "+id)
		advance(8)
		g._camera(DT)
		check(g.shoot_time==0. and g.hands.segment=="draw","draw can yield to buffered blade "+id)
		advance(ceili(g.hands.draw_span/DT))
		g._camera(DT)
		check(g.hands.segment=="aim","ready at the end of the draw "+id)
	place("C002")
	reset(primary,1.78,100.)
	var score=g.knife_kills
	tap(R)
	check(g.melee==g.melee_length and is_equal_approx(g.windup,.30),"trigger starts the wind-up at zero")
	advance(17)
	g._camera(DT)
	check(g.hands.segment=="power" and primary.hp>0.,"no early heavy hit")
	advance(1)
	g._camera(DT)
	check(g.knife_kills==score+1 and g.hands.segment=="power","heavy hit on frame 18")
	check(absf(g.hands.pose.frame-57.)<.35,"authored cutting frame")
	var locked=g.hands.pose.frame
	g.pause()
	for i in 12: g._camera(0.)
	check(g.hands.pose.frame==locked and g.knife_kills==score+1,"paused at contact")
	g.resume()
	advance(6)
	g._camera(DT)
	check(g.hands.pose.frame>=locked and g.hands.pose.frame<64.,"carry and return during stamp")

func quick_cuts():
	for id in ["C002","C006","C011","C035","C039"]:
		place(id)
		reset(primary,1.70)
		g.select_weapon(0)
		g._camera(DT)
		g.select_weapon(2)
		g._camera(DT)
		tap(L)
		advance(6)
		g._camera(DT)
		check(not g.heavy and g.windup>0. and g.hands.segment=="slash","early input interrupts draw "+id)
		check(g.melee_length==g.shoot_time and g.hands.pose.blend_weight==0.,"light attack uses item period and clears blend "+id)
		var frames=ceili(g.windup/DT-.00001)
		advance(frames-1)
		g._camera(DT)
		check(primary.hp==9000. and g.hands.pose.transform.is_finite(),"light wind before damage "+id)
		advance(1)
		g._camera(DT)
		check(primary.hp<9000. and not g.edge.flick_due,"one contact after wind "+id)
		var hp=primary.hp
		advance(45)
		g._camera(DT)
		check(primary.hp==hp and g.hands.segment=="aim","no second contact or replayed draw "+id)
		check(View.cut_curve(.37,.37,.56,true)==.56,"preserve contact frame "+id)

func variants():
	for id in g.skills.FORMS:
		place(id)
		for rank in [1,2,3,0]:
			g.skills.kills[id]=rank
			g.skills.shape(g,id)
			g._camera(DT)
			var current=g.arms.forms.get(id,id)
			check(g.hands.visible and g.hands.pose.form==current,"upgraded mesh "+current)
			var stock=g.hands.pose.Bank.get_model(current)
			var shared={}
			for n in g.hands.pose._graph.parts.size():
				var piece=g.hands.pose._graph.parts[n][0]
				var mesh=g.hands.pose._mounts[n][0].mesh
				shared[piece]=shared.get(piece,0)+mesh.surface_get_array_index_len(0)
			if id in ["C035","A117"]:
				var p=g.hands.pose
				for j in p._graph.extras.size():
					var part=p._graph.extras[j]
					if int(part[2])!=0: continue
					var carrier=int(p._graph.joints[int(part[1])][0])
					var name="l_body" if id=="C035" and carrier==50 else "r_body"
					shared[name]+=p._mounts[p._graph.parts.size()+j][0].mesh.surface_get_array_index_len(0)
			for name in stock.parts: check(shared[name]==stock.parts[name].surface_get_array_index_len(0),"complete "+current+" "+name)
		await process_frame
	place("C035")
	g.reload_gun()
	g._camera(DT)
	check(g.hands.visible and g.hands.segment=="link" and g.skills.joined,"join")
	g.clock+=.4
	g._camera(DT)
	check(not g.hands.visible and g.arms.visible and g.arms.forms.C035=="H001","joined holding pose")
	g.reload_gun()
	g._camera(DT)
	check(g.hands.visible and g.hands.segment=="link" and not g.skills.joined,"split")
	g.clock+=.4
	g._camera(DT)
	identity("C035")
	for id in ["A113","A097","A120","A118","A121","A110","B001"]:
		place(id)
		g.skills.energy[id]=1.
		if id in ["A113","A097","A120"]: g.power()
		else: tap(R)
		g.clock+=.059
		g._camera(DT)
		var expected="skill" if id in ["A113","A097","A120"] else ("tip" if id=="A110" else "alt")
		check(g.hands.visible and g.hands.segment==expected,"gesture "+id+" got "+g.hands.segment)

func reload_throw():
	place("A127")
	g.mag[0]-=4
	g.reload_gun()
	g._camera(DT)
	check(g.hands.segment=="reload" and g.hands.progress==0.,"reload begins")
	var full=g.stock[0]
	advance(41)
	g._camera(DT)
	check(g.hands.segment=="reload" and g.hands.progress>.26 and g.mag[0]==full-4,"reload follows actual clock")
	advance(112)
	g._camera(DT)
	check(g.hands.segment=="aim" and g.mag[0]==full,"reload finishes")
	place("D009")
	mouse(L,true)
	advance(14)
	g._camera(.21)
	check(g.hands.segment=="throw" and g.pin_down and g.grenades==1,"grenade pin")
	var held=g.hands.progress
	mouse(L,false)
	advance(3)
	g._camera(DT)
	check(g.hands.progress>held and g.hands.segment=="throw" and g.grenades==1,"no snap back on release")
	advance(14)
	g._camera(DT)
	check(g.grenades==0 and g.hands.segment=="throw","single grenade leaves the palm")
	for record in g.hands.pose._mounts: check(not record[0].visible,"no second projectile")
	advance(32)
	g._camera(DT)
	check(g.hands.visible and g.weapon<3 and g.hands.current!="D009","automatic switch back")
	g.player.change(true,true)
	g._camera(DT)
	check(g.arms.visible and not g.hands.visible,"claws only")
	g.player.change(false)
	g._camera(DT)
	check(not g.arms.visible and g.hands.visible,"human equipment restored")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	seed(732)
	g.ballistics.rng.seed=948
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	g.field_animation=true
	await hands()
	traces()
	quick_cuts()
	await variants()
	reload_throw()
	g.fighters=all
	g.go_menu()
	check(not g.arms.visible and not g.hands.visible,"no hands in lobby")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
