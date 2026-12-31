extends RefCounted

const Kit=preload("res://loadouts.gd")
const Cells=preload("res://locker_assets/index.gd")
const Atlas=preload("res://locker_assets/atlas.png")
const BADGES=[null,preload("res://locker_assets/F020.png"),preload("res://locker_assets/F021.png")]
const PAGE=12
const SLATE=Color("192e40")
const DIM=Color("91a9b8")
const TILE=Color("142738")
const VIEW=Color("102130")
const ACTIVE=Color("284357")
var group=0
var page=0
var standard=false
var lower_blast=false
var before_gold={}
var old_rotary=false
var turn=0.
var dragging=false
var target=Rect2()
var ids=[]
var index=preload("res://armory_index.gd").new()
var counts=[0,0,0,0]

func setup(h,g):
	index.prepare(h,query.bind(g))

func query(t,g):
	index.update(t)
	if g.panel!="locker": return
	group=0
	refresh(g)
	if not ids.is_empty(): return
	for slot in 4:
		if counts[slot]>0:
			select_tab(g,slot)
			page=0
			break

func clear_search(g):
	index.field.text=""
	query("",g)

func shortcut(g,event):
	if index.field.has_focus():
		if event.keycode==KEY_ESCAPE:
			clear_search(g)
			index.blur()
			g.get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			if not ids.is_empty(): choose(g,ids[page*PAGE])
			index.blur()
			g.get_viewport().set_input_as_handled()
		# Character input and IME composition go to the native LineEdit.
		return true
	if event.keycode==KEY_SLASH or (event.ctrl_pressed and event.keycode==KEY_F):
		index.focus()
		g.get_viewport().set_input_as_handled()
		return true
	if event.keycode==KEY_I or event.physical_keycode==KEY_I:
		g.hud.demo.open(g)
		return true
	if event.keycode==KEY_K and g.draft[g.pending_bag][g.locker_tab] in ["D015","A031"]:
		command(g,"rotary" if g.locker_tab==0 else "blast_level")
		return true
	if event.keycode==KEY_G or event.physical_keycode==KEY_G:
		command(g,"gold_set")
		return true
	if event.keycode==KEY_F:
		toggle_favorite(g,g.draft[g.pending_bag][g.locker_tab])
		return true
	if event.keycode==KEY_ESCAPE and not index.field.text.is_empty():
		clear_search(g)
		return true
	return false

func toggle_favorite(g,id):
	index.favorite(g,id)
	g.sfx.play("select",.49)
	if index.starred:
		var before=page
		refresh(g)
		page=mini(before,pages()-1)

func choose(g,id):
	g.draft[g.pending_bag][g.locker_tab]=id
	turn=0.

func open(g):
	before_gold.clear()
	lower_blast=g.low_football
	old_rotary=g.classic_rotary
	standard=false
	dragging=false
	index.reset(g.options.get_value("gear","favorites",[]))
	select_tab(g,0)

func select_tab(g,slot):
	g.locker_tab=slot
	group=0
	turn=0.
	dragging=false
	refresh(g,true)

func refresh(g,find_current=false):
	page=0
	for slot in 4:
		counts[slot]=index.find_items(slot,0,standard).size()
	ids=index.find_items(g.locker_tab,group,standard)
	if find_current:
		var n=ids.find(g.draft[g.pending_bag][g.locker_tab])
		if n>=0: page=floori(float(n)/PAGE)

func pages():
	return maxi(ceili(float(ids.size())/PAGE),1)

func flip(direction):
	page=posmod(page+direction,pages())

func handle(g,event):
	if event is InputEventMouseMotion and dragging:
		turn=wrapf(turn+event.relative.x*.012,-PI,PI)
		return true
	if event is InputEventMouseButton:
		if index.field.get_rect().has_point(event.position) and not dragging: return true
		if event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
			dragging=false
			return true
		if not event.pressed: return false
		if index.field.has_focus(): index.blur()
		if event.button_index==MOUSE_BUTTON_WHEEL_UP or event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			flip(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
			return true
		if event.button_index==MOUSE_BUTTON_RIGHT:
			for key in g.hud.buttons:
				if key.begins_with("gear") and g.hud.buttons[key].has_point(event.position):
					toggle_favorite(g,Kit.OPTIONS[g.locker_tab][int(key.trim_prefix("gear"))])
					return true
		for button in ["star","demo","blast_level"]:
			if g.hud.buttons.get(button,Rect2()).has_point(event.position): return false
		if target.has_point(event.position):
			if event.button_index==MOUSE_BUTTON_LEFT: dragging=true
			elif event.button_index==MOUSE_BUTTON_RIGHT: turn=0.
			return true
	return false

func command(g,key):
	if key=="demo": g.hud.demo.open(g)
	elif key=="gold_set":
		var slot=g.pending_bag
		if before_gold.has(slot):
			g.draft[slot]=before_gold[slot]
			before_gold.erase(slot)
		else:
			before_gold[slot]=g.draft[slot].duplicate()
			g.draft[slot]=g.Gold.complete(g.draft[slot],slot)
		index.starred=false
		index.special=false
		standard=false
		clear_search(g)
		select_tab(g,0)
		g.sfx.play("select",.61)
	elif key=="equip" or key=="discard":
		dragging=false
		g.close_locker(key=="equip")
	elif key=="rotary" and g.draft[g.pending_bag][g.locker_tab]=="A031":
		old_rotary=not old_rotary
		g.sfx.play("select",.54)
	elif key=="blast_level" and g.draft[g.pending_bag][g.locker_tab]=="D015":
		lower_blast=not lower_blast
		g.sfx.play("select",.54)
	elif key=="prev": flip(-1)
	elif key=="next": flip(1)
	elif key=="standard":
		standard=not standard
		refresh(g,true)
	elif key=="star":
		toggle_favorite(g,g.draft[g.pending_bag][g.locker_tab])
	elif key=="starred":
		index.starred=not index.starred
		query(index.field.text,g)
	elif key=="special":
		index.special=not index.special
		query(index.field.text,g)
	elif key=="clear_filters":
		index.special=false
		index.starred=false
		standard=false
		clear_search(g)
	elif key.begins_with("bag"):
		g.pending_bag=int(key.trim_prefix("bag"))
		select_tab(g,g.locker_tab)
	elif key.begins_with("cat"): select_tab(g,int(key.trim_prefix("cat")))
	elif key.begins_with("group"):
		group=int(key.trim_prefix("group"))
		refresh(g)
	elif key.begins_with("gear"):
		var k=int(key.trim_prefix("gear"))
		if k>=0 and k<Kit.OPTIONS[g.locker_tab].size():
			choose(g,Kit.OPTIONS[g.locker_tab][k])

func _paint(id):
	return Color.hex((Kit.PAINT[id]<<8)+255)

func _pic(h,id,cx,cy,w,modulate=Color.WHITE):
	if not id in Cells.CELLS: return
	var at=Cells.CELLS[id]
	var source=Rect2((at%12)*300,floori(float(at)/12)*144,300,144)
	h.draw_texture_rect_region(Atlas,Rect2(cx-w*.5,cy-w*.24,w,w*.48),source,modulate)

func _fit(h,s,n,w):
	while n>11 and h.FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>w: n-=1
	return n

func _stats(id):
	if id in Kit.GUNS:
		var gun=Kit.GUNS[id]
		var raw=Kit.ENTRIES[id].impact.base[0] if id in Kit.ENTRIES else roundi(gun.damage*gun.pellets)
		var seconds=.12+gun.stock*clampf(gun.reload/gun.stock,.34,.83) if gun.get("shell",false) else gun.reload
		if old_rotary and gun.has("rotary"): seconds=gun.rotary.reload
		return [["全弹伤害" if gun.pellets>1 else "单发伤害",str(raw),raw/(3250. if Kit.FAMILY[id]=="狙击" else 1020.)],["射速 / 分",str(roundi(60./gun.period)),.043/gun.period],["弹匣容量",str(gun.stock),gun.stock/100.],["供弹","整盘",1.] if gun.effect=="cell" else ["换弹 / 秒","%.2f"%seconds,1.-seconds/3.7]]
	if id in Kit.EDGES:
		var edge=Kit.EDGES[id]
		var heavy=edge.get("strong",roundi(edge.damage*2.05))
		return [["轻击伤害",str(roundi(edge.damage)),edge.damage/680.],["重击伤害",str(roundi(heavy)),heavy/1380.],["重击 / 米","%.2f"%edge.reach,edge.reach/3.5],["前摇 / 秒","%.3f"%edge.wind,1.-edge.wind/.495]]
	var shell=Kit.UTILITY[id]
	var damage=shell.alternate_damage if lower_blast and shell.has("alternate_damage") else shell.damage
	return [["首响伤害" if shell.has("hop") else "中心伤害",str(int(damage)),damage/1460.],
		["半径 / 米","%.1f"%shell.radius,shell.radius/9.],
		["松手 / 秒" if shell.get("from_release",false) else "引信 / 秒","%.2f"%shell.fuse,shell.fuse/3.5],
		["第二响","× %.2f"%shell.second,shell.second] if shell.has("hop") else ["初始携带","1",1.]]

func _header(h,g,x,y):
	index.field.position=Vector2(x+741,y+28)
	for i in 3:
		var left=x+273+149*i
		var active=i==g.pending_bag
		var hover=h.button("bag"+str(i),left,y+25,142,49)
		h.cut(left,y+25,142,49,h.RED if active else (ACTIVE if hover else SLATE),8)
		var ink=h.WHITE if active or hover else h.TEXT
		if BADGES[i]:
			h.draw_texture_rect(BADGES[i],Rect2(left+7,y+28,43,43),false)
		else:
			h.cut(left+21,y+33,14,9,ink,3)
			h.rect(left+24,y+36,8,4,SLATE)
			h.cut(left+14,y+39,28,26,ink,4)
			h.cut(left+17,y+42,22,20,SLATE,3)
			h.rect(left+20,y+48,16,2,ink)
			h.rect(left+20,y+54,16,5,ink)
		h.txt("背包  0"+str(i+1),left+88,y+47,18,ink,.5)
		if g.draft[i]!=g.bags[i]: h.draw_circle(Vector2(left+131,y+35),3.5,h.GOLD)
	var over=h.button("standard",x+1005,y+30,171,40)
	h.rect(x+1014,y+41,17,17,h.CYAN if standard else DIM)
	h.rect(x+1016,y+43,13,13,VIEW)
	if standard:
		h.line(x+1017,y+49,x+1021,y+54,h.CYAN,2)
		h.line(x+1021,y+54,x+1029,y+44,h.CYAN,2)
	h.txt("只看基础款",x+1042,y+48,17,h.CYAN if standard else (h.WHITE if over else h.TEXT))
	h.icon("close",x+1236,y+49,h.RED if h.button("discard",x+1213,y+26,46,46) else h.WHITE)

func _categories(h,g,x,y):
	for i in 4:
		var yy=y+116+i*126
		var id=g.draft[g.pending_bag][i]
		var active=i==g.locker_tab
		var hover=h.button("cat"+str(i),x+40,yy,207,117)
		var color=_paint(id)
		h.rect(x+40,yy,207,117,ACTIVE if active else (SLATE if hover else TILE))
		h.rect(x+40,yy,4,117,color if active else Color("314659"))
		h.txt("0%d    "%(i+1)+["主武器","副武器","近战","投掷"][i],x+57,yy+18,15,h.WHITE if active else DIM)
		if index.starred or index.special or not index.tokens.is_empty():
			h.txt(str(counts[i]),x+204,yy+18,14,h.CYAN if counts[i] else DIM,1.)
		if active: h.icon("next",x+226,yy+17,color,.63)
		_pic(h,id,x+153,yy+60,127)
		h.txt(Kit.LABELS[id],x+57,yy+96,17,color if id in Kit.HERO else h.WHITE)
	var slot=g.locker_tab
	var filters=Kit.FILTERS[slot]
	for j in filters.size():
		var xx=x+275+90*j
		var hover=h.button("group"+str(j),xx,y+111,85,42)
		var active=j==group
		if active or hover: h.rect(xx,y+111,85,42,SLATE)
		if active: h.rect(xx,y+151,85,3,h.RED)
		h.txt(filters[j],xx+42,y+131,17,h.GOLD if filters[j]=="英雄" else (h.WHITE if active or hover else DIM),.5)
	for j in 2:
		var pos=x+1000+84*j
		var active=index.starred if j==0 else index.special
		var hot=h.button("starred" if j==0 else "special",pos,y+111,79,42)
		h.rect(pos,y+111,79,42,ACTIVE if active or hot else TILE)
		h.txt("收藏" if j==0 else "特技",pos+39,y+131,16,h.CYAN if active else (h.WHITE if hot else h.TEXT),.5)
		if active: h.rect(pos,y+151,79,3,h.CYAN)
	h.txt("共  %d  件"%ids.size(),x+1256,y+132,16,h.TEXT,1.)

func _show(h,g,id,x,y):
	var paint=_paint(id)
	target=Rect2(x,y,489,437)
	h.rect(x,y,489,437,VIEW)
	for i in 10: h.line(x+21+50*i,y+1,x+21+50*i,y+332,Color("809aad13"))
	for i in 7: h.line(x,y+19+i*49,x+489,y+19+i*49,Color("809aad13"))
	for i in range(9,0,-1):
		h.draw_circle(Vector2(x+244,y+177),i*15.3,Color(paint,.014))
	h.draw_arc(Vector2(x+244,y+177),118,0,TAU,96,Color(paint,.21),1.,true)
	h.corner(x,y,1,1,paint)
	h.corner(x+489,y+437,-1,-1,paint)
	h.txt(Kit.LABELS[id],x+20,y+27,_fit(h,Kit.LABELS[id],25,300),h.WHITE)
	var sub=Kit.TYPES[id]
	if id in Kit.META and not Kit.META[id].base.is_empty(): sub+="   /   "+Kit.LABELS[Kit.META[id].base]+" 改型"
	var gold=g.Gold.pieces(g.draft[g.pending_bag])
	var added=g.Gold.magazines(g.draft)
	var bonus=added>0
	var challenge=g.Gold.challenge(id)
	if challenge!="": sub+="    ·    "+challenge+"（挑战限定）"
	h.txt(sub,x+21,y+56,_fit(h,sub,15,395),DIM)
	h.txt(id,x+467,y+56,15,DIM,1.)
	var favorite=h.button("star",x+328,y+9,42,42)
	h.txt("★",x+349,y+27,23,h.GOLD if id in index.favorites else (h.WHITE if favorite else Color("506a7e")),.5)
	if id in Kit.HERO:
		h.cut(x+383,y+14,90,28,Color(paint,.151),6)
		h.txt("英雄级",x+428,y+27,16,paint,.5)
	elif Kit.is_gold(id):
		h.cut(x+383,y+14,90,28,Color(h.GOLD,.14),6)
		h.txt("黄金 ×%d"%Kit.GOLD_POWER,x+428,y+27,16,h.GOLD,.5)
	var preview=h.viewer.view(id,g.arms._opaque,g.t,turn)
	h.draw_texture_rect(preview,Rect2(x+12,y+66,465,223.2),false)
	if gold>0 or bonus:
		var note="黄金 %d/4   全背包 +%d 匣"%[gold,added]+("   ·   幻影" if gold>=2 else "")
		h.txt(note,x+19,y+283,14,h.GOLD if bonus else h.TEXT)
	else:
		h.txt("拖动旋转   ·   右键复位",x+21,y+282,14,h.WHITE if dragging else DIM)
	if g.hud.demo.View.has(id):
		var over=h.button("demo",x+319,y+262,151,37)
		h.Front.panel(h,x+319,y+262,151,37,h.Front.HOT if over else SLATE,h.Front.DIM,h.Front.GOLD if over else h.Front.EDGE)
		h.poly([Vector2(x+333,y+273),Vector2(x+333,y+288),Vector2(x+344,y+280.5)],h.GOLD)
		h.txt("I   动作演示",x+404,y+280,16,h.WHITE,.5)
	var extra_pool=bonus and id=="A095"
	var perk=("%d 发连续供弹，拾取补给回填"%(Kit.GUNS[id].stock+g.Gold.POOL_UNIT*(added+g.Gold.personal_pouches(id).size()))) if extra_pool else Kit.PERKS[id]
	if id=="A031":
		h.txt("右键预热 2 秒" if old_rotary else "免预热   ·   右键架枪",x+18,y+313,16,paint)
		var hot=h.button("rotary",x+224,y+295,249,36)
		h.cut(x+224,y+295,249,36,ACTIVE if hot else SLATE,6)
		h.txt("K   切换",x+239,y+312,15,h.WHITE if hot else h.TEXT)
		h.txt("增强",x+338,y+312,17,DIM if old_rotary else h.GOLD,.5)
		h.txt("/",x+378,y+312,15,DIM,.5)
		h.txt("经典",x+421,y+312,17,h.GOLD if old_rotary else DIM,.5)
		h.rect(x+(400 if old_rotary else 317),y+327,42,2,h.GOLD)
	elif id=="D015":
		h.txt("撞地高弹跳   ·   近爆伤害",x+18,y+313,16,paint)
		var hot=h.button("blast_level",x+229,y+295,244,36)
		h.cut(x+229,y+295,244,36,ACTIVE if hot else SLATE,6)
		h.txt("K   切换",x+244,y+312,15,h.WHITE if hot else h.TEXT)
		h.txt("1300",x+344,y+312,17,DIM if lower_blast else h.GOLD,.5)
		h.txt("/",x+383,y+312,15,DIM,.5)
		h.txt("342",x+423,y+312,17,h.GOLD if lower_blast else DIM,.5)
		h.rect(x+(404 if lower_blast else 320),y+327,38 if lower_blast else 48,2,h.GOLD)
	else: h.txt(perk,x+244,y+313,_fit(h,perk,16,455),paint,.5)
	h.rect(x,y+336,489,101,Color("162b3c"))
	var stats=_stats(id)
	if extra_pool: stats[2][1]=str(Kit.GUNS[id].stock+g.Gold.POOL_UNIT*(added+g.Gold.personal_pouches(id).size()))
	for i in stats.size():
		var xx=x+23+116*i
		var s=stats[i]
		h.txt(s[0],xx,y+358,14,h.TEXT)
		h.txt(s[1],xx,y+389,22,h.WHITE)
		h.rect(xx,y+414,95,4,h.SOFT)
		h.rect(xx,y+414,clampf(s[2],.0,1.)*95,4,paint)

func _cards(h,g,id,x,y):
	for local in PAGE:
		var ix=page*PAGE+local
		if ix>=ids.size(): break
		var key=ids[ix]
		var left=x+(local%3)*158
		var top=y+floori(float(local)/3)*100
		var hot=h.button("gear"+str(Kit.OPTIONS[g.locker_tab].find(key)),left,top,150,93)
		var paint=_paint(key)
		var active=key==id
		h.rect(left,top,150,93,ACTIVE if active else (Color("29465a") if hot else TILE))
		if active:
			h.draw_rect(Rect2(left+.75,top+.75,148.5,91.5),paint,false,1.5)
			h.rect(left+1,top+89,148,3,paint)
		if key in Kit.HERO:
			h.poly([Vector2(left+1,top+1),Vector2(left+20,top+1),Vector2(left+1,top+20)],h.GOLD)
		_pic(h,key,left+75,top+34,132 if hot else 124)
		if key in index.favorites: h.txt("★",left+136,top+12,15,h.GOLD,.5)
		h.txt(Kit.LABELS[key],left+75,top+73,_fit(h,Kit.LABELS[key],16,143),paint if active or key in Kit.HERO else h.WHITE,.5)
	if ids.is_empty():
		h.txt("右键点击装备卡片即可收藏" if index.starred and index.favorites.is_empty() else "当前筛选下没有装备",x+233,y+155,18,DIM,.5)
		var hot=h.button("clear_filters",x+153,y+188,160,42)
		h.rect(x+153,y+188,160,42,ACTIVE if hot else TILE)
		h.txt("清除筛选",x+233,y+208,17,h.CYAN,.5)
	for j in 2:
		var xx=x+(308 if j else 0)
		var hot=h.button("next" if j else "prev",xx,y+402,158,35) if pages()>1 else false
		h.rect(xx,y+402,158,35,ACTIVE if hot else TILE)
		h.txt("下一页   D" if j else "A   上一页",xx+79,y+419,15,h.WHITE if pages()>1 else Color("688296"),.5)
	h.txt("%02d   /   %02d"%[page+1,pages()],x+233,y+419,16,h.TEXT,.5)

func draw(h,g):
	var origin=h.pane("作战背包",1296,726)
	var x=origin.x
	var y=origin.y
	var selected=g.draft[g.pending_bag][g.locker_tab]
	_header(h,g,x,y)
	_categories(h,g,x,y)
	_show(h,g,selected,x+275,y+174)
	_cards(h,g,selected,x+790,y+174)
	h.line(x+40,y+632,x+1256,y+632,h.SOFT)
	var tip="1 / 2 / 3  选背包      滚轮  翻页      右键卡片  收藏      B  装备      Esc  取消"
	if index.field.has_focus(): tip="输入型号或中文名，空格分隔关键词      回车  选本页首件      Esc  清空搜索"
	h.txt(tip,x+42,y+662,16,h.TEXT)
	var n=g.Gold.pieces(g.draft[g.pending_bag])
	var best=g.Gold.magazines(g.draft)
	var summary="黄金 %d / 4     全背包备弹 +%d 匣     每件 +1 匣，取单包最高     "%[n,best]+("幻影已激活" if n>=2 else "同包 2 件开启幻影")
	h.txt(summary,x+42,y+693,16,h.GOLD if best else DIM)
	var hot=h.button("gold_set",x+768,y+649,207,56)
	h.Front.panel(h,x+768,y+649,207,56,Color("72502a") if hot else Color("382c21"),h.Front.DIM,h.GOLD)
	var label="还原配装" if before_gold.has(g.pending_bag) else "黄金套装"
	h.txt("G    "+label,x+870,y+675,20,h.WHITE if hot else h.GOLD,.5)
	h.action("equip","装备背包",x+996,y+649,260,56)
