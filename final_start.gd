extends RefCounted

# Optional entry into the existing final phase. All wins, deaths, powers,
# pickups and weapons go through the same code as the last 45 s of a match.
const UP=Vector3.UP
const DEFENDERS=4
var selected=false
var active=false
var waiting=0.
var rotation={}
var station=0
# Choices are per arena. A pinned opening never advances the rotation.
var pinned={}
# Independent of the practice shortcut, and remembered only for the session.
var rooftop={}
const LANES={
	"city":[
		["铜索吊台","南市集","留意两端的跳板，失守时沿桥撤回织坊。","从南侧货梯上织坊，沿东侧跳板逼近吊台。"],
		["观星台","星廊","母体能跨巷突进，守住平台南沿的落点。","按 E 狂化，后退一步。按 F 疾袭，冲跳到对面。"],
		["铜匠铺","东南街口","俯瞰街道，留心通往北吊台的屋顶通路。","上钟楼沿屋脊接近，也可绕到铜匠铺侧梯。"],
		["钟楼北箱","南市集东","箱顶狭窄，先守上箱的边缘，再看南侧高箱。","用疾袭追上钟楼，从挑板斜跳北箱。"],
		["长桥","星井东侧","两端都能上桥，开火后留意背后的脚步。","从星廊转进长桥，借木箱躲开榴弹。"],
		["日晷台","星廊中段","提防红棚、月台和侧梯。失守时向西跳回观星台。","沿红棚跳上日晷台，或绕到东侧沿梯子上楼。"]],
	"depot":[
		["卸货台","南货场","沿台边横移，留意下方货箱。","借货箱连跳，靠近高台再出爪。"],
		["水泵房","东廊","守在屋顶，注意从廊桥跳来的对手。","先看清屋顶的守卫，再寻找侧面的落点。"],
		["过街廊桥","转运广场","留意桥下的动静，控制两端的入口。","借桥下转角避开瞄准，上桥前开疾袭。"]],
	"fort":[
		["西侧高台","南广场西","从高台压制南侧，警惕近处坡道。","避开高台正面，从侧面逼近。"],
		["拱顶东台","南广场","压制正面，留心从西侧来的敌人。","利用拱门阻挡火力，接近后再加速。"],
		["北集市","西北街角","先看西侧街角，再回头检查高台入口。","沿北侧移动，等榴弹落下再出掩体。"]]
}

func arena(g)->String:
	return g.arena

func lanes(g):
	return g.frontier.LANES if g.frontier else LANES[arena(g)]

func from_above(g)->bool:
	return g.frontier!=null and rooftop.get(arena(g),false)

func change_entry(g):
	if g.frontier: rooftop[arena(g)]=not from_above(g)

func choice(g)->int:
	return pinned.get(arena(g),-1)

func choose(g,index:int):
	if index>=-1 and index<lanes(g).size(): pinned[arena(g)]=index

func upcoming(g)->int:
	var fixed=choice(g)
	return fixed if fixed>=0 else rotation.get(arena(g),0)%lanes(g).size()


func formations(g):
	if g.frontier:
		if not from_above(g): return g.frontier.TEAMS
		var deployed=g.frontier.TEAMS.duplicate(true)
		for i in deployed.size():
			var leap=g.frontier.LEAPS[i]
			if leap.has("relocate"):
				var swap=leap.relocate
				deployed[i][swap[0]]=g.frontier.POSTS[swap[1]]
		return deployed
	if g.city:
		var c=g.Astral
		return [
			[Vector3(2.8,4.24,7.414),c.POSTS[1],c.POSTS[3],c.POSTS[9]],
			[c.PALACE_POST,c.WIND_POST,c.DYER_POST,c.POSTS[5]],
			[Vector3(23.48,5.5,5.456),c.LOADING_POST,c.POSTS[4],c.POSTS[9]],
			[Vector3(12.852,6.171,5.951),c.POSTS[3],c.SHOP_POST,c.POSTS[6]],
			[Vector3(-6.53,3.65,-2.31),c.POSTS[5],c.POSTS[2],c.DYER_POST],
			[c.Sundial.POST,c.PALACE_POST,c.LOADING_POST,c.POSTS[2]]]
	var p=g.Depot.POSTS if g.depot else g.POSTS
	var groups=[[1,2,3,6],[4,5,3,6],[5,9,10,7]] if g.depot else [[2,3,6,7],[6,7,4,3],[4,5,9,7]]
	var rows=[]
	for indices in groups:
		var line=[]
		for index in indices: line.append(p[index])
		rows.append(line)
	return rows

func _nearest(point:Vector3,others:Array)->float:
	var d=INF
	for other in others: d=minf(d,point.distance_to(other))
	return d

func entries(g,team:Array,at:int=-1)->Array:
	if at<0: at=station
	var pool=(g.frontier.START+g.frontier.RESERVES) if g.frontier else (g.Astral.START+g.Astral.RESERVES) if g.city else (g.Depot.START+g.Depot.RESERVES) if g.depot else (g.START+g.RESERVES)
	# Fixed, validated sightlines must work even on a restart before the
	# new scene's static bodies have synchronized with the physics server.
	var first
	if g.frontier:
		first=g.frontier.LEAPS[at].start if from_above(g) else g.frontier.FIRST[at]
	elif g.city:
		var c=g.Astral
		first=[c.START[0],preload("res://pounce.gd").ARCADE,c.RESERVES[6],c.START[3],c.RESERVES[7],c.Sundial.HALL][at]
	elif g.depot:
		first=[g.Depot.RESERVES[3],Vector3(14.10,5.1,-12.39),g.Depot.RESERVES[4]][at]
	else:
		first=[g.START[7],g.START[8],g.RESERVES[5]][at]
	var selected_points=[first]
	pool.erase(first)
	# Spread the other entries around the defences to leave multiple fronts.
	for i in g.series.size-DEFENDERS-1:
		var winner=Vector3.ZERO
		var high=-INF
		for pos in pool:
			var d=_nearest(pos,team)
			var separation=_nearest(pos,selected_points)
			var score=minf(12.,separation)*.87-absf(d-13.)*.63
			if d<8.: score-=150.+(8.-d)*14.
			if separation<3.: score-=180.+(3.-separation)*21.
			if score>high:
				winner=pos
				high=score
		selected_points.append(winner)
		pool.erase(winner)
	return selected_points

# The scene can be replaced and launched in one input frame. Until its
# region owns the floor, a pursuer could plan against the previous arena.
# Keep the first tick (and the entire 45 s clock) intact during that swap.
func ready(g,dt:float)->bool:
	if not active or waiting<=0.: return true
	if g.map.navigation_ready(g.player.position):
		waiting=0.
		return true
	# A damaged navigation resource must never leave the controls frozen.
	waiting=maxf(0.,waiting-dt)
	return waiting<=0.

func begin(g):
	active=selected and g.ultimate and not g.practice and not g.duel
	waiting=.5 if active else 0.
	if not active: return
	g.phased=true
	g.finale=true
	g.warning=true
	g.countdown=0.
	g.remain=g.FINAL_WINDOW
	g.outbreak.recent.clear()
	g.humans=DEFENDERS
	g.mutants=g.fighters.size()-DEFENDERS
	var table=formations(g)
	station=upcoming(g)
	if choice(g)<0: rotation[arena(g)]=station+1
	var team=table[station]
	var entries_now=entries(g,team)
	var is_mother=g.initial_team==1 or (g.initial_team==2 and randf()<.5)
	var group=g.fighters.duplicate()
	if is_mother:
		group.pop_front()
		group.insert(DEFENDERS,g.player)
	for i in group.size():
		var f=group[i]
		var human=i<DEFENDERS
		var pos=team[i] if human else entries_now[i-DEFENDERS]
		var opp=entries_now[0] if human else team[0]
		f.position=pos+UP*.045
		f.guard=pos
		if not human: f.change(true,i<DEFENDERS+2)
		var dir=(opp-pos).normalized()
		f.rotation.y=atan2(-dir.x,-dir.z)
		if f==g.player:
			g.yaw=f.rotation.y
			g.pitch=clampf(asin(dir.y)-.03,-.72,.72)
		else: f.draw_actor(0.)
	g.tell("终极时刻   按 E 狂化母体" if is_mother else "终极时刻   按 E 变身英雄",2.3)
