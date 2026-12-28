extends SceneTree
var g
var failures=0
var checks=0
func _initialize() -> void:
	g=load("res://main.gd").new()
	g.prefs_path=""
	g.series.size=12 # legacy 12-player map and route fixtures
	root.add_child.call_deferred(g)
	run.call_deferred()

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
	else: print("OK ",label)

func run() -> void:
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.bags=g.Kit.BASES.duplicate(true)
	g.equip(0)
	g.start(false,0,true)
	await physics_frame
	var m=g.fighters[1]
	var p=g.player
	var origin=p.position
	var dt=1./60.
	for trial in ["ordinary","alpha","ascended","sprint","back","behind","downed","targetchange","selfchange","targetinfection","wall","guard","replan"]:
		p.position=origin
		p.change(false)
		p.protection=0.
		m.position=origin+Vector3.FORWARD*1.42
		m.change(true,trial in ["alpha","ascended"],trial=="ascended")
		m.protection=0.
		m.velocity=Vector3.ZERO
		m.cooldown=0.
		m.tick(dt)
		check(m._claw_target==p and is_equal_approx(m.attack,.46) and is_equal_approx(m.cooldown,.94) and p.hp==100.,trial+" started")
		var wall=null
		if trial=="wall":
			wall=StaticBody3D.new()
			wall.position=origin+Vector3.FORWARD*.47+Vector3.UP
			var col=CollisionShape3D.new()
			col.shape=BoxShape3D.new()
			col.shape.size=Vector3(2.,2.,.1)
			wall.add_child(col)
			g.add_child(wall)
			await physics_frame
		match trial:
			"back": p.position.z+=1.63
			"behind": p.position.z-=2.
			"downed": g.strike(p,m,m.max_hp,false)
			"targetchange": p.change(false,true);p.protection=0.
			"selfchange": m.evolve()
			"targetinfection": p.change(true);p.protection=0.
			"guard": p.protection=1.
			"replan": m.foe=null;m.aim=false;m.think=1.
		var hp=p.hp
		for i in 9:
			if trial=="sprint": p.position.x+=6.28*dt
			m.tick(dt)
		check(p.hp==hp,trial+" no early damage")
		m.tick(dt)
		var loss={"ordinary":43.,"alpha":53.,"ascended":65.,"replan":43.}.get(trial,0.)
		check(p.hp==hp-loss and m._claw_target==null,trial+" loss="+str(hp-p.hp)+" separation="+str(p.position-m.position))
		for i in 8: m.tick(dt)
		check(p.hp==hp-loss,trial+" no double")
		if wall:
			wall.queue_free()
			await physics_frame
	# Replicate a crowd in the live 12-actor level. Put the farthest
	# opponents first to guard against scene-order hit selection.
	g.start()
	g.player.position=g.DUEL_POS[0]
	g.player.protection=0.
	g.phased=true
	g.yaw=0.
	g.pitch=-.15
	g.select_weapon(2)
	g.blade="knife"
	var opponents=[g.fighters[1],g.fighters[2],g.fighters[3]]
	for f in opponents:
		f.change(true)
		f.max_hp=690. # Known target for the legacy sweep and thrust.
		f.hp=f.max_hp
		f.protection=0.
	var near=opponents[2]
	var rear=opponents[0]
	var side=opponents[1]
	near.position=g.player.position+Vector3.FORWARD*1.54
	rear.position=g.player.position+Vector3.FORWARD*2.41
	side.position=g.player.position+Vector3(.98,0,-1.81)
	g._camera(0.)
	g.swipe(true)
	g._local(.30)
	check(g.fighters.size()==12 and not g.duel,"uses full mutation match")
	check(near.respawn==4. and rear.hp==690. and side.hp==690.,"thrust stops at the first body")
	check(g.knife_kills==1 and g.blade_streak==1 and g.attack_percent==120,"one stab one award")
	g.clock+=.92
	g.blade="axe"
	g.swipe(true)
	g._local(.20)
	check(rear.respawn==4. and side.respawn==4.,"wide cut defeats both remaining opponents")
	check(g.knife_kills==3 and g.blade_streak==3 and g.attack_percent==160,"all three blade kills counted")
	check(g.edge.result==g.Blade.FINISH and g.edge.contact==g.clock,"one seal time for a double finish")
	for f in opponents:
		f.tick(4.)
		f.draw_actor(g.clock+4.)
		check(f.hp==g.Fighter.RUNNER and f.respawn==0. and f.protection>0. and f.visible,"blade victim revives protected")
		check(f.model._material.get_shader_parameter("protection")>0.,"protection reaches the render material")
		f.tick(1.22)
		f.draw_actor(g.clock+5.22)
		check(f.model._material.get_shader_parameter("protection")==0.,"protection pulse ends with immunity")
	g.clock+=5.22
	g.strike(g.player,near,near.max_hp,false,"knife")
	check(g.knife_kills==4 and g.blade_streak==1,"late blade finish starts a fresh count")
	g.strike(rear,g.player,150.,false)
	check(g.player.infected and g.weapon==3 and g.blade_streak==0,"infection resets streak and equips claws")
	check(g.windup==0. and g.edge.pending==0 and g.melee==0.,"infection clears unfinished weapon input")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
