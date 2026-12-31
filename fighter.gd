extends CharacterBody3D
const Model = preload("res://characters.gd")
const FieldFX=preload("res://field_fx.gd")
var silhouette:MeshInstance3D
const Infantry = preload("res://infantry.gd")
const UP = Vector3.UP
const MASK_XZ = Vector3(1,0,1)
const GRAVITY := 22.
const AIR_BRAKE := 13.
const RIFLE_PACE := 4.92
const BODY_HEIGHT := 1.78
const TUCK_HEIGHT := .34
const CLAW_LENGTH := .46
const CLAW_HIT := 1./6. # Chest-height downswing, frame 10 at 60 Hz.
const CLAW_RANGE := 1.83
const CLAW_HALF_WIDTH := .72
var landing_impact := 0.
var launched := false
var takeoff_y := 0.
var tuck_ratio := 0.
var _can_tuck := false
var _jump_down := false
var _heading:=Vector3.ZERO
var _ladder_lock := false
var _ladder_delay := 0.
var _lane_pace := 4.2
var _collider: CollisionShape3D
var model
var game
var id := 0
var title := ""
var infected := false
var alpha := false
var hero := false
var hp := 100.0
var max_hp := 100.0
var ascended := false
var shield := 0.0:
	set(value):
		shield=maxf(0.,value) if infected and alpha else 0.
var safe_time := 0.0
const SHELL_DELAY := 12.
const SHELL_BREAK := 2.5
var anchored := false
var fracture := 0.
var jump_buffer := 0.0
var grace := 0.0
var climbing := false
var approach := {}
var escape=preload("res://escape.gd").new()
var pounce=preload("res://pounce.gd").new()
var pursuit=preload("res://pursuit.gd").new()
var tactics=preload("res://hero_tactics.gd").new()
# The unused antidote and the committed injection are separate timers.
# A dead injecting fighter is still due to return, regardless of kill type.
var antidote:=0.
var secured_infection:=false
var followup_time:=0.
var injection:=0.
var decide_at:=0.
var conversions:=0
var eliminated:=false
var respawn := 0.0:
	set(value):
		respawn=value
		if value>0.: _claw_target=null
var _blade_impact := 0.0
var _fall_height := 0.0
var _resting := false
var _fall_up := Vector3.UP
var _fall_start := Quaternion.IDENTITY
var protection := 0.0
# The antidote grants two seconds of protection. Tie the two undocumented
# durations to that same clock so firing only ends concealment.
const RETURN_COVER := 2.
const RETURN_SPEED := 1.25
var returning := false
var concealed := false
var hurt := 0.0
var chill := 0.0
var stagger := 0.
var claw_recovery := 0.
const CLAW_BRAKE=.58
const STRAIN=preload("res://strain.gd")
var slow := 0.
const DRAG_END := .16
const HIT_SLOW := .50
const MAX_SLOW := .80
const CONTACT_SLOW := .70
var stunned:=0.
var howled:=0.
var snared:=0.
var phase:=0.
var veiled:=0.
var support:=0
var attack := 0.0
var _form := 0
var ranged_delay:=0.
const CELL_LIMIT=20
var ray_cells:=CELL_LIMIT
var cell_progress:=0.
var _claw_target
var _claw_form := 0
var _claw_face := Vector3.ZERO
var push := Vector3.ZERO
var guard := Vector3.ZERO
var destination := Vector3.ZERO
var path := PackedVector3Array()
var path_index := 0
var think := 0.0
var foe
var aim := false
var _contact := -1
var _seen_at := Vector3.ZERO
var _seen_time := 0.
var gun="A012"
var squad=preload("res://squad.gd").new()
var salvo=0
var reload_time=0.
var ammo := 24
var special := 0.0
var run_time := 0.0
# The practice course has its own short, fixed guard window.
const RUSH_GUARD := 1.4
var ward_length := 3.
const WARD_RATIO := .50
const RUSH_FACTOR := WARD_RATIO
const MOTHER := 7000.
const CARRIER := 11000.
const MATRIARCH := 40000.
const HERO_LIFE := 7000.
const RUNNER := 3000.
var guard_time := 0.
var cooldown := 0.0
var step_time := 0.0
var last_landing:=0.
var left_foot=false
var stats := [0,0,0] # kills, infections, damage dealt
var time_alive := 0.0
var stuck := 0.0
var last_pos := Vector3.ZERO

func init(match_game, number:int, label:String, start:Vector3, post:Vector3):
	game=match_game
	id=number
	title=label
	gun=game.BotArms.issue(id,game.series.number,game.series.arsenal)
	guard=post
	position=start
	collision_layer=2
	collision_mask=1
	floor_snap_length=.45
	floor_max_angle=deg_to_rad(48)
	floor_constant_speed=true
	var shape=CollisionShape3D.new()
	# Flat soles keep a narrow foothold from turning into a ramp at box edges.
	shape.shape=CylinderShape3D.new() if id==0 else CapsuleShape3D.new()
	shape.shape.radius=.325 if id==0 else .345
	shape.shape.height=BODY_HEIGHT
	shape.position=UP*(BODY_HEIGHT*.5)
	_collider=shape
	add_child(shape)
	if id!=0: silhouette=FieldFX.shadow(self)
	change(false)

func evolve():
	if ascended or respawn>0 or injection>0.: return
	change(infected,not infected or alpha,true)
	game.skill_stage.evolve(game,self)

func role():
	if eliminated: return "本回合出局"
	if hero: return "人类英雄"
	if not infected: return "人类守卫"
	if alpha: return "终极母体" if ascended else "变异母体"
	return "强化变异体" if ascended else "变异体"

func merit():
	return support+stats[0]*10+stats[1]*15+floori(stats[2]/200.)+(game.knife_kills if id==0 else tactics.slays)*30

func reset_motion(keep_jump:bool=false,keep_feet:bool=false):
	landing_impact=0.
	launched=false
	takeoff_y=0.
	last_landing=0.
	step_time=0.
	if not keep_jump: _can_tuck=false
	_jump_down=false
	_heading=Vector3.ZERO
	_ladder_lock=false
	_ladder_delay=0.
	_lane_pace=4.2
	jump_buffer=0.
	grace=0.
	climbing=false
	push=Vector3.ZERO
	if not keep_jump and not keep_feet and tuck_ratio>0.: _set_tuck(1.,false,has_footing())

func change(mut:bool,leader:bool=false,final_form:bool=false):
	# Changing form or respawning ends the effect but never buys a
	# second use. A new mother starts with no inherited human cooldown.
	var keep_cooldown=mut and infected and (leader==alpha) and not game.duel
	var ability_cooldown=special if keep_cooldown and (leader or id!=0 or game.strain.active<=STRAIN.WIND) else 0.
	if eliminated and model:
		model.quaternion=Quaternion.IDENTITY
		if id==0 and not game.console.flying:
			eliminated=false
			local_body(false)
	eliminated=false
	_resting=false
	_fall_up=UP
	antidote=0.
	injection=0.
	decide_at=0.
	collision_layer=2
	secured_infection=false
	followup_time=0.
	_form+=1
	_claw_target=null
	squad.reset()
	tactics.reset()
	# Evolving in midair preserves the jump the guard already committed to.
	# Infection, respawn and other changes cancel every pending manoeuvre.
	var keep_jump=not mut and not infected and leader and final_form and escape.state==escape.AIRBORNE
	if not keep_jump: escape.reset()
	pounce.clear()
	# Do not snap tucked feet down on the conversion frame. Normal
	# collision-aware movement releases the crouch on following ticks.
	reset_motion(keep_jump,mut and not infected and not game.duel)
	ranged_delay=0.
	ray_cells=CELL_LIMIT
	cell_progress=0.
	ascended=final_form
	shield=0.
	safe_time=0.
	anchored=false
	fracture=0.
	approach={}
	pursuit.clear()
	stuck=0.
	reload_time=0.
	if not mut and not leader:
		ammo=game.Kit.GUNS[gun].stock
		salvo=0
	infected=mut
	alpha=mut and leader
	hero=not mut and leader
	if hero: tactics.mode=tactics.SWORD
	if game.duel:
		max_hp=(1080. if alpha else 690.) if mut else (260. if hero else 100.)
		if id==0 and mut: max_hp*=1.25
		if ascended and mut: max_hp*=1.32
	elif alpha:
		max_hp=MATRIARCH if ascended else CARRIER if game.ultimate else MOTHER
	elif mut: max_hp=RUNNER
	else: max_hp=HERO_LIFE if hero else 100.
	hp=max_hp
	respawn=0
	_blade_impact=0.
	_fall_height=0.
	cooldown=0.48
	# Mutants can be hit on the same tick they appear. Human redeployment
	# and the local one-hit serum keep their own independent rules.
	protection=0. if mut else 1.2
	returning=false
	concealed=false
	hurt=0
	chill=0.
	stagger=0.
	claw_recovery=0.
	slow=0.
	stunned=0.
	howled=0.
	snared=0.
	phase=0.
	veiled=0.
	attack=0
	run_time=0
	guard_time=0.
	special=ability_cooldown
	think=0
	foe=null
	time_alive=0
	_contact=-1
	aim=false
	path.clear()
	visible=true
	if id==0: game.on_change()
	if id!=0 or model: _setup_body()

# During free flight show a regular third-person body on the same actor.
# It has no extra collider or AI. The first-person view never draws it.
func local_body(enabled:bool):
	if id!=0: return
	if eliminated and model: return
	if enabled:
		if not silhouette: silhouette=FieldFX.shadow(self)
		if not model: _setup_body()
		model.rotation.y=game.yaw
	elif model:
		model.hide()
		model.queue_free()
		model=null
		silhouette.hide()
		silhouette.queue_free()
		silhouette=null
		visible=true

func _setup_body():
	var mut=infected
	if not model or (model is Model)!=mut:
		if model:
			model.hide()
			model.queue_free()
		model=Model.new() if mut else Infantry.new()
		add_child(model)
	model.position=Vector3.ZERO
	if mut: model.setup("alpha" if alpha else "mutant",id)
	else: model.setup(id,game.series.number,gun if id!=0 else game.primary,hero)

func earn_antidote():
	if not game.ultimate or game.finale or game.duel or game.practice: return
	if not infected or alpha or respawn>0. or injection>0.: return
	if id!=0 and antidote<=0.:
		secured_infection=false
		# Allow the contact animation to finish. Shorten the reaction when
		# wounded or when the round is about to enter its final phase.
		var delay=.26+float((id*7+stats[1])%9)*.058
		if hp<max_hp*.32: delay=.18
		decide_at=minf(delay,maxf(0.,game.remain-game.FINAL_WINDOW-.05))
	antidote=game.SERUM_TIME

func confirm_infection():
	# Only a genuine conversion can pay for an automatic return. Repeated
	# scratches refresh the dose but must not restart this decision forever.
	if id==0 or alpha or antidote<=0. or secured_infection: return
	secured_infection=true
	followup_time=0. if hp<=max_hp*.32 else 2.25

func begin_injection()->bool:
	if not game.ultimate or game.finale or not infected or alpha or respawn>0.: return false
	if injection>0. or antidote<=0.: return false
	injection=game.INJECTION_TIME
	secured_infection=false
	antidote=0.
	decide_at=0.
	run_time=0.
	attack=0.
	_claw_target=null
	foe=null
	think=0.
	pursuit.clear()
	return true

func advance_injection(dt:float)->bool:
	if injection<=0.: return false
	injection=game.after_tick(injection,dt)
	if injection>0.: return false
	redeploy()
	conversions+=1
	return true

func _bot_remedy(dt:float)->bool:
	if injection>0.:
		if advance_injection(dt): return true
		if respawn>0.: respawn=maxf(injection,game.after_tick(respawn,dt))
		else: simulate(dt,Vector3.ZERO,0.,false)
		return true
	if antidote<=0.: return false
	if game.finale or alpha or respawn>0.:
		antidote=0.
		return false
	antidote=game.after_tick(antidote,dt)
	# A scratch earns a dose for everyone. An AI waits until converting a
	# defender with this life before it volunteers to switch sides. A human
	# player can still use E immediately, however many times they earn it.
	if not secured_infection: return false
	followup_time=game.after_tick(followup_time,dt)
	decide_at=game.after_tick(decide_at,dt)
	# A confirmed swipe can go straight into the injection if waiting for
	# its recovery would lose the dose as the final wave starts.
	var urgent=game.remain<=game.FINAL_WINDOW+attack+2.*dt
	if decide_at>0. or (attack>0. and not urgent) or stunned>0.: return false
	# Don't stop to inject in the middle of a second viable attack.
	if not urgent and hp>max_hp*.38 and followup_time>0. and is_instance_valid(foe) and not foe.infected and foe.respawn<=0. and aim and position.distance_squared_to(foe.position)<36.:
		decide_at=.21
		return false
	if begin_injection():
		simulate(dt,Vector3.ZERO,0.,false)
		return true
	return false

func redeploy():
	position=game.spawn_for(self,true)
	velocity=Vector3.ZERO
	change(false)
	protection=RETURN_COVER
	returning=true
	concealed=true

func rush():
	if not infected or respawn>0. or special>0. or stunned>0.: return
	if game.duel:
		run_time=0. if alpha else 3.2 if id==0 else 1.4
		special=12. if id==0 else 11.
		if alpha: guard_time=RUSH_GUARD
		game.skill_stage.rush(game,self)
		return
	if alpha:
		ward_length=game.rules.duration
		guard_time=ward_length
		run_time=0.
		special=game.rules.cooldown
	else:
		run_time=STRAIN.ACCELERATION_TIME
		special=STRAIN.COOLDOWN[STRAIN.WIND]
	game.skill_stage.rush(game,self)

func claw_damage(heavy:bool):
	if alpha:
		if ascended: return 4500. if heavy else 3000.
		return 3000. if heavy else 1500.
	return (1500. if heavy else 1000.)*(1.18 if ascended else 1.)

func interrupt(seconds:float):
	if respawn>0. or protection>0.: return
	squad.cancel_thrust()
	stunned=maxf(stunned,seconds)
	_claw_target=null
	tactics.interrupt()
	if escape.state: escape.close(self)
	pounce.clear(1.2)
	attack=0.
	cooldown=maxf(cooldown,seconds+.15)
	aim=false
	think=0.
	if self in game.missiles.casting:
		game.missiles.casting[self].node.queue_free()
		game.missiles.casting.erase(self)

func tagged(damage:float,head:bool,bullet:bool=true):
	# Refresh the slowdown, never compound it pellet by pellet. A heavy
	# impact holds the peak a little longer, then eases off over 160 ms.
	if not infected or protection>0. or respawn>0.: return
	var impact=clampf((damage-48.)/320.,0.,1.)
	var limit=MAX_SLOW if bullet else CONTACT_SLOW
	var strength=HIT_SLOW+impact*(.30 if bullet else .16)+(.08 if head else 0.)
	slow=maxf(slow*smoothstep(0.,DRAG_END,stagger),minf(limit,strength))
	stagger=maxf(stagger,(.52 if bullet else .35)+.09*impact+(.04 if head else 0.))

func mobility(air:bool=false):
	var debuff=slow*smoothstep(0.,DRAG_END,stagger)
	if anchored: debuff*=.55
	if chill>0.: debuff=maxf(debuff,.35)
	return 1.-minf(MAX_SLOW,debuff)*(.46 if air else 1.)

func struck():
	safe_time=0.
	# Absorption (blue shield) and resistance to slowdown (amber shell)
	# are separate. More damage cannot extend the fracture window.
	if anchored and fracture<=0.: fracture=SHELL_BREAK

func _recover(dt:float):
	safe_time+=dt
	if safe_time>3.: hp=minf(hp+dt*(10. if game.duel else max_hp*.022),max_hp)
	if not (game.ultimate and alpha): return
	if not game.finale: return
	if fracture>0.:
		fracture=maxf(0.,fracture-dt)
		if fracture<.00001:
			anchored=false
			fracture=0.
			game.sparks(position+UP*1.26,Color("ffb651"))
			if id==0: game.sfx.play("shield",.52)
	elif not anchored and safe_time>=SHELL_DELAY-.00001:
		anchored=true
		if id==0: game.tell("金甲护身   减速效果减弱",1.38)

func tick(dt:float):
	cooldown=maxf(cooldown-dt,0)
	protection=game.after_tick(protection,dt)
	if returning and protection<=0.:
		returning=false
		concealed=false
	attack=maxf(attack-dt,0)
	hurt=maxf(hurt-dt*4,0)
	chill=maxf(0.,chill-dt)
	stagger=maxf(0.,stagger-dt)
	claw_recovery=maxf(0.,claw_recovery-dt)
	if stagger<=0.: slow=0.
	if howled>0.: howled=game.after_tick(howled,dt)
	if snared>0.: snared=game.after_tick(snared,dt)
	if phase>0.: phase=game.after_tick(phase,dt)
	special=game.after_tick(special,dt)
	run_time=game.after_tick(run_time,dt)
	if guard_time>0.:
		guard_time=game.after_tick(guard_time,dt)
		if guard_time<=0.: shield=0.
	if id!=0 and _bot_remedy(dt): return
	if eliminated:
		# Keep the fallen body out of targeting and respawn for the whole round.
		respawn=maxf(1.,respawn-dt)
		return
	if respawn>0:
		respawn=game.after_tick(respawn,dt)
		if is_zero_approx(respawn):
			position=game.spawn_for(self)
			velocity=Vector3.ZERO
			change(true,alpha,ascended)
			if id==0:
				if not game.duel: game.face_exit()
				game.tell("已复活   立即寻找掩体",1.2)
			else: game.outbreak.reform(game,self)
		return
	time_alive+=dt
	if ascended and alpha and ray_cells<CELL_LIMIT:
		cell_progress+=dt
		var gain=floori(cell_progress+.000001)
		if gain>0:
			ray_cells=mini(CELL_LIMIT,ray_cells+gain)
			cell_progress=0. if ray_cells==CELL_LIMIT else maxf(0.,cell_progress-gain)
	if reload_time>0.:
		reload_time=maxf(0.,reload_time-dt)
		if reload_time<=0.: ammo=game.Kit.GUNS[gun].stock
	if not infected and id==0: game.survival+=dt
	if id!=0 and not game.ultimate and not game.duel and not infected and not hero and game.attack_percent>=game.Valor.CEILING:
		evolve()
	if game.finale and infected and not ascended and (not alpha or (id!=0 and pounce.state==pounce.SET and time_alive>=.2)):
		# A mother already committed to a roof should transform before
		# the run-up. Waiting for its ordinary staggered turn makes it
		# a stationary rifle target long before it can attempt the jump.
		evolve()
	elif game.finale and id!=0 and not ascended and game.remain<game.FINAL_WINDOW-float(id%5)*.62:
		evolve()
	if infected: _recover(dt)
	if id==0:
		stunned=game.after_tick(stunned,dt)
	else:
		if stunned>0.:
			stunned=game.after_tick(stunned,dt)
			simulate(dt,Vector3.ZERO,0.,false)
			return
		_bot(dt)
		if ascended and alpha and game.ultimate and game.finale and not pounce.state:
			ranged_delay=maxf(0.,ranged_delay-dt)
			game.missiles.prepare(game,self)

func has_footing() -> bool:
	# A swept side contact can also report an upward normal while the
	# player's flat sole is still rising past the lip of a crate.
	return is_on_floor() and velocity.y<=.05

# Raising the soles during a jump must not raise the head and chest
# a second time. Ground crouching lowers the same landmarks behind cover.
func upper(height:float=1.2)->Vector3:
	return position+UP*(height-tuck_ratio*TUCK_HEIGHT)

func jump_speed() -> float:
	var rise=(11.59 if ascended else 10.45) if infected else 8.26
	return rise+(.36 if alpha else 0.)

# The same sprint and ability factors apply to an aimed leap on either side.
static func stride(pace:float,sprint:float,ads:float,mutated:bool,surge:bool) -> float:
	var speed=pace*(1.+sprint*.38)*(1.-ads*.4)
	if mutated: speed*=1.115
	if surge: speed*=1.55
	return speed

# Two pursuers heading for opposite ladders can meet exactly head-on.
# Split before their separation forces cancel their forward movement.
# Keep the current side if already offset. Brake against a wall or ledge
# and let the opposite lane pass. Never redirect a jump or a claw.
func _yield_side(other,offset:Vector3)->Vector3:
	if not other.infected or other.id==0 or _heading.dot(other._heading)>-.35: return Vector3.ZERO
	var ahead=-offset.dot(_heading)
	if ahead<=.024 or ahead>1.57: return Vector3.ZERO
	var side=_heading.cross(UP)
	var lateral=offset.dot(side)
	if absf(lateral)>.788: return Vector3.ZERO
	if lateral<-.09: side=-side
	var probe=position+side*.884+_heading*.38
	if not game.clear(position+UP*.87,probe+UP*.87): return Vector3.ZERO
	if game.clear(probe+UP*.26,probe-UP*.516): return Vector3.ZERO
	return side

func simulate(dt:float,direction:Vector3,speed:float,jump:bool,tuck:bool=false,aimed_jump:bool=false):
	launched=false
	landing_impact=move_toward(landing_impact,0.,dt*5.4)
	var grounded=has_footing()
	var jump_pressed=jump and not _jump_down
	_jump_down=jump
	if not jump: _ladder_lock=false
	_ladder_delay=maxf(0.,_ladder_delay-dt)
	# Buffer a tap, not the sustained repeat. Releasing a held key at the
	# last landing should never commit the player to one extra jump.
	jump_buffer=.12 if jump_pressed and not _ladder_lock else maxf(0.,jump_buffer-dt)
	if grounded: grace=.085
	if _climb(direction,jump_pressed):
		_heading=Vector3.ZERO
		# A held auto-jump must not eject us during a climb or on the top rung.
		_ladder_lock=jump
		jump_buffer=0.
		_can_tuck=false
		if tuck_ratio>0.: _set_tuck(dt,false,true)
		grace=0.
		return
	var launch=grace>0. and (jump_buffer>0. or (jump and not _ladder_lock))
	# A crouch on the ground plants the feet. Tucking in the air retracts
	# them instead. The movement penalty must never slow a box-jump chain.
	if grounded and (id==0 or tuck or tuck_ratio>0.):
		_set_tuck(1. if launch else dt,tuck and not launch,true)
		if not launch: speed*=1.-tuck_ratio*.54
	if infected:
		var drag=mobility(not grounded or launch)
		# A recovering claw and a bullet use the stronger slowdown only.
		# Both leave at least 20% mobility and neither pushes the body.
		if claw_recovery>0. and grounded and not launch:
			drag=minf(drag,1.-.69*smoothstep(0.,.20,claw_recovery))
		speed*=drag
	elif howled>0.: speed*=.53
	if returning: speed*=RETURN_SPEED
	var walk=direction*speed
	_heading=direction.normalized() if id and infected and speed>1. and grounded and not aimed_jump and not launch and _claw_target==null and pursuit.timer<=0. else Vector3.ZERO
	var pass_by=Vector3.ZERO
	for other in game.fighters:
		if other==self or other.respawn>0 or phase>0. or other.phase>0. or absf(other.position.y-position.y)>1.35: continue
		if (concealed or other.concealed) and infected!=other.infected: continue
		var offset:Vector3=(position-other.position)*MASK_XZ
		# The escort must make room for a stationary marksman, never nudge
		# the player's aim or shove them over a parapet as it runs past.
		if not infected and not other.infected:
			if id==0 and other.squad.formation and direction.is_zero_approx(): continue
			if other.id==0 and squad.formation and grounded and not jump and offset.length_squared()<3.54:
				var front=-offset.dot(direction)
				var tangent=direction.cross(UP)
				if front>0. and front<1.88 and absf(offset.dot(tangent))<.92:
					if offset.dot(tangent)<0.: tangent=-tangent
					if not squad._room(self,tangent,1.02): tangent=-tangent
					if squad._room(self,tangent,1.02): walk+=speed*(tangent*.87-direction*.39)
		if offset.length_squared()<.81:
			walk+=offset.normalized()*(.9-offset.length())*(12. if id>0 else 3.)
		if pass_by.is_zero_approx() and not _heading.is_zero_approx() and offset.length_squared()<3.16:
			pass_by=_yield_side(other,offset)
	if not pass_by.is_zero_approx():
		walk+=(pass_by*.67-_heading*.26)*speed
	var steering=direction.length_squared()>.1
	if id==0 or aimed_jump:
		# Accelerate the horizontal vector as a whole so diagonal strafes
		# turn at the same rate as head-on jumps. Release brakes on landing.
		var accel=(54. if steering else 89.) if grounded else (38. if steering else AIR_BRAKE)
		var planar=(velocity*MASK_XZ).move_toward(walk,dt*accel)
		velocity.x=planar.x
		velocity.z=planar.z
	else:
		var accel=51. if grounded else (18. if steering else 4.)
		velocity.x=move_toward(velocity.x,walk.x,dt*accel)
		velocity.z=move_toward(velocity.z,walk.z,dt*accel)
	if launch:
		launched=true
		takeoff_y=position.y
		grace=0.
		jump_buffer=0.
		_can_tuck=(id==0 or aimed_jump) and not infected
		# Integrate the first step at mid-tick velocity for a consistent apex.
		var lift=jump_speed()
		velocity.y=lift-.5*GRAVITY*dt
		if id==0: game.sfx.play("jump",.35)
	elif not grounded:
		grace=maxf(0.,grace-dt)
		velocity.y-=dt*GRAVITY
	else:
		velocity.y=-.5
	if (id==0 or _can_tuck or tuck_ratio>0.) and (not grounded or launch):
		_set_tuck(dt,tuck and _can_tuck,false)
	# External motion is separate from steering. Combat hits only slow the stride.
	velocity+=push
	var descent=-velocity.y
	move_and_slide()
	velocity-=push
	push=push.move_toward(Vector3.ZERO,dt*25.)
	if has_footing():
		_can_tuck=false
		if not grounded and descent>1.:
			landing_impact=clampf((descent-.7)/8.,0.,1.)
	if position.y< -4: position=game.spawn_for(self)

# Only the feet move when tucking in flight. On contact, keep the soles
# planted and stand up. Test the expansion path against ledges and ceilings.
func _set_tuck(dt:float,hold:bool,planted:bool):
	var target=move_toward(tuck_ratio,1. if hold else 0.,dt*10.)
	var shift=(target-tuck_ratio)*TUCK_HEIGHT
	if target==tuck_ratio: return
	if shift<0:
		var dir=UP if planted else -UP
		var limit=KinematicCollision3D.new()
		if test_move(global_transform,dir*(-shift),limit):
			shift=-clampf(limit.get_travel().dot(dir)-.016,0.,-shift)
			target=tuck_ratio+shift/TUCK_HEIGHT
	if not planted: position.y+=shift
	tuck_ratio=clampf(target,0.,1.)
	var height=BODY_HEIGHT-tuck_ratio*TUCK_HEIGHT
	_collider.shape.height=height
	_collider.position.y=height*.5

func _climb(direction:Vector3,jump_pressed:bool) -> bool:
	var on_ladder=climbing
	climbing=false
	if push.length_squared()>1. or _ladder_delay>0.: return false
	for ladder in game.map.ladders:
		var n:Vector3=ladder.normal
		var off:Vector3=position-ladder.foot
		var depth=off.dot(n)
		if depth<-.04 or depth>.57 or absf(off.dot(n.cross(UP)))>.56: continue
		if position.y>ladder.top+.04 or direction.dot(n)>-.48: continue
		if on_ladder and jump_pressed:
			_ladder_delay=.28
			velocity=UP*6.+n*4.
			jump_buffer=0.
		else:
			climbing=true
			velocity=UP*4.15-n*1.15
			if position.y>=ladder.top-.08:
				velocity=UP*3.2-n*4.85
		move_and_slide()
		return true
	return false

func hidden_from(other)->bool:
	if concealed and infected!=other.infected: return true
	return veiled>0. and position.distance_squared_to(other.position)>game.strain.REVEAL*game.strain.REVEAL

func _plan():
	var best=INF
	var screen_dist=INF
	var search=guard
	var following=foe if infected else null
	foe=null
	aim=false
	for other in game.fighters:
		if other.infected==infected or other.respawn>0 or other.hidden_from(self): continue
		var dist=position.distance_to(other.position)
		if not infected and not hero and dist>31: continue
		var eyes=upper(1.42)
		var chest=other.upper()
		var screen=game.ordnance.screen_between(eyes,chest)
		if screen and not alpha:
			# A regular mutant can search a recent contact or push into the
			# cloud. It doesn't receive the hidden target's next position.
			if infected:
				var recent=_contact==other.id and time_alive-_seen_time<1.75
				var point=_seen_at if recent else screen.pos
				var cost=0. if recent else point.distance_squared_to(position)
				if cost<screen_dist:
					search=point
					screen_dist=cost
			continue
		var clear=not screen and game.clear(eyes,chest)
		if not clear and not infected: continue
		var rank=dist+(0. if clear else 9.)
		if not infected and not hero and not game.duel: rank=squad.motive(other,dist,self)
		# Only a coordinated pack deliberately favours the local defender.
		if other==game.player and infected and game.rules.teamwork==2: rank*=.88
		if infected and not game.duel and clear and dist>CLAW_RANGE:
			if other.protection>.26: rank+=3.8
			elif dist<15.:
				rank=squad.quarry(self,other,dist)
				if other==game.player and game.rules.teamwork==2: rank*=.88
		# At a fork two visible guards can keep trading places in the
		# nearest-target ranking. Prefer the current chase unless a target
		# is clearly closer. Smoke and a new victim in reach take priority.
		if other==following and rank>3.8:
			rank-=minf(4.7,(rank-3.8)*.42)
		if rank<best:
			best=rank
			foe=other
			aim=clear
	if infected and foe!=null:
		destination=foe.position
		if aim:
			_contact=foe.id
			_seen_at=destination
			_seen_time=time_alive
	else:
		destination=search
	# Direct targeting is valid immediately. A path through a retired
	# arena is not. Retry on the next tick instead of reserving a path
	# for a full steering interval.
	if not game.map.navigation_ready(position):
		think=0.
		path.clear()
		path_index=0
		approach={}
		pursuit.clear()
		return
	think=randf_range(.18,.32) if game.duel else (randf_range(.112,.162) if aim else randf_range(.17,.265))
	if infected:
		if not game.duel: think*=game.series.PLAN_SCALE[game.series.mutant_ai]
		squad.hunt(self)
	else:
		squad.rally(self)
		squad.cover(self)
	# Some attackers take a direct ladder shortcut while the rest flank via ramps.
	if not climbing:
		approach={}
		if infected and not game.high_routes and id%3!=0 and position.y<.65 and destination.y>2.85:
			var best_cost=27.
			for ladder in game.map.ladders:
				var goal=ladder.foot+ladder.normal*.76
				var delta:Vector3=position-goal
				var top_distance=destination.distance_to(ladder.foot+UP*ladder.top)
				var cost=delta.length()+top_distance
				if cost>=best_cost or top_distance>9. or delta.dot(ladder.normal)<-.68: continue
				if game.clear(position+UP,goal+UP):
					best_cost=cost
					approach=ladder
	if not approach.is_empty():
		destination=approach.foot+approach.normal*.76
	if game.high_routes:
		pursuit.plan(self)
	else:
		path=NavigationServer3D.map_get_path(get_world_3d().navigation_map,position,destination,true)
		if infected: pursuit.extend_edge(self,destination)
		path_index=1 if path.size()>1 else 0
	if position.distance_to(last_pos)<.12 and position.distance_to(destination)>1.8:
		stuck+=think
	else:
		stuck=0
	last_pos=position

func _safe_rush(face:Vector3,delta:Vector3) -> bool:
	if delta.y< -1.3: return true
	if delta.y>1.: return false
	# Seeing the target past a pillar does not mean the shoulders fit.
	# Keep following the bend until the full body can leave the route.
	if game.high_routes and delta.length_squared()>1.1:
		var shoulder=face.cross(UP)*.352
		var left=position+UP*.93+shoulder
		var right=position+UP*.93-shoulder
		if not game.clear(left,left+face*.91) or not game.clear(right,right+face*.91): return false
	# Stay on the routed bridge or stair until direct pursuit has footing.
	var probe=position+face*.87
	if not game.clear(probe+UP*.52,probe-UP*1.08): return true
	# A short step down onto a second crate sits just outside the walk
	# probe. Confirm a real lower landing before leaving the ledge, so a
	# high mutant cannot oscillate between the edge and the rear ladder.
	if infected and delta.y<-.53 and delta.length_squared()<14.:
		var reach=position+face*minf(1.69,(delta*MASK_XZ).length())
		var land=game.ray(reach+UP*.37,reach-UP*1.58)
		return land and land.normal.y>.77 and absf(land.position.y-position.y-delta.y)<.29
	return false

func _resolve_claw():
	# Consume even a miss. Replanning must never transfer a committed swipe
	# to a new victim, or to a new life on the same character node.
	var target=_claw_target
	_claw_target=null
	# Give the defender a real sidestep after either a hit or a miss,
	# including a scratch blocked by serum. Do not alter timed drills.
	if infected and not game.duel and not game.practice:
		claw_recovery=CLAW_BRAKE
		if not alpha: run_time=0.
	if not infected or respawn>0 or hp<=0 or not is_instance_valid(target): return
	if target._form!=_claw_form or target.infected or target.respawn>0 or target.hp<=0: return
	var delta:Vector3=target.position-position
	if delta.length_squared()>=CLAW_RANGE*CLAW_RANGE or delta.dot(_claw_face)<0.: return
	if absf(delta.cross(_claw_face).y)>CLAW_HALF_WIDTH: return
	if not game.clear(position+UP*1.25,target.upper(1.04)): return
	var hit=(65 if ascended else 53) if alpha else (57 if ascended else 43)
	if target.hero and not game.duel: hit=claw_damage(false)
	game.strike(self,target,hit,false,"claws")

func _bot(dt:float):
	if squad.thrust>0.: squad.advance_thrust(self,dt)
	if hero and not escape.state: tactics.tick(self,dt)
	if hero and game.intercept.active:
		# Keep the defender on the landing marker during the airborne trial.
		# Chasing the attacker off the lip invalidates the displayed arc.
		var attacker=game.player
		var gap=attacker.position-position
		rotation.y=atan2(-gap.x,-gap.z)
		if attacker.respawn<=0.: tactics.engage(self,attacker,gap.length())
		simulate(dt,Vector3.ZERO,0.,false)
		return
	if not infected and game.high_routes and game.phased and not game.duel and escape.drive(self,dt): return
	if alpha and game.high_routes and game.finale and pounce.drive(self,dt): return
	var cresting=game.outpost.active and game.rush_drill and alpha
	if game.duel and game.rush_drill and alpha and (time_alive<1.85 or cresting):
		# Keep the drill countdown independent of damage eligibility.
		if time_alive<1.2:
			var toward=game.player.position-position
			rotation.y=atan2(-toward.x,-toward.z)
			simulate(dt,Vector3.ZERO,0.,false)
			return
		# On a ladder or a box chain the shield belongs on the final
		# approach. Triggering it on the street uses it up before contact.
		if special<=0.:
			var target=game.player.position
			var ready=position.distance_to(target)<=8.18
			if cresting:
				# When the last hurdle is a single crate, show the guard
				# before the leap. The claw can connect while still rising.
				var height=target.y-position.y
				var range_m=position.distance_to(target)
				var last_step=has_footing() and height>=1.24 and height<1.48 and range_m<4.04
				ready=(last_step or (absf(height)<1.24 and range_m<5.47)) and game.sightline(position+UP*1.35,target+UP*1.2)
			if ready:
				rush()
				game.sfx.play("dash",.62)
	if _claw_target!=null and attack<=CLAW_LENGTH-CLAW_HIT+.000001:
		var form=_form
		_resolve_claw()
		# A lost sparring exchange starts both actors over. Do not run a
		# jump or replan with contacts cached from the previous station.
		if form!=_form: return
	think-=dt
	# A grenade may burst between the previous decision and this trigger
	# pull. Reacquire immediately. Claws already in motion stay physical.
	if aim and foe!=null and game.ordnance.obscured(upper(1.42),foe.upper()):
		think=0.
	if think<=0 or (foe!=null and (foe.infected==infected or foe.respawn>0 or foe.hidden_from(self))): _plan()
	var dir=Vector3.ZERO
	while path_index<path.size() and path_index!=pursuit.index:
		var offset=(path[path_index]-position)*MASK_XZ
		var r2=offset.length_squared()
		if r2>=.26: break
		# Close on a corner before steering into the next street. Mid-edge
		# navmesh vertices on a straight run still use the wider tolerance.
		if game.high_routes and r2>.054 and path_index+1<path.size():
			var next=(path[path_index+1]-path[path_index])*MASK_XZ
			if offset.normalized().dot(next.normalized())<.86: break
		path_index+=1
	if path_index<path.size():
		dir=((path[path_index]-position)*MASK_XZ).normalized()
	var jump=stuck>.52 and is_on_floor()
	if (game.frontier or game.arena=="fort") and has_footing() and path_index<path.size() and pursuit.timer<=0.:
		# Recast can route across the very first riser from its side. A
		# capsule walking into the vertical cheek must clear the lip before
		# it can walk up the slope. Test the real obstacle, not a timer.
		var step_to=path[path_index]-position
		if step_to.y>.34 and step_to.y<.88 and step_to.length_squared()<2.28:
			if test_move(global_transform,dir*(.47 if game.arena=="fort" else .21)) and game.clear(upper(),upper()+UP*1.72+dir*.76):
				jump=true
	# When a defender disappears over a parapet, use a runner's dash for
	# the long approach to a known ladder. Mothers keep their guard for contact.
	if infected and not alpha and not game.duel and game.series.mutant_ai>=1 and foe and not aim and special<=0.:
		if _contact==foe.id and time_alive-_seen_time<.95 and time_alive>.31 and _seen_at.y-position.y>2.7:
			if has_footing() and pursuit.index>0 and pursuit.timer<=0. and pursuit.kind=="ladder" and position.distance_squared_to(pursuit.entry)>30.25:
				rush()
	var station=squad.station if squad.formation else guard
	var hold_radius=.56 if squad.formation else 1.6
	var face=dir
	if aim and foe!=null:
		var delta:Vector3=foe.position-position
		var dist=delta.length()
		face=(delta*MASK_XZ).normalized()
		if infected:
			if ((dist<8.1 and not squad.crossing) or (game.duel and dist<10.75)) and _safe_rush(face,delta):
				dir=squad.angle_in(face,dist)
			if dist<1.05: dir=Vector3.ZERO
			if delta.y>1. and delta.y<2.45 and (delta*MASK_XZ).length()<2.5:
				dir=face
				jump=true
			if not cresting and special<=0 and time_alive>(1.5 if game.duel or game.series.mutant_ai==0 else .48) and squad.can_rush(self,dist,delta.y):
				rush()
			if cooldown<=0 and dist<CLAW_RANGE and (game.duel or foe.protection<CLAW_HIT) and game.clear(position+UP*1.25,foe.upper(1.04)):
				attack=CLAW_LENGTH
				cooldown=.94 if game.duel else game.series.CLAW_RECOVERY[game.series.mutant_ai]-(.04 if alpha else 0.)
				_claw_target=foe
				_claw_form=foe._form
				_claw_face=face if not face.is_zero_approx() else -basis.z
				if not game.duel and dist>.9:
					# Choose an angle now, then commit. No aim correction during wind-up.
					var ahead=squad.claw_lead(foe,face,CLAW_HIT)*game.series.ANTICIPATION[game.series.mutant_ai]
					_claw_face=(delta*MASK_XZ+ahead).normalized()
				if foe==game.player:
					var cue=game.steps.placement(game,self)
					game.sfx.play("claw",.38,cue.y,cue.z)
		else:
			if not hero and not game.duel and dist<(9.6 if reload_time>0. else 7.72) and absf(delta.y)<1.65 and pursuit.timer<=0.:
				dir=squad.dodge(self,face,dist)
				jump=squad.jump_clear(self,dist)
			elif dist<6.6 and (position.y-foe.position.y)<1.25:
				# Kiting on a loading platform is safe only while there is
				# footing behind the defender. Never back off an open ledge.
				var evade=(-face+face.cross(UP)*sin(game.clock*1.35+id)*.72).normalized()
				dir=evade if position.y<1.2 or _safe_rush(evade,Vector3.ZERO) else Vector3.ZERO
			elif position.distance_to(station)<(1.37 if squad.formation else 2.1):
				dir=squad.spread(self,face) if not hero and not game.duel and dist<19. else Vector3.ZERO
			var rifle=not hero
			if hero: tactics.engage(self,foe,dist)
			if hero and tactics.mode==tactics.SWORD and absf(delta.y)<2.:
				# Keep the blade within reach. A high guard may take one
				# step forward only if the next patch of roof is solid.
				jump=false
				if dist>2.87 and (position.y<1.2 or _safe_rush(face,delta)):
					dir=face*(.74 if dist<4.7 else 1.)
				elif dist>=1.55: dir=Vector3.ZERO
			# A rifle needs to turn and identify the target even when its
			# internal fire timer has elapsed. Never carry aim between lives.
			if rifle and (game.duel or (squad.sighted(self,foe,face,dist) and foe.protection<=0.)) and snared<=0. and cooldown<=0 and game.sightline(upper(1.44),foe.upper(1.31)):
				if not squad.try_finish(self,foe,dist): game.bot_shot(self,foe,dist)
	elif not infected and not squad.regrouping and position.distance_to(station)<hold_radius and absf(position.y-station.y)<.14:
		dir=Vector3.ZERO
		face=(-position*MASK_XZ).normalized()
	if not approach.is_empty():
		var off=(approach.foot-position)*MASK_XZ
		if climbing or off.length()<1.24:
			dir=off.normalized() if not climbing else -approach.normal
			face=dir
			jump=false
		elif off.length()<2.6:
			dir=(off+approach.normal*.48).normalized()
	var bounding=false
	if infected and foe!=null and game.has_drills and not climbing:
		var lane=game.map.jump_lane(position,foe.position)
		if not lane.is_zero_approx():
			dir=lane
			face=lane
			jump=has_footing() and foe.position.y>position.y+.35
			if jump and game.depot: jump=game.map.in_jump_range(position)
			bounding=true
	if _claw_target!=null:
		# Keep closing the gap but don't steer the swipe after a sidestep.
		face=_claw_face
		dir=face*maxf(0.,dir.dot(face))
	if squad.intended:
		face=(squad.strike_dir*MASK_XZ).normalized()
		dir=Vector3.ZERO
		jump=false
	if hero and tactics.hold():
		face=tactics.face
		dir=tactics.footwork(self,foe)
		jump=false
	if face.length_squared()>.01:
		rotation.y=lerp_angle(rotation.y,atan2(-face.x,-face.z),minf(1.,dt*14))
	var speed=(4.55 if not alpha else 4.95) if infected else 3.96
	if game.high_routes and not infected and not game.phased: speed=4.52
	if not infected and squad.formation and not aim and not climbing and pursuit.timer<=0. and position.distance_squared_to(station)>20.25:
		# Close a gap after a redeploy or a retreat at the normal run pace.
		speed=4.92
	if not infected and not hero and squad.urgency>time_alive: speed=5.81 if reload_time>0. else 4.92
	if game.finale and infected: speed+=.42
	if not alpha and run_time>0 and (game.duel or (stagger<=0. and claw_recovery<=0.)):
		speed*=1.35 if game.duel else 1.62
	if bounding:
		if jump and (game.depot or game.frontier): _lane_pace=game.map.landing_pace(position,jump_speed(),GRAVITY)
		speed=minf(speed,_lane_pace)
	if hurt>.35 and not infected: speed*=.88
	if infected and game.frontier and game.map.crawl_step(self,dt,speed): return
	if game.high_routes and pursuit.follow(self,dt,speed): return
	simulate(dt,dir,speed,jump)

func react_to_blade(heavy:bool) -> void:
	if id==0 and eliminated: local_body(true)
	if infected and model:
		_fall_start=model.quaternion
		_blade_impact=1. if heavy else .64
		model.begin_blade_fall()
		# Simulation stops on defeat. Only the mesh continues down to the
		# floor when a jumping mutant is felled in mid-air.
		var ground=game.ray(position+UP*.1,position-UP*20.)
		if ground:
			_fall_height=maxf(0.,position.y-ground.position.y)
			if ground.normal.y>.67: _fall_up=global_basis.inverse()*ground.normal

func draw_actor(t:float):
	if model:
		# Rest poses are static scenery. No further gait, material or ray
		# updates, even if a full team was eliminated on the same platform.
		if _resting: return
		visible=eliminated or ((respawn<=0. or respawn>game.respawn_delay-1.) and not hidden_from(game.player))
		if not visible: return
		var armor=0.
		if anchored and respawn<=0.: armor=.85 if fracture<=0. else .62+.35*cos(fracture*17.)
		model.set_protection(protection if infected else 0.,armor,guard_time if respawn<=0. else 0.)
		var age:float=game.respawn_delay-respawn if respawn>0 else 0.
		if eliminated and game.state=="end": age+=maxf(0.,game.t-game.end_at)
		var death=minf(1.,age*1.65)
		if eliminated:
			var contact=sqrt(2.*_fall_height/GRAVITY)
			var progress=smoothstep(maxf(0.,contact-.04),maxf(.6,contact+.12),age)
			model.quaternion=Quaternion.IDENTITY.slerp(Quaternion(UP,_fall_up.normalized()),progress)*_fall_start
			_resting=age>=maxf(.74,contact+.12)
			if _resting: hurt=0.
		if _fall_height>0.:
			model.position.y=-minf(_fall_height,.5*GRAVITY*age*age)
		var swing=1.-attack/(CLAW_LENGTH if infected else .17) if attack>0 else 0.
		model.gather=0.
		model.vault=-1.
		model.landing=0.
		model.tucked=tuck_ratio*TUCK_HEIGHT
		model.ground_speed=(velocity*MASK_XZ).length() if has_footing() else 0.
		if not infected:
			if escape.state==escape.SPRINT: model.gather=smoothstep(.41,.92,escape.sprint)
			if escape.state==escape.AIRBORNE and not has_footing():
				model.vault=clampf(escape.age/escape.duration,0.,1.)
				# Finish pushing off during the first few airborne frames.
				# Bend the knees just before impact, not one frame after it.
				model.gather=1.-smoothstep(0.,.19,model.vault)
				var descent=GRAVITY*escape.duration-jump_speed()
				model.landing=smoothstep(.8,1.,model.vault)*clampf((descent-.7)/8.,0.,1.)*.82
			if has_footing(): model.landing=landing_impact
		if alpha and respawn<=0. and ascended:
			if pounce.state==pounce.SET: model.gather=smoothstep(.035,pounce.windup-.01,pounce.elapsed)
			if pounce.state==pounce.RUN: model.gather=1.-smoothstep(0.,.16,pounce.elapsed)
			if pounce.state==pounce.FLIGHT: model.vault=pounce.elapsed/pounce.duration
			if has_footing() and attack<=0.: model.landing=landing_impact
		var floor_hit=FieldFX.receiver(self)
		if infected:
			model.gait.track(self,t,floor_hit,model._skeleton.scale.z)
		else:
			model.motion(self)
			# Time to ground under gravity, using the shadow's existing ray.
			model.touchdown=INF
			if floor_hit and velocity.y<0. and not is_on_floor():
				var drop=maxf(0.,position.y-floor_hit.position.y)
				model.touchdown=(sqrt(velocity.y*velocity.y+2.*GRAVITY*drop)+velocity.y)/GRAVITY
		if hero: model.carry(tactics)
		model.animate(t,clampf((velocity*MASK_XZ).length()/4.,0,1),swing,hurt,death,not is_on_floor(),_blade_impact if respawn>0. else 0.)
		FieldFX.floor_spot(self,silhouette,floor_hit)
