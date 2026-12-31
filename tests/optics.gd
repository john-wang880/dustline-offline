extends "res://tests/arsenal16.gd"

func _scope(id:String):
	ready_for(id)
	reset(primary,4.2,50000.)
	rear.position.x+=8.
	var spec=Kit.GUNS[id]
	var stock=spec.stock
	var old=Kit.Archive.ENTRIES[id].impact.base
	var boost=1.8 if spec.period<.7 else 2.3
	var scale=2 if Kit.is_gold(id) else 1
	var raw=Kit.ENTRIES[id].impact.base
	for i in 4:
		check(raw[i]==roundi(boost*old[i])*scale,"%s region %d adjusted once"%[id,i])
	check(spec.damage*spec.pellets==raw[0],"magazine and display agree "+id)
	var title=Kit.LABELS[id]
	for level in [1,2]:
		var zone=level-1
		g.pitch=atan2([1.19,1.65][zone]-1.59,4.2)
		mouse(R,true)
		advance(42)
		mouse(R,true) # duplicate OS press without release must not change levels
		advance(30)
		check(g.zoom and g.scope_level==level,"long hold and repeated down keep current step "+title)
		mouse(R,false)
		advance(2)
		g._camera(DT)
		var ratio=tan(deg_to_rad(67.)*.5)/tan(deg_to_rad(g.cam.fov)*.5)
		check(g.zoom and g.scope_level==level and g.ads==1. and absf(ratio-4.*level)<.01,"held right button selects one stage, magnification "+title+" "+str(ratio))
		var expected=raw[zone]
		if id=="A117":
			# The M96 charges while sighted. Shoot once before the first
			# charge and once at full focus to cover both ends of the curve.
			if level==1:
				# The firing tick itself contributes one frame of focus.
				g.skills.focus=0.
				expected=roundi(lerpf(expected,roundi(Kit.Archive.ENTRIES[id].impact.full[zone]*boost),DT/g.skills.FOCUS))
			else:
				advance(94)
				check(g.skills.focus==1.,"M96 focuses without holding RMB")
				expected=roundi(Kit.Archive.ENTRIES[id].impact.full[zone]*boost)
		var before=primary.hp
		tap(L)
		advance(2)
		var dealt=roundi(before-primary.hp)
		check(g.mag[0]==stock-level and g.zoom and g.scope_level==level,"single shot keeps scope "+title)
		check(dealt==expected and g.hit_crit==(zone==1),"live shot "+title+" "+str(zone)+" actual "+str(dealt)+" expected "+str(expected))
		advance(ceili(spec.period/DT)+8)
	tap(R)
	advance(12)
	g._camera(DT)
	check(not g.zoom and g.scope_level==0 and g.ads==0. and is_equal_approx(g.cam.fov,67.),"third click exits "+id)
	tap(R)
	tap(R)
	g.equip(0)
	check(g.scope_level==0 and not g.zoom and g.ads==0.,"switching bags from 8x resets "+id)

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.change_map(true)
	g.ultimate=true
	g.start()
	await physics_frame
	g.motion=false
	g.phased=true
	g.countdown=0.
	seed(1337)
	g.ballistics.rng.seed=7
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	var total=0
	for id in Kit.ENTRIES:
		if Kit.FAMILY[id]=="狙击":
			total+=1
			_scope(id)
		elif not Kit.is_gold(id):
			var tuned=Kit.ENTRIES[id].impact
			var original=Kit.Archive.ENTRIES[id].impact
			for part in original:
				var expected=original[part].duplicate()
				if id.begins_with("C") or (part=="heavy" and Kit.ALT.get(id) in g.skills.MELEE):
					expected[1]=roundi(expected[1]*1.5)
				check(tuned[part]==expected,"unchanged except melee head damage "+id+" "+part)
	check(total==24,"every sniper in the inventory")
	g.fighters=all
	g.go_menu()
	print("Optics tested ",total," rifles")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
