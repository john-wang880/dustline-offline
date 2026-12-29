extends RefCounted

const Trim=preload("res://front.gd")
const Kit=preload("res://strain.gd")
const ROWS=[
	["冲刺追击","6 秒内高速移动，生命越低越快。","跳跃时可减轻中弹减速。"],
	["范围牵制","让 8 米内看得见的人类减速 6 秒。","每命中一人加 2 分。"],
	["封锁射击","命中后封枪 6 秒，加 3 分。","击中英雄改为造成 1000 点伤害。"],
	["潜入绕后","隐身 6 秒，贴近敌人仍会被发现。","挥爪或受伤会提前现身。"],
	["正面防御","开盾减伤并减速，再按 F 或挥爪收盾。","留意高处火力和身后，收盾恢复能量。"],
	["支援转移","瞄准队友传送，双方各回最多 300 生命。","到达后加速 3 秒，可穿过人群。"]
]
var pending=0
var bonus=true

func open(g):
	if not g.ultimate or g.state!="menu" or g.panel!="": return
	pending=g.strain.choice
	bonus=g.strain.enhanced
	g.panel="strain"

func command(g,key:String):
	if g.panel!="strain": return
	if key=="close":
		g.panel=""
	elif key=="boost_strain":
		bonus=not bonus
	elif key.begins_with("strain_"):
		pending=clampi(int(key.substr(7)),0,5)
	elif key=="equip_strain" or key=="trial":
		g.strain.select(pending)
		g.strain.enhanced=bonus
		g.panel=""
		g.apply_options()
		if key=="trial": g.strain.try_now(g)

func shortcut(h,event):
	var key=event.physical_keycode if event.physical_keycode else event.keycode
	if key>=KEY_1 and key<=KEY_6:
		h.activate("strain_"+str(key-KEY_1))
		return
	match key:
		KEY_LEFT,KEY_A: h.activate("strain_"+str((pending+5)%6))
		KEY_RIGHT,KEY_D: h.activate("strain_"+str((pending+1)%6))
		KEY_UP,KEY_DOWN,KEY_W,KEY_S: h.activate("strain_"+str((pending+3)%6))
		KEY_V: h.activate("boost_strain")
		KEY_T: h.activate("trial")
		KEY_ENTER,KEY_KP_ENTER: h.activate("equip_strain")
		KEY_ESCAPE,KEY_Z: h.activate("close")

# Each seal uses the same drawing space as the small in-match indicator.
# No texture scaling or glyph fallback on a high-DPI display.
static func seal(h,c:Vector2,r:float,i:int,color:Color):
	var ink=Color("07141f")
	var u=r/24.
	var thin=maxf(1.25,1.82*u)
	var points=PackedVector2Array()
	match i:
		Kit.WIND:
			for j in 3:
				var x=c+Vector2(-15.+j*9.,1.)*u
				var d=(11.+j*3.)*u
				h.poly([x+Vector2(-3.*u,-d),x+Vector2(7.*u,0),x+Vector2(-8.*u,d),x+Vector2(-3.*u,d),x+Vector2(14.*u,0),x+Vector2(2.*u,-d)],color)
		Kit.HOWL:
			for side in [-1.,1.]:
				var a=PI if side<0. else 0.
				for n in 2:
					h.draw_arc(c,(13+7*n)*u,a-.657,a+.657,20,color,(3.9-n)*u,true)
			for n in range(-1,2):
				var x=c+Vector2(n*6.*u,0.)
				var d=15.*u if n else 22.*u
				h.poly([x+Vector2(0,-d),x+Vector2(2.4*u,0),x+Vector2(0,d),x-Vector2(2.4*u,0)],color)
		Kit.SNARE:
			for j in 6:
				var delta=Vector2.from_angle(PI/6.+TAU*j/6.)*r
				h.draw_line(c,c+delta,Color(color,.71),thin,true)
				points.append(c+.82*delta)
				points.append(c+.47*delta.rotated(PI/6.))
			points.append(points[0])
			h.draw_polyline(points,color,thin*1.37,true)
			h.draw_circle(c,r*.25,color,true,-1.,true)
		Kit.FADE:
			for j in [1.,-1.]:
				for k in 17:
					var along=k/8.-1.
					points.append(c+Vector2(j*along*r,j*sin(k*PI/16.)*.52*r))
			h.draw_polyline(points,color,thin*1.37,true)
			h.draw_circle(c,r*.276,color,true,-1.,true)
			var a=Vector2(16,-19)*u
			h.draw_line(c-a,c+a,ink,5.2*u,true)
			h.draw_line(c-a,c+a,color,2.65*u,true)
		Kit.PLATE:
			for scale in [1.,.73]:
				var s=u*scale
				h.poly([c+Vector2(0,-21)*s,c+Vector2(18,-13)*s,c+Vector2(14,7)*s,c+Vector2(0,22)*s,c+Vector2(-14,7)*s,c+Vector2(-18,-13)*s],color if scale==1. else ink)
			h.poly([c+Vector2(0,-11)*u,c+Vector2(8,-6)*u,c+Vector2(0,11)*u,c+Vector2(-8,-6)*u],color)
		Kit.GATE:
			for j in [-1.,1.]:
				for k in 33:
					var a=TAU*k/32.
					points.append(c+Vector2(j*11.+7.*cos(a),17.*sin(a))*u)
				h.draw_polyline(points,color,thin*1.48,true)
				points.clear()
			h.draw_line(c-Vector2(13,0)*u,c+Vector2(13,0)*u,ink,6.*u,true)
			h.draw_line(c-Vector2(13,0)*u,c+Vector2(13,0)*u,color,thin*1.43,true)
			h.poly([c+Vector2(18,0)*u,c+Vector2(7,-7)*u,c+Vector2(7,7)*u],color)

func tag(h,g):
	var x=h.width-402
	if h.buttons.has("personal"): x-=244.
	var over=h.button("strain",x,28,232,45)
	var id=g.strain.choice
	var tone=Kit.COLOR[id]
	Trim.panel(h,x,28,232,45,Trim.HOT if over else Trim.PANEL,Trim.DIM,tone if over else Trim.EDGE)
	seal(h,Vector2(x+24,50),13,id,tone)
	h.txt("变异技能",x+46,50,16,Trim.COOL)
	h.txt(Kit.NAMES[id],x+150,50,17,tone,.5)
	h.cut(x+196,39,24,23,tone,3)
	h.txt("Z",x+208,50,14,Trim.DIM,.5)

func _tile(h,id,x,y):
	var over=h.button("strain_"+str(id),x,y,344,187)
	var active=id==pending
	var tone=Kit.COLOR[id]
	var color=tone if active or over else Color(tone,.34)
	var top=Trim.PANEL.lerp(tone,.17 if active else .1 if over else .02)
	Trim.panel(h,x,y,344,187,top,Trim.DIM,color if active or over else Trim.EDGE,13)
	h.rect(x+14,y,91 if active else 43,3,tone if active else Color(tone,.51))
	var c=Vector2(x+53,y+58)
	h.draw_circle(c,34.,Color(tone,.085),true,-1.,true)
	for j in 3:
		var a=TAU*j/3.-.52
		h.draw_arc(c,35.,a,a+1.77,24,color,1.8,true)
	seal(h,c,24,id,tone)
	h.txt(Kit.NAMES[id],x+106,y+39,25,Trim.LITE)
	h.txt(ROWS[id][0],x+107,y+72,16,tone)
	h.txt(int(Kit.maximum(id,bonus)),x+314,y+72,17,Trim.FROST if bonus else Trim.LITE,1.)
	h.txt("生命",x+262,y+72,14,Trim.COOL,1.)
	if active:
		h.cut(x+265,y+18,58,24,tone,4)
		h.txt("已选",x+294,y+30,15,Trim.DIM,.5)
	else:
		h.txt("%02d"%(id+1),x+315,y+30,18,Trim.COOL,1.)
	h.line(x+20,y+106,x+323,y+106,Trim.EDGE)
	Trim.fit(h,ROWS[id][1],x+21,y+130,16,304,Trim.LITE)
	Trim.fit(h,ROWS[id][2],x+21,y+158,16,304,Trim.COOL)

func draw(h,g):
	var x=roundf(h.center.x-562.)
	var y=roundf(h.center.y-330.)
	Trim.panel(h,x,y,1124,660,Color("12232ffb"),Color("07101afc"),Trim.EDGE,16)
	h.rect(x+32,y,96,4,Kit.COLOR[pending])
	h.txt("变异技能",x+32,y+46,33,Trim.LITE)
	h.txt("终极变异",x+207,y+47,17,Kit.COLOR[pending])
	h.line(x+304,y+33,x+304,y+60,Trim.EDGE)
	h.txt("被感染后生效，母体仍使用疾袭护盾。",x+327,y+47,17,Trim.COOL)
	var booster=h.button("boost_strain",x+696,y+24,261,43)
	var perk=Trim.FROST if bonus else Trim.COOL
	Trim.panel(h,x+696,y+24,261,43,Trim.HOT if booster else Trim.PANEL,Trim.DIM,perk if booster or bonus else Trim.EDGE,5)
	h.cut(x+709,y+33,27,25,Color(perk,.18),3.)
	h.txt("V",x+722,y+45,16,perk,.5)
	h.txt("变异强化",x+748,y+45,17,Trim.LITE)
	h.txt("生命 +1000" if bonus else "已关闭",x+939,y+45,16,perk,1.)
	var closing=h.button("close",x+973,y+24,116,43)
	Trim.panel(h,x+973,y+24,116,43,Trim.HOT if closing else Trim.PANEL,Trim.DIM)
	h.txt("Esc   返回",x+1031,y+45,16,Trim.LITE,.5)
	for i in 6:
		_tile(h,i,x+32+(i%3)*358,y+91+floori(i/3.)*201)
	var tone=Kit.COLOR[pending]
	var cooldown=int(Kit.COOLDOWN[pending])
	var hint="按 F 释放    冷却 %d 秒"%cooldown if cooldown else "按 F 开关    消耗能量"
	h.txt(Kit.NAMES[pending],x+35,y+522,24,tone)
	h.txt(hint,x+165,y+522,17,Trim.LITE)
	h.txt("按 1 至 6 选择。试用会开始一场独立对局，不计入赛程。",x+35,y+558,16,Trim.COOL)
	h.line(x+34,y+587,x+1089,y+587,Trim.EDGE)
	h.txt("基础生命  %d"%int(Kit.HP[pending]),x+35,y+619,16,Trim.LITE)
	h.txt("+ 1000" if bonus else "+ 0",x+173,y+619,16,perk)
	h.txt("仅强化你的普通变异体，不影响母体或解药。",x+287,y+619,16,Trim.COOL)
	var test=h.button("trial",x+618,y+498,219,66)
	Trim.panel(h,x+618,y+498,219,66,Trim.HOT if test else Trim.PANEL,Trim.DIM,tone if test else Trim.EDGE,10)
	h.txt("T    直接试用",x+728,y+530,20,Trim.LITE,.5)
	Trim.primary(h,"equip_strain","确认选择",x+851,y+498,239,66)
	h.txt("Enter  确认",x+1087,y+620,16,Trim.COOL,1.)

func locked(g):
	var kit=g.strain
	return kit.partner if kit.cast>0. else kit.acquire(g)

func battle(h,g):
	var kit=g.strain
	var id=kit.active
	if id<=Kit.WIND or g.player.respawn>0. or g.cure_time>0.: return
	var tone=Kit.COLOR[id]
	var c=h.center
	if id==Kit.PLATE and kit.plate:
		# Leave a broad, clear firing slit. Only the rim intercepts the view.
		var flash=kit.reflect/.149
		for side in [-1.,1.]:
			var x=c.x+side*h.height*.448
			var rim=PackedVector2Array()
			for p in [Vector2(-.18,-.32),Vector2(-.036,-.29),Vector2(0,-.23),Vector2(0,.18),Vector2(-.071,.26),Vector2(-.209,.31)]:
				rim.append(Vector2(x+p.x*side*h.height,c.y+p.y*h.height))
			h.draw_polyline(rim,Color(tone,.083+.19*flash),13.,true)
			h.draw_polyline(rim,Color(tone,.51+.45*flash),1.8+flash,true)
			for j in 8:
				var y=c.y+(j-4)*21.
				h.line(x+6*side,y,x+side*(18. if j%4==0 else 12.),y,tone,1.35)
		if flash>.0:
			h.draw_texture_rect(h.shade,Rect2(Vector2.ZERO,h.size),false,Color(tone,.4*flash))
	elif id==Kit.GATE and g.player.special<=0.:
		var target=locked(g)
		if is_instance_valid(target):
			var point=target.upper(1.24)
			if not g.cam.is_position_behind(point):
				var at=g.cam.unproject_position(point)
				var r=24. if kit.cast<=0. else 17.+kit.cast*18.
				for sign_x in [-1.,1.]:
					for sign_y in [-1.,1.]:
						h.corner(at.x+r*sign_x,at.y+r*sign_y,-sign_x,-sign_y,tone)
				var dist=g.player.position.distance_to(target.position)
				h.txt(target.title+"   %.0f 米"%dist,at.x,at.y+r+21.,16,tone,.5,true)
			if kit.cast>0.:
				h.draw_arc(c,21.,-PI*.5,-PI*.5+TAU*(1.-kit.cast/Kit.GATE_CAST),48,tone,3.5,true)
	elif id==Kit.FADE and g.player.veiled>0.:
		h.draw_texture_rect(h.shade,Rect2(Vector2.ZERO,h.size),false,Color(tone,.33))
	if kit.pulse>.0:
		var t=1.-kit.pulse/.49
		var r=56.+t*h.height*.42
		for i in 3:
			var a=TAU*i/3.+t*.51
			h.draw_arc(c,r,a,a+1.49,42,Color(tone,.47*(1.-t)),2.,true)
	if kit.event_timer>0.:
		var y=h.height-155
		var k=clampf(kit.event_timer*6.,0.,1.)
		var width=maxf(148.,h.FONT.get_string_size(kit.event_text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x+41.)
		h.cut(c.x-width*.5,y-16,width,33,Color(Trim.DIM,.84*k),7.)
		h.txt(kit.event_text,c.x,y,17,Color(kit.last_color,k),.5)
