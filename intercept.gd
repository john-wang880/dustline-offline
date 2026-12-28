extends RefCounted

# Rehearse either side of a rooftop encounter with the same attacks, health,
# guard and revival as a final phase. No state carries into a normal match.
const UP=Vector3.UP
const FLAT=Vector3(1,0,1)
const FLY=preload("res://pounce.gd")
var active=false
var attacking=false
var station=1
var perch=Vector3.ZERO
var entry=Vector3.ZERO
var direction=Vector3.ZERO
var reset_delay=0.
var counters=0
var captures=0
var turnovers=0
var first_jump=-1.
var landing=0.
var swing_at=-1.
var last_tick=-1.
var repeat_blade="claymore"
var hints=true
var meter=preload("res://cut_meter.gd").new()
var coach=preload("res://air_timing.gd").new()

func available(g):
	return g.ultimate and g.final_start.selected and (g.frontier!=null or (g.city and g.final_start.upcoming(g) in [1,5]))

func open(g):
	if not available(g): return
	station=g.final_start.upcoming(g)
	attacking=g.initial_team==1 or (g.initial_team==2 and randf()<.5)
	hints=true
	restart(g,true)

func restart(g,fresh:bool=false):
	if fresh:
		counters=0
		captures=0
		turnovers=0
		repeat_blade="claymore"
	elif not g.player.infected:
		repeat_blade=g.blade
	g.start(false,0,true,not fresh,false,true)

func action(g,key)->bool:
	match key:
		KEY_T: restart(g)
		KEY_C:
			attacking=not attacking
			restart(g,true)
		KEY_Z:
			station=(station+1)%g.frontier.LEAPS.size() if g.frontier else (1 if station==5 else 5)
			restart(g,true)
		KEY_J: hints=not hints
		KEY_Y:
			if not attacking: g._trial_blade(-1 if Input.is_key_pressed(KEY_SHIFT) else 1)
		_: return false
	return true

var waiting=false
var peak=0.
var note=""
var until=0.

func begin(g):
	perch=g.final_start.formations(g)[station][0]
	entry=g.frontier.LEAPS[station].start if g.frontier else (FLY.ARCADE if station==1 else g.Astral.Sundial.HALL)
	direction=((perch-entry)*FLAT).normalized()
	g.finale=true
	g.remain=g.FINAL_WINDOW
	g.rush_drill=false
	var p=g.player
	var enemy=g.fighters[1]
	var human=enemy if attacking else p
	var mother=p if attacking else enemy
	for f in [human,mother]:
		f.position=(entry if f==mother else perch)+UP*.045
		f.guard=f.position-UP*.045
		f.change(f==mother,true,true)
		var toward=direction if f==mother else -direction
		f.rotation.y=atan2(-toward.x,-toward.z)
	g.yaw=p.rotation.y
	var delta=perch-entry if attacking else entry-perch
	g.pitch=asin(delta.normalized().y)-.03
	# Aim once at the incoming arc. From here the player's mouse is in control.
	if g.frontier and not attacking: g.pitch=clampf(.282-(perch.y-entry.y)*.094,.024,.39)
	if not attacking:
		g.switch_hero_kit()
		g.blade=repeat_blade
		g.select_weapon(2,true)
	enemy.draw_actor(0.)
	g.announce_time=0.
	reset_delay=0.
	first_jump=-1.
	landing=0.
	swing_at=-1.
	last_tick=-1.
	note=""
	until=-1.
	peak=entry.y
	waiting=attacking
	meter.reset()
	coach.reset()

func hold(g,dt:float)->bool:
	if reset_delay<=0.: return false
	reset_delay-=dt
	if reset_delay<=0.: restart(g)
	return true

func spawn(g,f):
	var human=g.fighters[1] if attacking else g.player
	if human.position.distance_squared_to(entry)<20.25:
		return g.outbreak.spawn(g,f,g.frontier.RESERVES if g.frontier else g.Astral.RESERVES)
	first_jump=-1.
	landing=0.
	swing_at=-1.
	last_tick=-1.
	peak=entry.y
	return entry+UP*.045

func after(g):
	var p=g.player
	var f=p if attacking else g.fighters[1]
	if waiting and (p.position.distance_squared_to(entry)>.05 or p.run_time>0. or g.melee>0. or g.weapon!=3): waiting=false
	if not attacking: meter.read(g,f)
	if f.respawn>0.:
		coach.reset()
		return
	if f.launched and f.position.y<entry.y+.47 and f.position.distance_squared_to(entry)<12.25:
		first_jump=g.clock
		landing=0.
		peak=f.position.y
	if first_jump>0. and landing<=0.:
		peak=maxf(f.position.y,peak)
		if f.has_footing():
			landing=g.clock
			if attacking and f.position.distance_squared_to(perch)<7.6:
				report(g,"登台成功    右键重爪",1.1)
			elif attacking and f.position.y<perch.y-.2:
				report(g,"落点偏低    T 重来",2.)

	if g.frontier and attacking: coach.read(g,self)

# Called when a new heavy swing actually starts. A held button, a swing
# cancelled by switching blades, or an earlier miss must not set the result.
func strike(g):
	swing_at=g.clock-meter.DT
	meter.click(g)

func report(g,text:String,seconds:float):
	note=text
	until=g.clock+seconds

func defeated(g,attacker,human):
	if reset_delay>0.: return
	attacker.stats[1]+=1
	if attacking:
		captures+=1
		g.sfx.play("roar",.64)
		report(g,"感染成功   准备下一次飞扑",1.61)
	else:
		repeat_blade=g.blade
		g.defeats+=1
		report(g,"失守   母体即将再次起跳",1.61)
	human.change(true)
	g.announce_time=0.
	reset_delay=1.6

func stop(g,victim):
	if victim==g.player:
		turnovers+=1
		return
	if g.weapon==2 and g.heavy and first_jump>0. and landing<=0. and not victim.has_footing():
		counters+=1
		last_tick=swing_at-first_jump
		var timing="离地前" if last_tick<-.0001 else "离地后"
		report(g,"空中截杀    %s %.2f 秒出刀"%[timing,absf(last_tick)],2.1)

func hint(g):
	if note!="" and g.clock<until: return note
	var p=g.player
	var other=g.fighters[1]
	if other.respawn>0.: return "复活    %.1f 秒"%other.respawn
	if p.respawn>0.: return ""
	if not attacking and hints and g.weapon==2 and meter.may_retry(g) and meter.relative>=meter.window.x-.0001:
		return "右键重击"
	if g.drill_until>g.clock: return g.drill_hint
	if not hints: return ""
	if attacking:
		if g.frontier and coach.advice!="": return coach.advice
		var progress=(p.position-entry).dot(direction)
		if first_jump>0. and landing<=0.:
			if g.clock-first_jump<(g.frontier.LEAPS[station].release/60.-.025 if g.frontier else .25): return "保持方向"
			if p.velocity.y> -3.: return "松开前进和疾跑"
			return "瞄准守卫    右键重爪"
		if p.position.distance_to(perch)<3.72: return "瞄准守卫    右键重爪"
		if first_jump>0. or p.position.y<entry.y-.30: return "沿梯子追击，或按 T 试跳"
		if g.city and station==1 and progress>-.94 and p.run_time<=0.: return "先按 S 后退一步，再停稳"
		if p.run_time<=0.: return "按 F 疾袭，再按住 Shift + W"
		if progress>(-.42 if g.city and station==1 else 1.05): return "空格起跳"
		return "按住 Shift + W 助跑"
	if g.weapon!=2: return "按 3 切刀"
	if g.melee>0.: return ""
	var dive=other.pounce
	if dive.state>=FLY.SET: return meter.cue()
	if other.position.distance_to(p.position)<4.2: return "近距离   右键重击"
	if other.pounce.launches>0 and not dive.state: return "留意侧梯"
	return "等母体起跳，再按右键重击"

func draw(h,g):
	var cx=h.center.x
	var title="母体飞扑" if attacking else "重刀截击"
	h.cut(cx-210,10,420,46,h.PLATE,7)
	h.txt(title,cx-183,32,19,h.GOLD)
	h.txt("登台感染  %02d"%captures if attacking else "空中斩  %02d"%counters,cx-46,32,18,h.CYAN)
	h.txt("阵亡  %02d"%turnovers if attacking else "失守  %02d"%g.defeats,cx+91,32,18,h.WHITE)
	var prompt=hint(g)
	if prompt!="":
		var strong=prompt in ["右键重击","空格起跳","松开前进和疾跑","右键重爪"]
		h.cut(cx-193,68,386,40,h.GOLD if strong else h.PLATE,7)
		h.txt(prompt,cx,87,18,h.INK if strong else h.WHITE,.5)
	if hints and not attacking and g.weapon==2: meter.draw(h,g,120)
	elif hints and attacking and g.frontier and g.player.respawn<=0.: coach.draw(h,cx)
	var right=h.width-260
	h.cut(right,20,236,154,h.PLATE,7)
	h.txt(g.final_start.lanes(g)[station][0],right+18,43,19,h.GOLD)
	h.txt("Z    换点",right+217,44,16,h.WHITE,1.)
	h.line(right+16,65,right+218,65,h.SOFT)
	h.txt("C    换阵营",right+18,86,16,h.WHITE)
	h.txt("T    重来",right+216,86,16,h.WHITE,1.)
	h.txt("J    关提示" if hints else "J    开提示",right+18,116,16,h.WHITE)
	h.txt("3    利爪" if attacking else "Y    换刀",right+216,116,16,h.WHITE,1.)
	var f=g.player if attacking else g.fighters[1]
	var d=f.position.distance_to(perch if attacking else g.player.position)
	h.txt("距落点" if attacking else "距母体",right+18,147,15,h.TEXT)
	h.txt("%.2f 米"%d,right+216,147,16,h.CYAN,1.)
