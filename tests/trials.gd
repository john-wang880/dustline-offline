extends "res://tests/astral.gd"

func step(count=1):
	for i in count: g._physics_process(DT)

func tap(key):
	hold(key,true)
	hold(key,false)

func sprint_to(axis:int,point:float,heading:float,sign_dir:int):
	g.yaw=heading
	hold(KEY_W,true)
	for i in 180:
		if (g.player.position[axis]-point)*sign_dir>=0: break
		step()
	check(absf(g.player.position[axis]-point)<.25,"approach %s from %s"%[point,g.player.position])

func land(idx):
	tap(KEY_SPACE)
	for i in 64:
		step()
		if g.player.has_footing(): break
	hold(KEY_W,false)
	step(10)
	check(g.progress==idx and g.player.has_footing(),"checkpoint %s at %s"%[idx,g.player.position])

func complete():
	sprint_to(0,18.92,-PI/2,1)
	land(1)
	sprint_to(0,24.204,-PI/2,1)
	hold(KEY_W,false)
	step(8)
	sprint_to(2,-4.577,0.,-1)
	land(2)
	sprint_to(2,-9.705,PI,1)
	hold(KEY_W,false)
	step(8)
	sprint_to(0,19.241,PI/2,-1)
	land(3)

func dyeworks():
	g.yaw=-1.
	hold(KEY_W,true)
	step(9)
	land(1)
	sprint_to(2,-2.55,0.,-1)
	land(2)
	sprint_to(0,-16.184,-PI/2,1)
	land(3)

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.start(true,3)
	for i in 4: await physics_frame
	step(120)
	check(g.trial.began<0 and g.trial.seconds==0. and g.yaw==-PI/2,"ready to go east")
	hold(KEY_W,true)
	step(15)
	var time=g.trial.seconds
	g.pause()
	step(110)
	hold(KEY_W,false)
	check(time==g.trial.seconds and time>0.,"paused time")
	g.resume()
	hold(KEY_W,true)
	step(62)
	hold(KEY_W,false)
	check(g.trial.failed and g.progress==0,"drop invalidates clock")
	tap(KEY_T)
	step(16)
	check(g.trial.seconds==0 and not g.trial.failed,"retry")
	complete()
	var finished=g.trial.seconds
	step(100)
	check(g.trial.seconds==finished and g.trial.faster and g.trial.splits.size()==3,"record secured")
	tap(KEY_T)
	step(10)
	check(g.trial.seconds==0 and g.trial.record.size()==3 and g.trial.record[-1]==finished,"record survives T")
	hold(KEY_W,true)
	step(4)
	hold(KEY_W,false)
	step(42)
	complete()
	check(not g.trial.faster and g.trial.seconds>finished and g.trial.record.back()==finished,"slower run preserves record")
	tap(KEY_Y)
	step(9)
	check(g.drill==4 and g.trial.record.is_empty(),"fifth route has independent times")
	dyeworks()
	check(g.trial.splits.size()==3 and g.trial.faster,"dyeworks clean run")
	tap(KEY_Y)
	step(8)
	check(g.drill==5 and g.trial.record.is_empty(),"sixth route starts on the ground")
	hold(KEY_W,true)
	step(10)
	land(1)
	g.yaw=-.43
	hold(KEY_W,true)
	step(5)
	tap(KEY_SPACE)
	step(5)
	hold(KEY_CTRL,true)
	for i in 60:
		step()
		if g.player.has_footing(): break
	hold(KEY_CTRL,false)
	hold(KEY_W,false)
	step(10)
	check(g.progress==2 and g.player.has_footing(),"tuck onto the double crate")
	sprint_to(2,-14.957,0.,-1)
	tap(KEY_SPACE)
	sprint_to(2,-19.975,0.,-1)
	hold(KEY_W,false)
	step(10)
	check(g.progress==3,"land on arcade")
	sprint_to(0,-10.917,-PI/2,1)
	land(4)
	check(g.trial.splits.size()==4 and g.trial.faster,"all four windcourt splits")
	tap(KEY_Y)
	step(8)
	check(g.drill==6 and g.trial.record.is_empty(),"ferry route")
	sprint_to(0,-2.79,-PI*.5,1)
	land(1)
	sprint_to(0,4.67,-PI*.5,1)
	land(2)
	sprint_to(0,10.34,-PI*.5,1)
	hold(KEY_W,false)
	step(10)
	g.yaw=-1.035
	hold(KEY_W,true)
	step(5)
	land(3)
	check(g.trial.faster and g.trial.splits.size()==3 and g.map.location(g.player.position)=="钟楼北箱","third jump to the high crate")
	tap(KEY_Y)
	check(g.circuit.active and g.drill==7 and g.trial.record.is_empty(),"eighth route is continuous")
	tap(KEY_Y)
	check(g.drill==8 and not g.circuit.active and g.trial.record.is_empty(),"ninth route exits the circuit")
	tap(KEY_Y)
	check(g.drill==0 and g.trial.record.is_empty() and g.trial.splits.is_empty(),"next wraps with own times")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
