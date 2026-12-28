extends RefCounted

# The attacker can jump at any point. This display looks only at the current
# motion and controls. No input, aim, position or velocity is written here.
const DT=1./60.
const FLAT=Vector3(1.,0.,1.)
const UP=Vector3.UP
const NONE=0
const RUN=1
const AIR=2
const BITE=3
const MIN_RUN=.90
const MAX_RUN=1.79
const EARLY=-.89
var brake=EARLY
var limit=.82
var phase=NONE
var along=0.
var across=0.
var prediction=Vector3.ZERO
var advice=""
var active=false

func reset():
	phase=NONE
	active=false
	advice=""
	along=0.
	across=0.
	prediction=Vector3.ZERO

# Position after releasing all directional keys. The first vertical step is
# already integrated. Apply the same discrete air braking as Fighter.simulate.
func sample(p,frames:int)->Vector3:
	var v=p.velocity*FLAT
	var count=mini(frames,maxi(0,ceili(v.length()/(DT*p.AIR_BRAKE))-1))
	var length=DT*count*(v.length()-p.AIR_BRAKE*DT*.5*(count+1))
	var time=frames*DT
	return p.position+v.normalized()*length+UP*time*(p.velocity.y-p.GRAVITY*(time+DT)*.5)

# The far edge is close on the salt warehouse and crusher. Read the
# actual deck at takeoff and leave a little more time to release there.
func _edge(g,goal:Vector3,axis:Vector3)->float:
	for n in range(1,21):
		var point=goal+axis*(n*.1)
		if g.clear(point+UP*.109,point-UP*.109): return (n-1)*.1
	return 2.

func read(g,attempt):
	reset()
	var p=g.player
	if p.respawn>0 or p.climbing or attempt.reset_delay>0.: return
	if g.weapon!=3:
		advice="按 3 切回利爪"
		return
	var axis=attempt.direction
	var goal=attempt.perch
	if attempt.first_jump<0.:
		if not p.has_footing() or p.position.y<attempt.entry.y-.27: return
		phase=RUN
		along=(p.position-attempt.entry).dot(axis)
		across=(p.position-attempt.entry).dot(axis.cross(UP))
		if absf(across)>.79 or along< -1.85 or along>3.4:
			advice="偏离起点    T 重来"
		elif p.run_time<=0.:
			advice="按 F 疾袭，再按住 Shift + W" if p.special<=0. else "疾袭冷却中    T 重来"
		elif along<MIN_RUN or p.velocity.dot(axis)<7.:
			advice="按住 Shift + W 助跑"
		elif along<=MAX_RUN:
			advice="空格起跳"
			active=true
		else: advice="立即起跳"
		return
	if attempt.landing>0. or p.has_footing(): return
	if p.launched:
		limit=clampf(_edge(g,goal,axis)-.15,.15,1.36)
		var near_edge=maxf(.3,_edge(g,goal,-axis)-.12)
		brake=maxf(-near_edge,minf(EARLY,limit-2.60))
	var rise=p.velocity.y-p.GRAVITY*DT*.5
	var d=rise*rise+2.*p.GRAVITY*(p.position.y-goal.y)
	if d<0. or rise+sqrt(maxf(0.,d))<=0.:
		advice="高度不够    T 重来"
		return
	var count=ceili((rise+sqrt(d))/(DT*p.GRAVITY))
	prediction=sample(p,count)
	along=(prediction-goal).dot(axis)
	across=(prediction-goal).dot(axis.cross(UP))
	phase=AIR
	var target=g.fighters[1]
	var near=p.position.distance_to(target.position)
	var held=Input.is_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_W)
	if held and along>=brake:
		advice="松开前进和疾跑"
		active=true
		return
	if along<brake-.035:
		advice="继续向前"
		return
	if near>6.4:
		advice="瞄准守卫" if absf(across)<1.4 else "注意侧向偏移"
		return
	phase=BITE
	if g.windup>0. or g.shoot_time>0. or g.melee>0.: return
	# Estimate the attack at contact, a little after the button goes down.
	# The actual claw checks line of sight, aim, protection and reach again.
	var impact=ceili(g.Equipment.CLAW_HEAVY/DT-.00001)+1
	var future=sample(p,mini(impact,count))
	if impact>=count: future.y=goal.y
	var point=target.upper()
	var delta=point-future-UP*1.64
	var gaze=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(UP,g.yaw)
	# A guard who is retreating can take another step during the windup.
	var margin=clampf((target.velocity*FLAT).dot(delta.normalized())*impact*DT,.19,.58)
	if delta.length()<=3.25-margin and target.protection<impact*DT and delta.normalized().dot(gaze)>.77 and g.sightline(g._eye(),point):
		advice="右键重爪"
		active=true
	else: advice="瞄准守卫"

func draw(h,cx:float):
	if phase not in [RUN,AIR]: return
	var x=cx-178.
	var y=119.
	var low=0. if phase==RUN else -4.5
	var high=2.8 if phase==RUN else 4.5
	var start=MIN_RUN if phase==RUN else brake
	var finish=MAX_RUN if phase==RUN else limit
	var a=remap(start,low,high,x,x+356.)
	var b=remap(finish,low,high,x,x+356.)
	var cursor=remap(clampf(along,low,high),low,high,x,x+356.)
	h.cut(x-15,y-9,386,54,h.PLATE,5)
	h.rect(x,y,356,9,h.SOFT)
	h.rect(a,y,b-a,9,h.GOLD)
	h.rect(cursor-3,y-4,6,17,h.INK)
	h.rect(cursor-1.7,y-3,3.4,15,h.CYAN if active else h.WHITE)
	h.txt("起跳区" if phase==RUN else "松键后落点",x,y+27,15,h.TEXT)
	var detail="助跑 %.2f 米"%maxf(0.,along) if phase==RUN else (("还差 " if along<0. else "超出 ")+"%.1f 米"%absf(along))
	h.txt(detail,x+356,y+27,15,h.CYAN if active else h.WHITE,1.)
