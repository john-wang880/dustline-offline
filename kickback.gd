extends RefCounted

# Offset in radians, relative to raw mouse aim. The renderer and the
# next shot sample exactly the same offset. Reset only between lives.
const Kit=preload("res://loadouts.gd")
const PATTERN=[.08,-.16,-.27,-.53,-.34,.18,.56,.73,.42,.28,-.22,-.57,-.94,-.44,-.38,.52,.88,.53]
var offset=Vector2.ZERO
var peak=Vector2.ZERO
var gap=10.
var index=0
var last=""
var hold=.113

func clear():
	offset=Vector2.ZERO
	peak=Vector2.ZERO
	last=""
	index=0
	gap=10.

func fire(g,id,hand:int=1,force:float=1.,grouping:float=1.):
	if not id in Kit.ENTRIES: return
	var spec=Kit.GUNS[id]
	if id!=last or gap>maxf(.29,spec.period*1.42): index=0
	var base=spec.kick
	var stance=clampf(Vector2(g.player.velocity.x,g.player.velocity.z).length()/6.,0.,1.)
	var size=.0212*base*(1.+.20*stance)*(1.-g.player.tuck_ratio*.26)
	size*=lerpf(1.,.37 if spec.sight=="scope" else .68,g.ads)
	var family=Kit.FAMILY[id]
	if family=="狙击": size*=2.22
	elif family=="霰弹": size*=1.71
	elif family=="机枪": size*=.91
	elif family=="冲锋": size*=.856
	elif id[0]=="B": size*=1.26
	if spec.charge: size*=.51
	size*=force
	# Short bursts pull straight. On long bursts a deterministic lateral
	# walk lets the player learn a gun and deliberately compensate.
	var direction=1. if id.hash()%2 else -1.
	var lateral=PATTERN[index%PATTERN.size()]*direction
	if spec.sight=="dual":
		lateral+=.56*hand
		if hand==0: size*=1.31
	# Even the most accurate opening shots still lift the sight. Preserve
	# the impulse in the hands while damping sideways drift more than climb.
	var climb=size*(1.-clampf(peak.x/.145,0.,1.)*.74)
	var impulse=Vector2(climb*lerpf(.55,1.,grouping),lateral*size*.67*grouping)
	var before=peak
	peak.x=minf(.159,peak.x+impulse.x)
	peak.y=clampf(peak.y+impulse.y,-.052,.052)
	offset+=(peak-before)*.33
	index+=1
	gap=0.
	hold=clampf(spec.period*.79,.058,.116)
	last=id

func tick(dt:float):
	var recovery=clampf(gap+dt-hold,0.,dt)
	gap+=dt
	peak*=exp(-recovery*11.36)
	offset=offset.lerp(peak,1.-exp(-dt*65.))
	if gap>1. and offset.length_squared()<.00000001: clear()
