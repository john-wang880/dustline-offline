extends RefCounted

# The rifle trigger and its attachment share a recovery lock, but not ammunition.
# Mode, charge and mounted rounds are local to a match.
const Kit=preload("res://loadouts.gd")
const Mounted=preload("res://mounted_motion.gd")
const UP=Vector3.UP
# Fallback only for legacy entries. Both human and AI attackers read timing(id).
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
# A held button is permission to repeat at recovery, never an extra
# buffered click. Bind it to this gun so it cannot cross a loadout change.
var held_melee=""
var trigger=false
var warm=false
var braced=false
var settle=0.
var cocked=false
var released=false
var tension=0.
var stab=0.
var wind=POINT
var cycle=THRUST
var hit_pause=.0
var _swish=.0
var connected=false
var report=0.

func interrupt():
	wipe_input()
	braced=false
	settle=0.
	stab=0.
	hit_pause=0.
	_swish=0.
	report=0.
	connected=false

func wipe_input():
	held_melee=""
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
	if g.mag[g.weapon]<=0 and not g.free_fire():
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
const BAYONET_REACH=4.20
const BAYONET_WIDTH=1.05
const BAYONET_HEAD_WIDTH=1.32

static func reach(id):
	if Kit.ALT.get(id,"")=="bayonet": return BAYONET_REACH
	return {"butt":2.21,"saber":3.12,"fang":2.68}.get(Kit.ALT.get(id,""),2.54)

static func knife_finish(id):
	return Kit.ALT.get(id,"") in ["butt","bayonet"]

# A physical stock or bayonet can take over the reload. Other alternate
# triggers (underbarrel ammunition, abilities, etc.) remain unavailable.
static func reload_melee(id):
	return knife_finish(id)

# Both viewmodels ease back to the frozen pose before the next reload tick.
# Short wind-ups need the support hand clear before the point reaches its mark.
func reload_weight()->float:
	if stab<=0.: return 1.
	var approach=minf(.105,wind*.46)
	var recovery=minf(.12,(cycle-wind)*.49)
	return 1.-smoothstep(0.,approach,cycle-stab)*smoothstep(0.,recovery,stab)

# Seconds to contact and to the next possible strike. Only the total
# cycle was reported for A064. The split follows the other raised cut.
static func timing(id)->Vector2:
	match id:
		"A113": return Vector2(.60,1.)
		"A064": return Vector2(.56,1.40)
		"A120": return Vector2(.56,1.)
		"B036": return Vector2(.44,1.20)
		"A097": return Vector2(.42,.96)
		"B006": return Vector2(.24,.66)
		"A100": return Vector2(.43,.87)
		"A077": return Vector2(.54,1.04)
	if Kit.ALT.get(id)=="butt": return Vector2(.53,1.)
	if id in Kit.ENTRIES: return Vector2(.30,.80)
	return Vector2(POINT,THRUST)

# Both renderers use the same contact marker. Holding the pose on a
# real impact borrows time from recovery, never from the weapon clock.
func phase()->float:
	if stab<=0.: return 1.
	var elapsed=cycle-stab
	if elapsed<wind:
		var t=elapsed/wind
		return .5*Mounted.travel(last_id,t,false,wind>.3)
	var recovery=clampf((elapsed-wind-hit_pause)/(cycle-wind-hit_pause),0.,1.)
	return .5+.5*Mounted.travel(last_id,recovery,true,wind>.3)

func _swing(g):
	var mode=Kit.ALT[last_id]
	var sound={"butt":"heavy","saber":"jump_arc","fang":"swing"}.get(mode,"lunge")
	var rate=clampf(.266/wind,.94,1.78) if sound=="lunge" else .94
	g.sfx.play(sound,.685,.106,rate)
	_swish=0.

func release_support(g):
	braced=false
	g.sfx.play("clink",.51,.06,1.16)

func support(g,dt):
	if braced and (g.weapon!=0 or action(g,g.weapon_id())!="brace" or not g.player.has_footing() or g.player.climbing):
		release_support(g)
	settle=move_toward(settle,1. if braced else 0.,dt*5.8)
	return braced

func pointer(g,down):
	if not down: held_melee=""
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
	if g.player.respawn>0. or g.cure_time>0. or (g.reload_time>0. and not reload_melee(id)): return true
	if knife_finish(id):
		if held_melee==id: return true
		held_melee=id
	# Only a late press can queue another swing. An early double-click
	# must not force a second attack after a long recovery.
	if stab>.12: return true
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
		if g.mag[g.weapon]<=0 and not g.free_fire():
			g.reload_gun()
			return true
		if not trigger:
			trigger=true
			released=false
			tension=0.
			g.sfx.play("clink",.37,.12,1.32)
	else:
		# A slow last shot can still be cooling down when R is pressed.
		# Keep that one defensive click until the gun recovers, without
		# shortening the shared cooldown or stacking extra strikes.
		pending=clampf(g.shoot_time+.02,.20,.45) if g.reload_time>0. else .20
	return true

func tick(g,dt):
	report=maxf(0.,report-dt)
	if stab>0.:
		stab=g.after_tick(stab,dt)
		var elapsed=cycle-stab
		if _swish>0. and elapsed+1e-6>=_swish: _swing(g)
		if not connected and elapsed+1e-6>=wind:
			connected=true
			_contact(g)
		if stab>0. or (pending<=0. and held_melee==""): return true
	if g.weapon>=2: return false
	var id=g.weapon_id()
	if held_melee!="" and held_melee!=id: held_melee=""
	if g.reload_time>0. and not reload_melee(id): return false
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
	# The exact same wind-up, contact and cooldown apply to a tap and a
	# hold. Recheck the crosshair and the nearest target for every thrust.
	if pending<=0. and held_melee=="": return false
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
			if not g.console.ammo: counts[id]=amount(id)-1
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
			var clock=timing(id)
			wind=clock.x
			cycle=clock.y
			stab=cycle
			hit_pause=0.
			connected=false
			g.shoot_time=cycle
			g.recoil=0.
			# The swish crests just before contact, even on a long wind-up.
			_swish=wind-{"butt":.184,"saber":.126}.get(mode,.289)
			if _swish<=0.: _swing(g)
			else: g.sfx.play("clink",.29,.12,1.22 if mode=="butt" else .94)
		_: return false
	g.player.concealed=false
	g.ballistics.timing_error=0.
	g.ballistics.reserve_time[id]=g.shoot_time
	return true

func _contact(g):
	if g.player.infected or g.player.respawn>0. or last_id!=g.weapon_id(): return
	var from=g._eye()
	var aim=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(UP,g.yaw)
	var mode=Kit.ALT[last_id]
	var nearest=reach(last_id)
	var victim=null
	var contact=Vector3.ZERO
	var width=BAYONET_WIDTH if mode=="bayonet" else .67 if mode=="butt" else .57
	for f in g.fighters:
		if not f.infected or f.respawn>0.: continue
		# Test at the aimed height on the torso instead of a fixed spot
		# behind the target's cover. Still require a clear path to the body.
		var size=1.13 if f.alpha else 1.
		var height=from.y+aim.y*(f.upper(1.28)-from).dot(aim)-f.upper(0.).y
		var point=f.upper(clampf(height,.95*size,1.60*size))
		var delta=point-from
		if delta.length()>=nearest or delta.dot(aim)<=0.: continue
		var tolerance=width
		if mode in ["butt","bayonet"] and g.Impact.head_band(from,aim,f,mode=="bayonet"):
			tolerance=.81 if mode=="butt" else BAYONET_HEAD_WIDTH
		if delta.cross(aim).length()>tolerance: continue
		if not g.clear(from,point): continue
		nearest=delta.length()
		victim=f
		contact=point
	if not victim: return
	if victim.protection>0.:
		g.sparks(contact,Color("7edaff"))
		return
	var data=g.Impact.blade(last_id,from,aim,victim,true,true) if last_id in Kit.ENTRIES else (Vector2(roundf(975.*Kit.MELEE_HEAD_POWER),1.) if g.Impact.head_band(from,aim,victim) else Vector2(591.,0.))
	g.strike(g.player,victim,data.x*g.attack_multiplier(),data.y>0.,"mounted",Vector3.ZERO,last_id)
	hit_pause=.062 if victim.hp<=0. else .037
	if mode=="saber": g.sparks(victim.upper(1.35),Color("fff4a2"))
	if Kit.is_gold(last_id): g.Gilding.accent(g,victim.upper(1.34)-aim*.28,victim.respawn>0.)
	g.sparks(contact,Color("ff9043"))
	if knife_finish(last_id):
		var lethal=victim.hp<=0.
		var custom=g.sfx.personal.cue_for(last_id,"finish" if lethal else "bite")
		var sound="bash" if mode=="butt" else "pierce"
		if lethal: sound+="_finish"
		g.sfx.play(custom if custom!="" else sound,.98 if lethal else .8)
	else:
		g.sfx.play("guard",.41,.03,.82)
