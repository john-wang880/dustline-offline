extends RefCounted

# The player's boots and an enemy's footsteps share the same surface query.
# Resolve only actual footfalls, not every actor on every animation frame.
const UP=Vector3.UP
const XZ=Vector3(1,0,1)
var cooldown=0.

func surface(g,f):
	if f.climbing: return "rung"
	var contact=g.ray(f.position+UP*.13,f.position-UP*.31)
	if not contact or contact.collider!=g.map.body: return "step"
	var owner=contact.collider.shape_find_owner(contact.shape)
	var shape=contact.collider.shape_owner_get_owner(owner)
	return shape.get_meta("footfall","step") if shape else "step"

func local(g,weight:float):
	var p=g.player
	p.left_foot=not p.left_foot
	var pitch=1.025 if p.left_foot else .974
	if p.infected: pitch*=.89
	g.sfx.play(surface(g,p),weight,0.,pitch)
	if not p.infected and not p.hero and not p.climbing and g.Gold.pieces(g.bags[g.bag])>=2:
		g.Gilding.footstep(g,p)

func placement(g,f):
	var offset=f.position-g.player.position
	var range_m=offset.length()
	if range_m>14.5: return Vector3.ZERO
	var right=Vector3.RIGHT.rotated(UP,g.yaw)
	var bearing=(offset*XZ).normalized()
	var pan=clampf(bearing.dot(right)*.91,-.9,.9)
	var projected=Vector3.FORWARD.rotated(UP,g.yaw).dot(bearing)
	var pitch=1. if projected>-.1 else .85
	var amount=pow(1.-range_m/14.5,1.34)
	if not g.clear(g._eye(),f.position+UP*1.04):
		amount*=.27
		pitch*=.83
	return Vector3(amount,pan,pitch)

func tick(g,dt:float):
	cooldown=maxf(0.,cooldown-dt)
	if g.player.respawn>0.: return
	var winner=null
	var peak=0.
	var stereo=Vector3.ZERO
	for f in g.fighters:
		if f==g.player or f.respawn>0.: continue
		f.step_time-=dt
		var landed=f.landing_impact>0. and f.landing_impact>f.last_landing+.06
		f.last_landing=f.landing_impact
		var climbing=f.climbing
		if not climbing and not f.has_footing(): continue
		var speed=(f.velocity*XZ).length()
		if not landed and not climbing and speed<1.05: continue
		# A visible mutant's contact is sampled by the renderer. Consume it
		# only once even if multiple physics ticks precede the next draw.
		# Keep the timer for concealed fighters and simulation-only games.
		var gait=f.model.gait if f.infected and f.model else null
		if gait and f.visible and g.clock-gait.sample_time<.125:
			if not landed and not gait.footfall: continue
			gait.footfall=false
		elif not landed and f.step_time>0.: continue
		f.step_time=.255 if climbing else clampf(1.63/maxf(1.,speed),.229,.47)
		f.left_foot=not f.left_foot
		if f.infected==g.player.infected or cooldown>0.: continue
		var sound=placement(g,f)
		var weight=sound.x*(.59 if f.alpha else .46)
		if climbing: weight*=.91
		if landed: weight*=1.+f.landing_impact*.66
		if weight>peak:
			peak=weight
			stereo=sound
			winner=f
	if not winner or peak<.028: return
	# Share a short gate across attackers so a horde cannot drown out the
	# blade impact, the approaching swipe or the local weapon report.
	if g.clock-g.slash_time<.31 or g.melee>0.: peak*=.38
	var pitch=stereo.z*(.83 if winner.alpha else (.95 if winner.infected else 1.04))
	g.sfx.play(surface(g,winner),peak,stereo.y,pitch*(1.034 if winner.left_foot else .977))
	cooldown=.096
