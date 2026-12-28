extends RefCounted

# A static photograph keeps the active arena and its navigation region alive
# until a selection is confirmed. See tools/levels/views.gd for the views.
const INDEX={
	"harbor":["赤湾船坞","大图  ·  船坞突围","蹬高箱上甲板，沿东吊台转向蓝箱。西边还有一条蹲行检修道。"],
	"pass":["白砾关城","石桥与箱阵","穿过桥拱进中庭。登上盐仓后，可以跳过木棚转移到东哨。"],
	"quarry":["雾岭矿场","断桥与吊盘","踩木坡冲上断桥。守吊盘时，别忘了听身后铁梯的脚步声。"],
	"city":["星井古城","屋脊追逐","从织坊的长桥一路向北。登上日晷台后，留心母体的飞扑。"],
	"depot":["沙港货场","仓库与栈道","沿货箱登上卸货台，走侧面栈道可以避开中央的交火。"],
	"fort":["日灼要塞","巷战与守坡","从北集市穿过石拱，利用阶梯和转角拉开距离。"]}
var current=0
var shots={}
var last_mouse=Vector2.ZERO

func open(h,g):
	current=g.MAPS.find(g.arena)
	last_mouse=h.get_local_mouse_position()
	g.panel="atlas"

func choose(g,id:String):
	if not id in g.MAPS: return
	g.panel=""
	if g.arena==id: return
	g.select_arena(id)
	g.apply_options()

func shortcut(h,g,event):
	var k=event.physical_keycode if event.physical_keycode else event.keycode
	if k>=KEY_1 and k<KEY_1+g.MAPS.size():
		h.activate("pick_"+g.MAPS[k-KEY_1])
	elif k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		current=posmod(current+(1 if k in [KEY_RIGHT,KEY_DOWN] else -1),g.MAPS.size())
		g.sfx.play("select",.26)
	elif k in [KEY_ENTER,KEY_KP_ENTER]:
		h.activate("pick_"+g.MAPS[current])
	elif k in [KEY_ESCAPE,KEY_N]:
		h.activate("close")
	else:
		return false
	return true

func _photo(h,id:String,x,y,width,height):
	if DisplayServer.get_name()=="headless": return
	if not shots.has(id): shots[id]=load("res://arenas/"+id+".jpg")
	if shots[id]: h.draw_texture_rect(shots[id],Rect2(x,y,width,height),false)

func draw(h,g):
	var panel=h.pane("选择战场",1124,650)
	var x=panel.x+40.
	var y=panel.y+111.
	var moved=h.pointer.distance_squared_to(last_mouse)>1.
	if moved: last_mouse=h.pointer
	h.txt("数字键 1 至 %d 直接选择"%g.MAPS.size(),x+279,panel.y+50,17,h.TEXT)
	var close=h.button("close",x+938,panel.y+27,107,43)
	h.cut(x+938,panel.y+27,107,43,h.SOFT if close else Color("203341"),5)
	h.txt("返回   Esc",x+991,panel.y+47,17,h.GOLD if close else h.TEXT,.5)
	var w=327.
	for i in g.MAPS.size():
		var id=g.MAPS[i]
		var row=y+86*i
		if h.button("pick_"+id,x,row,w,78) and moved: current=i
	for i in g.MAPS.size():
		var id=g.MAPS[i]
		var row=y+86*i
		var chosen=current==i
		var active=g.arena==id
		h.rect(x,row,w,78,Color("2b4759") if chosen else Color("182c3b"))
		_photo(h,id,x+12,row+6,119,67)
		h.rect(x+12,row+6,25,23,h.GOLD if chosen else Color("081421e4"))
		h.txt(i+1,x+24,row+17,15,h.INK if chosen else h.WHITE,.5)
		h.txt(INDEX[id][0],x+148,row+24,23,h.WHITE)
		h.txt(INDEX[id][1],x+148,row+55,16,h.TEXT)
		if active:
			h.txt("当前",x+w-13,row+24,14,h.CYAN,1.)
		if chosen:
			h.rect(x,row,4,78,h.RED)
			h.icon("next",x+w-24,row+55,h.GOLD,.63)
	var key=g.MAPS[current]
	var scene=INDEX[key]
	var px=x+350
	var wide=694.
	_photo(h,key,px,y,wide,390)
	h.rect(px,y+337,wide,53,Color("081623db"))
	h.icon("pin",px+27,y+364,h.GOLD,.8)
	h.txt(scene[0],px+51,y+362,25,h.WHITE)
	var count=g.FIELDS[key].COURSES.size() if key in g.FIELDS else g.Astral.COURSES.size() if key=="city" else g.Depot.DRILLS.size() if key=="depot" else 0
	var stations=g.FIELDS[key].LANES.size() if key in g.FIELDS else g.final_start.LANES[key].size()
	var text="终局守点  %d"%stations
	if count: text+="     /     跳箱路线  %d"%count
	if key in g.FIELDS or key=="city": text+="     /     昼夜可选"
	h.txt(text,px+wide-19,y+363,16,h.TEXT,1.)
	h.txt(scene[2],px,y+418,18,h.WHITE)
	h.line(px,y+443,px+wide,y+443,h.SOFT)
	h.txt("方向键预览     Enter 确认",px,y+481,16,h.TEXT)
	h.action("select_map","选用地图",px+wide-201,y+457,201,50)
