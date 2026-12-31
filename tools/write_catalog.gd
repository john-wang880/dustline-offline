extends SceneTree

# Only the four playable lists are canonical. The other loadout dictionaries
# also contain retired IDs, migration aliases and equipment for special modes.
const Kit=preload("res://loadouts.gd")
const Skills=preload("res://weapon_skills.gd")
const Gold=preload("res://gold_set.gd")
const Secondary=preload("res://secondary_action.gd")
const Blade=preload("res://blade_feedback.gd")
const Slash=preload("res://slash.gd")
const SECTIONS=["主武器","副武器","近战","投掷"]
const FILE="res://docs/equipment.md"
const CUSTOM="res://docs/Custom.txt"
const GUN_COLUMNS=["身 / 头","发/分","弹匣 / 备弹","后备弹匣","装填","档案切换","操作与技能"]
const EDGE_COLUMNS=["轻击","重击","背后轻击","背后重击","重击距离","重击前摇","档案切换","操作与技能"]
const THROW_COLUMNS=["爆心伤害","半径","引信","效果"]
var secondary=Secondary.new()

func pair(hit):
	return "%d / %d"%[hit[0],hit[1]]

func category(item):
	var parts=[item.family]
	if item.hero: parts.append("英雄级")
	if item.gold: parts.append("黄金")
	if item.stats.get("pellets",1)>1: parts.append("%d 丸"%item.stats.pellets)
	return " · ".join(parts)

func controls(id,item):
	var p=item.stats
	if p.effect=="split": return "左、右键分控双枪，双键齐射"
	if item.alt=="cock": return "按住右键待击，再单击左键"
	if item.alt=="brace": return "增强档免预热，右键架枪锁定移动、降低后坐力与散布，再按收起。背包 K 可换经典档，预热 2 秒，换弹 7 秒"
	if item.alt=="warm": return "按住左键预热 2 秒后连发，可按住右键提前预热"
	var notes=["单发" if p.single else "连发"]
	if p.sight=="dual": notes[0]="双持交替连发"
	if p.charge: notes[0]="按住左键蓄力，松开发射"
	if item.alt in Skills.MELEE:
		var timing=secondary.timing(id)
		notes.append("右键%s %s，%.2f 秒命中，%.2f 秒可再出手"%[item.action,pair(item.impact.heavy),timing.x,timing.y])
		if item.alt=="bayonet": notes.append("刺刀范围 %.2f 米"%Secondary.reach(id))
		if Secondary.reload_melee(id): notes.append("换弹中也可用，收招后继续装填")
	elif item.alt=="launcher":
		notes.append("右键下挂榴弹，独立备弹 %d 发"%secondary.limit(id))
		if id=="A083": notes.append("爆心 391，波及 9 米，直击按胸部计算")
	elif item.alt=="scatter":
		notes.append("右键下挂霰弹，独立 %d 发，每发 %d 丸"%[secondary.limit(id),p.attachment.count])
	elif item.alt=="selector":
		notes.append("右键切换三连发")
	elif item.alt=="arrowhead":
		notes.append("右键切换穿透箭和冰霜箭")
	elif item.alt=="rush":
		notes.append("右键狂热，持枪移速提高 40%，持续 2.5 秒")
	elif item.alt=="rage":
		notes.append("右键切换暴怒弹，左键发射")
	elif p.sight=="scope":
		notes.append("右键依次 4×、8×、关镜"+("，开镜测距" if id=="A106" else ""))
		if id=="A117": notes.append("开镜蓄力 %s 秒，最多命中 3 人，满蓄 6 人"%Skills.FOCUS)
		elif p.effect=="heavy": notes.append("最多命中 3 人")
		else: notes.append("开镜最多命中 2 人")
	else:
		notes.append("按住右键开镜" if p.sight=="optic" else "按住右键瞄准")
	if p.effect=="quiet": notes.append("消声")
	if item.ability!="": notes.append("F "+item.ability)
	match id:
		"A048","A056","B014","B020": notes.append("落点爆破")
		"A053","B016": notes.append("红色镭射")
		"A069": notes.append("备弹已含额外一匣")
		"A078": notes.append("每次击杀回填 5 发")
		"A095": notes.append("整盘供弹，黄金 4 件使弹池增至 %d 发，拾取补给回填"%(p.stock+Gold.POOL_UNIT*(4+Gold.personal_pouches(id).size())))
		"A108": notes.append("环形辅助准星")
		"A120": notes.append("爆头击杀回填 2 发")
		"A125": notes.append("满蓄冰箭直击 ×1.58")
		"B019": notes.append("每发复位 %d 秒，末发同步装填"%p.period)
		"B022": notes.append("首次空匣换弹时间缩短 35%")
		"B028": notes.append("松开发射雪球，范围减速，自动补入")
		"B032": notes.append("三连发每组 0.5 秒，换弹 2 秒")
		"B038": notes.append("开火有 6% 概率卡壳，命中有 24% 概率爆炸")
	return "，".join(notes)

func gun_row(id,item):
	var p=item.stats
	# impact is the whole volley. Ballistics divides it across pellets, then
	# resolves the body zone and distance for each pellet that actually lands.
	var damage=pair(item.impact.base)
	if item.impact.has("full"): damage+=" → "+pair(item.impact.full)
	var count=Gold.personal_pouches(id).size()
	var loaded=p.stock+(count*Gold.POOL_UNIT if p.effect=="cell" else 0)
	var reserve=Kit.reserve_limit(id)+(0 if p.effect=="cell" else count*p.stock)
	var rest=reserve%p.stock
	var magazines=str(floori(float(reserve)/p.stock))
	if rest: magazines+=" 余 %d 发"%rest
	var reload_time=str(p.reload)
	if p.effect=="cell": reload_time="免换弹"
	elif p.shell:
		# main.reload_gun adds a single start delay. Later shells use only
		# the per-shell interval, including the last round in an empty gun.
		var step=clampf(p.reload/p.stock,.34,.83)
		reload_time="逐发 "+String.num(step*p.stock+.12,3)
	elif item.reload=="整组补弹": reload_time="整组 "+reload_time
	var actions=controls(id,item)
	var challenge=Gold.challenge(id)
	if challenge!="": actions+="，"+challenge+"（挑战限定）"
	return [damage,str(roundi(60./p.period)),"%d / %d"%[loaded,reserve],magazines,reload_time,str(item.swap),actions]

func blade_action(id,item):
	var p=item.stats
	match id:
		"C032": return "按住左键预热 0.6 秒，每秒锯击 8 次，满电持续 16 秒。停机后 5 秒回满，恢复 20% 可重启，右键重击不耗电"
		"C035": return "R 组合或拆分，烈风充满后右键释放旋风"
		"C038": return "右键龙卷风，环扫并减速四周目标"
	var notes=[{"point":"重击突刺单个目标","pair":"双持，重击单个目标","wide":"大范围横扫","chop":"劈砍","cut":"挥斩"}[p.style]]
	if id in Skills.DEFLECT: notes.append("一闪反击")
	if p.effect=="push": notes.append("重击减速")
	if p.effect=="stun": notes.append("重击眩晕 0.68 秒")
	return "，".join(notes)

func edge_row(id,item):
	var d=item.impact
	return [pair(d.base),pair(d.heavy),pair(d.rear),pair(d.ambush),str(item.stats.reach),str(item.stats.wind),str(item.swap),blade_action(id,item)]

func throw_row(id,item):
	var p=item.stats
	var effect="范围爆破"
	match p.effect:
		"flash": effect="正对爆点时眩晕 2.4 秒，侧面对光时间缩短，背身或隔烟可躲"
		"daze": effect="爆炸附带 0.83 秒眩晕"
		"echo": effect="首响后横跳 0.9 至 3.6 米，间隔 0.42 秒再炸。表列首响，第二响同距离伤害为 65%"
		"bounce": effect="触地或碰墙时反弹更强"
	if id=="D015": effect="触地高弹跳，选中后在背包按 K 可将近爆伤害从 1300 切至 342"
	if id=="D019": effect="松开鼠标即开始计时，越接近爆炸指示环闪动越快"
	if id=="D016": effect="爆炸附带 2.18 秒减速"
	if id=="D017": effect="造成生命伤害时眩晕 0.83 秒，护甲全挡则不会眩晕"
	if id=="D018": effect="范围爆破，计入暗月套装"
	return [str(p.damage),str(p.radius),str(p.fuse),effect]

func table(output,slot):
	var columns=[GUN_COLUMNS,GUN_COLUMNS,EDGE_COLUMNS,THROW_COLUMNS][slot]
	output.append("| 编号 | 名称 | 类别 | "+" | ".join(columns)+" |")
	output.append("|---|---|---|"+"---:|".repeat(columns.size()-1)+"---|")
	for id in Kit.OPTIONS[slot]:
		var item=Kit.ENTRIES[id]
		var row=["`"+id+"`",item.name,category(item)]
		if slot<2: row.append_array(gun_row(id,item))
		elif slot==2: row.append_array(edge_row(id,item))
		else: row.append_array(throw_row(id,item))
		output.append("| "+" | ".join(row)+" |")
	output.append("")

func named(ids):
	var names=[]
	for id in ids: names.append(id+" "+Kit.ENTRIES[id].name)
	return "、".join(names)

func gun_guide(output):
	output.append("**伤害**　每发霰弹按整组计算，表内为近距离全部弹丸命中同一部位的总伤害，类别旁标出弹丸数。每颗单独判定，超过 7 米开始衰减，31 米起保留 38%。箭头前后分别为未蓄力和满蓄伤害。")
	output.append("")
	output.append("**射击**　单发点左键，连发按住左键。射速按基础射击间隔折算。双枪分控时按单手计算伤害和射速，两手各占一半弹量。双持交替时共用弹匣。贯穿目标后伤害递减，墙壁会挡住射击。")
	output.append("")
	output.append("**弹药**　弹匣和备弹都按发计，表中已计入两种变异模式的个人枪种弹匣、变异弹匣和模式加发，未计套装奖励。后备弹匣列出备弹可装满几匣、还余几发。按 `R` 装填。逐发装填列出从空仓到满仓的时间，已包含首发额外的 0.12 秒。有弹后可按左键打断装填。绿色补给箱能补满当前携带的枪械和下挂弹药。")
	output.append("")
	output.append("**枪械副攻击**　右键近战不耗弹，只打最近的一个目标。枪托、刺刀击杀均计为刀杀，正式对局中目标本回合出局。变异体受击只减速，不会被击退。动作名后的数字为身 / 头伤害。命中与下次出手时间均从起手算起。普通刺刀可及 2.54 米，A064 为 2.20 米，枪托 2.21 米，能量刃 3.12 米，近战刀 2.68 米。A051 下挂榴弹的爆心伤害为 610，半径 5.75 米。A083 见表。")
	output.append("")

func main_skills(output):
	output.append("### 充能与发射")
	output.append("")
	for id in ["A097","A113","A120"]:
		var item=Kit.ENTRIES[id]
		var detail={
			"A097":"下一次左键免耗弹，伤害 ×1.85，最多命中 4 人。",
			"A113":"8 秒内本枪射击不耗弹，空仓也能开火。",
			"A120":"停止射击后按 F，打击前方 38 米内一列目标，基础伤害 1100。"
		}[id]
		output.append("- **%s · F %s**　自然充满需 %d 秒，每次命中加 %d%%。%s"%[item.name,item.ability,Skills.CHARGE[id],roundi(Skills.HIT[id]*100),detail])
	output.append("- **%s · 右键狂热**　自然充满需 %d 秒。命中后 1.25 秒内加快充能，效果结束后重新充能。"%[Kit.ENTRIES.A118.name,Skills.CHARGE.A118])
	output.append("- **%s · 右键暴怒模式**　普通命中充能 %d%%，最多存 3 发。每发消耗 1 格能量，射出 5 丸，合计为普通整组伤害的 70%%。命中后每秒灼伤 100，持续 4 秒。"%[Kit.ENTRIES.A121.name,roundi(Skills.HIT.A121*100)])
	output.append("- **%s**　按住左键 1.3 秒蓄满。满蓄穿透箭最多命中 3 人。冰霜箭能范围减速，满蓄直击还会打断目标 0.66 秒。"%named(["A110","A125"]))
	output.append("")
	output.append("### 主武器参数")
	output.append("")

func catalog():
	var hero=0
	var gold=0
	var standard=0
	var total=0
	var links=[]
	for slot in 4:
		links.append("[%s %d 件](#%s)"%[SECTIONS[slot],Kit.OPTIONS[slot].size(),SECTIONS[slot]])
		for id in Kit.OPTIONS[slot]:
			var item=Kit.ENTRIES[id]
			total+=1
			if item.hero: hero+=1
			if item.gold: gold+=1
			if item.base=="": standard+=1
	var out=["# 赤砂防线装备手册",""]
	out.append("背包共 %d 件装备，其中英雄级 %d 件、黄金 %d 件。勾选「只看基础款」可查看 %d 件基础款。"%[total,hero,gold,standard])
	out.append("")
	out.append("　·　".join(links))
	out.append("")
	out.append("- **配装**　按 `B` 打开背包，用 `1` 至 `3` 选背包。`/` 或 `Ctrl+F` 搜索名称、编号或特性。右键卡片收藏，按 `B` 装备。")
	out.append("- **切换**　对局中用 `1` 至 `4` 选择四栏，`5` 选备用投掷物，`Q` 切回上一件装备。「档案切换」仅供参考。实战切刀需 %.2f 秒，切枪和切投掷物至少 0.165 秒，切回同一把枪或刀仍要等上次攻击冷却结束。"%Blade.READY)
	out.append("- **技能范围**　部分档案里限定其他玩法的特技在本作变异战中也能用，例如一闪、烈风、冰霜箭和 D016 的爆炸减速。下表以本作实战规则为准。")
	out.append("- **读表**　以攻击力 100% 的人类对无防护变异体为准。成对伤害依次为身 / 头，爆炸列出中心值。距离用米，时间用秒。")
	out.append("- **战斗强化**　普通人类按 `F` 恢复 45 生命，5.5 秒内射击间隔缩短 22%，装填时间缩短 35%，冷却 22 秒。手持有专属技能的主武器时，`F` 只用于释放该技能。")
	out.append("- **黄金伤害**　30 件黄金装备单件伤害翻倍。24 把狙击枪按射击间隔先乘 1.8 或 2.3，黄金狙击再乘 2。近战爆头再提高 50％，包括刺刀、枪托和轻重刀。下表已经计入这些调整。右键按一下开 4 倍，松开再按开 8 倍，第三次关镜。长按不跳档。")
	out.append("- **黄金套装**　背包内按 G 可补齐黄金套装。单包每件给所有背包主、副武器各加一匣备弹，选最高件数的背包计算，上限四匣。同包两件开启幻影。双持算一件。按 2016 年规则，A125 皓月神弓不计件。`H` 领用的临时枪不计件，也不享受套装备弹。")
	var stock=Kit.GUNS.A127.stock
	var reserve=Kit.reserve_limit("A127")+stock*Gold.personal_pouches("A127").size()
	out.append("- **配装示例**　把 %s放进同一个背包，黄金AK47 的弹匣仍装 %d 发，备弹从 %d 发增至 %d 发。再配 D009 黄金高爆，备弹增加至 %d 发。多个背包取最高件数，可与暗月叠加。换包或拆下套装再装回时，各枪只保留没用完的额外弹药。"%[named(["A127","B006","C003"]),stock,reserve,reserve+3*stock,reserve+4*stock])
	out.append("- **挑战限定**　档案里的战场急救能投放医疗包，强力跳跃提高跳跃高度，撼地震击能击退敌人，狂怒咆哮提高移速和伤害。这四种技能和套装复活仅用于挑战。变异战中，手持黄金主武器按 `F` 仍是战斗强化。")
	out.append("- **暗月套装**　%s。同一背包带 2 件，套装枪械备弹上限各增加一匣。带 3 件，用套装装备击杀触发 4 秒灰烬，套装伤害提高 12%%。集齐 4 件，暗月双鱼伤害再乘 1.72。"%named(Skills.MOON))
	var forms=Skills.FORMS.keys()
	forms.sort()
	out.append("- **潜能外观**　%s。每件武器单独累计击杀，当局前 3 次击杀各解锁一级外观。"%named(forms))
	out.append("")
	for slot in 4:
		out.append("## "+SECTIONS[slot])
		out.append("")
		match slot:
			0:
				gun_guide(out)
				main_skills(out)
			1:
				out.append("数据读法与主武器相同。弹弓和雪球炮按住左键 0.89 秒蓄满。撕裂者每发射出 7 丸，伤害按整组计算。")
				out.append("")
			2:
				out.append("左键轻击，右键重击。每格依次为身 / 头伤害，背后两列已含背击加成。重击距离从视点量到目标上身，轻击距离短 0.4 米。前摇是起手到命中的时间。实战切刀需 %.2f 秒。"%Blade.READY)
				out.append("")
				out.append("- **一闪**　右键重击起手后 0.165 秒内可挡下一次爪击，打断对手，本次反击伤害 ×2.5。")
				out.append("- **夺命双镰**　表列拆分形态。按 `R` 组合成长镰，攻击距离增加 0.72 米，伤害 ×1.48，动作时间延长 22%。烈风自然充满需 24 秒，每次用双镰击杀加 36%。蓄满后重击额外放出 15 米旋风，基础伤害 1320，能让目标减速。旋风保留双镰的潜能和充能奖励。母体疾袭护盾不会被重刀打断，远程烈风击杀加 10 点攻击力，不计斩杀。")
				out.append("- **刀战素材**　用装备编号指定专属音效，如 `Custom/audio/C002/`。详见 [Custom.txt](Custom.txt)。")
				out.append("")
			3:
				out.append("按 `4` 取出所选投掷物，`5` 取出备用闪光弹。如果主选闪光弹，备用为 D003 手雷。每槽一枚，换背包保留消耗，绿色补给箱可补满。")
				out.append("")
				out.append("按住左键准备远投，右键准备近投，松开投出。除悟空高爆从松手开始计时外，其余在离手后开始计时。爆炸伤害随距离衰减，掩体可阻挡爆炸。投掷物档案切换时间均为 %s 秒。"%Kit.ENTRIES[Kit.OPTIONS[3][0]].swap)
				out.append("")
		table(out,slot)
	return "\n".join(out)

func custom_guide():
	return """赤砂防线    本地刀战素材

把自制或获授权使用的文件放进游戏程序旁的 Custom 文件夹。
只想换一把刀的声音时，放一个 WAV 就够了。游戏只在本机读取素材。

快速试用
  1. 将尼泊尔军刀的重击声放到 Custom/audio/C002/heavy.wav。
  2. 回到主菜单，关闭背包和其他面板，按 F8 重新读取。
  3. 查看主菜单右上角的「本地素材开」或「本地素材关」。点击即可切换，
     游戏会保存开关状态。F8 只刷新文件，关闭后需点开才能使用。
  4. 按 B 打开背包，按 / 搜索 C002，回车选中，按 B 装备。
     在对局中按 3 切刀，右键重击。

没有可用文件时，按 F8 后「无本地素材」显示约 3 秒。
如果提示「1 项未载入」等错误，请检查文件格式、大小和时长，再按 F8。

近战音效
  请按下列大小写命名。Custom 首字母大写，常规武器编号用大写 C 和三位数字。
  其他近战编号可在 equipment.md 的「近战」一栏查到。

  Custom/audio/C002/          %s
  Custom/audio/hero_knife/    %s
  Custom/audio/claymore/      %s
  Custom/audio/shared/        所有近战武器共用

  draw.wav      切刀
  light.wav     左键轻击挥出
  heavy.wav     右键重击挥出
  hit.wav       命中目标
  guard.wav     击中护盾
  stamp.wav     斩杀印记出现
  finish.wav    从接触时刻开始的完整斩杀音

  每个音效先找武器专用文件，再找 shared，缺少的音效用内置声音。
  斩杀优先播放 finish.wav，包括 shared 下的同名文件。
  如需自动对齐印记，请省略专用和共用的 finish.wav，分开提供 hit.wav
  与 stamp.wav。游戏会在命中后 %.2f 秒叠加印记音。

  建议使用 16 位单声道 PCM WAV，每段不超过 5 秒、4 MiB。
  切走武器会中断切刀和挥刀声，命中和斩杀音会继续播放。

斩杀印记
  Custom/stamp.png            单张 PNG，建议使用透明背景，图案居中
  Custom/stamp/00.png         或用连续编号的 PNG 做动画，从 00 开始
  Custom/stamp/01.png         最多 60 帧，末帧编号上限为 59

  游戏优先读可用的 stamp.png。动画遇到缺号或无效帧就停止读取。
  命中后 %.2f 秒显示印记，在 %.2f 秒内按顺序播完所有帧。
  每张 PNG 不超过 16 MiB，每边最多 4096 像素，所有帧合计不超过
  16,777,216 像素。使用 512 × 512 时可以放满 60 帧。

文件位置
  游戏程序旁只要存在 Custom 文件夹，就以该目录为准。若不存在，
  游戏会在下列用户目录中查找 Custom 文件夹。

  Windows    %%APPDATA%%\\Godot\\app_userdata\\赤砂防线\\Custom\\
  Linux      ~/.local/share/godot/app_userdata/赤砂防线/Custom/

  从源码运行时，优先读 project.godot 所在目录里的 Custom。
  项目的 Git 忽略规则和导出设置均已排除该目录。
"""%[Kit.ENTRIES.C002.name,Kit.LABELS.hero_knife,Kit.LABELS.claymore,Blade.STAMP_DELAY,Blade.STAMP_DELAY,Slash.DURATION]

func valid_inventory():
	var seen={}
	for slot in 4:
		for id in Kit.OPTIONS[slot]:
			if id in seen or id not in Kit.ENTRIES or not id.begins_with("ABCD"[slot]):
				printerr("Invalid catalog entry: ",id)
				return false
			seen[id]=true
			var item=Kit.ENTRIES[id]
			var p=item.stats
			if slot<2 and not is_equal_approx(p.damage*p.pellets,item.impact.base[0]):
				printerr("Incorrect volley damage: ",id)
				return false
			if slot==3 and item.swap!=Kit.ENTRIES[Kit.OPTIONS[slot][0]].swap:
				printerr("Catalog needs individual switch times for ",id)
				return false
	if seen.size()!=240 or seen.size()!=Kit.ENTRIES.size():
		printerr("Incomplete catalog: ",seen.size()," entries")
		return false
	return true

func _initialize():
	if not valid_inventory():
		quit(1)
		return
	var files={FILE:catalog(),CUSTOM:custom_guide()}
	var check="check" in OS.get_cmdline_user_args()
	var failed=false
	for path in files:
		if check:
			if not FileAccess.file_exists(path) or FileAccess.get_file_as_string(path)!=files[path]:
				printerr("Needs regeneration: ",path)
				failed=true
			continue
		var file=FileAccess.open(path,FileAccess.WRITE)
		if not file or not file.store_string(files[path]):
			printerr("Cannot write ",path)
			failed=true
		if file: file.close()
	if not failed: print(files[FILE].get_slice("\n",2))
	quit(1 if failed else 0)
