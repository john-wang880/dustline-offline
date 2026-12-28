extends RefCounted

# Combat drills use the same solids and route endpoints as normal play.
# Each station has a front approach and an alternate flank. No invisible
# fences or forced jumps. An attacker must physically reach the player.
const CITY=[
	["织坊", Vector3(-6.4,3.65,10.39), "货箱",Vector3(-6.4,0,22.03), "长桥",Vector3(-6.52,3.65,-3.23)],
	["西风台", Vector3(-21.46,3.56,1.62), "窄箱",Vector3(-21.46,0,11.61), "石阶",Vector3(-21.07,0,-7.53)],
	["钟楼", Vector3(15.,4.85,8.73), "高箱",Vector3(15.,0,21.26), "侧梯",Vector3(8.67,0,9.8)],
	["星廊东", Vector3(12.54,3.65,-8.687), "北吊台",Vector3(22.638,4.454,-9.43), "回廊",Vector3(5.49,3.65,-7.37)],
	["星廊西", Vector3(-10.61,3.65,-7.01), "红毯",Vector3(-17.03,4.66,-7.37), "回廊",Vector3(-2.139,3.65,-8.273)],
	["观星台", Vector3(-5.84,5.5,-20.325), "木梁",Vector3(-15.66,4.42,-20.178), "侧梯",Vector3(.526,0,-21.6)],
	["钟楼北箱", Vector3(12.852,6.171,5.951), "铜索吊台",Vector3(2.8,4.24,7.414), "铜匠铺",Vector3(23.481,5.5,5.456)],
	preload("res://skyline.gd").STATION,preload("res://sundial.gd").STATION]
const DEPOT=[
	["卸货台", Vector3(0,3.65,9.7), "货箱",Vector3(0,0,22.), "站台",Vector3(9.41,3.65,8.91)],
	["西侧踏板", Vector3(-28.17,4.8,5.25), "踏板",Vector3(-28.17,0,17.1), "栈道",Vector3(-28.1,4.8,-5.1)],
	["水泵房", Vector3(21.,4.85,10.74), "高箱",Vector3(21.,0,21.2), "泵房顶",Vector3(18.82,4.85,.762)]]
var active=false
var alternate=false
var station=[]
var route_slot=2
var route_step=-1

# Keep only the selected slot and the optional practice jump. Neither the
# actor, the demo inputs nor a running clock can cross into the next drill.
func remember(g,route:int,slot:int):
	if g.practice:
		route_slot=slot
		route_step=g.trial.practice_from
	elif not active:
		route_slot=2
		route_step=-1
	elif route!=g.drill:
		route_step=-1

func at(g,index:int):
	return g.frontier.STATIONS[index] if g.frontier else (CITY if g.city else DEPOT)[index]

func begin(g,enabled:bool,retry:bool):
	active=enabled and g.duel
	if not retry: alternate=false
	if not active: return
	station=at(g,g.drill)

func perch() -> Vector3:
	return station[1]+Vector3.UP*.04

func entry() -> Vector3:
	return station[5 if alternate else 3]+Vector3.UP*.04

func lane() -> String:
	return station[4 if alternate else 2]

func respawn(g,f):
	if f==g.player: return perch()
	# A defender may have left the platform to chase the attacker. Do not
	# materialize a protected enemy immediately on top of that player.
	if g.player.position.distance_to(entry())<4.:
		alternate=not alternate
		g.tell("复活点被占用   改从"+lane()+"进攻",1.4)
	return entry()

func restore_view(g):
	var delta=entry()-perch()
	g.yaw=atan2(-delta.x,-delta.z)
	g.pitch=clampf(asin(delta.normalized().y)-.075,-.36,-.057)
