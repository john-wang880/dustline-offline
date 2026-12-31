extends RefCounted

# Preview an uninterrupted flight using the exact run-up, gravity, weapon
# windup and shoulder test. Only the single-combat coach reads this data.
# Time zero is the physics step in which both feet leave the arcade.
const DT=1./60.
const UP=Vector3.UP
const MINIMUM=-.50
const MAXIMUM=.84
var window=Vector2(INF,INF)
var relative=-INF
var pressed=-INF
var held=-INF
var blade=""
var eye=Vector3.ZERO
var facing=Vector3.ZERO
var available=false

func reset():
	available=false
	relative=-INF
	pressed=-INF
	held=-INF
	blade=""

func _project(g,f):
	var leap=f.pounce
	var profile=g.Kit.EDGES[g.blade]
	var arc=.41 if profile.style=="wide" else .72
	var thrust=profile.style in ["point","pair"]
	var shoulder=Vector3.RIGHT.rotated(UP,g.yaw)
	var delay=ceili(profile.wind/DT-.00001)+1
	var speed=Vector3.ZERO
	var spot=leap.origin
	var spring=f.jump_speed()
	var apex=leap.duration
	var sprint=0.
	var earliest=INF
	var latest=-INF
	for i in range(-leap.RUN_TICKS,ceili(apex/DT)):
		var age=DT*(i+1)
		if age>=apex-.005: break
		var run=i<0 or leap.running(f,spot,speed,i*DT,DT)
		sprint=move_toward(sprint,1. if run else 0.,5.*DT)
		var moving=leap.heading*f.stride(leap.CLAW_PACE,sprint,0.,true,true) if run else Vector3.ZERO
		var pace=54. if i<=0 else (38. if run else f.AIR_BRAKE)
		speed=speed.move_toward(moving,pace*DT)
		spot+=speed*DT
		if i<0: continue
		spot.y=leap.origin.y+spring*age-.5*f.GRAVITY*age*age
		var delta=spot+UP*1.2-eye
		if delta.length()>profile.reach+.405: continue
		if delta.normalized().dot(facing)<arc+.028: continue
		if thrust and absf(delta.dot(shoulder))>.556: continue
		var stamp=(i-delay)*DT
		earliest=minf(earliest,stamp)
		latest=maxf(latest,stamp)
	window=Vector2(earliest,latest)
	available=latest>=earliest
	blade=g.blade

func read(g,f):
	var leap=f.pounce
	if leap.state<leap.SET or not f.ascended or f.respawn>0. or g.weapon!=2:
		if held<g.clock: reset()
		return
	var direction=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(UP,g.yaw)
	if blade!=g.blade or g._eye().distance_squared_to(eye)>.0036 or direction.dot(facing)<.9994:
		eye=g._eye()
		facing=direction
		_project(g,f)
	if leap.state==leap.SET:
		relative=-maxf(leap.windup-leap.elapsed,f.protection-.64)-leap.RUN_TICKS*DT
	elif leap.state==leap.RUN:relative=leap.elapsed-leap.RUN_TICKS*DT
	else:relative=leap.elapsed

func may_retry(g)->bool:
	# A bad early swing need not hide a second valid opportunity.
	if not available or g.shoot_time>g.Blade.BUFFER or g.windup>0.: return false
	if relative+maxf(0.,g.shoot_time)>window.y+.0001: return false
	# A swing before the opponent sets its feet has no recorded cursor yet.
	var f=g.fighters[1]
	return f.pounce.state>=f.pounce.SET and (held<g.clock or pressed<window.x-.0001)

func click(g):
	if not available: return
	pressed=relative
	held=g.clock+1.72

func cue():
	if not available: return "对准母体    让它靠近"
	if relative<window.x-.0001: return "白线进金色区时按右键"
	if relative<=window.y+.0001: return "右键重击"
	return "退一步    稳住准星"

func _x(cx:float,t:float):
	return cx-178.+356.*clampf((t-MINIMUM)/(MAXIMUM-MINIMUM),0.,1.)

func draw(h,g,y):
	if not available or (relative<MINIMUM-.26 and held<g.clock): return
	var cx=h.center.x
	var lo=_x(cx,window.x)
	var hi=_x(cx,window.y)
	h.cut(cx-193,y-9,386,29,h.PLATE,5)
	h.rect(cx-178,y,356,10,h.SOFT)
	h.rect(lo,y,maxf(2.,hi-lo),10,h.GOLD)
	var shot=held>=g.clock
	if shot and may_retry(g):
		h.rect(_x(cx,pressed)-1.5,y-1,3.,12.,h.RED)
		shot=false
	var x=_x(cx,pressed if shot else relative)
	var color=h.CYAN if shot and pressed>=window.x-.0001 and pressed<=window.y+.0001 else (h.RED if shot else h.WHITE)
	h.rect(x-3.,y-4.,6.,18.,h.INK)
	h.rect(x-1.75,y-3.,3.5,16.,color)
	h.poly([Vector2(x-5.,y-7.),Vector2(x+5.,y-7.),Vector2(x,y-.5)],color)
