extends RefCounted

const Kit=preload("res://loadouts.gd")
const Paint=preload("res://front.gd")
const Combat=preload("res://combat_hud.gd")
const SUN=Color("ffd274")
const WHITE=Color("fffaf0")
const MINT=Color("66f2d9")
const ICE=Color("bdd4e2")
const INK=Color("071322")
const HEAT=Color("ff6845")

# A common light source on slanted edges ties the counter to the kill ribbon.
static func _strip(h,x,y,w,depth,skew,left,right):
	h.draw_polygon(PackedVector2Array([Vector2(x+skew,y),Vector2(x+w,y),Vector2(x+w-skew,y+depth),Vector2(x,y+depth)]),PackedColorArray([left,right,right,left]))

static func _digits(h,value,x,y,size,color,anchor=1.):
	h.draw_set_transform_matrix(Transform2D(Vector2.RIGHT,Vector2(-.165,1.),Vector2(x,y)))
	h.txt(value,0,2,size,INK,anchor)
	h.txt(value,0,0,size,color,anchor)
	h.draw_set_transform(Vector2.ZERO)

static func _key(h,key,x,y,lit=false):
	h.cut(x-12,y-10,25,21,SUN if lit else Color("b8d5e533"),4)
	h.txt(key,x,y-1,14,INK if lit else WHITE,.5)

static func _art(h,id,x,y,w):
	# All inventory and kill icons come from the same thumbnail atlas.
	# Special forms have no locker entry and use their own vector symbols.
	if id in ["claws","spore","claymore","hero_knife"]:
		h.draw_set_transform(Vector2(x,y),0.,Vector2.ONE*(w/150.))
		match id:
			"claws":
				for i in 3:
					var at=Vector2((i-1)*22,absf(i-1)*5.)
					h.poly([at+Vector2(29,-29),at+Vector2(9,-6),at+Vector2(-18,22),at+Vector2(-31,25),at+Vector2(-21,12)],Color("963b32"))
					h.poly([at+Vector2(29,-29),at+Vector2(-12,12),at+Vector2(-31,25),at+Vector2(-14,3)],HEAT)
					h.line(at.x-25,at.y+18,at.x+25,at.y-25,Color("ffcc94"),2.1)
			"spore":
				for sign_x in [-1,1]:
					var origin=Vector2(-23,sign_x*10)
					h.draw_circle(origin,13.,Color("176175"))
					h.draw_circle(origin,9.,MINT,false,3.,true)
					h.line(-21,origin.y,45,origin.y,MINT,4.)
					h.line(-17,origin.y,59,origin.y,WHITE,1.4)
					Combat.flash(h,-22,origin.y,12.,WHITE)
			_:
				for n in (2 if id=="hero_knife" else 1):
					h.draw_set_transform(Vector2(x,y),.30 if n else -.30,Vector2.ONE*(w/150.))
					h.poly([Vector2(-27,-7),Vector2(63,-7),Vector2(42,5),Vector2(-27,7)],SUN)
					h.poly([Vector2(-24,-5),Vector2(56,-6),Vector2(-22,2)],WHITE)
					h.line(-55,0,-26,0,Color("ac673e"),7.)
					h.line(-26,-13,-26,14,SUN,6.)
					h.line(-56,-4,-56,4,SUN,6.)
		h.draw_set_transform(Vector2.ZERO)
		return
	var entry=Kit.FROM_OLD.get(id,id)
	h.locker._pic(h,entry,x+1,y+3,w,Color("020614dd"))
	h.locker._pic(h,entry,x,y,w,Color(1.2,1.18,1.14,1.))

static func _badge(h,at,label,tint):
	# Compact symbols remain distinct even when the text is very small.
	h.draw_set_transform(at)
	if label=="爆头":
		h.draw_arc(Vector2.ZERO,9.,0.,TAU,32,tint,2.,true)
		for i in 4:
			var d=Vector2.from_angle(i*PI*.5)
			h.draw_line(d*5.,d*14.,tint,2.,true)
		h.draw_circle(Vector2.ZERO,2.,WHITE)
	elif label=="斩杀":
		Combat.crest(h,0,0,tint)
	elif label=="感染":
		Combat.crest(h,0,0,tint,true)
	elif label=="爆破":
		Combat.flash(h,0,0,14.,tint)
		h.draw_set_transform(at,PI*.25)
		Combat.flash(h,0,0,11.,tint)
	else:
		for yy in [-6.,1.]:
			h.draw_polyline(PackedVector2Array([Vector2(-10,yy),Vector2(0,yy+6),Vector2(10,yy)]),tint,3.,true)
	h.draw_set_transform(Vector2.ZERO)

# A bevelled, winged rank insignia. Wings open by tier and the central
# shield follows the actual chain count, including a multi-target volley.
static func _wings(h,x,y,n,hit):
	var metal=h.Medal.accent(n) if n>=7 else MINT if n==2 else SUN if n==3 else HEAT if n<=5 else Color("ff4965")
	var level=clampi(n-1,1,3)
	h.draw_set_transform(Vector2(x,y),0.,Vector2.ONE*(1.+.15*hit))
	for side in [-1,1]:
		for k in level:
			var at=Vector2(side*18,-14+k*9)
			var tip=at+Vector2(side*(27-k*4),-9)
			h.draw_colored_polygon(PackedVector2Array([at,tip,tip+Vector2(-7*side,9),at+Vector2(0,9)]),metal.darkened(k*.13))
			h.draw_polyline(PackedVector2Array([at,tip]),WHITE,1.4,true)
	var shape=PackedVector2Array([Vector2(-26,-15),Vector2(0,-23),Vector2(26,-15),Vector2(21,14),Vector2(0,29),Vector2(-21,14)])
	h.draw_colored_polygon(shape,metal)
	var inset=PackedVector2Array()
	for point in shape: inset.append(point*.88)
	h.draw_colored_polygon(inset,INK)
	h.draw_polyline(PackedVector2Array([shape[0],shape[1],shape[2]]),WHITE,1.8,true)
	h.draw_polyline(PackedVector2Array([Vector2(-15,13),Vector2(0,22),Vector2(15,13)]),metal,3.,true)
	h.draw_set_transform(Vector2.ZERO)
	_digits(h,n,x,y-3,(31 if n<10 else 23 if n<100 else 18)+floori(hit*5.),WHITE,.5)
	h.cut(x-21,y+14,42.,16.,metal,4.)
	h.txt("连杀",x,y+21,13,INK,.5)

static func kill_label(row):
	return "刺刀爆头" if row.get("bayonet_head",false) else row.action

static func team(h,g):
	if g.duel or g.practice: return
	var y=29.
	if g.combo>0:
		y=92. if not g.feed.is_empty() and g.clock-g.feed[0].at<g.REPORT_LIFETIME else 64.
	for row in g.reports:
		var age=g.clock-row.at
		if age<0. or age>=g.REPORT_LIFETIME: continue
		var x=h.width-305.+26.*(1.-smoothstep(0.,.12,age))+320.*smoothstep(3.96,g.REPORT_LIFETIME,age)
		var c=HEAT if row.infected else MINT
		var v=MINT if row.infected else HEAT
		_strip(h,x,y,281.,30.,7.,Color("0a16259e"),Color("071321ed"))
		h.cut(x+274,y,9,30,SUN if row.mine else Color(v,.8),6.)
		if row.combo>1:
			h.cut(x-3,y+3,44,24,Color("783625") if row.combo>=4 else Color("304653"),6.)
			h.txt("×%d"%row.combo,x+19,y+14,15,SUN,.5)
		h.txt(row.killer,x+73,y+14,16,c,.5,true)
		_art(h,row.id,x+136,y+15,64.)
		if row.get("bayonet_head",false):
			h.txt("刺刀",x+185,y+7,12,SUN,.5,true)
			h.txt("爆头",x+185,y+21,13,HEAT,.5,true)
		elif row.action=="击杀":
			h.line(x+178,y+10,x+184,y+15,ICE,2.)
			h.line(x+184,y+15,x+178,y+20,ICE,2.)
		else:
			h.txt(row.action,x+185,y+14,14,SUN if row.action!="感染" else HEAT,.5)
		h.txt(row.victim,x+237,y+14,16,SUN if row.mine else v,.5,true)
		y+=33.

# The large ribbon fades. Keep the round count visible after the last
# weapon card has gone away, without covering the four other reports.
static func _round_total(h,g):
	if g.combo<=0 or g.practice: return
	var x=h.width-199.
	var tone=h.Medal.accent(g.combo) if g.combo>=2 else MINT
	_strip(h,x,24.,176.,32.,7.,Color("10202fb0"),Color("061420f4"))
	h.cut(x+166.,24.,10.,32.,tone,6.)
	_badge(h,Vector2(x+22.,40.),"连杀",tone)
	h.txt("本回合",x+42.,39.,14,ICE,0.,true)
	h.txt("%d 连杀"%g.combo,x+153.,39.,18,tone,1.,true)

static func streak(h,g):
	if g.duel: return
	if g.feed.is_empty() or g.clock-g.feed[0].at>=g.REPORT_LIFETIME:
		_round_total(h,g)
		return
	var card=g.feed[0]
	var age=g.clock-card.at
	if age<0.: return
	var tier=clampi(card.combo-1,0,3)
	var tint=h.Medal.accent(card.combo) if card.combo>=7 else HEAT if card.infected else SUN if tier or card.action=="斩杀" else MINT
	var hit=1.-smoothstep(.035,.24,age)
	var x=h.width-340.+42.*(1.-smoothstep(0.,.105,age))+358.*smoothstep(3.94,g.REPORT_LIFETIME,age)
	var y=24.
	var tone=Color("451e1cde") if card.infected else Color("49321fde") if tier else Color("164046df")
	# Reserve the left column only once a chain has actually started.
	var inset=0. if tier else 77.
	_strip(h,x-17+inset,y+4,337.-inset,55.,14.,Color(tone,0.),Color("07111df4"))
	_strip(h,x+7+inset,y+4,184.-inset,55.,14.,tone,Color("0b1d28bd"))
	_strip(h,x+25+inset,y+3,294.-inset,2.,.5,Color(tint,.45),tint)
	h.cut(x+296,y+4,22,55,Color(tint,.18),14)
	h.cut(x+300,y+4,18,55,tint,14)
	_strip(h,x+10+inset,y+58,294.-inset,2.,.5,Color(tint,.03),Color(tint,.28))
	if tier:
		_wings(h,x+44,y+27,card.combo,hit)
		h.line(x+85,y+11,x+74,y+51,Color(ICE,.35))
	_art(h,card.id,x+139,y+31,106.)
	var special=card.get("bayonet_head",false)
	_badge(h,Vector2(x+214,y+21),"爆头" if special else card.action,HEAT if special else tint)
	Paint.fit(h,kill_label(card),x+233,y+20,17 if special else 18,66,SUN if special else tint)
	Paint.fit(h,Kit.LABELS.get(card.id,"近战"),x+201,y+44,14,94,WHITE)
	if hit>0.:
		_strip(h,x+36+inset,y+4,245.-inset,55.,13.,Color(WHITE,.21*hit),Color(tint,0.))
		Combat.flash(h,x+61+inset+(208.-inset)*(1.-hit),y+4,16.*hit+.1,Color(WHITE,hit))

static func _extras(h,g,right,y):
	# The current slot's full name is shown below. Keep the other two
	# throwables legible with the same images and keys used by the locker.
	if g.player.hero:
		var sword=g.blade=="claymore"
		_strip(h,right-240,y-16,240.,32.,7.,Color("0f2335aa"),Color("06121cec"))
		_key(h,1,right-215,y,not sword)
		h.txt("利刃",right-196,y-1,15,WHITE)
		_key(h,2,right-142,y,sword)
		h.txt("英雄剑",right-124,y-1,15,WHITE)
		_key(h,"V",right-51,y)
		h.txt("切换",right-34,y-1,14,ICE)
		return
	for i in 2:
		var x=right-147.+i*76.
		var on=g.weapon==4 and g.belt_active==(i==1)
		var n=g.grenades if not i else g.pouch
		h.cut(x-10,y-17,83.,34.,Color("624424ee") if on else Color("0b1827de"),7.)
		h.txt(4+i,x+4,y-2,14,SUN if on else ICE,.5)
		_art(h,g.backup_throw() if i else g.payload,x+28,y,60.)
		h.txt("×"+str(n),x+55,y-1,14,SUN if n>0 else HEAT,.5)
		if on: h.cut(x-9,y+15,76.,2.,SUN,1.)
	h.cut(right-224,y-17,70.,34.,Color("0b1827e5"),7.)
	h.txt("B",right-209,y-1,14,ICE,.5)
	h.txt("补给" if g.cache.equipped else "%02d"%(g.bag+1),right-181,y-1,15,WHITE,.5)

static func _meter(h,right,y,n,amount,tint):
	var step=151./n
	for i in n:
		var x=right-151.+i*step
		var part=clampf(amount-i,0.,1.)
		h.cut(x,y,step+1.1,8.,Color("46555fd6"),2.4)
		if part>0.:
			Combat.ramp(h,x,y,step+1.1,8.,2.4,tint.lerp(WHITE,.38),tint if part>=1. else Color(tint,part*.72))

static func _ammo(h,g,right,y,id):
	var current=g.mag[g.weapon]
	var free=g.free_fire() or g.skills.magazine_free(id)
	var cap=g.stock[g.weapon]
	var low=not free and current<maxi(1,mini(8,ceili(cap*.22)))
	var loading=g.reload_time>0.
	var tint=SUN if free else HEAT if low and not loading else MINT
	var ink=HEAT if low else SUN if free else WHITE
	var value="∞" if g.free_fire() or (free and id=="A113") else str(current)
	var reserve="余量" if Kit.GUNS[id].effect=="cell" else str(g.reserve[g.weapon])
	var sz=43 if value.length()<3 else 38 if value.length()==3 else 31
	_digits(h,value,right-75,y-35,sz,ink)
	h.line(right-67,y-15,right-54,y-46,tint,2.5)
	_digits(h,reserve,right-1,y-29,21 if reserve.length()<4 else 18,ICE)
	var fraction=1.-g.reload_time/g.reload_max if loading else float(current)/cap
	_meter(h,right,y-3,15,15.*fraction,tint)
	if loading:
		# Keep the paused progress at bottom right, clear the hit area.
		if g.aux.stab>0.: return
		var hint="换弹中"
		if g.aux.reload_melee(id):
			hint+="   ·   按住右键"+("连续枪托攻击" if Kit.ALT[id]=="butt" else "连续突刺")
		h.txt(hint,h.center.x,h.center.y+72,16,WHITE,.5,true)
		h.rect(h.center.x-72,h.center.y+92,144,6,h.PLATE)
		h.rect(h.center.x-72,h.center.y+92,144.*fraction,6,MINT)
	elif low:
		h.txt("[ R ]  换弹" if g.reserve[g.weapon]>0 else "寻找绿色补给箱",h.center.x,h.center.y+71,16,SUN,.5,true)

static func _melee(h,g,right,y,tint):
	var p=g.player
	var note="右键突刺" if Kit.gesture(g.blade)=="knife" else "右键重击"
	var label="左键轻击"
	if p.infected:
		note="右键重爪"
		label="左键轻爪"
	if g.weapon==4:
		note="松开投掷" if g.pin_down else "左远投   右近投"
		label="剩余   × %d"%g.throw_count()
	elif p.alpha and p.ascended:
		label="2   双束射线"
		note="剩余   %d / %d"%[p.ray_cells,p.CELL_LIMIT]
	elif g.weapon==2 and g.blade=="C032":
		label="左键锯击"
		note="右键重击"
	if g.weapon!=4 and g.melee>0.:
		note="重击出手" if g.heavy and g.windup>0. else "攻击中" if g.windup>0. else "收招中"
	h.txt(label,right-2,y-45,18,WHITE,1.)
	h.txt(note,right-2,y-19,16,tint,1.)
	if p.alpha and p.ascended:
		_meter(h,right,y-3,p.CELL_LIMIT,p.ray_cells+p.cell_progress,MINT)
	elif g.weapon!=4 and g.melee>0.:
		_meter(h,right,y-3,15,15.*(1.-g.melee/g.melee_length),tint)
	else:
		h.cut(right-151,y+1,151,2,tint,1.)

static func _rays(h,g,right,y):
	var p=g.player
	var tint=SUN if p.ray_cells<=4 else MINT
	var note="按住连射"
	if p.ray_cells==0: note="回充中"
	elif g.windup>0.: note="蓄力中"
	elif g.missiles.cooldown>.1: note="冷却  %.1f 秒"%g.missiles.cooldown
	h.cut(right-221,y-111,235,31,h.PLATE,6)
	h.txt(note,right-207,y-96,15,tint)
	h.txt("3   切回利爪",right-3,y-96,15,WHITE,1.)
	_digits(h,p.ray_cells,right-73,y-35,40,WHITE)
	h.line(right-62,y-15,right-50,y-46,tint,2.)
	_digits(h,p.CELL_LIMIT,right-3,y-29,22,ICE)
	_meter(h,right,y-3,p.CELL_LIMIT,p.ray_cells+p.cell_progress,tint)
	if g.windup>0.:
		var progress=1.-g.windup/g.missiles.CHARGE
		h.draw_arc(h.center,23.,-PI*.5,-PI*.5+TAU*progress,36,MINT,2.8,true)

static func draw(h,g,y):
	var id=g.weapon_id()
	var p=g.player
	var gilded=Kit.is_gold(id) or p.hero
	var tint=HEAT if id=="claws" else SUN if gilded or id in Kit.HERO else MINT
	var right=h.width-24.
	var x=right-368.
	var top=y-73.
	var bg=Color("51381bf2") if gilded else Color("3d1d20ed") if id=="claws" else Color("142d40eb")
	_strip(h,x,top,368.,88.,15.,bg,Color("05111cf2"))
	_strip(h,x+15,top,353.,2.,.5,Color(tint,.78),Color(ICE,.17))
	_strip(h,x,top+86,353.,2.,.5,Color(tint,.21),Color(tint,.79))
	for j in 3:
		h.cut(x+1-j*5,top+44+j*7,9.5,42.-j*9,Color(tint,.86-.24*j),7.-1.5*j)
	h.line(x+198,top+10,x+184,top+77,Color("d1e7ed42"),1.35)
	_art(h,id,x+103,y-45,168. if g.weapon in [0,2] and not p.hero else 137.)
	var slot=[1,2,3,3,5 if g.belt_active else 4,2][g.weapon]
	if p.hero: slot=1 if id=="hero_knife" else 2
	_key(h,slot,x+28,y-3,true)
	Paint.fit(h,Kit.LABELS.get(id,"近战"),x+49,y-5,16,130,tint if gilded else WHITE)
	if not p.infected: _extras(h,g,right,y-94)
	if g.weapon<=2: Combat.specialty(h,g,y)
	if g.weapon<2: _ammo(h,g,right-26.,y,id)
	elif g.weapon==5: _rays(h,g,right-26.,y)
	else: _melee(h,g,right-26.,y,tint)
