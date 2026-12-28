extends RefCounted

# The rifle trigger and its attachment share a recovery lock, but not ammunition.
# Mode, charge and mounted rounds are local to a match.
const Kit=preload("res://loadouts.gd")
const UP=Vector3.UP
const THRUST=.49
const POINT=.178
const DRAW_TIME=.75
const LIMITS={"launcher":5,"scatter":4}
var selected={}
var counts={}
var last_id=""
var pending=0.
var trigger=false
var released=false
var tension=0.
var stab=0.
var connected=false
var report=0.

func interrupt():
	wipe_input()
	stab=0.
	report=0.
	connected=false

func wipe_input():
	trigger=false
	released=false
	tension=0.
	pending=0.

func reset():
	interrupt()
	counts.clear()
	selected.clear()
	last_id=""

func amount(id):
	return counts.get(id,LIMITS.get(Kit.ALT.get(id,""),0))

func depleted(id):
	return amount(id)<LIMITS.get(Kit.ALT.get(id,""),0)

func replenish(id):
	if depleted(id): counts.erase(id)

func pointer(g,down):
	if g.weapon>=2: return false
	var id=g.weapon_id()
	if id not in Kit.ALT: return false
	var mode=Kit.ALT[id]
	if not down:
		if mode=="draw" and trigger:
			trigger=false
			released=true
		return true
	if g.player.respawn>0. or g.cure_time>0. or g.reload_time>0.: return true
	if mode=="selector":
		if g.ballistics.burst>0: return true
		selected[id]=not selected.get(id,false)
		g.sfx.play("select",.58,.14,1.23 if selected[id] else .95)
		g.tell(("三连发" if selected[id] else "连续射击")+"    "+Kit.LABELS[id],.75)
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
	if g.weapon>=2 or g.reload_time>0.: return false
	var id=g.weapon_id()
	var mode=Kit.ALT.get(id,"")
	if mode=="draw" and (trigger or released):
		if g.shoot_time<=0.:
			if trigger: tension=minf(1.,tension+dt/DRAW_TIME)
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
	last_id=id
	match mode:
		"launcher","scatter":
			counts[id]=amount(id)-1
			report=.38
			g.shoot_time=.817 if mode=="launcher" else .647
			var sight=g.sight_pose()
			g.kick=1.37
			g.recoil=1.
			g.arms.shot_age=0.
			g.arms.shot_step+=1
			var factor=g.attack_multiplier()*(1.42 if g.player.hero else 1.)
			if mode=="launcher":
				var ray=sight.basis*Vector3.FORWARD.rotated(Vector3.RIGHT,.024)
				g.missiles.launch_human(g,id,sight.origin,ray,677.*factor,-1.,true)
				g.sfx.play("cannon",.82,.07,.819)
				g.sfx.play("clink",.57,.19,.776)
			else:
				g.sfx.play("buck",.827,.07,.92)
				var shell={"effect":"scatter","tune":"","sight":"hip","pellets":11,"jitter":.034}
				g.ballistics.group(g,id,shell,83.*factor,Vector3.FORWARD,sight)
		"bayonet":
			stab=THRUST
			connected=false
			g.shoot_time=THRUST
			g.recoil=0.
			g.sfx.play("lunge",.685,.106,.91)
		_: return false
	g.ballistics.timing_error=0.
	g.ballistics.reserve_time[id]=g.shoot_time
	return true

func _contact(g):
	if g.player.infected or last_id!=g.weapon_id(): return
	var from=g._eye()
	var aim=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(UP,g.yaw)
	var nearest=2.54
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
	g.strike(g.player,victim,591.*g.attack_multiplier()*(1.62 if g.player.hero else 1.),false,"mounted")
	g.sparks(victim.position+UP*1.28,Color("ff9043"))
	g.sfx.play("guard",.41,.03,.82)
