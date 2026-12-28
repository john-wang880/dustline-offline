extends RefCounted

const ID="quarry"
const Shape=preload("res://arenas/quarry_shape.gd")
const GAPS=[
	[Vector3(-2.24,3.65,9.6),Vector3(2.14,4.11,9.6)],
	[Vector3(20.82,4.85,-5.96),Vector3(16.55,4.29,-5.96)],
	[Vector3(13.69,4.29,-5.96),Vector3(9.4,4.72,-5.96)],
	[Vector3(-10.89,3.56,-16.91),Vector3(-6.69,4.72,-16.91)]]
const DRILLS=[
	{"title":"锯木厂箱阵","start":Vector3(-15.7,.04,24.26),"heights":[1.22,2.44,3.65],"centers":[19.86,17.01,12.67],
	 "hint":"从木箱连跳上楼，断桥就在右手边"},
	{"title":"排水房窄箱","start":Vector3(-13.41,.04,-4.58),"heights":[1.19,2.41,3.56],"centers":[-8.88,-11.64,-14.57],
	 "runways":[Vector3(-13.41,1.19,-8.71),Vector3(-13.41,2.41,-11.356)],
	 "hint":"贴着窄铁箱的中线起跳，落稳后再转向矿井"},
	{"title":"起重机高箱","start":Vector3(24.4,.04,6.86),"heights":[1.72,3.44,4.85],"centers":[2.21,-.7,-3.81],
	 "hint":"跳起后按住 Ctrl 收腿，踩着两层高箱跳上机房"}]

const TITLE="雾岭矿场"
const CRAWL=[Vector3(-5.3,0,1.844),Vector3.BACK,2.797,1.317,1.577]
const EXTENTS=Vector2(28.,25.8)
const LABELS=[["锯木厂",-15.,11.62],["断桥",-.38,9.48],["车库",12.84,10.69],["东机房",23.54,-5.21],
	["吊盘",15.21,-6.02],["破碎站",6.28,-5.66],["井架",-2.76,-16.52],["排水房",-12.9,-16.39],
	["西库",-22.07,-8.62],["水渠",-5.48,1.74],["道口",1.38,1.32],["南货场",.24,19.23],["东仓",18.76,19.73]]
const GALLERY=[Vector3(-.418,0,18.48),Vector3(6.3,0,13.1),Vector3(4.88,4.11,9.4)]
const CAMERA=Vector3(-.43,1.14,22.394)
const START=[
	Vector3(.44,0,22.29),Vector3(-11.76,0,22.62),Vector3(-20.84,0,20.12),Vector3(15.14,0,15.62),
	Vector3(24.41,0,6.38),Vector3(-9.07,0,-13.72),Vector3(-4.68,0,-23.07),Vector3(20.67,0,-15.12),
	Vector3(-18.69,0,-3.48),Vector3(10.41,0,-.57),Vector3(-16.742,0,-21.69),Vector3(3.64,0,-12.23)]
const POSTS=[
	START[0],Vector3(-14.44,3.65,12.87),Vector3(-17.87,3.65,9.7),Vector3(11.91,4.11,10.53),
	Vector3(21.65,4.85,-3.53),Vector3(-11.77,3.56,-15.41),Vector3(-3.46,4.72,-17.34),
	Vector3(8.276,4.72,-17.58),Vector3(-3.38,3.65,9.64),Vector3(6.54,4.72,-5.79),
	Vector3(-12.56,3.56,-18.84),Vector3(6.26,4.72,-11.39)]
const OPENINGS=[
	{1:Vector3(-11.44,3.65,9.66),3:Vector3(5.07,4.11,9.58)},
	{7:Vector3(7.26,4.72,-15.42),9:Vector3(15.176,4.29,-5.978)},
	{4:Vector3(24.39,4.85,-7.22),8:Vector3(-11.64,3.65,8.42)},
	{3:Vector3(4.34,4.11,9.715),5:Vector3(-3.76,4.72,-15.61),6:Vector3(5.63,4.72,-18.979)}]
const RESERVES=[
	Vector3(-24.16,0,-22.75),Vector3(24.,0,-23.),Vector3(-14.24,0,24.37),Vector3(24.37,0,23.68),
	Vector3(-11.07,0,-1.87),Vector3(8.69,0,13.618),Vector3(-21.919,0,5.223),Vector3(-1.617,0,-4.583),
	Vector3(.663,0,15.711),Vector3(16.067,0,-2.6),Vector3(18.84,0,-7.772),Vector3(-1.713,0,-21.329)]
const AMMO=[Vector3(-17.43,3.65,12.44),Vector3(4.171,4.11,9.47),Vector3(24.64,4.85,-4.471),
	Vector3(-12.917,3.56,-16.82),Vector3(6.713,4.72,-14.79),Vector3(-19.38,0,.44),Vector3(4.671,0,-.69)]
const CACHE=[Vector3(.74,0,5.45),Vector3(-11.147,3.65,9.616),Vector3(13.42,4.11,11.614),
	Vector3(6.219,4.72,-6.39),Vector3(-3.628,4.72,-16.524),Vector3(-17.747,0,-12.926)]
const STATIONS=[
	["锯木厂",Vector3(-15.7,3.65,12.67),"木箱",DRILLS[0].start,"木坡",Vector3(-16.51,0,-3.736)],
	["排水房",Vector3(-13.41,3.56,-15.81),"窄箱",DRILLS[1].start,"西梯",Vector3(-19.291,0,-14.28)],
	["东机房",Vector3(24.4,4.85,-4.49),"高箱",DRILLS[2].start,"北梯",Vector3(24.643,0,-13.616)],
	["断桥东端",Vector3(3.13,4.11,9.6),"断桥",Vector3(-6.39,3.65,9.6),"车库",Vector3(12.841,4.11,9.6)],
	["吊盘",Vector3(15.142,4.29,-5.95),"机房",Vector3(21.265,4.85,-5.96),"破碎站",Vector3(6.256,4.72,-5.96)],
	["井架",Vector3(-4.657,4.72,-16.997),"排水房",Vector3(-13.474,3.56,-16.915),"输送线",Vector3(5.24,4.72,-17.045)]]
const LANES=[
	["断桥西端","南货场","盯住断桥缺口，留意身后木坡。压力大时回撤到锯木厂。","走西坡或借东边车库上桥，从断面起跳。"],
	["井架","道口北","排水房和输送线都有人来，绕着支柱换位。","沿东坡进井架，或绕到北墙爬梯。"],
	["东机房","东巷","守住高箱，注意北梯，可经吊盘撤往破碎站。","跳上木箱直冲机房，或从北梯包抄。"],
	["破碎站","铁路南口","守好南梯和吊盘，随时准备撤往井架。","从梯口佯攻，或者从井架沿输送线进攻。"]]
const TEAMS=[
	[Vector3(-2.49,3.65,9.62),POSTS[1],POSTS[6],POSTS[4]],
	[Vector3(-3.46,4.72,-15.451),POSTS[5],POSTS[9],POSTS[3]],
	[Vector3(24.51,4.85,-3.45),POSTS[2],POSTS[7],POSTS[9]],
	[Vector3(5.717,4.72,-4.859),POSTS[1],POSTS[6],POSTS[4]]]
# Starts, release ticks and alternate guard posts for rooftop assaults.
const LEAPS=[
	{"name":"车库","start":Vector3(10.53,4.11,9.6),"release":10},
	{"name":"排水房","start":Vector3(-15.126,3.56,-17.94),"release":9,"relocate":[1,8]},
	{"name":"吊盘","start":Vector3(13.32,4.29,-6.83),"release":7,"relocate":[3,6]},
	{"name":"五号厂房","start":Vector3(6.82,4.72,-17.58),"release":11}]
const FIRST=[START[0],RESERVES[7],Vector3(21.589,0,6.742),Vector3(1.082,0,4.637)]
# moves: heading, takeoff coordinate and optional turn-in point.
# runways: standing restart for each intermediate landing, in metres.
const COURSES=DRILLS+[
	{"title":"断桥飞渡","start":Vector3(-3.784,.04,20.722),"heights":[1.22,2.44,3.65,4.11],
	 "xs":[-3.784,-3.784,-3.784,2.78],"centers":[16.322,13.322,9.81,9.6],
	 "bounds":[Vector2(1.183,1.43),Vector2(1.183,1.466),Vector2(1.221,1.614),Vector2(1.683,1.693)],
	 "moves":[[0.,18.61],[0.,15.964],[0.,13.35],[-PI*.5,-1.686,9.83]],
	 "runways":[Vector3(-3.784,1.22,16.322),Vector3(-3.784,2.44,13.322),Vector3(-3.784,3.65,9.6)],
	 "directions":["沿七号箱的中线向前跳","连跳到第二层七号箱","保持方向，起跳落到西桥","向右转，在黄黑条纹处起跳跨过断桥"]},
	{"title":"吊盘接力","start":Vector3(21.622,4.89,-5.96),"yaw":PI*.5,"heights":[4.29,4.72],
	 "xs":[15.565,8.753],"centers":[-5.96,-5.96],
	 "bounds":[Vector2(1.946,1.784),Vector2(1.589,1.77)],
	 "moves":[[PI*.5,20.594],[PI*.5,13.402]],"runways":[Vector3(15.565,4.29,-5.96)],
	 "directions":["从机房西侧跳到吊盘中间","沿木板向西，别撞上吊索，跳到破碎站"]},
	{"title":"井架高跳","start":Vector3(-13.82,3.6,-17.43),"yaw":-PI*.5,"heights":[4.72,5.959,4.72],
	 "xs":[-6.561,2.17,7.642],"centers":[-17.43,-17.924,-17.43],
	 "bounds":[Vector2(1.132,1.49),Vector2(1.143,1.11),Vector2(2.084,1.74)],
	 "moves":[[-PI*.5,-10.376],[-PI*.5,-1.414],[-PI*.5,2.342]],
	 "runways":[Vector3(-6.561,4.72,-17.43),Vector3(1.93,5.959,-17.43)],
	 "directions":["从排水房东沿跳上井架，瞄准两根立柱之间","沿井架顶层加速，跳到木箱上","从箱顶向东起跳，落在五号厂房顶部"]}]

static func location(p:Vector3):
	if p.z>15.28: return "东仓" if p.x>13. else "南货场"
	if p.z>6.42 and p.x< -9.94: return "锯木厂"
	if p.z>6.35 and p.x>9.36: return "车库"
	if p.z>7.76 and p.z<11.43: return "断桥" if p.y>3.03 else "桥下道口"
	if p.x>19.83 and p.z> -10.45 and p.z< -1.9: return "东机房"
	if p.z< -13.67:
		if p.x< -9.: return "排水房"
		if p.x>10.38: return "东坡"
		return "井架" if p.y>4.1 else "井底"
	if p.z< -3.367:
		if p.x>12.52: return "吊盘" if p.y>3.73 else "东巷"
		if p.x>2.34: return "破碎站" if p.z> -7.9 else "输送线"
		if p.x< -16.38: return "西库"
		return "道口北"
	if p.x< -3.21 and p.x> -7.75 and p.z> -1.27 and p.z<5.: return "水渠"
	return "铁路道口"
