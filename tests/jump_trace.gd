extends "res://tests/outpost.gd"

# Input timings for the standing starts. Each row is a course, each entry
# the number of frames of forward input before Space. No launch assistance.
const RUN_UP=[[16,10,10],[18,10,10,10],[20,8,10],[24,88,26],[10,18,10],
	[12,10,18,52],[28,20,10],[],[26,14,12,12]]

const TRANSFER={
	"pass":[[35,45,26],[30,80,9,87],[33,15,5,10,10]],
	"quarry":[[23,10,10,23],[13,24],[36,52,7]],
	"harbor":[[37,48,42,24],[34,51,9,18],[37,42]]}

func _stroke(frames:int,tuck:bool=false,impulse:float=0.):
	hold(KEY_W,true)
	step(frames)
	# At normal pace the first platform safely catches a straight jump.
	# A forward knockback at takeoff still tests the overshoot diagnosis.
	if impulse>0.: g.player.push=Vector3.FORWARD.rotated(UP,g.yaw)*impulse
	tap(KEY_SPACE)
	step(5)
	if tuck: hold(KEY_CTRL,true)
	for i in 80:
		step()
		if g.player.has_footing() or g.trial.failed: break
	if tuck: hold(KEY_CTRL,false)
	hold(KEY_W,false)
	step(8)

func _miss(route:int,frames:int,turn:float,reason:String,amount:float,impulse:float=0.):
	g.start(true,route)
	step(12)
	g.yaw+=turn
	_stroke(frames,false,impulse)
	var t=g.trial
	var trace=t.trace
	check(t.failed and trace.kind==reason and t.can_retry(g),"%s report %s at %s"%[reason,t.message,g.player.position])
	if reason=="walk":
		check(not trace.has_launch and "空格" in t.message,"run off without jumping")
		return
	check(trace.has_launch and trace.points.size()>12 and trace.points.size()<=trace.MAX_SAMPLES,"bounded flight history for "+reason)
	check(absf(trace.distance-amount)<.019,"%s measured %.3f m"%[reason,trace.distance])
	if reason=="low": check("Ctrl" in t.message and trace.apex==trace.plane,"use true apex when the box is too high")
	else: check(absf(trace.plane.y-trace.goal.y)<.002,"compare at descending crossing, not lower street")
	var reading=trace.plane
	var clock=t.seconds
	step(102)
	check(reading==trace.plane and clock==t.seconds,"freeze measurement on failure")
	tap(KEY_K)
	step(10)
	check(g.progress==0 and not t.failed and t.trace.points.is_empty() and t.practice_from==0 and t.seconds==0.,"repeat the failed jump from rest")
	tap(KEY_T)
	step(10)
	check(not t.can_retry(g) and t.practice_from<0 and t.trace.kind.is_empty(),"restore full course and reset readout")

func _all_starts(name:String):
	g.select_arena(name)
	await _sync_navigation()
	for index in g.courses().size():
		if index==7: continue
		var course=g.courses()[index]
		g.start(true,index)
		var t=g.trial
		for n in course.heights.size():
			var title="%s jump %d"%[course.title,n+1]
			t.retry_index=n
			tap(KEY_K)
			var p=g.player
			var spawn=p.position
			check(_clear_spawn(p),title+" has headroom and a surface")
			step(15)
			check(p.has_footing() and spawn.distance_to(p.position)<.074 and t.seconds==0.,title+" is stable on its platform")
			check(g.progress==n and t.practice_from==n and t.target==t.checkpoint(course,n),title+" correct checkpoint")
			var inputs=TRANSFER[name][index-3] if "moves" in course else RUN_UP[index]
			_stroke(inputs[n],course.heights[n]-p.position.y>1.55)
			check(g.progress==n+1 and t.splits.size()==1 and not t.failed,title+" lands using only W, Space and Ctrl at "+str(p.position))
			check(t.record.is_empty() and not t.faster and not g.options.has_section_key("time_trials",t.key),title+" cannot set a full course record")
			tap(KEY_K)
			check(g.player.position.distance_to(spawn)<.004 and g.progress==n and t.splits.is_empty(),title+" can be repeated")
		g.go_menu()

func _second():
	g.start(true,3)
	step(12)
	complete()
	var t=g.trial
	var pb=t.record.duplicate()
	tap(KEY_T)
	step(12)
	sprint_to(0,18.92,-PI*.5,1)
	land(1)
	hold(KEY_W,true)
	step(65)
	hold(KEY_W,false)
	step(35)
	check(t.failed and t.trace.kind=="walk" and t.retry_index==1,"second miss keeps its stage")
	tap(KEY_K)
	step(12)
	check(g.progress==1 and t.practice_from==1 and t.record==pb,"second runway with the personal best intact")
	_stroke(88)
	check(g.progress==2 and is_zero_approx(t.delta),"suppress incomparable checkpoint delta")
	sprint_to(2,-9.705,PI,1)
	hold(KEY_W,false)
	step(8)
	sprint_to(0,19.241,PI/2,-1)
	land(3)
	check(t.record==pb and not t.faster and t.splits.size()==2 and g.options.get_value("time_trials",t.key)==pb,"partial run does not replace the record")
	tap(KEY_K)
	step(15)
	check(g.progress==1 and t.practice_from==1 and t.splits.is_empty(),"rehearse a difficult leg after completing the rest")
	tap(KEY_J)
	check(g.coach.running and not t.can_retry(g) and t.practice_from<0 and g.progress==0,"J shows the complete route")
	tap(KEY_T)
	tap(KEY_K)
	check(t.practice_from<0 and not t.can_retry(g),"K ignored without a retry point")
	tap(KEY_C)
	t.retry_index=1
	var player=g.player
	tap(KEY_K)
	check(g.player==player and not t.can_retry(g) and g.duel,"cannot rewind a duel")

func _circuit():
	g.start(true,7)
	step(12)
	hold(KEY_W,true)
	step(72)
	hold(KEY_W,false)
	check(g.circuit.stopped and "空格" in g.trial.trace.tip,"circuit recognizes walking off")
	tap(KEY_K)
	check(g.circuit.stopped and not g.trial.can_retry(g),"circuit requires complete laps")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	_miss(8,26,0.,"low",.131)
	_miss(3,5,0.,"short",.49)
	_miss(3,27,0.,"over",.6076,11.)
	_miss(4,19,.4,"left",.271)
	_miss(4,12,-.495,"right",.59)
	_miss(3,40,0.,"walk",0.)
	await _all_starts("city")
	_second()
	_circuit()
	g.go_menu()
	await _all_starts("depot")
	await _all_starts("pass")
	await _all_starts("quarry")
	await _all_starts("harbor")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
