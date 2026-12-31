extends RefCounted

# Settings apply to the next match. A round can never silently change its
# roster, nor can a practice session add points to the last match.
const SIZES=[12,16]
const LENGTHS=[5,7,13]
const BREAK=5.
const TIERS=["基础","标准","精英"]
# Separate the strength of the opposing AI from teammate gun quality.
# Standard preserves all original reaction times and melee timings.
const HUNTERS=["简单","标准","困难"]
const PLAN_SCALE=[1.72,1.,.73]
const CLAW_RECOVERY=[1.16,.86,.71]
const ANTICIPATION=[.28,1.,1.12]
var mutant_ai=1
var arsenal=1
var size=16
var length=7
var number=1
var limit=1
var humans=0
var infected=0
var wins=0
var totals={}
var survival=0.
var cuts=0
var peak=100
var wait=0.
var closed=false
var suspended=false

func load_rules(cfg:ConfigFile):
	var hunter=cfg.get_value("game","mutant_ai",1)
	mutant_ai=hunter if hunter is int and hunter>=0 and hunter<HUNTERS.size() else 1
	var tier=cfg.get_value("game","bot_arsenal",1)
	arsenal=int(tier) if tier is int and tier>=0 and tier<TIERS.size() else 1
	var players=cfg.get_value("game","players",16)
	var rounds=cfg.get_value("game","rounds",7)
	size=int(players) if players is int and players in SIZES else 16
	length=int(rounds) if rounds is int and rounds in LENGTHS else 7

func save_rules(cfg:ConfigFile):
	cfg.set_value("game","mutant_ai",mutant_ai)
	cfg.set_value("game","bot_arsenal",arsenal)
	cfg.set_value("game","players",size)
	cfg.set_value("game","rounds",length)

func begin(full:bool):
	number=1
	limit=length if full else 1
	humans=0
	infected=0
	wins=0
	totals.clear()
	survival=0.
	cuts=0
	peak=100
	wait=0.
	closed=false
	suspended=false

func has_next():
	return closed and number<limit

func advance():
	if not has_next(): return false
	number+=1
	closed=false
	wait=0.
	suspended=false
	return true

func score(f):
	var sum=totals.get(f.id,[0,0,0,0]).duplicate()
	if not closed:
		for k in 3: sum[k]+=f.stats[k]
		sum[3]+=f.merit()
	return sum

func ranking(fighters):
	var rows=[]
	for f in fighters: rows.append([f,score(f),f.merit()])
	rows.sort_custom(func(a,b):
		if a[1][3]!=b[1][3]: return a[1][3]>b[1][3]
		if a[2]!=b[2]: return a[2]>b[2]
		if a[1][2]!=b[1][2]: return a[1][2]>b[1][2]
		return a[0].id<b[0].id)
	return rows

# Intermediate breaks announce the round. The final board always announces
# the series winner, even when the losing side took the last round.
func winning_side(g)->bool:
	return humans>infected if closed and limit>1 and not has_next() else g.human_win

func finish(g):
	if closed: return
	if g.human_win: humans+=1
	else: infected+=1
	if g.win: wins+=1
	for f in g.fighters: totals[f.id]=score(f)
	survival+=g.survival
	cuts+=g.knife_kills
	peak=maxi(peak,g.attack_percent)
	closed=true
	wait=BREAK if has_next() else 0.

# Choose the four most isolated reserve spawns, then a different nearby
# supply lane or elevated post for each extra bot. Do not alter map constants.
func expand(starts:Array,posts:Array,pool:Array,goals:Array):
	while starts.size()<size:
		var entrance=pool.front()
		var distance=-1.
		for point in pool:
			var d=closest(point,starts)
			if d>distance:
				distance=d
				entrance=point
		starts.append(entrance)
		var target=entrance
		var best=-INF
		for point in goals+pool:
			var gap=closest(point,posts)
			var length_to_goal=entrance.distance_to(point)
			if gap<1.65 or length_to_goal<2.2: continue
			var rank=minf(gap,9.)+minf(point.y,4.)*.88-absf(length_to_goal-10.)*.55
			if rank>best:
				best=rank
				target=point
		posts.append(target)

func closest(p:Vector3,points:Array):
	var gap=INF
	for other in points: gap=minf(gap,p.distance_to(other))
	return gap
