extends RefCounted
# Redwater dry dock. The long axes are streets. Traverse the western roofs
# across the bridge or take the parallel jumps along the freighter's deck.
const ID="harbor"
const TITLE="赤湾船坞"
const Shape=preload("res://arenas/harbor_shape.gd")
const EXTENTS=Vector2(42.,32.)
const CRAWL=[Vector3(-13.,0.,3.9),Vector3.RIGHT,2.65,1.279,1.596]
const GAPS=[
	[Vector3(-20.69,3.65,18.7),Vector3(-24.92,4.2,18.7)],
	[Vector3(-30.13,3.56,-4.25),Vector3(-25.91,4.92,-4.25)],
	[Vector3(-10.69,4.92,-4.25),Vector3(-6.29,4.22,-4.25)],
	[Vector3(22.67,4.85,17.93),Vector3(26.91,4.52,17.93)],
	[Vector3(30.21,4.52,12.7),Vector3(30.21,4.22,8.3)],
	[Vector3(30.21,4.22,3.7),Vector3(30.21,4.92,-.51)],
	[Vector3(27.84,4.92,-2.59),Vector3(22.63,4.85,-2.59)]]
const LABELS=[["海关仓",-15.42,18.51],["西货台",-28.86,14.27],["引航站",-33.08,-4.982],
	["信号桥",-18.12,-4.21],["检修道",-13.,3.93],["候船厅",-2.,-19.95],["栈桥",-4.31,-10.44],
	["船楼",17.56,5.84],["后甲板",18.02,16.43],["船首",17.56,-13.23],["东吊台",30.21,15.98],
	["蓝箱",30.21,5.94],["转运台",30.21,-2.77],["装卸道",.23,13.1],["海堤",16.31,-28.52],
	["中场",.76,-1.61],["北货区",-24.98,-18.45]]
const CAMERA=Vector3(.23,1.16,26.87)
const GALLERY=[Vector3(.23,0,22.97),Vector3(5.91,0,19.16),Vector3(19.51,4.85,14.88)]
const START=[
	Vector3(.26,0,26.83),Vector3(-20.57,0,26.31),Vector3(-36.09,0,21.06),Vector3(19.76,0,28.72),
	Vector3(33.,0,23.49),Vector3(-36.54,0,4.52),Vector3(-9.71,0,-27.29),Vector3(-34.34,0,-16.92),
	Vector3(7.52,0,-13.16),Vector3(36.57,0,-6.83),Vector3(-20.54,0,5.34),Vector3(5.35,0,4.62)]
const POSTS=[
	START[0],Vector3(-15.74,3.65,18.7),Vector3(-28.52,4.2,14.47),Vector3(18.,4.85,17.93),
	Vector3(30.21,4.52,15.27),Vector3(-33.1,3.56,-4.25),Vector3(-1.34,4.22,-18.49),
	Vector3(-22.59,4.92,-4.31),Vector3(17.16,4.85,-13.03),Vector3(30.21,4.92,-2.1),
	Vector3(-4.49,4.22,-5.3),Vector3(18.21,8.13,5.09)]
const OPENINGS=[
	{1:Vector3(-18.35,3.65,17.04),7:Vector3(-11.84,4.92,-3.41)},
	{4:Vector3(30.6,4.22,6.24),6:Vector3(-9.31,4.22,-19.714)},
	{3:Vector3(13.47,4.85,15.85),9:Vector3(28.27,4.92,-4.3)},
	{2:Vector3(-30.24,4.2,18.36),10:Vector3(-4.74,4.22,-11.67)}]
const RESERVES=[
	Vector3(-38.54,0,8.27),Vector3(38.56,0,24.41),Vector3(35.34,0,-29.42),Vector3(-36.34,0,-29.11),
	Vector3(-20.73,0,-9.94),Vector3(-13.71,0,-13.87),Vector3(5.42,0,14.37),Vector3(10.9,0,-23.78),
	Vector3(39.13,0,4.97),Vector3(-7.22,0,23.72),Vector3(-3.1,0,-27.9),Vector3(-19.91,0,25.3),
	Vector3(8.6,0,7.21),Vector3(26.71,0,10.4),Vector3(23.8,0,-21.63),Vector3(-29.49,0,-23.43),
	Vector3(-25.47,0,6.36),Vector3(1.21,0,-8.37),Vector3(-9.51,0,1.59),Vector3(23.31,0,25.39)]
const AMMO=[
	Vector3(-19.44,3.65,18.13),Vector3(-33.26,3.56,-6.43),Vector3(-30.08,4.2,17.97),
	Vector3(31.53,4.22,6.23),Vector3(15.24,4.85,1.79),Vector3(22.,4.85,-12.01),
	Vector3(-6.13,4.22,-20.64),Vector3(-20.22,4.92,-5.27),Vector3(4.57,0,17.17),
	Vector3(-9.32,0,4.15),Vector3(28.24,0,-14.29)]
const CACHE=[
	Vector3(-10.76,3.65,19.72),Vector3(20.38,4.85,16.49),Vector3(-13.94,4.92,-3.11),
	Vector3(-4.92,4.22,-10.42),Vector3(31.41,4.52,17.61),Vector3(-33.53,3.56,-3.37),
	Vector3(9.34,0,-11.59),Vector3(-30.17,0,13.98)]
const DRILLS=[
	{"title":"海关跳箱","start":Vector3(-14.,.04,29.6),"heights":[1.22,2.44,3.65],"centers":[25.2,22.35,18.31],
	 "hint":"对准 A 箱，连续三跳登上海关仓顶"},
	{"title":"引航窄箱","start":Vector3(-33.,.04,5.82),"heights":[1.19,2.41,3.56],"centers":[1.52,-1.24,-4.17],
	 "hint":"沿绿箱中线起跳，登顶后右转看信号桥"},
	{"title":"船尾登舰","start":Vector3(18.,.04,28.93),"heights":[1.72,3.44,4.85],"centers":[24.28,21.37,18.26],
	 "hint":"按住前进，起跳后按 Ctrl 收腿，连跳登上甲板"}]
const STATIONS=[
	["海关仓",Vector3(-14.,3.65,18.67),"木箱",DRILLS[0].start,"北阶",Vector3(-18.08,0,6.67)],
	["引航站",Vector3(-33.,3.56,-4.32),"窄箱",DRILLS[1].start,"信号桥",Vector3(-22.77,4.92,-4.25)],
	["后甲板",Vector3(18.,4.85,17.65),"高箱",DRILLS[2].start,"东吊台",Vector3(30.21,4.52,17.93)],
	["前甲板",Vector3(20.04,4.85,-2.59),"转运台",Vector3(30.21,4.92,-2.59),"船首",Vector3(20.04,4.85,-13.03)],
	["栈桥",Vector3(-5.,4.22,-4.25),"信号桥",Vector3(-14.3,4.92,-4.25),"候船厅",Vector3(-4.75,4.22,-16.79)],
	["西货台",Vector3(-30.4,4.2,11.29),"海关仓",Vector3(-16.1,3.65,18.7),"南梯",Vector3(-28.84,0,30.15)]]
const LANES=[
	["海关仓","南货道","箱堆和北阶都能上屋顶，西货台能跳过来。","沿木箱直上，或者趁换弹从北侧台阶绕后。"],
	["引航站","西码头","盯住东边的信号桥，北阶失守就向西撤。","沿北阶登顶，或从绿箱直冲守卫。"],
	["后甲板","船尾","高箱和东吊台两面来人时，退向船楼上的指挥室。","从船尾高箱或西侧舷梯上甲板。"],
	["蓝箱","海堤","两端都能跳过来。蹲下听东侧钢梯的脚步声。","东边有钢梯，南北两侧也能起跳。"]]
const TEAMS=[
	[POSTS[1],POSTS[5],POSTS[6],POSTS[4]],
	[POSTS[5],POSTS[1],POSTS[4],POSTS[6]],
	[POSTS[3],POSTS[2],POSTS[8],POSTS[7]],
	[Vector3(30.21,4.22,7.79),POSTS[7],POSTS[6],POSTS[8]]]
const LEAPS=[
	{"name":"西货台","start":Vector3(-28.57,4.2,18.7),"release":10},
	{"name":"信号桥","start":Vector3(-20.1,4.92,-4.25),"release":11},
	{"name":"东吊台","start":Vector3(30.85,4.52,17.93),"release":12},
	{"name":"转运台","start":Vector3(30.21,4.92,-5.12),"release":10}]
const FIRST=[Vector3(-17.41,0,30.04),Vector3(-35.74,0,6.66),Vector3(21.56,0,29.61),Vector3(40.56,0,5.77)]
const COURSES=DRILLS+[
	{"title":"东舷四连跳","start":Vector3(19.63,4.89,17.92),"yaw":-PI*.5,"heights":[4.52,4.22,4.92,4.85],
	 "xs":[27.74,30.21,30.21,21.83],"centers":[17.92,7.24,-1.12,-2.59],
	 "bounds":[Vector2(1.63,1.84),Vector2(1.94,1.87),Vector2(2.33,1.52),Vector2(1.62,1.41)],
	 "moves":[[-PI*.5,23.546],[0.,11.76,30.21],[0.,2.82],[PI*.5,26.96,-2.59]],
	 "runways":[Vector3(30.21,4.52,17.92),Vector3(30.21,4.22,7.49),Vector3(30.21,4.92,-2.59)],
	 "directions":["向右舷跑，从黄线跳到东吊台","向左转，越过北沿跳上蓝箱","沿蓝箱中线向前跳到转运台","向左转，从西沿跳回甲板"]},
	{"title":"信号桥接力","start":Vector3(-33.,3.6,-4.25),"yaw":-PI*.5,"heights":[4.92,6.1,4.92,4.22],
	 "xs":[-25.67,-16.6,-11.87,-5.87],"centers":[-4.25,-4.25,-4.25,-4.25],
	 "bounds":[Vector2(1.13,1.747),Vector2(1.04,.964),Vector2(2.21,1.65),Vector2(1.56,1.86)],
	 "moves":[[-PI*.5,-29.264],[-PI*.5,-20.28],[-PI*.5,-16.41],[-PI*.5,-9.88]],
	 "runways":[Vector3(-25.42,4.92,-4.25),Vector3(-16.98,6.1,-4.25),Vector3(-12.11,4.92,-4.25)],
	 "directions":["从引航站向东起跳，登上信号桥","对准桥上的木箱，提前起跳","从木箱上跳回桥面，注意尽头的缺口","从桥头起跳，落上栈桥南端"]},
	{"title":"西货台折跳","start":Vector3(-17.6,3.69,18.4),"yaw":PI*.5,"heights":[4.2,5.48],
	 "xs":[-25.78,-32.31],"centers":[18.4,10.17],
	 "bounds":[Vector2(1.69,1.61),Vector2(1.02,1.)],
	 "moves":[[PI*.5,-21.66],[0.,13.71,-32.31]],
	 "runways":[Vector3(-32.31,4.2,18.28)],
	 "directions":["从海关仓西沿起跳，越过巷口","跑到平台西边再右转，对准北侧木箱起跳"]}]

static func location(p:Vector3):
	if p.z< -24.: return "海堤"
	if p.z>22.34: return "南货道" if p.x<11. else "船尾货道"
	if p.x< -28.9 and p.z> -8.4 and p.z<5.62: return "引航站"
	if p.x< -23.21 and p.z>7.11: return "西货台" if p.y>3.76 else "西货台下"
	if p.x< -8.24 and p.z>12.: return "海关仓"
	if p.x< -12.94 and p.z< -10.6: return "北货区"
	if p.x< -8.16 and absf(p.z+4.25)<3.21: return "信号桥" if p.y>4.36 else "桥下"
	if p.x< -9.62 and p.x> -16.38 and absf(p.z-3.9)<2.5: return "检修道" if p.y<2. else "检修道顶"
	if p.x< -1.3 and p.x> -8.66 and p.z> -16.5 and p.z< -1.07: return "栈桥" if p.y>3.83 else "栈桥下"
	if p.z< -15.45 and p.x<8.96: return "候船厅"
	if p.x>25.:
		if p.x>35.: return "东海堤"
		if p.z>10.: return "东吊台"
		if p.z>1.61: return "蓝箱"
		if p.z> -7.71: return "转运台"
		return "北泊位"
	if p.x>11.31 and p.z<20.2 and p.z> -19.31:
		if p.y>7.72: return "指挥室"
		if p.z>10.: return "后甲板"
		if p.z>2.: return "船楼"
		if p.z< -10.: return "船首"
		return "前甲板"
	if p.z>6.74: return "装卸道"
	if p.x< -18.: return "西码头"
	return "中场"
