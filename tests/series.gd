extends "res://tests/trials.gd"

func mouse(button:int,down:bool):
	var event=InputEventMouseButton.new()
	event.button_index=button
	event.pressed=down
	g._input(event)

func scope():
	var id=""
	for choice in g.Kit.OPTIONS[0]:
		if g.Kit.is_scope(choice) and choice not in g.Kit.ALT:
			id=choice
			break
	check(id!="","inventory contains sniper rifle")
	g.bags[0][0]=id
	g.equip(0)
	g.start(true)
	g.select_weapon(0)
	step(60)
	mouse(MOUSE_BUTTON_RIGHT,true)
	mouse(MOUSE_BUTTON_RIGHT,false)
	step(14)
	check(g.zoom and g.ads>.98 and g.ballistics.zoom_fov(id)<30.,"right click zoom stays engaged after release")
	var from=g.player.position
	hold(KEY_D,true)
	step(8)
	var before=g.mag[0]
	mouse(MOUSE_BUTTON_LEFT,true)
	step(1)
	mouse(MOUSE_BUTTON_LEFT,false)
	hold(KEY_D,false)
	check(g.player.position.distance_to(from)>.12 and g.zoom and g.mag[0]==before-1,"walk and fire through scope")
	mouse(MOUSE_BUTTON_RIGHT,true)
	mouse(MOUSE_BUTTON_RIGHT,false)
	step(14)
	g._camera(DT)
	check(g.zoom and g.scope_level==2 and g.ads==1. and g.cam.fov<10.,"second click magnifies to 8x")
	mouse(MOUSE_BUTTON_RIGHT,true)
	mouse(MOUSE_BUTTON_RIGHT,false)
	step(14)
	check(not g.zoom and g.ads==0. and g.scope_level==0,"third click closes scope")
	mouse(MOUSE_BUTTON_RIGHT,true)
	mouse(MOUSE_BUTTON_RIGHT,false)
	g.select_weapon(2)
	check(not g.zoom and g.ads==0.,"slot change clears scope")
	g.go_menu()

func starts():
	var shape=PhysicsShapeQueryParameters3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.345
	shape.shape.height=1.74
	shape.collision_mask=1
	for arena in g.MAPS:
		g.select_arena(arena)
		for i in 6: await physics_frame
		var space=g.get_world_3d().direct_space_state
		for size in [12,16]:
			g.hud.activate("players_"+str(size))
			g.initial_team=0
			g.final_start.selected=false
			g.start()
			check(g.fighters.size()==size and g.series.size==size,arena+" full roster "+str(size))
			for i in range(12,size):
				var f=g.fighters[i]
				var p=f.position
				shape.transform=Transform3D(Basis.IDENTITY,p+UP*.91)
				check(space.intersect_shape(shape,1).is_empty() and not g.clear(p+UP*.17,p-UP*.17),arena+" extra spawn %d clear at "%i+str(p))
			var guards=[]
			for f in g.fighters:
				check(f.guard not in guards,arena+" separate guard positions "+str(f.id))
				guards.append(f.guard)
			g.countdown=DT
			step()
			check(g.mutants==6 and g.humans==size-6,arena+" outbreak")
			g.go_menu()
			if size!=16: continue
			g.final_start.selected=true
			for lane in g.final_start.lanes(g).size():
				g.final_start.choose(g,lane)
				g.start()
				check(g.series.limit==1 and g.remain==45. and g.fighters.size()==16 and g.mutants==12 and g.humans==4,arena+" final 16")
				var safe=true
				var narrow=INF
				var close=INF
				for f in g.fighters:
					shape.transform=Transform3D(Basis.IDENTITY,f.position+UP*.91)
					if not space.intersect_shape(shape,1).is_empty() or g.clear(f.position+UP*.12,f.position-UP*.27):
						print("bad ",f.position)
						safe=false
					for o in g.fighters:
						if f==o: continue
						var d=o.position.distance_to(f.position)
						narrow=minf(narrow,d)
						if f.infected!=o.infected: close=minf(close,d)
				check(safe and narrow>=1.75 and close>=6.,arena+" final spacing %d %.2f / %.2f"%[lane,narrow,close])
				g.go_menu()
			g.final_start.selected=false

func sequence(rounds):
	g.hud.activate("rounds_"+str(rounds))
	g.hud.activate("players_16")
	g.hud.activate("play")
	var s=g.series
	check(s.number==1 and s.limit==rounds and g.fighters.size()==16,"selected %d rounds"%rounds)
	for i in rounds:
		check(g.state=="active" and s.number==i+1 and g.remain==180. and g.countdown==15. and g.player.stats==[0,0,0],"fresh clock and per-round stats")
		g.player.stats=[i+1,0,435]
		g.knife_kills=1
		g.phased=true
		g.remain=DT
		if i%2==1:
			for f in g.fighters: f.change(true)
		step()
		check(g.state=="end" and s.closed and s.humans+s.infected==i+1 and s.cuts==i+1,"one result per round")
		check(s.score(g.player)[0]==(i+1)*(i+2)/2,"kills carried forward once")
		if i+1<rounds:
			if i%3==0:
				g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				step(310)
				check(g.state=="end" and s.wait==5.,"background window cannot advance")
				g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
				step(299)
				check(g.state=="end" and s.wait>0.,"5 s break")
				step()
			elif i%3==1: tap(KEY_ENTER)
			else: g.hud.activate("again")
		await process_frame
	step(450)
	check(g.state=="end" and not s.has_next() and s.humans==s.infected+1 and s.number==rounds,"match stops on final score")
	g.hud.activate("again")
	check(s.number==1 and s.humans==0 and s.infected==0 and s.cuts==0 and s.totals.is_empty(),"replay with clean totals")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	seed(213)
	var cfg=ConfigFile.new()
	g.series.load_rules(cfg)
	check(g.series.size==16 and g.series.length==7,"default rules")
	cfg.set_value("game","players",99)
	cfg.set_value("game","rounds","impossible")
	g.series.load_rules(cfg)
	check(g.series.size==16 and g.series.length==7,"bad saved rules do not index past player list")
	g.hud.activate("players_12")
	g.hud.activate("rounds_13")
	g.series.load_rules(g.options)
	check(g.series.size==12 and g.series.length==13,"both rules saved")
	await starts()
	g.select_arena("pass")
	await _sync_navigation()
	for n in g.series.LENGTHS: await sequence(n)
	scope()
	print(checks," checks, ",failures," failures")
	quit(int(failures>0))
