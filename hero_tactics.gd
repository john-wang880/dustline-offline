extends RefCounted

# The first available AI hero carries one six-round cylinder. Other survivors
# keep their rifles. At close range any of them can draw the two-handed blade.
# Movement, cover, invulnerability and hit reactions use the live combat rules.
enum { RIFLE, MORTAR, SWORD }
enum { IDLE, CHANGE, SIGHT, RECOIL, CUT }
const UP=Vector3.UP
const FLAT=Vector3(1,0,1)
const RAISE=.29
const AIM_TIME=.48
const CUT_LENGTH=1.04
const CUT_HIT=.465
const CANNON_REST=1.5
const EXIT_RADIUS=5.45
const DRAW_RADIUS=4.56
const STRIKE_RADIUS=3.57
const SWEEP_HALF_WIDTH=1.83
const ARMOR_DELAY=.65
var mode=RIFLE
var action=IDLE
var elapsed=0.
var length=0.
var rounds=6
var carries=false
var face=Vector3.FORWARD
var point=Vector3.ZERO
var contact=false
var last_close=0.
var pitch=0.
var shots=0
var swings=0
var connects=0
var slays=0

func reset():
	mode=RIFLE
	action=IDLE
	elapsed=0.
	length=0.
	rounds=6
	carries=false
	face=Vector3.FORWARD
	point=Vector3.ZERO
	contact=false
	last_close=0.
	pitch=0.

func hold():
	return action==SIGHT or action==CUT or (action==RECOIL and elapsed<.15)

func phase():
	return clampf(elapsed/length,0.,1.) if length>0. else 0.

# Only cue a committed attack in the player's lane. The HUD separately
# checks the sightline to the attacker, including smoke and solid cover.
func threat(f,viewer)->float:
	if not viewer.infected or not f.hero or f.respawn>0. or viewer.respawn>0.: return -1.
	if action==SIGHT:
		return phase() if point.distance_squared_to(viewer.position+UP)<34. else -1.
	if action==CUT and not contact:
		var gap=viewer.position-f.position
		if gap.length_squared()<25. and gap.dot(face)>0. and absf(gap.cross(face).y)<2.4:
			return clampf(elapsed/CUT_HIT,0.,1.)
	return -1.

func interrupt():
	action=IDLE
	elapsed=0.
	length=0.
	contact=false
	pitch=0.

func _begin(state:int,duration:float):
	action=state
	length=duration
	elapsed=0.
	contact=false

func _cue(f,name:String,level:float,tone:float=1.):
	var cue=f.game.steps.placement(f.game,f)
	if cue.x>.015: f.game.sfx.play(name,level*cue.x,cue.y,cue.z*tone)

func _issue(f):
	if rounds<=0 or carries: return
	for other in f.game.fighters:
		if other!=f and other.id and other.hero and other.tactics.carries: return
	carries=true

func _switch(f,next:int):
	if mode==next: return
	mode=next
	pitch=0.
	_begin(CHANGE,RAISE)
	_cue(f,"draw" if next==SWORD else "clink",.62,.89 if next==SWORD else 1.)

func _shoulder(f):
	return f.position+UP*1.473+face.cross(UP)*.126

func _direction(f):
	var delta=point-_shoulder(f)
	var time=delta.length()/f.game.missiles.MORTAR_SPEED
	return (delta+UP*(.5*f.game.missiles.MORTAR_GRAVITY*time*time)).normalized()

func _fire(f):
	var g=f.game
	var origin=_shoulder(f)
	if g.ordnance.obscured(origin,point) or not g.clear(origin,point):
		interrupt()
		f.cooldown=.38
		return
	var direction=_direction(f)
	# Start at the shoulder. The first sweep tests cover between the
	# wielder and the muzzle, including low walls at the edge of a roof.
	g.missiles.launch_human(g,"mgl",origin,direction,g.Kit.GUNS.mgl.damage*.69,-1.,true,f)
	rounds-=1
	shots+=1
	f.cooldown=CANNON_REST
	_cue(f,"cannon",.71,.93)
	_begin(RECOIL,.4)

func _sweep(f):
	var g=f.game
	var from=f.position+UP*1.39
	var profile=g.Kit.EDGES.claymore
	var hit=false
	for victim in g.fighters:
		if not victim.infected or victim.respawn>0. or victim.protection>0.: continue
		var center=victim.position+UP*1.2
		var delta=center-from
		if delta.length()>=profile.reach+.47 or delta.normalized().dot(face)<.46: continue
		if absf(delta.cross(face).y)>SWEEP_HALF_WIDTH: continue
		if not g.clear(from,center): continue
		# A cone fixed on wind-up allows a sidestep. No retargeting or
		# invisible hits through a stair, parapet or crate.
		g.strike(f,victim,profile.damage*1.44,false,"hero_cut")
		hit=true
		connects+=1
		if victim.respawn>0.:
			slays+=1
			victim.react_to_blade(true)
	if hit: _cue(f,"hit",.75,.75)

func tick(f,dt:float):
	if not f.hero or not f.game.finale or not f.game.ultimate: return
	last_close=maxf(0.,last_close-dt)
	if action==IDLE:
		_issue(f)
		if last_close<=0. and f.time_alive>.15 and f.foe==null:
			_switch(f,MORTAR if carries and rounds>0 else RIFLE)
		return
	elapsed+=dt
	if action==CUT and not contact and elapsed>=CUT_HIT-.00001:
		contact=true
		_sweep(f)
	if elapsed<length-.00001: return
	if action==SIGHT:
		_fire(f)
		return
	interrupt()

# Return true only when the normal rifle can shoot this frame.
func engage(f,target,dist:float):
	var g=f.game
	if not g.finale or not g.ultimate: return true
	if action!=IDLE: return false
	var delta=target.position-f.position
	var close=dist<DRAW_RADIUS and absf(delta.y)<2.
	if close: last_close=.86
	if close or (mode==SWORD and last_close>0. and dist<EXIT_RADIUS):
		if mode!=SWORD:
			_switch(f,SWORD)
			return false
		if dist>=STRIKE_RADIUS or f.cooldown>0. or f.time_alive<ARMOR_DELAY or target.protection>.25: return false
		if not g.sightline(f.position+UP*1.4,target.position+UP*1.14): return false
		face=(delta*FLAT).normalized()
		if face.is_zero_approx(): face=-f.basis.z
		_begin(CUT,CUT_LENGTH)
		swings+=1
		f.cooldown=CUT_LENGTH+.38
		_cue(f,"swing",.84,.76)
		return false
	var wanted=MORTAR if carries and rounds>0 else RIFLE
	if mode!=wanted:
		if last_close<=0.: _switch(f,wanted)
		return false
	if mode==RIFLE: return true
	if rounds<=0 or f.cooldown>0. or f.time_alive<ARMOR_DELAY or target.protection>.45: return false
	if dist<4.8 or dist>21.: return false
	point=target.position+UP*1.03
	if not g.sightline(f.position+UP*1.45,point): return false
	face=(delta*FLAT).normalized()
	if face.is_zero_approx(): face=-f.basis.z
	var dir=_direction(f)
	face=(dir*FLAT).normalized()
	if face.is_zero_approx(): face=-f.basis.z
	pitch=asin(clampf(dir.y,-1.,1.))
	_begin(SIGHT,AIM_TIME)
	_cue(f,"clink",.62,.81)
	return false
