extends RefCounted

static var OPTIONS=[
	["ember","frost","carbine","rifle"],
	["comet","jade","pistol"],
	["thunder","axe","knife"],["grenade"]]
const Archive=preload("res://armory/tables.gd")
# Keep the source ledger untouched. The runtime copy also feeds inventory
# stats, bot shots, hit regions, charged rounds and the generated field guide.
static var ENTRIES=Archive.ENTRIES.duplicate(true)
const GOLD_POWER=2
const MELEE_HEAD_POWER=1.50
static func _tune_damage(id:String,item):
	var sniper=item.family=="狙击"
	var blade=id.begins_with("C")
	var mounted=item.get("alt","") in ["bayonet","butt","saber","fang"]
	if not item.gold and not sniper and not blade and not mounted: return
	var stats=item.stats
	var scale=GOLD_POWER if item.gold else 1
	var boost=(1.8 if stats.period<.7 else 2.3) if sniper else 1.
	# Round the sniper pass before applying gold. Always derive from the
	# ledger so re-equipping, set bonuses and bot loadouts never compound it.
	var raw=Archive.ENTRIES[id]
	for key in raw.impact:
		var zones=item.impact[key]
		for i in zones.size():
			zones[i]=roundi(raw.impact[key][i]*boost)*scale
			if i==1 and (blade or (mounted and key=="heavy")):
				zones[i]=roundi(zones[i]*MELEE_HEAD_POWER)
	if id.left(1) in ["A","B"]:
		stats.damage=float(item.impact.base[0])/stats.pellets
	else:
		stats.damage=item.impact.base[0]
		if id.begins_with("C"): stats.strong=item.impact.heavy[0]

const EXTRAS=Archive.EXTRAS
const BASES=[
	["A033","B036","C002","D001"],
	["A069","B009","C035","D009"],
	["A117","B015","C038","D011"]]
const SHOWCASES={"mgl":"E003","claymore":"E007","hero_knife":"E004"}
const MOON=["A124","B037","C036","D018"]
static var FROM_OLD={"ak47":"A002","m4a1":"A012","kukri_gilt":"C003","twineagle":"B010","aug":"A008","ember":"A033","frost":"A069","carbine":"A012","rifle":"A002","comet":"B003","jade":"B036","pistol":"B001","thunder":"C014","axe":"C001","knife":"C039","grenade":"D003","flash":"D002","kukri":"C002","jack":"A043","barrett":"A022","gatling":"A023","mg3":"A046","aug_a3":"A051","f2k_breach":"A093","saw_field":"A083","ak_gilt":"A127","ak_field":"A033","ak_battle":"A096","type56":"A060","sling":"B014","sling_gilt":"B020","snow":"B028","claymore":"C014","mgl":"A083"}
static var PAINT={
	"jade":0x52efad,"axe":0x94d3ff,
	"ember":0xff7547,"frost":0x47e6ee,"thunder":0xff5240,"comet":0xffce65,
	"knife":0x57e4d2,"carbine":0xcaa179,"rifle":0x96bdcb,"pistol":0xafb9bd,
	"spore":0x72fbd5,"grenade":0xb7c98b,"claws":0xf34d2e}
static var LABELS={
	"jade":"青隼","axe":"裂冬",
	"ember":"烬翼","frost":"霜脊","comet":"星陨","thunder":"赤霆",
	"carbine":"M36","rifle":"K-07","pistol":"P-14","knife":"潮锋短刀",
	"spore":"双束射线","grenade":"破片手雷","claws":"变异利爪"}
static var TYPES={
	"jade":"连射手枪","axe":"破冰斧",
	"ember":"突击步枪","frost":"轻机枪","comet":"重型手枪","thunder":"战刃",
	"carbine":"木托步枪","rifle":"瞄具步枪","pistol":"手枪","knife":"近战",
	"spore":"母体技能","grenade":"投掷物","claws":"近战"}
static var PERKS={
	"jade":"连射击杀后，弹匣自动补充 5 发",
	"axe":"重击可横扫身前多个目标，减速 1.2 秒",
	"ember":"每 5 发触发一次双倍伤害",
	"frost":"持续射击加速，命中减速 35%",
	"comet":"子弹可贯穿两个目标",
	"thunder":"重击距离 3.15 米，斩杀恢复 25 生命",
	"carbine":"单发威力大，命中减速",
	"rifle":"后坐力小，射速快",
	"pistol":"轻便可靠，弹匣容量大",
	"knife":"右键向前突刺，重击距离 2.78 米",
	"grenade":"左键远投，右键近投。每局一枚，补给箱可补充"}
static var HERO=["ember","frost","comet","thunder","jade","axe"]
static var GUNS={
	"jade":{"damage":94.,"period":.092,"stock":24,"reload":1.15,"push":2.9,"kick":.64,"jitter":.009},
	"ember":{"damage":108.,"period":.097,"stock":42,"reload":1.46,"push":4.6,"kick":.88,"jitter":.007},
	"frost":{"damage":86.,"period":.098,"stock":80,"reload":2.08,"push":3.12,"kick":.76,"jitter":.009},
	"comet":{"damage":238.,"period":.302,"stock":9,"reload":1.22,"push":7.4,"kick":1.2,"jitter":.006},
	"pistol":{"damage":130.,"period":.215,"stock":14,"reload":1.12,"push":5.1,"kick":.77,"jitter":.0085},
	"rifle":{"damage":78.,"period":.086,"stock":36,"reload":1.42,"push":3.55,"kick":.77,"jitter":.0085},
	"carbine":{"damage":98.,"period":.108,"stock":36,"reload":1.42,"push":4.42,"kick":.98,"jitter":.0085}}
const Book=preload("res://catalog.gd")
const FILTERS=[
	["全部","步枪","冲锋","机枪","霰弹","狙击","特种","英雄"],
	["全部","手枪","左轮","双持","特种","英雄"],
	["全部","短刃","长刃","双持","工具","英雄"],
	["全部","爆破","战术"]]
const HEROES=["mgl","claymore","warhammer","g11_support","whirl","sunblade","sentry","lancer","solar","arc","helix","light_prism","kukri_glass","m500_ash","ak_ash","eagle_glass"]
const TUNING={"ice":"寒芯弹，短时减速","light":"轻量化，换弹提速","steady":"强化握把，后坐降低","quiet":"消声器，散布收窄","burn":"热芯弹，命中追加灼伤"}
const TRAITS={"bypass":"重击穿透部分护盾","chill":"重击使目标短暂减速","push":"重击使目标减速","stun":"可打断对手的攻击动作"}
# Right-click functions are mounted to individual configurations.
static var ALT={"aug_a3":"launcher","saw_field":"launcher","f2k_breach":"scatter",
	"g18":"selector","fal":"selector","ak_field":"bayonet","ak_gilt":"bayonet",
	"ak_battle":"bayonet","type56":"bayonet","sling":"draw","sling_gilt":"draw","snow":"draw"}
const ALT_DESC={"launcher":"右键发射下挂榴弹，落点范围伤害","scatter":"右键发射下挂霰弹，近身爆发",
	"selector":"右键切换连射和三连发","bayonet":"右键刺刀突刺，近距离攻击一人","draw":"按住右键蓄力，松开发射，弹道更平直"}
static var META={}
static var FAMILY={"ember":"步枪","frost":"机枪","carbine":"步枪","rifle":"步枪",
	"comet":"手枪","jade":"手枪","pistol":"手枪","knife":"短刃","thunder":"长刃","axe":"工具","grenade":"爆破"}
static var EDGES={
	"knife":{"damage":430.,"reach":2.78,"wind":.30,"style":"point","effect":""},
	"thunder":{"damage":614.9,"reach":3.15,"wind":.30,"style":"cut","effect":"heal"},
	"axe":{"damage":530.,"reach":3.02,"wind":.20,"style":"wide","effect":"chill"}}
static var UTILITY={"grenade":{"damage":1180.,"radius":7.6,"fuse":1.48,"effect":"blast"}}

static func _register(slot,id,label,family,form,finish,paint,hint,base=""):
	OPTIONS[slot].append(id)
	META[id]={"form":form,"finish":finish,"base":base}
	LABELS[id]=label
	FAMILY[id]=family
	TYPES[id]={"步枪":"突击步枪","机枪":"机枪","冲锋":"冲锋枪","霰弹":"霰弹枪","狙击":"狙击步枪","左轮":"左轮手枪","战术":"战术投掷物","爆破":"爆破投掷物"}.get(family,family)
	PAINT[id]=paint
	PERKS[id]=hint

static func _static_init():
	HERO.append_array(HEROES)
	for id in GUNS:
		GUNS[id].merge({"sight":"iron","pellets":1,"effect":"","tune":""})
	for slot in 2:
		for r in (Book.PRIMARY if slot==0 else Book.SIDEARMS):
			_register(slot,r[0],r[1],r[2],r[3],r[4],r[5],r[16])
			GUNS[r[0]]={"damage":float(r[6]),"period":60./r[7],"stock":r[8],"reload":r[9],
				"push":r[10],"kick":r[11],"jitter":r[12],"sight":r[13],"pellets":r[14],"effect":r[15],"tune":""}
	for r in Book.MELEE:
		_register(2,r[0],r[1],r[2],r[3],r[4],r[5],r[11])
		EDGES[r[0]]={"damage":float(r[6]),"reach":r[7],"wind":r[8],"style":r[9],"effect":r[10]}
	for r in Book.THROWS:
		_register(3,r[0],r[1],r[2],r[3],r[4],r[5],r[10])
		UTILITY[r[0]]={"damage":float(r[6]),"radius":r[7],"fuse":r[8],"effect":r[9]}
	for r in Book.PACKAGES:
		var base=r[1]
		var slot=0 if base in OPTIONS[0] else 1
		_register(slot,r[0],r[2],FAMILY[base],META[base].form,r[3],r[4],TUNING[r[9]],base)
		var spec=GUNS[base].duplicate()
		spec.stock=r[5]
		spec.period/=r[6]
		spec.damage=roundf(spec.damage*r[7])
		spec.sight=r[8]
		spec.tune=r[9]
		match spec.tune:
			"light": spec.reload=snappedf(spec.reload*.88,.01)
			"steady": spec.kick*=.84
			"quiet": spec.jitter*=.76
		GUNS[r[0]]=spec
	for r in Book.EDGES:
		var base=r[1]
		_register(2,r[0],r[2],FAMILY[base],META[base].form,r[3],r[4],TRAITS[r[8]],base)
		EDGES[r[0]]={"damage":float(r[5]),"reach":r[6],"wind":r[7],"style":EDGES[base].style,"effect":r[8]}
	for id in ALT: PERKS[id]=ALT_DESC[ALT[id]]
	_install_archive()

static func _install_archive():
	var legacy=OPTIONS
	OPTIONS=[[],[],[],[]]
	var translations={}
	for id in ENTRIES:
		var item=ENTRIES[id]
		var slot="ABCD".find(id[0])
		_tune_damage(id,item)
		_register(slot,id,item.name,item.family,item.form,item.finish,item.paint,item.desc,item.base)
		if item.hero: HERO.append(id)
		if item.alt!="": ALT[id]=item.alt
		if slot<2: GUNS[id]=item.stats
		elif slot==2: EDGES[id]=item.stats
		else: UTILITY[id]=item.stats
		translations[_normal(item.name)]=id
	for slot in 4:
		for old in legacy[slot]:
			if old in FROM_OLD: continue
			var resolved=translations.get(_normal(LABELS[old]),"")
			if not resolved in OPTIONS[slot]:
				var scheme=META.get(old,{})
				var parent=scheme.get("base","")
				if parent in FROM_OLD: resolved=FROM_OLD[parent]
				else:
					var shortlist=OPTIONS[slot].filter(func(k): return FAMILY[k]==FAMILY[old])
					var alike=shortlist.filter(func(k): return META[k].form==scheme.get("form"))
					if not alike.is_empty(): shortlist=alike
					var colors=shortlist.filter(func(k): return META[k].finish==scheme.get("finish"))
					if not colors.is_empty(): shortlist=colors
					if not shortlist.is_empty(): resolved=shortlist.front()
			if resolved in OPTIONS[slot]: FROM_OLD[old]=resolved
	# Mode-only items never appear in a regular bag.
	LABELS.mgl="英雄榴弹枪"
	LABELS.claymore="英雄剑"
	LABELS.hero_knife="英雄利刃"
	TYPES.hero_knife="英雄近战"
	FAMILY.hero_knife="双持"
	PAINT.hero_knife=0xffc56d
	META.hero_knife={"form":"fang","finish":"gold","base":""}
	EDGES.hero_knife={"damage":690.,"strong":1270.,"reach":3.12,"wind":.226,"style":"pair","effect":"heal"}
	PERKS.hero_knife="英雄双刃   命中回血"
	HERO.append("hero_knife")

static func _normal(name):
	return name.to_lower().replace("-","").replace(" ","").replace("·","").replace("鎏金","黄金")

static func model_id(id):
	return SHOWCASES.get(id,id)

static func accent(id):
	return Color.hex((PAINT.get(id,0xffb655)<<8)+255)

static func active_skill(id):
	if id not in ENTRIES: return id in ALT
	var item=ENTRIES[id]
	return id in ALT or id in HERO or id in MOON or item.fire in ["蓄力后松开","左手开火","持续锯击"] or item.action.begins_with("重击／") or id in ["A048","A053","A056","A078","A095","B016","B038","D002","D009","D011","D015","D016","D017","D019"]

static func is_gold(id):
	return id in ENTRIES and ENTRIES[id].gold

static func matching(slot,group=0,standard=false):
	var ids=[]
	for id in OPTIONS[slot]:
		if standard and id in META and not META[id].base.is_empty(): continue
		var tag=FILTERS[slot][group]
		if group==0 or tag==FAMILY[id] or (tag=="特种" and FAMILY[id]=="弩箭") or (tag=="英雄" and id in HERO): ids.append(id)
	return ids

static func read_bags(data):
	var result=BASES.duplicate(true)
	if data is Array and data.size()==3:
		for i in 3:
			if not data[i] is Array or data[i].size() not in [3,4]: continue
			for k in data[i].size():
				if not data[i][k] is String: continue
				var next=FROM_OLD.get(data[i][k],data[i][k])
				if next in OPTIONS[k]: result[i][k]=next
	return result

static func nameplate(id):
	if id in META: return LABELS[id]
	if id in GUNS or id in ["thunder","axe"]: return LABELS[id]+"   "+TYPES[id]
	return LABELS[id]

static func reserve_limit(id):
	return GUNS[id].get("reserve",0 if GUNS[id].effect=="cell" else GUNS[id].stock*7)

static func is_scope(id):
	return id in GUNS and GUNS[id].sight=="scope"

static func gesture(id):
	if not id in EDGES: return id
	match EDGES[id].style:
		"point": return "knife"
		"chop","wide": return "axe"
	return "thunder"

static func trial_order():
	return OPTIONS[2].duplicate()
