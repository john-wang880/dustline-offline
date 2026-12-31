extends RefCounted

const Paint=preload("res://front.gd")
const ROWS=[
	["W A S D","移动","左键 / 右键","射击 / 狙击 4×、8×、关镜或重击"],
	["Ctrl","蹲下，空中收腿","1 / 2 / 3","主武器 / 副武器 / 近战"],
	["空格","跳跃，按住可连跳","Q / 滚轮","切回上把 / 轮换武器"],
	["B","更换背包和武器","R","换弹，双刃可切换形态"],
	["M / 滚轮","按住查看地图 / 切换楼层","4 / 5 / G","取出投掷物，松开左远投、右近投"],
	["Tab / Esc","按住看积分榜 / 暂停","F / E","发动技能 / 变身或注射解药"],
	["F11","切换全屏","H / V","领用金箱武器 / 英雄切换刀剑"]
]

static func draw(h,g):
	var p=h.pane("操作说明",1012,676)
	var x=p.x
	var y=p.y
	h.icon("close",x+956,y+52,h.RED if h.button("close",x+934,y+31,44,44) else h.WHITE)
	h.txt("F2 对局设置    - / + 灵敏度    按住右键连续使用刺刀或枪托",x+900,y+51,16,Paint.GOLD,1.)
	h.line(x+494,y+116,x+494,y+380,Paint.EDGE)
	for i in ROWS.size():
		for side in 2:
			var xx=x+44+side*474
			var yy=y+128+i*40
			Paint.panel(h,xx,yy-15,111,32,Color("2f485b"),Color("17293a"),Paint.EDGE,4.)
			h.txt(ROWS[i][side*2],xx+55,yy-1,16,Paint.LITE,.5)
			Paint.fit(h,ROWS[i][side*2+1],xx+129,yy-1,17,310,h.TEXT)
	h.line(x+40,y+405,x+972,y+405,Paint.EDGE)
	var lines=[
		["开局","大厅可调开局变异体总数（含 1 名母体）。第 15 秒变身。F2 设置，F3 控制台。",h.TEXT],
		["人类","个人防抓血清每回合挡 5 次爪击，仅限你本人。绿箱直接补满弹匣和备弹。",Paint.FROST],
		["备弹","两种变异战默认带齐弹匣。枪种加 1 至 2 匣，变异弹匣与模式各加 1 匣。G11 门神默认 500 发。",Paint.FROST],
		["变异体","普通变异体感染回血，母体无此效果。刀剑、枪托、刺刀击杀使对方本回合出局。",Paint.EMBER],
		["经典","每次感染令幸存者攻击力 +%d%%。击杀或助攻加 10%%，刀杀加 20%%。满 250%% 按 E 变身。"%g.rules.infection_bonus,Paint.GOLD],
		["终极","普通变异体挠中可获解药。15 秒内按 E，2 秒后恢复人类。已注射即使被刀杀也能返回。",Paint.GOLD],
		["终局","终极变异最后 45 秒停用解药，人类和母体按 E 变身。终极母体按 2 切到双束射线。",Paint.GOLD]
	]
	for i in lines.size():
		var yy=y+433+i*34
		var row=lines[i]
		h.cut(x+44,yy-10,5,20,row[2],2.)
		h.txt(row[0],x+63,yy-1,17,row[2])
		Paint.fit(h,row[1],x+158,yy-1,17,814,h.WHITE)
