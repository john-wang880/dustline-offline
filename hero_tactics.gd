extends RefCounted

# All AI heroes, including those holding a roof, commit to a visible
# sword stroke. The direction is fixed when the tell begins.
enum { RIFLE, MORTAR, SWORD }
enum { IDLE, CHANGE, SIGHT, RECOIL, CUT }
const UP=Vector3.UP
const FLAT=Vector3(1,0,1)
const RAISE=.29
const AIM_TIME=.48
const CUT_LENGTH=1.04
const CUT_HIT=.381
const CANNON_REST=1.5
const EXIT_RADIUS=5.45
const DRAW_RADIUS=4.56
const STRIKE_RADIUS=3.57
const READ_TIME=.183
const MAX_LEAD=1.22
const SWEEP_MIN_DOT=.46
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

# Locked swing direction, mobile feet. Keep a narrow margin outside the
# claws when there is room to backpedal. Keep the full arc dodgeable.
func footwork(f,target):
	if f.game.duel or action!=CUT or not target or not f.has_footing(): return Vector3.ZERO
	var gap=(target.position-f.position)*FLAT
	if gap.dot(face)<.42 or gap.length()>2.76 or absf(gap.cross(face).y)>1.66: return Vector3.ZERO
	if not f.squad._room(f,-face,1.04): return Vector3.ZERO
	return -face*(1.16 if contact else 1.03)

func _sweep(f):
	var g=f.game
	var from=f.position+UP*1.39
	var profile=g.Kit.EDGES.claymore
	var hit=false
	for victim in g.fighters:
		if not victim.infected or victim.respawn>0. or victim.protection>0.: continue
		var center=victim.position+UP*1.2
		var delta=center-from
		if delta.length()>=profile.reach+.47 or delta.normalized().dot(face)<SWEEP_MIN_DOT: continue
		if absf(delta.cross(face).y)>SWEEP_HALF_WIDTH: continue
		if not g.clear(from,center): continue
		# A cone fixed on wind-up allows a sidestep. No retargeting or
		# invisible hits through a stair, parapet or crate.
		var force=g.Valor.hero_damage(g.attack_multiplier(),true,true)
		g.strike(f,victim,profile.damage*1.44 if g.duel else force,false,"hero_cut")
		hit=true
		connects+=1
		if victim.respawn>0.:
			slays+=1
			victim.react_to_blade(true)
	if hit: _cue(f,"hit",.75,.75)

func tick(f,dt:float):
	if not f.hero or action==IDLE: return
	elapsed+=dt
	if action==CUT and not contact and elapsed>=CUT_HIT-.00001:
		contact=true
		_sweep(f)
	if elapsed>=length-.00001: interrupt()

func engage(f,target,dist:float):
	if action!=IDLE or not f.hero: return
	if dist>=STRIKE_RADIUS+MAX_LEAD or f.cooldown>0. or f.time_alive<ARMOR_DELAY or target.protection>.25: return
	var delta=target.position-f.position
	# Read only the component of a rush towards the sword. Starting
	# early never extends the blade's reach or steers it after the cue.
	var closing=maxf(0.,-target.velocity.dot(delta.normalized()))
	if dist>=STRIKE_RADIUS+minf(MAX_LEAD,closing*READ_TIME): return
	# Let the body turn into the arc before committing to a new flank.
	var bearing=(delta*FLAT).normalized()
	if absf(delta.y)>1.92 or bearing.dot(-f.basis.z)<SWEEP_MIN_DOT: return
	if not f.game.sightline(f.upper(1.4),target.upper(1.14)): return
	face=bearing
	_begin(CUT,CUT_LENGTH)
	swings+=1
	f.cooldown=CUT_LENGTH+.046
	_cue(f,"swing",.84,.76)
