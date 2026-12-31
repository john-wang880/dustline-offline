extends "res://tests/arsenal16.gd"

# Real right-click input, physics contacts and animated muzzle tracks.
const CLOCKS={
	"A033":Vector2(.30,.80), "A077":Vector2(.54,1.04), "A100":Vector2(.43,.87), "A097":Vector2(.42,.96),
	"A080":Vector2(.53,1.), "A108":Vector2(.53,1.),
	"A064":Vector2(.56,1.4), "A113":Vector2(.6,1.),
	"B006":Vector2(.24,.66), "A120":Vector2(.56,1.), "B036":Vector2(.44,1.2)
}

func view():
	g._camera(DT)
	var pose=g.hands.pose
	var muzzle=g.hands.Marks.muzzle(pose,1,true)
	check(g.hands.visible and g.hands.segment=="alt" and muzzle.z<-.01,"stable grip "+g.weapon_id())
	check(g.cam.basis.z.is_equal_approx(g.sight_pose().basis.z),"camera push preserves sightline")
	return muzzle/-muzzle.z

func arcs():
	for id in ["A077","A080","A100","A108","A128","A064","A113","A033","B006"]:
		ready_for(id)
		reset(primary,1.75)
		var stock=Kit.ALT[id]=="butt"
		tap(R)
		var loaded=roundi(contact_ticks(id)*.61)
		advance(loaded)
		var start=view()
		advance(contact_ticks(id)-loaded)
		var end=view()
		check(primary.hp<9000. and is_equal_approx(g.aux.phase(),.5),"contact marker "+id)
		if stock:
			check(start.x>.29 and start.y>.10 and end.x<-.43 and end.y<-.14,"stock lifts right and crosses low "+id)
		elif id in ["A064","A113"]:
			check(start.y>.29 and end.y<.06,"raised cut "+id)
		else:
			check(start.y<0. and absf(end.x)<.09,"point thrust "+id)
		advance(1)
		check(view().is_equal_approx(end),"contact pause preserves the same grip "+id)
		advance(4)
		check(g.aux.phase()>.5,"follow through "+id)
		g.field_animation=false
		g._camera(DT)
		check(g.arms.visible and g.arms.stab>0. and g.arms.stab<.5,"classic rig keeps contact phase")
		g.field_animation=true

func inputs():
	for id in CLOCKS:
		ready_for(id)
		reset(primary,4.60)
		tap(R)
		check(is_equal_approx(g.aux.wind,CLOCKS[id].x) and is_equal_approx(g.shoot_time,CLOCKS[id].y),"timing "+id)
		tap(R)
		advance(contact_ticks(id))
		check(g.aux.connected and g.aux.phase()>.5 and g.aux.hit_pause==0.,"miss continues through contact "+id)
		advance(ceili(g.aux.stab/DT)+2)
		check(g.aux.stab==0. and g.aux.pending==0.,"early double tap discarded "+id)
	ready_for("A113")
	g.skills.energy["A113"]=1.
	g.mag[0]-=1
	tap(R)
	g.reload_gun()
	g.power()
	check(g.reload_time==0. and g.skills.dragon==0. and g.skills.ready("A113"),"F and reload cannot cancel a committed cut")
	advance(54)
	tap(R)
	advance(5)
	check(is_equal_approx(g.aux.stab,1.) and not g.aux.connected,"late press starts on the first legal tick")
	g.select_weapon(2)
	g.select_weapon(0)
	check(g.aux.stab==0. and g.shoot_time>.94,"swap cancels the second hit but preserves the lock")

func contacts():
	for id in ["A033","A080"]:
		ready_for(id)
		reset(primary,1.76)
		primary.position.x+=.91
		tap(R)
		advance(contact_ticks(id))
		check((primary.hp<9000.)==(id=="A033"),"bayonet sweeps wider than an unmodified stock "+id)
		ready_for(id)
		reset(primary,1.76)
		reset(rear,2.)
		primary.protection=1.
		tap(R)
		advance(contact_ticks(id))
		check(g.aux.hit_pause==0. and primary.hp==9000. and rear.hp==9000.,"protection blocks the second target "+id)
	ready_for("A064")
	reset(primary,4.24)
	tap(R)
	advance(contact_ticks("A064"))
	check(primary.hp==9000. and g.aux.hit_pause==0.,"honour reach on raised bayonet")

func bot_contacts():
	# Bots keep their own clock even if the player is holding another
	# weapon. Their shoulders and support grip follow the hit visually.
	for id in ["A080","A113","A033"]:
		primary.change(true)
		reset(primary,1.8,1.)
		rear.gun=id
		rear.change(false)
		rear.protection=0.
		rear.position=home
		rear.rotation.y=0.
		rear.foe=primary
		rear.aim=true
		check(rear.squad.try_finish(rear,primary,1.8),"bot starts finisher "+id)
		var contact=contact_ticks(id)
		for i in contact+3:
			g.clock+=DT
			rear.squad.advance_thrust(rear,DT)
			rear.draw_actor(g.clock)
			check(rear.model._carrier.transform.is_finite(),"stable bot grip "+id)
			if i==contact-2: check(primary.hp==1.,"bot wind-up "+id)
			if i==contact-1: check(primary.hp==0. and rear.squad.struck,"bot hit tick "+id)
		rear.interrupt(.1)
		check(rear.squad.thrust==0. and not rear.squad.struck,"interrupted recovery clears pose")

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	g.field_animation=true
	arcs()
	inputs()
	contacts()
	bot_contacts()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
