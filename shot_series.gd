extends RefCounted

# Stateful, per local trigger. The first N rounds can be tighter, never
# steered at a target. Range selects a measured condition before jitter.
const RESET=.32
var pattern=0
var number=0
var last=-INF
var mode=""
var gun=""
var band=0
var factor=1.

func clear():
	last=-INF
	number=0
	pattern=0
	factor=1.
	mode=""
	gun=""
	band=0

static func distance_band(distance:float)->int:
	return 1 if distance<7. else 2 if distance<18. else 4

static func uses_range(rules):
	for row in rules:
		if int(row[2])!=7: return true
	return false

# Prefer a range-specific test to a general report. Equally specific
# observations describe the longest measured string of tight impacts.
static func window(rules,trigger:String,zone:int,aimed:bool,selector:bool)->int:
	var best=-1
	var count=0
	for row in rules:
		var kind=row[0]
		var mask=int(row[2])
		var scope=int(row[3])
		if (mask & zone)==0 or (scope>=0 and scope!=int(aimed)): continue
		var priority=0
		if kind==trigger: priority=8
		elif trigger=="tap" and kind=="auto": priority=4
		# Some three-round groups were measured by feathering a full-auto
		# rifle. Grant its opening group without adding a fire selector.
		elif kind=="burst" and not selector: priority=0
		else: continue
		if mask!=7: priority+=2 if mask in [1,2,4] else 1
		if scope>=0: priority+=1
		if priority<best: continue
		count=int(row[1]) if priority>best else maxi(count,int(row[1]))
		best=priority
	return count

func sample(g,weapon:String,spec,sight:Transform3D,tap:bool,burst:bool,first:bool):
	var clock=g.clock
	if weapon!=gun or clock<last or clock-last>RESET+.000001 or (burst and first):
		number=0
	gun=weapon
	number+=1
	last=clock
	band=7
	if uses_range(spec.cluster):
		var origin=sight.origin
		# Distinguish only three ranges. A wall behind the first target
		# cannot set the range, and a hidden opponent never changes it.
		var end=origin-sight.basis.z*18.
		var wall=g.ray(origin,end)
		if wall: end=wall.position
		var hits=g.ballistics._contacts(g,origin,end)
		band=distance_band(hits[0].distance if hits else origin.distance_to(end) if wall else 18.)
	mode="burst" if burst else "tap" if tap else "auto"
	pattern=window(spec.cluster,mode,band,g.ads>=.65,g.Kit.ALT.get(weapon,"")=="selector")
	factor=1.
	if number<=pattern:
		var v=g.player.velocity
		var movement=smoothstep(.35,3.8,Vector2(v.x,v.z).length())
		if absf(v.y)>1.: movement=1.
		factor=lerpf(.34,.68,movement)
	return factor
