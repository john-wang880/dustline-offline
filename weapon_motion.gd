extends RefCounted

# Simulation time owns the actual shot, melee hit, release and reload.
# Only the view model and local mechanical cues read these profiles.
const Table=preload("res://armory/timing.gd")
const ROWS=Table.ROWS
enum { DRAW, ROLL, DRIVE, LIFT, SETTLE, SEAT, SOURCE, SECOND }
const DEFAULT=[.26,-9.,3.,.96,.15,.60,0.,0.]

# A monotone cubic through (0,0), (at,target) and (1,1). The two
# segments share a harmonic-mean tangent at the latch or contact.
static func warp(t:float,at:float,target:float)->float:
	t=clampf(t,0.,1.)
	var a=target/at
	var b=(1.-target)/(1.-at)
	var slope=2.*a*b/(a+b)
	if t<at:
		var u=t/at
		return target*u+(slope-a)*at*u*u*(u-1.)
	var v=(t-at)/(1.-at)
	return target+(1.-target)*v+(slope-b)*(1.-at)*v*(1.-v)*(1.-v)

static func impulse(age:float,span:float)->float:
	if age<=0. or age>=span: return 0.
	var peak=clampf(span*.23,.02,.046)
	var rise=smoothstep(0.,peak,age)
	var release=smoothstep(peak,span,age)
	return rise*(1.-release)-.16*sin(PI*smoothstep(peak*1.2,span,age))

static func seat_times(p:Array)->Vector2:
	if p[SECOND]==0.: return Vector2(p[SEAT],-1.)
	# Two magazines, one in each hand. Use their measured separation
	# without letting the second latch slip beyond the end of the clip.
	var gap=clampf(p[SECOND]-p[SOURCE],.26,.41)
	var first=clampf(p[SEAT]-gap,.285,.885-gap)
	return Vector2(first,first+gap)

static func magazine(p:Array,t:float)->float:
	if p[SOURCE]==0.: return t
	var marks=seat_times(p)
	if marks.y<0.: return warp(t,marks.x,p[SOURCE])
	if t<=marks.x: return p[SOURCE]*t/marks.x
	if t<=marks.y: return lerpf(p[SOURCE],p[SECOND],(t-marks.x)/(marks.y-marks.x))
	return lerpf(p[SECOND],1.,(t-marks.y)/(1.-marks.y))

# The authored tube-fed take fills a whole empty weapon. Each physics
# interval must play just one cartridge. The first and final intervals
# also carry the approach and the return to the shoulder, respectively.
static func shell(p:Array,t:float,capacity:int,ordinal:int,last:bool)->float:
	var head=.105
	var tail=.906
	var each=(tail-head)/capacity
	var start=.30 if ordinal==0 else 0.
	var stop=.75 if last else 1.
	if t<start: return head*t/start
	if t>stop: return lerpf(tail,1.,(t-stop)/(1.-stop))
	var fraction=warp((t-start)/(stop-start),p[SEAT],.84)
	var index=mini(ordinal,capacity-1)
	return head+each*(index+fraction)

static func shell_seat(p:Array,first:bool,last:bool)->float:
	return lerpf(.30 if first else 0.,.75 if last else 1.,p[SEAT])

static func reload_tick(g,id:String,from:float,to:float):
	if not ROWS.has(id): return
	var p=ROWS[id]
	var spec=g.Kit.GUNS[id]
	var pitch=clampf(1.20-p[DRIVE]*.05,.78,1.16)
	if spec.get("shell",false):
		var point=shell_seat(p,g.shell_index==0,g.last_shell())
		if from<point and to>=point: g.sfx.play("shell_seat",.59,-.1,pitch)
		return
	var marks=seat_times(p)
	var wheel=g.Kit.FAMILY.get(id,"")=="左轮"
	var cue="round_seat" if wheel or spec.effect in ["arrow","stone"] or spec.get("feed","")=="singleCycle" else "mag_seat"
	if from<marks.x and to>=marks.x: g.sfx.play(cue,.69,.16,pitch)
	if from<marks.y and to>=marks.y: g.sfx.play(cue,.65,-.19,pitch*.96)
	var lock=lerpf(maxf(marks.x,marks.y),1.,.58)
	if from<lock and to>=lock:
		if wheel: g.sfx.play("clink",.52,.09,.78)
		elif cue=="mag_seat": g.sfx.play("bolt_close",.54,.11,pitch)

static func cut_load(t:float,profile:Array)->float:
	var shoulder=profile[SEAT]
	return smoothstep(0.,shoulder,t)-smoothstep(shoulder,1.,t)

static func carry(t:float,span:float)->float:
	var u=clampf(t/span,0.,1.)
	return smoothstep(.0,.30,u)*(1.-smoothstep(.30,1.,u))
