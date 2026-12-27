extends RefCounted
const Kit=preload("res://loadouts.gd")

static func draw(h,g):
	var pos=h.pane("作战背包",982,656)
	var x=pos.x
	var y=pos.y
	var idx=g.pending_bag
	var slot=g.locker_tab
	var selected="grenade" if slot==3 else g.draft[idx][slot]
	var paint=Color.hex((Kit.PAINT[selected]<<8)+255)
	for i in 3:
		var left=x+257+158*i
		var active=i==idx
		var over=h.button("bag"+str(i),left,y+26,146,48)
		h.cut(left,y+26,146,48,h.RED if active else (Color("314555") if over else Color("192e40")),8)
		h.txt("背包  0"+str(i+1),left+73,y+48,19,h.WHITE if active or over else h.TEXT,.5)
	h.icon("close",x+931,y+50,h.RED if h.button("discard",x+908,y+28,45,45) else h.WHITE)
	for i in 4:
		var yy=y+122+i*102
		var id="grenade" if i==3 else g.draft[idx][i]
		var active=i==slot
		var over=h.button("cat"+str(i),x+39,yy,225,88)
		h.rect(x+39,yy,225,88,Color("273e50") if active or over else Color("142636"))
		var accent=Color.hex((Kit.PAINT[id]<<8)+255)
		h.rect(x+39,yy,4,88,accent if active else Color("314659"))
		h.txt(["1    主武器","2    副武器","3    近战","4    投掷"][i],x+59,yy+21,15,h.TEXT)
		h.txt(Kit.LABELS[id],x+58,yy+54,23,accent if id in Kit.HERO else h.WHITE)
		h.icon("next",x+239,yy+45,accent if active else h.TEXT,.73)
	var px=x+287
	var py=y+122
	h.rect(px,py,655,301,Color("101f2e"))
	for i in 11:
		h.line(px+i*65,py,px+i*65,py+301,Color("627b9522"))
	for i in 5:
		h.line(px,py+34+i*62,px+655,py+34+i*62,Color("627b9522"))
	for r in range(8,0,-1):
		h.draw_circle(Vector2(px+330,py+154),r*18,Color(paint,.018))
	h.draw_arc(Vector2(px+330,py+154),144,0,TAU,96,Color(paint,.27),1.2,true)
	h.corner(px,py,1,1,paint)
	h.corner(px+655,py+301,-1,-1,paint)
	var hero=selected in Kit.HERO
	h.txt(Kit.LABELS[selected],px+21,py+27,25,h.WHITE)
	h.txt(Kit.TYPES[selected],px+21,py+58,15,h.TEXT)
	if hero:
		h.cut(px+542,py+16,95,29,Color(paint,.16),6)
		h.txt("英雄级",px+590,py+29,17,paint,.5)
	var preview=h.viewer.view(selected,g.arms._opaque,g.t)
	h.draw_texture_rect(preview,Rect2(px+79,py+29,500,240),false)
	h.txt(Kit.PERKS[selected],px+327,py+274,17,paint,.5)
	var choices=["grenade"] if slot==3 else Kit.OPTIONS[slot]
	var w=(655.-(choices.size()-1)*10.)/choices.size()
	for i in choices.size():
		var id=choices[i]
		var left=px+i*(w+10)
		var over=h.button("gear"+str(i),left,y+440,w,57)
		var active=selected==id
		h.rect(left,y+440,w,57,Color(paint,.18) if active else (Color("344f63") if over else Color("192c3d")))
		if active: h.rect(left,y+494,w,3,paint)
		h.txt(Kit.LABELS[id],left+w/2,y+467,19,paint if active else h.WHITE,.5)
	var stats=""
	if Kit.GUNS.has(selected):
		var spec=Kit.GUNS[selected]
		stats="基础伤害   %d      射速   %d 发/分      弹匣   %d      换弹   %.2f 秒"%[spec.damage,roundi(60./spec.period),spec.stock,spec.reload]
	elif selected=="grenade": stats="中心伤害   1180      爆炸半径   7.6 米      引信   1.48 秒"
	elif selected=="axe": stats="轻击   530      重击   1087      重击前摇   0.20 秒"
	else: stats="轻击   615      重击   1261      重击前摇   0.20 秒" if hero else "轻击   430      重击   882      重击前摇   0.20 秒"
	h.txt(stats,px+328,y+523,16,h.TEXT,.5)
	h.line(x+39,y+553,x+943,y+553,h.SOFT)
	h.txt("1 / 2 / 3  选背包      B  装备      Esc  取消",x+42,y+600,17,h.TEXT)
	h.action("equip","装备背包",x+685,y+573,259,56)
