extends RefCounted

# The rifle trigger and its attachment share a recovery lock, but not ammunition.
# Mode, charge and mounted rounds are local to a match.
const Kit=preload("res://loadouts.gd")
const UP=Vector3.UP
const THRUST=.49
const SPIN_READY=.9999
const POINT=.178
const DRAW_TIME=.75
const LIMITS={"launcher":5,"scatter":4}
var selected={}
var counts={}
var ready_at={}
var last_id=""
var pending=0.
var trigger=false
var warm=false
var braced=false
var settle=0.
var cocked=false
var released=false
var tension=0.
var stab=0.
var connected=false
var report=0.

func interrupt():
	wipe_input()
	braced=false
	settle=0.
	stab=0.
	report=0.
	connected=false

func wipe_input():
	warm=false
	cocked=false
	trigger=false
	released=false
	tension=0.
	pending=0.

func reset():
	interrupt()
	counts.clear()
	ready_at.clear()
	selected.clear()
	last_id=""

func limit(id):
	var data=Kit.GUNS.get(id,{}).get("attachment",{})
	return data.get("stock",LIMITS.get(Kit.ALT.get(id,""),0))

func rest(id,clock):
	return maxf(0.,ready_at.get(id,0.)-clock)

func amount(id):
	return counts.get(id,limit(id))

func depleted(id):
	return amount(id)<limit(id)

func replenish(id):
	if depleted(id): counts.erase(id)

func left(g,down):
	if g.weapon>=2: return false
	var id=g.weapon_id()
	if not Kit.GUNS[id].get("charge",false): return false
	if not down:
		if trigger:
			trigger=false
			released=true
		return true
	if g.reload_time>0. or g.player.respawn>0. or g.cure_time>0.: return true
	if g.mag[g.weapon]<=0:
		g.reload_gun()
	elif not trigger:
		trigger=true
		released=false
		tension=0.
		g.sfx.play("clink",.38,.09,1.4)
	return true

# Golden rotary has independent issue settings. Stowing the gun always
# takes the weight off its support. Only the profile choice is persistent.
func action(g,id):
	var mode=Kit.ALT.get(id,"")
	return "warm" if mode=="brace" and g.classic_rotary else mode

# The energy blade and off-hand strike share the contact animation but
# retain their original scoring. Only a stock or bayonet grants a knife kill.
static func reach(id):
	return {"butt":2.21,"saber":3.12,"fang":2.68}.get(Kit.ALT.get(id,""),2.54)

static func knife_finish(id):
	return Kit.ALT.get(id,"") in ["butt","bayonet"]

func release_support(g):
	braced=false
	g.sfx.play("clink",.51,.06,1.16)

func support(g,dt):
	if braced and (g.weapon!=0 or action(g,g.weapon_id())!="brace" or not g.player.has_footing() or g.player.climbing):
		release_support(g)
	settle=move_toward(settle,1. if braced else 0.,dt*5.8)
	return braced

func pointer(g,down):
	if g.weapon>=2: return false
	var id=g.weapon_id()
	if id not in Kit.ALT: return false
	var mode=action(g,id)
	if not down:
		if mode=="warm": warm=false
		if mode=="cock":
			cocked=false
			g.ballistics.buffered=0.
		if mode=="draw" and trigger:
			trigger=false
			released=true
		return true
	if g.player.respawn>0. or g.cure_time>0. or (g.reload_time>0. and id!="A035"): return true
	if mode in ["rush","rage","arrowhead"]:
		g.skills.right(g,mode)
	elif mode=="cock":
		cocked=true
		g.sfx.play("clink",.58,.13,1.086)
	elif mode=="warm":
		warm=true
	elif mode=="brace":
		if braced:
			release_support(g)
			g.tell("收起支架   可移动",.71)
		elif g.player.has_footing() and not g.player.climbing:
			braced=true
			g.player.velocity.x=0.
			g.player.velocity.z=0.
			g.player.jump_buffer=0.
			g.sfx.play("clink",.69,.09,.75)
			g.tell("架枪   稳定射击   右键收起",.94)
		else:
			g.tell("落地后才能架枪",.71)
	elif mode=="selector":
		if g.ballistics.burst>0: return true
		g.hands.cue(id,"alt",g.clock,.27)
		selected[id]=not selected.get(id,false)
		g.sfx.play("select",.58,.14,1.23 if selected[id] else .95)
		var label="三连发" if selected[id] else "单发" if Kit.GUNS[id].get("single",false) else "连续射击"
		g.tell(label+"    "+Kit.LABELS[id],.75)
	elif mode=="draw":
		if g.mag[g.weapon]<=0:
			g.reload_gun()
			return true
		if not trigger:
			trigger=true
			released=false
			tension=0.
			g.sfx.play("clink",.37,.12,1.32)
	else:
		pending=.20
	return true

func tick(g,dt):
	report=maxf(0.,report-dt)
	if stab>0.:
		stab=maxf(0.,stab-dt)
		if not connected and THRUST-stab+1e-6>=POINT:
			connected=true
			_contact(g)
		return true
	if g.weapon>=2: return false
	var id=g.weapon_id()
	if g.reload_time>0. and id!="A035": return false
	var mode=action(g,id)
	if mode=="warm":
		if warm or g.fire or g.ballistics.buffered>0.:
			g.spin=move_toward(g.spin,1.,dt/Kit.GUNS[id].get("rotary",{}).get("warmup",2.))
		if g.spin<SPIN_READY: return true
	if (mode=="draw" or Kit.GUNS[id].get("charge",false)) and (trigger or released):
		if g.shoot_time<=0.:
			if trigger:
				var pull=(1.3 if id[0]=="A" else .89) if id in Kit.ENTRIES else DRAW_TIME
				tension=minf(1.,tension+dt/pull)
			elif released:
				g.ballistics.shoot(g,tension)
				wipe_input()
		return true
	if pending<=0.: return false
	if g.shoot_time>0.:
		pending=maxf(0.,pending-dt)
		return false
	pending=0.
	if mode in LIMITS and amount(id)<=0:
		g.sfx.play("clink",.52)
		g.tell("下挂弹药用完，寻找绿色补给箱",1.1)
		return true
	if mode in LIMITS and rest(id,g.clock)>.000001:
		return true
	last_id=id
	match mode:
		"launcher","scatter":
			var data=Kit.GUNS[id].get("attachment",{})
			ready_at[id]=g.clock+data.get("interval",.817)
			counts[id]=amount(id)-1
			report=.38
			g.shoot_time=.817 if mode=="launcher" else .647
			var sight=g.sight_pose()
			g.kick=1.37
			g.kickback.fire(g,id,1,1.92)
			g.recoil=1.
			g.arms.report(g.clock,1)
			var factor=g.attack_multiplier()*(1.42 if g.player.hero else 1.)
			if mode=="launcher":
				var ray=sight.basis*Vector3.FORWARD.rotated(Vector3.RIGHT,.024)
				g.missiles.launch_human(g,id,sight.origin,ray,float(data.get("damage",677.))*factor,-1.,true)
				g.sfx.play("cannon",.82,.07,.819)
				g.sfx.play("clink",.57,.19,.776)
			else:
				g.sfx.play("buck",.827,.07,.92)
				var shell={"effect":"scatter","tune":"","sight":"hip","pellets":11,"jitter":.034}
				if data.has("count"):
					shell.pellets=data.count
					shell.shell_bands=data.damage
				g.ballistics.group(g,id,shell,factor if data.has("count") else 83.*factor,Vector3.FORWARD,sight)
		"bayonet","butt","saber","fang":
			stab=THRUST
			connected=false
			g.shoot_time=THRUST
			g.recoil=0.
			var sound={"butt":"heavy","saber":"jump_arc","fang":"swing"}.get(mode,"lunge")
			g.sfx.play(sound,.685,.106,.91)
		_: return false
	g.player.concealed=false
	g.ballistics.timing_error=0.
	g.ballistics.reserve_time[id]=g.shoot_time
	return true

func _contact(g):
	if g.player.infected or last_id!=g.weapon_id(): return
	var from=g._eye()
	var aim=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(UP,g.yaw)
	var mode=Kit.ALT[last_id]
	var nearest=reach(last_id)
	var victim=null
	for f in g.fighters:
		if not f.infected or f.respawn>0.: continue
		var point=f.position+UP*1.28
		var delta=point-from
		if delta.length()>=nearest or delta.dot(aim)<=0. or delta.cross(aim).length()>.57: continue
		if not g.clear(from,point): continue
		nearest=delta.length()
		victim=f
	if not victim: return
	if victim.protection>0.:
		g.sparks(victim.position+UP*1.28,Color("7edaff"))
		return
	var data=g.Impact.blade(last_id,from,aim,victim,true,true) if last_id in Kit.ENTRIES else Vector2(591.,0.)
	g.strike(g.player,victim,data.x*g.attack_multiplier(),data.y>0.,"mounted",Vector3.ZERO,last_id)
	if mode=="saber": g.sparks(victim.upper(1.35),Color("fff4a2"))
	if mode=="butt": g.blast_kick=.34
	if Kit.is_gold(last_id): g.Gilding.accent(g,victim.upper(1.34)-aim*.28,victim.respawn>0.)
	g.sparks(victim.position+UP*1.28,Color("ff9043"))
	if victim.hp<=0. and knife_finish(last_id):
		g.sfx.blade("finish",last_id)
	else:
		g.sfx.play("guard",.41,.03,.82)
