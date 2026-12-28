extends RefCounted

const ID="pass"
const Shape=preload("res://arenas/pass_shape.gd")
const GAPS=[
	[Vector3(-15.78,3.65,9.09),Vector3(-20.07,4.2,9.09)],
	[Vector3(-19.83,3.56,-9.32),Vector3(-15.66,4.92,-9.32)],
	[Vector3(10.5,4.92,-9.87),Vector3(14.8,4.22,-9.87)],
	[Vector3(15.66,4.22,-6.82),Vector3(15.66,4.52,-2.41)],
	[Vector3(15.66,4.52,2.66),Vector3(15.66,4.85,7.02)]]
const DRILLS=[
	{"title":"关栈木箱","start":Vector3(-10.4,.04,22.05),"heights":[1.22,2.44,3.65],"centers":[17.65,14.8,10.46],
	 "hint":"朝木箱小跑，连续起跳三次，上关栈屋顶"},
	{"title":"西哨窄箱","start":Vector3(-22.12,.04,1.82),"heights":[1.19,2.41,3.56],"centers":[-2.48,-5.24,-8.17],
	 "hint":"对准绿箱中线，跳上西哨后朝右看石桥"},
	{"title":"盐仓高箱","start":Vector3(14.6,.04,21.12),"heights":[1.72,3.44,4.85],"centers":[16.47,13.56,10.45],
	 "hint":"起跳后按住 Ctrl 收腿，蹬两层高箱上盐仓"}]

const TITLE="白砾关城"
const CRAWL=[Vector3(-7.453,0,-.865),Vector3.RIGHT,2.65,1.279,1.596]
const EXTENTS=Vector2(26.,23.65)
const LABELS=[["西哨",-21.65,-9.4],["石桥",-3.22,-9.7],["北关",-1.6,-17.2],["东哨",16.5,-9.31],
	["木棚",15.84,.2],["盐仓",14.23,9.26],["关栈",-11.42,9.21],["检货廊",-21.64,7.21],
	["矮洞",-7.45,-.81],["中庭",1.61,.62],["南货道",-.54,17.83],["盐巷",22.45,11.89]]
const GALLERY=[Vector3(-.47,0,17.6),Vector3(6.13,0,14.56),Vector3(14.41,4.85,9.14)]
const CAMERA=Vector3(-.514,1.158,21.5)
const START=[
	Vector3(.36,0,20.73),Vector3(-4.62,0,21.12),Vector3(-19.23,0,14.48),Vector3(18.1,0,21.35),
	Vector3(22.31,0,-6.1),Vector3(-17.63,0,-6.33),Vector3(-3.1,0,-15.26),Vector3(13.54,0,-18.82),
	Vector3(-22.1,0,1.88),Vector3(9.12,0,1.54),Vector3(-9.1,0,-5.19),Vector3(-2.64,0,6.34)]
const POSTS=[
	START[0],Vector3(-9.21,3.65,10.48),Vector3(-21.69,4.2,10.2),Vector3(16.81,4.85,10.31),
	Vector3(17.65,4.22,-7.98),Vector3(-21.73,3.56,-9.36),Vector3(-6.21,4.92,-10.38),
	Vector3(8.47,4.92,-9.72),Vector3(-12.94,3.65,8.29),Vector3(15.83,4.52,.08),
	Vector3(-13.7,4.92,-9.87),Vector3(1.13,0,2.82)]
const OPENINGS=[
	{1:Vector3(-13.8,3.65,11.65),8:Vector3(-19.89,4.2,5.34)},
	{4:Vector3(15.34,4.22,-10.95),6:Vector3(-.76,4.92,-8.94)},
	{2:Vector3(-20.75,4.2,4.12),11:Vector3(11.96,4.85,9.7)},
	{7:Vector3(3.19,4.92,-9.32),10:Vector3(-12.21,4.92,-10.68)}]
const RESERVES=[
	Vector3(-22.7,0,-20.82),Vector3(22.16,0,-21.),Vector3(-13.83,0,21.58),Vector3(22.78,0,20.69),
	Vector3(-.89,0,-3.74),Vector3(-16.41,0,3.26),Vector3(8.91,0,10.64),Vector3(.17,0,-18.35),
	Vector3(-16.98,0,-20.94),Vector3(-1.86,0,13.78),Vector3(10.21,0,-4.61)]
const AMMO=[Vector3(-14.2,3.65,9.23),Vector3(1.03,0,-8.58),Vector3(15.66,4.85,7.56),
	Vector3(-21.821,3.56,-11.28),Vector3(4.29,4.92,-8.72),Vector3(6.86,0,15.07),Vector3(-13.76,0,-3.15)]
const CACHE=[Vector3(1.56,0,3.73),Vector3(-10.18,4.92,-9.45),Vector3(13.28,4.85,10.04),
	Vector3(-22.04,4.2,6.17),Vector3(-9.68,0,-18.2),Vector3(16.03,4.52,-1.14)]
const STATIONS=[
	["关栈",Vector3(-11.72,3.65,10.62),"木箱",DRILLS[0].start,"石阶",Vector3(-13.27,0,-3.67)],
	["西哨",Vector3(-22.12,3.56,-8.32),"绿箱",DRILLS[1].start,"北坡",RESERVES[0]],
	["盐仓",Vector3(14.6,4.85,9.63),"高箱",DRILLS[2].start,"东梯",Vector3(23.73,0,10.41)],
	["东哨",Vector3(15.832,4.22,-9.23),"木棚",Vector3(15.66,4.52,1.62),"石桥",Vector3(6.126,4.92,-9.95)],
	["石桥西",Vector3(-14.27,4.92,-9.41),"西哨",Vector3(-21.94,3.56,-9.32),"桥中",Vector3(-6.12,4.92,-9.542)],
	["检货廊",Vector3(-21.62,4.2,9.159),"关栈",Vector3(-12.424,3.65,9.09),"南梯",Vector3(-22.2,0,16.193)]]
const LANES=[
	["关栈屋顶","南货道","守住木箱上沿，背后有石阶，遇袭可向西跳到检货廊。","绕到东侧爬梯，或踩木箱冲上关栈。"],
	["双拱石桥","中庭","守桥时注意两头的跳点，蹲在矮墙后换弹。","走北坡或由桥柱的梯子上桥，留意桥沿。"],
	["盐仓","盐巷","小心南侧高箱，向北可连续跳过木棚到东哨。","从盐巷爬梯，也可趁守卫换弹跳上南侧高箱。"],
	["西哨","西墙下","绿箱正面来人时，别把背后的石坡让出去。","从绿箱直上，或在北坡加速绕后。"]]
const TEAMS=[
	[Vector3(-10.4,3.65,11.71),POSTS[2],POSTS[10],POSTS[9]],
	[Vector3(.57,4.92,-8.65),POSTS[1],POSTS[5],POSTS[4]],
	[Vector3(17.36,4.85,11.12),POSTS[2],POSTS[6],POSTS[4]],
	[Vector3(-21.94,3.56,-7.72),POSTS[8],POSTS[10],POSTS[3]]]
# One high approach per defender. The runner starts still, builds
# speed for 13 ticks and releases forward this many ticks after jumping.
# A replacement guard keeps the high spawn clear without moving the post.
const LEAPS=[
	{"name":"检货廊","start":Vector3(-23.352,4.2,10.13),"release":10,"relocate":[1,5]},
	{"name":"矮洞顶","start":Vector3(-8.198,2.43,-.113),"release":19},
	{"name":"木棚","start":Vector3(15.39,4.52,-1.49),"release":12,"relocate":[3,7]},
	{"name":"石桥","start":Vector3(-8.54,4.92,-10.65),"release":11,"relocate":[2,4]}]
const FIRST=[RESERVES[2],Vector3(.44,0,4.47),START[3],START[8]]
# moves: heading, takeoff coordinate and optional turn-in point.
# runways: standing restart for each intermediate landing, in metres.
const COURSES=DRILLS+[
	{"title":"盐仓折桥","start":Vector3(15.66,4.89,10.04),"heights":[4.52,4.22,4.92],
	 "xs":[15.66,15.66,10.14],"centers":[1.76,-8.28,-9.39],
	 "bounds":[Vector2(1.89,1.64),Vector2(1.71,2.26),Vector2(1.24,1.962)],
	 "moves":[[0.,6.68],[0.,-2.64],[PI*.5,14.36,-9.08]],
	 "runways":[Vector3(15.66,4.52,1.76),Vector3(16.81,4.22,-9.32)],
	 "directions":["跑到盐仓北沿，越过巷子跳上木棚","沿棚顶跑向北沿，跳向东哨","跑到屋顶中间再左转，从西侧跳上石桥"]},
	{"title":"西哨穿桥","start":Vector3(-22.12,3.6,-9.46),"yaw":-PI*.5,"heights":[4.92,6.1,4.92,4.22],
	 "xs":[-15.674,-3.72,1.86,15.66],"centers":[-9.46,-9.35,-9.46,-9.46],
	 "bounds":[Vector2(.982,1.747),Vector2(.941,.934),Vector2(2.22,1.33),Vector2(1.74,2.31)],
	 "moves":[[-PI*.5,-19.264],[-PI*.5,-7.4],[-PI*.5,-3.51],[-PI*.5,10.67]],
	 "runways":[Vector3(-15.46,4.92,-9.46),Vector3(-4.1,6.1,-9.46),Vector3(1.86,4.92,-9.46)],
	 "directions":["贴近台沿再跳，越过第一道高差","沿桥面向东跑，提前起跳上木箱","从箱顶往前跳，落在两段矮墙之间","跑至石桥尽头，跳到东哨"]},
	{"title":"检货廊落跳","start":Vector3(-13.,3.69,9.09),"yaw":PI*.5,"heights":[4.2,5.48,1.19,2.41,3.56],
	 "xs":[-20.54,-23.06,-22.12,-22.12,-22.12],"centers":[9.09,4.27,-2.48,-5.24,-8.17],
	 "bounds":[Vector2(1.481,1.86),Vector2(.943,.902),Vector2(.971,1.223),Vector2(.937,1.27),Vector2(1.37,1.916)],
	 "moves":[[PI*.5,-16.16],[0.,7.832,-22.327],[0.,4.514],[0.,-2.35],[0.,-5.18]],
	 "runways":[Vector3(-22.68,4.2,9.09),Vector3(-22.664,5.48,4.706),Vector3(-22.36,1.19,-2.48),Vector3(-22.36,2.41,-5.24)],
	 "directions":["从关栈跳到检货廊顶","到廊顶中间右转，跳上绿色军箱","对准下方窄箱，起跳后一直按住前进","落稳后往前跳，登上第二层窄箱","最后一跳，落上西哨"]}]

static func location(p:Vector3):
	if p.z>13.03: return "南货道"
	if p.x< -18.94:
		if p.z< -6.5: return "西哨"
		if p.z>1.82: return "检货廊" if p.y>3.74 else "检货廊下"
		return "西墙下"
	if p.x>19.99: return "盐巷"
	if p.z< -12.1: return "北关"
	if p.z< -6. and p.x>13.6: return "东哨"
	if p.z< -7.38: return "双拱石桥" if p.y>4.32 else "桥下"
	if p.z>6. and p.x< -6.94: return "关栈"
	if p.x>10.07 and p.z>6.15: return "盐仓"
	if p.x>13.42 and p.x<17.92 and absf(p.z)<3.58: return "木棚" if p.y>3.85 else "木棚下"
	if p.x< -4.52 and p.x> -10.53 and absf(p.z+.87)<2.27: return "矮洞" if p.y<2. else "矮洞顶"
	return "中庭"
