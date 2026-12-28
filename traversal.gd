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
var last_altitude=0.
var peak=0.
var max_rise=0.
var zone=Vector2.ZERO
var target=Vector3.ZERO

func begin(g):
	var course=g.courses()[g.drill]
	key=("city_" if g.city else "depot_")+str(g.drill+1)+g.circuit.save_suffix(g)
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
	last_altitude=course.start.y
	jumped=false
	peak=0.
	max_rise=0.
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

func _miss(g,route):
	g.progress=0
	splits=[]
	_goal(route,0)
	if "xs" in route:
		failed=true
		message="掉下平台   按 T 重跑"
		message_end=INF
	else:
		message="高箱要在起跳后按住 Ctrl" if g.drill==2 and max_rise<1.73 else "靠近箱子再起跳"
		message_end=g.clock+1.85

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
			last_altitude=foot.y
			return
		began=g.clock
	seconds=g.clock-began
	if not grounded:
		if last_grounded:
			jumped=p.velocity.y>2.
			peak=last_altitude
		peak=maxf(peak,foot.y)
		last_grounded=false
		return
	var touched=not last_grounded
	last_grounded=true
	last_altitude=foot.y
	if touched: max_rise=maxf(0.,peak-foot.y)
	if foot.y<.12:
		# An elevated course fails on a ground landing. A mixed course
		# that starts in the street needs a normal ground run-up first.
		if g.progress>0 or (touched and jumped) or route.start.y>.12: _miss(g,route)
		return
	if absf(foot.y-target.y)>.06 or absf(foot.x-target.x)>zone.x or absf(foot.z-target.z)>zone.y: return
	if "xs" in route and (not g.circuit.active or g.progress<5) and (not touched or not jumped or p.climbing): return
	delta=seconds-record[g.progress] if record else 0.
	splits.append(seconds)
	g.progress+=1
	var done=g.progress==route.heights.size()
	g.sfx.play("ammo" if done else "tick",.38)
	message_end=g.clock+1.06
	message="第 %d 段   %.2f 秒"%[g.progress,seconds]
	if not done:
		_goal(route,g.progress)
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
	if g.coach.running and g.progress==route.heights.size(): return "示范不计入个人纪录"
	if g.progress==route.heights.size(): return "个人新纪录   按 Y 前往下一条路线" if faster else "完成！按 Y 练习下一条路线"
	if "directions" in route: return route.directions[g.progress]
	return route.hint
