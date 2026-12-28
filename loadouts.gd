extends RefCounted

const OPTIONS=[
	["ember","frost","carbine","rifle"],
	["comet","jade","pistol"],
	["thunder","axe","knife"]]
const BASES=[
	["ember","comet","thunder"],
	["frost","jade","axe"],
	["carbine","pistol","knife"]]
const PAINT={
	"jade":0x52efad,"axe":0x94d3ff,
	"ember":0xff7547,"frost":0x47e6ee,"thunder":0xff5240,"comet":0xffce65,
	"knife":0x57e4d2,"carbine":0xcaa179,"rifle":0x96bdcb,"pistol":0xafb9bd,
	"grenade":0xb7c98b,"claws":0xf34d2e}
const LABELS={
	"jade":"青隼","axe":"裂冬",
	"ember":"烬翼","frost":"霜脊","comet":"星陨","thunder":"赤霆",
	"carbine":"M36","rifle":"K-07","pistol":"P-14","knife":"潮锋短刀",
	"grenade":"破片手雷","claws":"变异利爪"}
const TYPES={
	"jade":"连射手枪","axe":"破冰斧",
	"ember":"突击步枪","frost":"轻机枪","comet":"重型手枪","thunder":"战刃",
	"carbine":"木托步枪","rifle":"瞄具步枪","pistol":"手枪","knife":"近战",
	"grenade":"投掷物","claws":"近战"}
const PERKS={
	"jade":"连射击杀后，弹匣自动补充 5 发",
	"axe":"重击可横扫身前多个目标，减速 1.2 秒",
	"ember":"每 5 发触发一次双倍伤害",
	"frost":"持续射击加速，命中减速 35%",
	"comet":"击退强化，子弹可贯穿两个目标",
	"thunder":"重击距离 3.15 米，斩杀恢复 25 生命",
	"carbine":"单发威力大，击退强",
	"rifle":"后坐力小，射速快",
	"pistol":"轻便可靠，弹匣容量大",
	"knife":"右键向前突刺，重击距离 2.78 米",
	"grenade":"左键远投，右键近投。每局一枚，补给箱可补充"}
const HERO=["ember","frost","comet","thunder","jade","axe"]
const GUNS={
	"jade":{"damage":94.,"period":.092,"stock":24,"reload":1.15,"push":2.9,"kick":.64,"jitter":.009},
	"ember":{"damage":108.,"period":.097,"stock":42,"reload":1.46,"push":4.6,"kick":.88,"jitter":.007},
	"frost":{"damage":86.,"period":.098,"stock":80,"reload":2.08,"push":3.12,"kick":.76,"jitter":.009},
	"comet":{"damage":238.,"period":.302,"stock":9,"reload":1.22,"push":7.4,"kick":1.2,"jitter":.006},
	"pistol":{"damage":130.,"period":.215,"stock":14,"reload":1.12,"push":5.1,"kick":.77,"jitter":.0085},
	"rifle":{"damage":78.,"period":.086,"stock":36,"reload":1.42,"push":3.55,"kick":.77,"jitter":.0085},
	"carbine":{"damage":98.,"period":.108,"stock":36,"reload":1.42,"push":4.42,"kick":.98,"jitter":.0085}}
static func read_bags(data):
	var result=BASES.duplicate(true)
	if data is Array and data.size()==3:
		for i in 3:
			if not data[i] is Array or data[i].size()!=3: continue
			for k in 3:
				if data[i][k] in OPTIONS[k]: result[i][k]=data[i][k]
	return result

static func nameplate(id):
	if id in GUNS: return LABELS[id]+"   "+TYPES[id]
	if id in ["thunder","axe"]: return LABELS[id]+"   "+TYPES[id]
	return LABELS[id]
