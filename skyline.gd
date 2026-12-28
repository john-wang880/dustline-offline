extends RefCounted

# One uninterrupted circuit, with five airborne checkpoints and two
# running gates. Solo and pursuit records never share a save slot.
const COURSE={
	"title":"城顶环线","loop":true,"start":Vector3(-5.23,3.69,7.414),"yaw":-PI*.5,
	"heights":[4.24,4.85,5.50,4.454,3.65,3.65,3.65],
	"xs":[2.8,9.64,23.481,21.763,14.346,-6.53,-6.53],
	"centers":[7.414,7.414,5.456,-10.03,-8.687,-3.519,7.414],
	"bounds":[Vector2(2.61,1.56),Vector2(1.94,1.26),Vector2(1.86,2.44),Vector2(3.497,1.647),Vector2(2.44,1.6),Vector2(1.692,1.357),Vector2(1.754,1.162)],
	"directions":["织坊向东，跳上铜索吊台","沿箭头助跑，跳上钟楼挑板","从钟楼正面跳到铜匠铺屋顶","向左转，在屋顶右侧助跑跳到北吊台","再向左转，越过缺口跳到星廊","沿星廊向西绕过两只木箱，转上长桥","沿木桥直跑，回到织坊完成一圈"]}
const NAMES=["铜索吊台","钟楼挑板","铜匠铺","北吊台","星廊东","长桥","织坊"]
const STATION=["城顶环线",Vector3(-5.23,3.65,7.414),"长桥",Vector3(-6.53,3.65,-2.31),"铜匠铺",Vector3(23.57,5.5,3.76)]
const REVIVE=[Vector3(2.8,4.24,7.414),Vector3(14.888,4.85,7.436),Vector3(24.124,5.5,1.505),
	Vector3(22.57,4.454,-9.953),Vector3(10.33,3.65,-7.813),Vector3(-5.935,3.65,-8.235),Vector3(-6.53,3.65,4.932)]
# The path threads between the two rooftop crates. The guide changes
# walking direction just like the player and never writes a transform.
const BENDS=[Vector2(10.79,-9.321),Vector2(6.31,-6.488),Vector2(1.062,-6.493),Vector2(-1.47,-8.58),Vector2(-6.53,-8.64),Vector2(-6.53,7.472)]
var active=false
var laps=0
var last_lap=0.
var new_best=false
var stopped=false
var summary=""
var until=0.

func begin(g):
	active=(g.practice or g.outpost.active) and g.city and "loop" in g.courses()[g.drill]
	stopped=false
	laps=0
	summary=""
	until=0.
	last_lap=0.
	new_best=false

func save_suffix(g):
	if not active or not g.duel: return ""
	return "_%d_%d_%d"%[int(g.outpost.alternate),int(g.rush_drill),int(g.lethal_claws)]

func revive_at(g):
	# The original direction is part of the record. Keep it across deaths
	# and only change the actual spawn along the run, never on top of a player.
	var ahead=g.outpost.alternate
	var start=g.progress+(1 if ahead else -2)
	for step_index in REVIVE.size():
		var index=posmod(start+(step_index if ahead else -step_index),REVIVE.size())
		var point=REVIVE[index]+Vector3.UP*.04
		if point.distance_squared_to(g.player.position)>=8.*8.: return point
	return g.outpost.entry()

func lose(g,reason:String):
	stopped=true
	g.trial.failed=true
	g.fire=false
	g.zoom=false
	g.jumping=false
	g.aux.wipe_input()
	summary=reason
	if g.player.hp>0.: g.sfx.play("hurt",.46)

func step(g):
	if stopped: return
	var t=g.trial
	if g.player.position.y<3.24:
		if g.progress<5 and t.trace.stage==g.progress: t.trace.diagnose()
		lose(g,"掉下屋顶")
		return
	t.step(g)
	if t.failed:
		lose(g,"掉下屋顶")
		return
	if g.progress<COURSE.heights.size() or g.coach.running: return
	laps+=1
	last_lap=t.seconds
	new_best=t.faster
	summary=("个人新纪录" if new_best else "第 %d 圈"%laps)+"    %.2f 秒"%last_lap
	until=g.clock+1.72
	g.progress=0
	t.begin(g)
	t.began=g.clock
	t.last_grounded=g.player.has_footing()
