extends RefCounted

const Paint=preload("res://front.gd")
const Kit=preload("res://loadouts.gd")
const SUN=Color("ffce73")
const GOLD=Color("ff983c")
const FROST=Color("5ef6d9")
const ICE=Color("c7e6ed")
const DIM=Color("96b4c5")
const DARK=Color("07131df5")
const TOP=Color("183048e9")
const BORDER=Color("99d3ee45")
const SCARLET=Color("ff603f")
const VIOLET=Color("d09aff")
const WHITE=Color("fff8e1")

static func ramp(h,x,y,w,t,skew,a,b):
	var p=PackedVector2Array([Vector2(x+skew,y),Vector2(x+w,y),Vector2(x+w-skew,y+t),Vector2(x,y+t)])
	h.draw_polygon(p,PackedColorArray([a,a,b,b]))

static func flash(h,x,y,s,c):
	var p=Vector2(x,y)
	var v=PackedVector2Array()
	for i in 8: v.append(p+Vector2.from_angle(i*PI*.25)*s*(.233 if i%2 else 1.))
	h.draw_colored_polygon(v,c)

# Only the player's latest streak and the confirmed weapon go here. The
# leading face of the medallion catches the light once per kill.
static func streak(h,g):
	if g.feed.is_empty() or g.duel: return
	var card=g.feed[0]
	var age=g.clock-card.at
	if age<0. or age>=4.2: return
	var count=card.combo
	var tint=SCARLET if card.infected else (SUN if count>1 or card.action=="斩杀" else FROST)
	var x=h.width-303.+87.*(1.-smoothstep(.0,.093,age))+286.*smoothstep(3.93,4.2,age)
	var y=29.
	var hit=1.-smoothstep(0.,.218,age)
	ramp(h,x+15,y+5,266.,54.,12.,Color("183346ef"),Color("06101af7"))
	h.cut(x+31,y+4,245,2,Color(tint,.6),1)
	h.cut(x+18,y+57,250.*(1.-age/4.21),2,Color(tint,.94),.1)
	var name=Kit.LABELS.get(card.id,"近战")
	if card.id in ["claws","spore","claymore","hero_knife"]:
		crest(h,x+103,y+31,tint,card.id=="claws" or card.id=="spore")
	else:
		h.locker._pic(h,card.id,x+103,y+34,83.,Color(.05,.07,.13,.88))
		h.locker._pic(h,card.id,x+103,y+31,83.)
	h.line(x+147,y+14,x+142,y+50,Color(ICE,.23))
	Paint.fit(h,name,x+157,y+20,16,106,WHITE)
	Paint.fit(h,card.action,x+157,y+41,14,106,tint)
	var center=Vector2(x+35,y+31)
	h.draw_set_transform(center,-.056*hit,Vector2.ONE*(1.+hit*.26))
	var rim=PackedVector2Array([Vector2(-34,-20),Vector2(-19,-29),Vector2(19,-29),Vector2(34,-20),Vector2(26,16),Vector2(0,34),Vector2(-26,16)])
	h.draw_colored_polygon(rim,Color("100e14"))
	h.draw_polygon(rim,PackedColorArray([tint,tint,WHITE,tint,SCARLET,GOLD,tint]))
	var inset=PackedVector2Array()
	for p in rim: inset.append(p*.91)
	h.draw_colored_polygon(inset,Color("261d20") if count>1 else DARK)
	h.cut(-36,-20,11,4,tint,2.)
	h.cut(25,-20,11,4,tint,2.)
	h.txt("×", -18,-5,18,tint,.5)
	h.txt(count,6,-6,28 if count<10 else 22,WHITE,.5)
	h.txt("连击",0,15,12,tint,.5)
	flash(h,19,-26,12.*hit+.1,Color(WHITE,hit))
	h.draw_set_transform(Vector2.ZERO)

static func crest(h,x,y,c,mutant=false):
	if mutant:
		for j in 3:
			var a=x+j*8-5
			h.poly([Vector2(a+7,y-14),Vector2(a+3,y+6),Vector2(a-7,y+15),Vector2(a-2,y+3)],c)
		return
	for sign_x in [-1.,1.]:
		var s=sign_x
		h.poly([Vector2(x-11*s,y+10),Vector2(x-5*s,y+10),Vector2(x+13*s,y-9),Vector2(x+15*s,y-15),Vector2(x+9*s,y-13)],c)
		h.line(x-3*s,y+12,x-13*s,y+2,c,2.5)
		h.line(x-8*s,y+7,x-15*s,y+14,c,3.)

static func personal(h,g,y):
	if g.player.infected or g.duel or g.practice or not g.block_enabled: return
	var active=g.block_ready
	var flash_amount=1.-smoothstep(0.,.87,g.clock-g.blocked_at)
	var tone=FROST if active else DIM.lerp(SUN,flash_amount)
	Paint.panel(h,24,y-155,185,32,Color("173847") if active else TOP,DARK,Color(tone,.57),6.)
	h.icon("shield",43,y-139,tone,.59)
	h.txt("防抓血清" if flash_amount<.01 else "已拦截爪击",63,y-140,15,tone)
	h.cut(153,y-148,43,19,Color(tone,.16),4)
	h.txt("× 1" if active else "耗尽",174,y-139,14,WHITE if active else tone,.5)

static func antidote(h,g,cx,y):
	var remaining=minf(g.serum,maxf(0.,g.remain-g.FINAL_WINDOW))
	var ready=g.remain>g.FINAL_WINDOW+g.INJECTION_TIME
	var color=FROST if ready else SCARLET
	Paint.panel(h,cx-164,y-96,328,48,TOP,DARK,Color(color,.6),8.)
	h.cut(cx-149,y-87,29,25,color,4)
	h.txt("E",cx-135,y-76,17,DARK,.5)
	h.txt("使用解药   恢复人类" if ready else "终局将至   无法注射",cx-106,y-76,17,WHITE)
	h.txt("%.1f 秒"%remaining,cx+145,y-76,16,color,1.)
	ramp(h,cx-149,y-57,298.*clampf(remaining/g.SERUM_TIME,.001,1.),4.,0.,color,ICE)

static func vitals(h,g,y,col,low):
	var p=g.player
	var fill=clampf(p.hp/p.max_hp,0.,1.)
	var theme=SCARLET if p.infected else SUN if p.hero else FROST
	var ink=SCARLET if low else theme
	Paint.panel(h,24,y-48,282,63,TOP,DARK,BORDER,9)
	h.line(24,y-36,24,y+14,theme,2.5)
	h.cut(33,y-41,41,36,Color(theme,.13),7)
	if p.hero: crest(h,53,y-23,theme)
	elif p.infected: crest(h,54,y-23,theme,true)
	else: h.icon("cross",54,y-24,ink,.84)
	h.txt(ceili(p.hp),82,y-24,29,h.WHITE)
	h.txt(p.role(),286,y-23,16,theme,1.)
	h.cut(38,y,251,6,Color("466174"),2.)
	if fill>.004: ramp(h,38,y,251*fill,6,1.,ink.lerp(WHITE,.55),ink)
	for k in range(1,5): h.line(39+k*50,y-1,37+k*50,y+7,Color(DARK,.66),1.4)
	if p.infected:
		if p.stagger>.01 or p.chill>0.:
			h.cut(196,y-86,107,30,DARK,6)
			h.txt("中弹减速" if p.chill<=0. else "冰霜减速",249,y-71,14,ICE,.5)
		return
	attack(h,g,y)

static func attack(h,g,y):
	# 25 notches map directly to the strength readout. The ten cooler
	# starting notches stay visible while extra strength builds in gold.
	var n=clampi(roundi(g.attack_percent*.1),0,25)
	var full=n==25
	var sec=g.clock-g.attack_flash
	var bloom=1.-smoothstep(.03,.42,sec)
	var hot=Color("623220f2") if full else Color("26384af6")
	var hue=SUN if not full else SUN.lerp(WHITE,.39+.34*cos(g.clock*5.2))
	var stat=FROST if n<=10 else hue
	Paint.panel(h,24,y-119,282,67,hot,Color("0a1523f6"),Color(GOLD,.88) if full else BORDER,9)
	h.line(24,y-107,24,y-53,stat,2.5)
	ramp(h,35,y-111,33.,26.,7.,Color(stat,.28),Color(stat,.053))
	# Upward chevrons are also the centre of the elimination emblem.
	for k in 2:
		var v=Vector2(51,y-108+k*8)
		h.poly([v+Vector2(-10,6),v,v+Vector2(10,6),v+Vector2(10,10),v+Vector2(0,5),v+Vector2(-10,10)],stat)
	h.txt("攻击力",73,y-99,16,WHITE)
	h.txt("%d%%"%g.attack_percent,134,y-100,22,stat)
	var tip="上限 250%"
	if full:
		tip="E  变身" if g.can_evolve() and not g.ultimate else "已满"
	elif g.attack_added>0 and sec<1.5: tip=("助攻 +" if g.assist else "+")+"%d%%"%g.attack_added
	elif g.attack_percent>100: tip="还差 %d%%"%(250-g.attack_percent)
	h.txt(tip,289,y-98,15,hue if full or sec<1.5 else DIM,1.)
	h.line(38,y-80,291,y-80,Color("010611"),2.)
	for j in 25:
		var x=37.+j*9.86+floori(j/5.)*2.
		var lit=j<n
		var glow=FROST.lerp(Color("5fb4ea"),j/10.) if j<10 and not full else GOLD.lerp(SUN,j/24.)
		if full:
			var shine=pow(maxf(.0,cos(j*.266-g.clock*3.46)),7.)
			glow=glow.lerp(WHITE,shine*.79)
		if lit and (n-j)*10<=g.attack_added: glow=glow.lerp(WHITE,bloom)
		ramp(h,x,y-78,12.,15.,4.1,glow.lerp(WHITE,.46) if lit else Color("4c5b68"),glow if lit else Color("243140"))
		if j==n and not g.ultimate and not g.duel and g.player.squad.pressure>0:
			var height=g.player.squad.pressure*15./g.Valor.STEP
			ramp(h,x,y-63-height,8.+.273*height,height,.273*height,SUN,GOLD)
		if lit: h.line(x+.5,y-63,x+7,y-63,Color(glow,.39),2.)
		if j==n-1 and bloom>.01: flash(h,x+7,y-78,15.*bloom,Color(WHITE,bloom))
	if full: h.line(35,y-119,305,y-119,Color(hue,.9),1.6)

static func ability(h,g,y):
	var p=g.player
	var a=g.skills
	var id=g.weapon_id()
	var label="母体护盾" if p.alpha else "疾袭" if p.infected else "战斗强化"
	var tint=FROST if p.infected else SUN
	var on=p.run_time if p.infected else g.boost
	var wait=p.special
	var charge=-1.
	if id=="A113":
		label="龙威"
		wait=0.
		if a.dragon<=0.: charge=a.energy.get(id,0.)
		on=a.dragon
	elif id=="A120" or id=="A097":
		label=Kit.ENTRIES[id].ability
		wait=0.
		on=0.
		charge=a.energy.get(id,0.)
	var note="%.1f 秒"%maxf(.1,on) if on>.0 else "%d 秒"%ceili(wait) if wait>0. else "就绪"
	if charge>=0. and charge<1.: note="%d%%"%floori(charge*100.)
	if charge>=1. and id in ["A113","A120","A097"]:
		var block=a.blocker(g,id)
		if block!="": note=block
	if id=="A097" and a.awoken: note="已装填"
	var kit=g.strain
	var capable=false
	if kit.active>kit.WIND:
		var kind=kit.active
		label=kit.NAMES[kind]
		tint=kit.COLOR[kind]
		var recovering=g.melee>0. or g.windup>0.
		if kind==kit.PLATE:
			charge=kit.energy*.01
			note="防御中" if kit.plate else ("%d%%"%floori(kit.energy) if not recovering else "收招中")
			capable=kit.plate or (not recovering and kit.energy>=kit.ARMOR_MIN)
		elif p.veiled>0. or p.phase>0.:
			on=maxf(p.veiled,p.phase)
			note="%.1f 秒"%maxf(.1,on)
		elif kit.cast>0.: note="传送中"
		elif wait<=0. and recovering: note="收招中"
		elif kind==kit.GATE and wait<=0. and kit.acquire(g)==null: note="瞄队友"
	if p.respawn>0.: note="复活中"
	elif g.cure_time>0.: note="注射中"
	elif p.infected and p.stunned>0.: note="眩晕中"
	var x=h.center.x-102
	ramp(h,x,y-30,204,44,10,TOP,DARK)
	var active=note in ["就绪","已装填","传送中"] or (on>0. and note.ends_with(" 秒"))
	if capable and p.respawn<=0. and p.stunned<=0. and g.cure_time<=0.: active=true
	h.cut(x+14,y-22,29,27,tint if active else DIM,4)
	h.txt("F",x+28,y-9,17,DARK,.5)
	h.txt(label,x+53,y-10,16,WHITE)
	h.txt(note,x+181,y-9,15,tint if active else DIM,1.)
	if charge>=0.:
		h.rect(x+9,y+9,177,3,Color("526073"))
		if charge>0.: h.rect(x+9,y+9,177*charge,3,tint)


static func specialty(h,g,y):
	var id=g.weapon_id()
	var mode=g.aux.action(g,id)
	var a=g.skills
	var note=""
	var tone=SUN
	var gauge=-1.
	var extra=""
	var pieces=a.pieces(g)
	if id in a.MOON:
		extra="暗月   %d / 4"%pieces
		if a.ash>0.: extra+="   灰烬 %.1f 秒"%a.ash
	if a.level(id)>0: extra="潜能  "+["","Ⅰ","Ⅱ","Ⅲ"][a.level(id)]
	if id=="A117":
		gauge=a.focus
		tone=VIOLET if gauge<1. else SUN
		note="满蓄贯穿" if gauge>=1. else ("开镜蓄力   %d%%"%int(100*gauge) if g.zoom else "右键开镜蓄力")
	elif id=="C035":
		note="R  拆分双镰" if a.joined else "R  组合长镰"
		note+="    烈风"+("就绪" if a.whirlwind>=1. else "  %d%%"%int(100*a.whirlwind))
		gauge=a.whirlwind
	elif id=="C038": note="右键   旋风扫击"
	elif id=="C032":
		var saw=a.saw
		gauge=saw.energy
		if saw.winding():
			note="启动锯齿   %.1f 秒"%(saw.spec.warm-saw.elapsed)
			gauge=saw.elapsed/saw.spec.warm
			tone=FROST
		elif saw.active:
			note="持续锯击   %.1f 秒   ·   右键击飞"%(saw.energy*saw.spec.duration)
		elif gauge+.000001<saw.spec.restart:
			note="电量不足   %.1f 秒后可启动"%((saw.spec.restart-gauge)*saw.spec.recovery)
			tone=SCARLET
		elif saw.locked:
			note="松开后再按左键   ·   右键击飞"
		else:
			note="按住左键锯击   右键击飞" if gauge>=1. else "回充 %d%%   左键锯击   右键击飞"%floori(gauge*100)
	elif id in a.DEFLECT: note="迎击时按右键   一闪反击"
	elif id=="A078": note="击杀回填 5 发"
	elif id=="B038": note="爆破弹   有卡壳风险"
	elif mode!="":
		match mode:
			"scatter","launcher":
				var n=g.aux.amount(id)
				note="右键   %s   × %d"%["下挂榴弹" if mode=="launcher" else "霰弹",n]
				if n==0: tone=SCARLET
				elif g.aux.rest(id,g.clock)>.05:
					note="下挂冷却   %.1f 秒   × %d"%[g.aux.rest(id,g.clock),n]
					tone=FROST
			"selector":
				note="右键切换    "+("三连发" if g.aux.selected.get(id,false) else "单发" if Kit.GUNS[id].get("single",false) else "连射")
			"bayonet": note="右键   刺刀突刺"
			"butt": note="右键   枪托横击"
			"fang": note="右键   左手刀击"
			"draw": note="按住右键蓄力"
			"saber": note="右键   能量刃"
			"arrowhead":
				note="右键切换    "+("冰霜箭" if a.ice else "穿透箭")
				tone=ICE if a.ice else SUN
			"cock":
				note="单击左键开火" if g.aux.cocked else "先按住右键待击"
				tone=FROST if g.aux.cocked else SUN
			"rage":
				note=("暴怒弹" if a.rage else "右键   暴怒模式")+"   %d / 3"%floori(a.energy.get(id,0.))
				gauge=a.energy.get(id,0.)/3.
				tone=SCARLET if a.rage else SUN
			"rush":
				note="狂热   %.1f 秒"%a.fast if a.fast>0. else "狂热充能   %d%%"%floori(100.*a.energy.get(id,0.)) if not a.ready(id) else "右键   狂热疾跑"
				tone=FROST if a.fast>0. else DIM if a.fast_wait>0. else SUN
			"brace":
				note="已架枪   右键收起" if g.aux.braced else "右键架枪   提高稳定性"
				gauge=g.aux.settle if g.aux.braced else -1.
				tone=FROST if g.aux.braced else SUN
			"warm":
				note="按住右键预热" if g.spin<g.aux.SPIN_READY else "转速就绪"
				gauge=g.spin
	elif id in Kit.GUNS:
		if Kit.GUNS[id].effect=="cell": note="整盘供弹   补给装填"
		elif Kit.GUNS[id].effect=="split":
			var rounds=g.ballistics.hands(id,g.mag[g.weapon]).rounds
			note="左  %02d    双键齐射    %02d  右"%[rounds.x,rounds.y]
			if rounds.x==0 or rounds.y==0: tone=SCARLET
		elif Kit.GUNS[id].get("shell",false): note="逐发装填   开火中断"
		elif Kit.is_scope(id): note="右键   关闭瞄准镜" if g.zoom else "右键   开镜"
	if g.aux.trigger:
		h.draw_arc(h.center,27.,-PI*.5,TAU*g.aux.tension-PI*.5,44,tone,3.,true)
		note="蓄力  %d%%   松开发射"%roundi(g.aux.tension*100)
		gauge=g.aux.tension
	elif id in Kit.GUNS and Kit.GUNS[id].get("charge",false) and mode!="arrowhead":
		note="按住左键蓄力   松开发射"
	if note.is_empty() and extra.is_empty(): return
	var w=clampf(h.FONT.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+52,174,294)
	var x=h.width-24-w
	var t=y-122
	if not note.is_empty():
		ramp(h,x,t,w,30,7,TOP,DARK)
		h.txt(note,x+w*.5,t+14,15,tone,.5)
		if gauge>=0.:
			h.rect(x+3,t+27,w-13,3,Color("476175"))
			if gauge>0.: h.rect(x+3,t+27,(w-13)*gauge,3,tone)
		t-=32
	if not extra.is_empty():
		h.txt(extra,h.width-39,t+14,15,SUN,1.,true)
