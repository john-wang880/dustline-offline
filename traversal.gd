extends RefCounted

# Checkpoints live on actual playable solids. All times use the active physics
# clock so pausing, menus and time spent waiting on the start cannot skew them.
var began=-1.
var seconds=0.
var splits=[]
var record=[]
var delta=0.
var faster=false
var failed=false
var message=""
var message_end=0.
var key=""
var jumped=false
var last_grounded=false
var peak=0.
var max_rise=0.
var last_gap=0.
var advice=false
var zone=Vector2.ZERO
var target=Vector3.ZERO
var trace=preload("res://jump_trace.gd").new()
var retry_index=-1
var practice_from=-1

# Clear runway positions at turns where the geometric middle of the
# previous checkpoint is not a practical approach to the next one.
const RUNWAY={
	3:[Vector3(24.2,5.5,4.32),Vector3(22.27,4.454,-9.706)],
	4:[Vector3(-17.01,4.02,-1.22),Vector3(-17.03,4.66,-7.345)],
	5:[Vector3(-17.39,1.396,-11.85),Vector3(-15.96,2.994,-13.79),Vector3(-15.66,4.42,-20.08)],
	6:[Vector3(2.8,4.24,7.414),Vector3(10.16,4.85,7.414)],
	8:[Vector3(5.17,5.332,-13.08),Vector3(4.72,6.521,-20.42),Vector3(-.593,5.975,-20.71)]}
const HEADINGS={3:[0.,PI*.5],4:[0.,-PI*.5],5:[-.43,0.,-PI*.5],6:[-PI*.5,-1.035],8:[0.,PI*.5,PI*.5]}

func begin(g):
	trace.reset()
	retry_index=-1
	practice_from=-1
	var course=g.courses()[g.drill]
	key=g.arena+"_"+str(g.drill+1)+g.circuit.save_suffix(g)
	seconds=0.
	began=-1.
	splits=[]
	record=[]
	delta=0.
	faster=false
	failed=false
	message=""
	message_end=0.
	last_grounded=false
	jumped=false
	peak=0.
	max_rise=0.
	last_gap=0.
	advice=false
	var saved=g.options.get_value("time_trials",key,[])
	if saved is Array and saved.size()==course.heights.size():
		var last=0.
		for stamp in saved:
			if not (stamp is float or stamp is int) or not is_finite(stamp) or stamp<=last: return _goal(course,0)
			last=stamp
		record=saved.duplicate()
	_goal(course,0)

static func checkpoint(course,idx:int) -> Vector3:
	var x=course.xs[idx] if "xs" in course else course.start.x
	return Vector3(x,course.heights[idx],course.centers[idx])

func _goal(course,idx:int):
	target=checkpoint(course,idx)
	zone=course.bounds[idx] if "bounds" in course else Vector2(1.63,3.1)

func can_retry(g)->bool:
	return g.practice and not g.duel and not g.circuit.active and not g.coach.running and retry_index>=0

func retry(g):
	if not can_retry(g): return
	restart(g,retry_index)

func restart(g,idx:int):
	var course=g.courses()[g.drill]
	g.start(true,g.drill)
	if idx<0: return
	practice_from=idx
	retry_index=idx
	g.progress=idx
	_goal(course,idx)
	if idx>0:
		var at=RUNWAY[g.drill][idx-1] if g.city and g.drill in RUNWAY else checkpoint(course,idx-1)
		if "runways" in course: at=course.runways[idx-1]
		g.player.position=at+Vector3.UP*.04
		g.yaw=HEADINGS[g.drill][idx-1] if g.city and g.drill in HEADINGS else 0.
		if "moves" in course: g.yaw=course.moves[idx][0]
		g._camera(0.)

func _retry_tip(g):
	advice=true
	delta=0.
	retry_index=g.progress
	message=trace.diagnose()
	message_end=g.clock+2.25

func _miss(g,route):
	_retry_tip(g)
	g.progress=0
	splits=[]
	delta=0.
	_goal(route,0)
	if "xs" in route or practice_from>=0:
		failed=true
		message_end=INF

func step(g):
	var route=g.courses()[g.drill]
	var p=g.player
	var foot=p.position
	var grounded=p.has_footing()
	if grounded: g.landed=maxf(0.,foot.y)
	if failed or g.progress==route.heights.size(): return
	if began<0:
		if Vector2(p.velocity.x,p.velocity.z).length()<.05 and p.velocity.y<1.:
			last_grounded=grounded
			return
		began=g.clock
	seconds=g.clock-began
	# A late Space tap can launch a few frames AFTER leaving an edge.
	# Only the controller can distinguish that jump from a fall or shove.
	if p.launched:
		jumped=true
		advice=false
		trace.start(g,self,true)
		peak=p.takeoff_y
		last_gap=target.y-p.takeoff_y
	elif last_grounded and not grounded:
		jumped=false
		trace.start(g,self,false)
	if not grounded or not last_grounded: trace.sample(p)
	if jumped and (not grounded or not last_grounded):
		peak=maxf(peak,foot.y)
		max_rise=peak-p.takeoff_y
	if not grounded:
		last_grounded=false
		return
	var touched=not last_grounded
	last_grounded=true
	if touched and "xs" in route and not g.circuit.active:
		var from_y=route.heights[g.progress-1] if g.progress else route.start.y
		# A bridge built beside a landing can catch a missed jump above
		# the street. Score the intended checkpoint, not the incidental ramp.
		for post in g.map.strongpoints:
			if not post.contains(foot,.08): continue
			if absf(foot.x-target.x)>zone.x or absf(foot.z-target.z)>zone.y:
				trace.crossing_after_contact(p.GRAVITY)
				_miss(g,route)
				return
		if foot.y<minf(target.y,from_y)-.22:
			_miss(g,route)
			return
	if foot.y<.12:
		# An elevated course fails on a ground landing. A mixed course
		# that starts in the street needs a normal ground run-up first.
		if g.progress>0 or (touched and jumped) or route.start.y>.12: _miss(g,route)
		return
	if absf(foot.y-target.y)>.06 or absf(foot.x-target.x)>zone.x or absf(foot.z-target.z)>zone.y:
		if touched and jumped and not g.circuit.active and absf(foot.y-p.takeoff_y)<.06: _retry_tip(g)
		return
	if "xs" in route and (not g.circuit.active or g.progress<5) and (not touched or not jumped or p.climbing): return
	advice=false
	trace.reset()
	if practice_from<0: retry_index=-1
	delta=seconds-record[g.progress] if record and practice_from<0 else 0.
	splits.append(seconds)
	g.progress+=1
	var done=g.progress==route.heights.size()
	g.sfx.play("ammo" if done else "tick",.38)
	message_end=g.clock+1.06
	message="第 %d 段   %.2f 秒"%[g.progress,seconds]
	if not done:
		_goal(route,g.progress)
		return
	if practice_from>=0:
		message="分段完成   本次不计纪录"
		return
	if g.coach.running:
		message="示范完成   轮到你了"
		delta=0.
		return
	faster=not record or seconds<record.back()
	if faster:
		record=splits.duplicate()
		g.options.set_value("time_trials",key,record)
		if not g.prefs_path.is_empty(): g.options.save(g.prefs_path)

func hint(g):
	var route=g.courses()[g.drill]
	if failed: return message
	if g.coach.running and g.coach.section>=0 and g.coach.rest>0:
		return "回到第 %d 跳   现在自己试试"%(g.coach.section+1)
	if practice_from>=0 and g.progress==route.heights.size(): return "分段完成   按 T 从起点计时"
	if g.coach.running and g.progress==route.heights.size(): return "示范不计入个人纪录"
	if g.progress==route.heights.size(): return "个人新纪录   按 Y 前往下一条路线" if faster else "完成！按 Y 练习下一条路线"
	if "directions" in route: return route.directions[g.progress]
	return route.hint
