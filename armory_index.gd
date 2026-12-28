extends RefCounted

const Kit=preload("res://loadouts.gd")
# Search by function and common aliases even when a variant has a short label.
const ALIASES={
	"ak47":"ak 47 卡拉什尼科夫", "m4a1":"m4 卡宾", "m4a4":"m4", "qbz95":"九五式", "type56":"五六式",
	"ots":"ots14 oc14", "f2k":"fn2k fnf2000", "uzi":"乌兹", "fmg":"fmg9", "thompson":"芝加哥打字机",
	"bizon":"野牛 pp19","gatling":"加特林 转轮 机炮", "m249":"saw 班用", "jack":"jackhammer", "striker":"打击者",
	"awm":"大狙", "awp":"大狙", "barrett":"巴雷特 大炮 重狙", "qbu10":"反器材", "scout":"鸟狙", "crossbow":"弩箭",
	"claymore":"大剑 双手剑 双手巨剑","warhammer":"榔头 重锤 锤子","mgl":"mgl 榴弹发射器 榴弹炮",
	"eagle":"沙鹰 deagle", "twineagle":"双持沙漠之鹰 双沙鹰 deagle", "mauser":"毛瑟 盒子炮 驳壳枪",
	"sling":"弹弓", "flint":"火铳", "knife":"匕首", "fang":"双刀", "kukri":"尼泊尔 尼泊尔军刀 弯刀",
	"light":"激光剑 光剑","shovel":"军铲 铁锹", "sickle":"镰刀","hatchet":"斧头", "bat":"球棒",
	"tonfa":"拐棍 双拐","pick":"冰镐","gloves":"拳击", "flail":"链锤", "grenade":"手雷 手榴弹", "he":"手榴弹"}
const FINISH={"gold":"黄金 鎏金", "silver":"白银 银色", "moss":"迷彩", "ice":"寒冰"}
var field=LineEdit.new()
var terms={}
var tokens=PackedStringArray()
var favorites=[]
var starred=false
var special=false

func compact(t:String):
	return t.to_lower().replace("-","").replace("_","").replace(".","").replace(" ","")

func prepare(h,changed):
	field.visible=false
	field.name="WeaponSearch"
	field.placeholder_text="搜索装备    /"
	field.clear_button_enabled=true
	field.max_length=32
	field.add_theme_font_override("font",h.FONT)
	field.add_theme_font_size_override("font_size",17)
	field.add_theme_color_override("font_color",h.WHITE)
	field.add_theme_color_override("font_placeholder_color",h.TEXT)
	field.add_theme_color_override("caret_color",h.CYAN)
	field.add_theme_color_override("selection_color",Color("2b6775"))
	for mode in ["normal","focus"]:
		var box=StyleBoxFlat.new()
		box.bg_color=Color("102332")
		box.border_color=h.CYAN if mode=="focus" else Color("355064")
		box.set_border_width_all(1)
		box.content_margin_left=12
		box.content_margin_right=8
		field.add_theme_stylebox_override(mode,box)
	field.size=Vector2(242,43)
	h.add_child(field)
	field.text_changed.connect(changed)
	var old_terms={}
	for old in Kit.FROM_OLD:
		var key=Kit.FROM_OLD[old]
		old_terms[key]=old_terms.get(key,"")+" "+old+" "+ALIASES.get(old,"")
	for slot in 4:
		for id in Kit.OPTIONS[slot]:
			var meta=Kit.META.get(id,{})
			var base=meta.get("base","")
			if base.is_empty(): base=id
			var words=[id,Kit.LABELS[id],base,Kit.LABELS[base].replace("黄金","") if id!=base else "",
				old_terms.get(id,""),old_terms.get(base,"") if id!=base else "",
				"双沙鹰 双持沙漠之鹰 deagle" if base=="B009" else "",Kit.TYPES[id],Kit.PERKS[id],
				ALIASES.get(base,""),ALIASES.get(meta.get("form",""),""),meta.get("form",""),
				Kit.ENTRIES.get(id,{}).get("fire",""),Kit.ENTRIES.get(id,{}).get("action",""),FINISH.get(meta.get("finish",""),""),
				"英雄级" if id in Kit.HERO else "", "下挂" if Kit.ALT.get(id) in ["launcher","scatter"] else ""]
			terms[id]=compact(" / ".join(words))

func load_stars(saved):
	favorites.clear()
	if saved is Array:
		for original in saved:
			if not original is String: continue
			var id=Kit.FROM_OLD.get(original,original)
			if id in terms and id not in favorites:
				favorites.append(id)

func reset(saved):
	starred=false
	special=false
	load_stars(saved)
	field.text=""
	tokens.clear()
	field.visible=true

func favorite(g,id):
	if id in favorites: favorites.erase(id)
	else: favorites.append(id)
	# Stars are personal shortcuts. They persist independently of bag edits.
	g.options.set_value("gear","favorites",favorites.duplicate())
	if g.prefs_path!="": g.options.save(g.prefs_path)

func update(t):
	tokens.clear()
	for word in t.strip_edges().split(" ",false):
		var key=compact(word)
		if not key.is_empty(): tokens.append(key)

func matches(id):
	if starred and not id in favorites: return false
	if special and not Kit.active_skill(id): return false
	for term in tokens:
		if not terms[id].contains(term): return false
	return true

func find_items(slot,group,standard):
	var items=Kit.matching(slot,group,standard)
	if tokens.is_empty() and not starred and not special: return items
	return items.filter(matches)

func focus():
	field.grab_focus()
	field.select_all()

func blur():
	field.deselect()
	field.release_focus()
