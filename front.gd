extends RefCounted
# Shared painted metal and glass. Every shape is resolved at the current
# viewport scale. The flat centres remain readable over the two light rigs.
const EMBER=Color("ff7339")
const GOLD=Color("ffd285")
const FROST=Color("72eddc")
const LITE=Color("fff9e8")
const COOL=Color("a6bec9")
const EDGE=Color("aacee044")
const SHADE=Color("030a12df")
const PANEL=Color("172b3bfa")
const HOT=Color("304c5bff")
const DIM=Color("0a151ff2")
const Kit=preload("res://loadouts.gd")

static func panel(h,x,y,w,t,a,b,rim=EDGE,notch=7.):
	var n=minf(notch,minf(w,t)*.40)
	var pts=PackedVector2Array([Vector2(x+n,y),Vector2(x+w,y),Vector2(x+w,y+t-n),Vector2(x+w-n,y+t),Vector2(x,y+t),Vector2(x,y+n)])
	h.draw_polygon(pts,PackedColorArray([a,a,b,b,b,a]))
	if rim.a>.01:
		pts.append(pts[0])
		h.draw_polyline(pts,rim,1.,true)

static func fit(h,s,x,y,n,w,color,anchor=0.):
	var full=h.FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	if full<=w: h.txt(s,x,y,n,color,anchor)
	else:
		h.draw_set_transform(Vector2(x,y),0.,Vector2(w/full,1.))
		h.txt(s,0,0,n,color,anchor)
		h.draw_set_transform(Vector2.ZERO)

static func primary(h,id,label,x,y,w,t):
	var focus=h.button(id,x,y,w,t)
	panel(h,x,y+4,w,t,SHADE,SHADE,Color.TRANSPARENT,11.)
	panel(h,x,y,w,t,Color("ffca6b") if focus else Color("ffa249"),Color("ff6f25") if focus else Color("df4517"),Color("ffbc5f"),11.)
	h.line(x+12,y+1,x+w-1,y+1,Color("ffeaaa"),2.)
	h.line(x+1,y+t-2,x+w-11,y+t-2,Color("ad3615"),2.)
	for i in 5: h.cut(x+w-50+i*8,y+5,8,t-10,Color(1.,.85,.48,.12*i*.5),7)
	h.txt(label,x+w*.46,y+t*.5-2,28 if t>62 else 23,Color("24150d"),.5)
	var xx=x+w-34+(4 if focus else 0)
	h.icon("next",xx,y+t*.5,Color("622615"),.86)
	h.icon("next",xx+10,y+t*.5,Color("361a10"),.86)

static func value(h,key,x,y,w,label,word,ico=""):
	var hot=h.button(key,x,y,w,46)
	panel(h,x,y,w,46,HOT if hot else PANEL,DIM,GOLD if hot else EDGE,5.)
	h.txt(label,x+14,y+22,15,COOL)
	if ico!="": h.icon(ico,x+72,y+23,GOLD,.63)
	var start=91 if ico!="" else 73
	fit(h,word,x+start,y+21,18,w-start-30,GOLD if hot else LITE)
	h.icon("next",x+w-16,y+23,GOLD if hot else COOL,.58)

static func switch(h,label,key,choices,selected,x,y,w,locked=false):
	panel(h,x,y,w,48,PANEL,DIM,EDGE,5.)
	h.txt(label,x+14,y+23,16,COOL)
	if locked:
		h.txt("单回合练习",x+w-25,y+23,16,GOLD,1.)
		return
	var offset=82. if label=="队友武器" else 62.
	var each=(w-7.-offset)/choices.size()
	for i in choices.size():
		var b=choices[i]
		var on=selected==b
		var xx=x+offset+i*each
		var hot=h.button(key+str(b),xx,y+4,each-2,40)
		if on or hot:
			panel(h,xx+1,y+5,each-4,38,Color("fcce85") if on else HOT,Color("f69346") if on else PANEL,GOLD if on else EDGE,5.)
		elif i>0 and selected!=choices[i-1]: h.rect(xx-1,y+15,1,18,EDGE)
		h.txt(b,xx+(each-2)*.5,y+22,17 if label=="队友武器" else 20,Color("241813") if on else LITE,.5)

static func option(h,key,x,y,w,label,on,tint):
	var over=h.button(key,x,y,w,40)
	panel(h,x,y,w,40,HOT if over else Color("173844") if on else PANEL,DIM,tint if over else Color(tint,.45) if on else EDGE,6.)
	h.icon("shield" if key=="block" else "gear",x+21,y+20,tint if on else COOL,.65)
	h.txt(label,x+41,y+19,16,LITE if on or over else COOL)
	var track=Rect2(x+w-54,y+11,39,18)
	h.cut(track.position.x,track.position.y,track.size.x,track.size.y,Color(tint,.32) if on else EDGE,6.)
	h.draw_circle(Vector2(x+w-(25 if on else 44),y+20),6.,tint if on else COOL)
	return over

static func starters(h,g,x,y,w,locked):
	panel(h,x,y,w,48,PANEL,DIM,EDGE,5.)
	h.txt("开局变异体",x+13,y+23,16,COOL)
	if locked:
		h.txt("固定 %d 人"%(g.series.size-4),x+w-16,y+23,17,GOLD,1.)
		return
	var n=g.rules.opening(g.series.size)
	h.txt(n,x+163,y+22,23,GOLD,.5)
	for i in 2:
		var enabled=n>1 if i==0 else n<g.series.size-1
		var sign="-" if i==0 else "+"
		var left=x+99+i*88
		var lit=enabled and h.button("starters"+sign,left,y+4,39,40)
		panel(h,left,y+4,39,40,HOT if lit else PANEL,DIM,GOLD if lit else EDGE,4.)
		h.txt(sign,left+19.5,y+22,24,GOLD if lit else LITE if enabled else Color("566775"),.5)

static func room(h,g):
	var width=h.width
	var height=h.height
	var x=roundf(clampf(width*.049,54.,131.))
	var y=roundf(height*.5-319.)
	var w=472.
	var mid=x+241
	var half=231.
	var short_game=g.ultimate and g.final_start.selected
	h.draw_texture_rect(h.grad,Rect2(0,0,maxf(869.,width*.61),height),false)
	h.draw_texture_rect(h.shade,Rect2(Vector2.ZERO,h.size),false,Color("0008178a"))
	h.icon("logo",x+13,49,h.WHITE,.82)
	h.txt("D U S T L I N E",x+46,48,17,LITE)
	h.line(x+179,41,x+179,58,EDGE)
	h.txt("单机变异战",x+198,48,15,COOL)
	var local=g.sfx.personal
	if local.active() or h.media_notice>g.t or not local.problems.is_empty():
		var hover=h.button("personal",width-406,28,232,45)
		panel(h,width-406,28,232,45,HOT if hover else PANEL,DIM)
		var state="本地素材"+("开" if local.enabled else "关") if local.active() else "无本地素材"
		if not local.problems.is_empty(): state="%d 项未载入"%local.problems.size()
		h.txt(state,width-390,50,16,FROST if local.enabled and local.problems.is_empty() and not hover else LITE)
		h.txt("F8  刷新",width-190,50,15,COOL,1.)
	for i in 2:
		var id=["sound","full"][i]
		var xx=width-156+i*56
		var over=h.button(id,xx,28,45,45)
		panel(h,xx,28,45,45,HOT if over else PANEL,DIM,GOLD if over else EDGE)
		h.icon("mute" if i==0 and g.volume==0 else id,xx+22,50,LITE,.9)
	# Solid title and foil highlights, kept clear of the moving scene.
	h.draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(-.162,1),Vector2(x-9,y+70)))
	for i in 4:
		var p=Vector2(i*90.,0)
		h.draw_string(h.FONT,p+Vector2(1,5),"赤砂防线"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,94,Color("0a1019"))
		h.draw_string(h.FONT,p,"赤砂防线"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,94,LITE)
	h.draw_set_transform(Vector2.ZERO)
	for i in 3: h.cut(x+370+i*18,y+16,26,55,[Color("fe6f35"),Color("fb9445"),GOLD][i],15)
	var by=y+112
	for i in 2:
		var xx=x+241*i
		var active=g.ultimate==(i==0)
		var hover=h.button(["ultimate","classic"][i],xx,by,half,64)
		panel(h,xx,by,half,64,Color("663c29") if active else HOT if hover else PANEL,Color("371f1a") if active else DIM,Color("ff994e") if active else EDGE,9)
		var tint=GOLD if active else LITE if hover else COOL
		h.icon(["bio","shield"][i],xx+38,by+32,tint,1.09)
		h.txt(["终极变异","经典变异"][i],xx+72,by+31,24,tint)
		if active:
			h.rect(xx+1,by+61,half-10,3,EMBER)
			h.line(xx+197,by+32,xx+202,by+37,GOLD,2.4)
			h.line(xx+202,by+37,xx+213,by+24,GOLD,2.4)
	var n=g.rules.opening(g.series.size)
	var hint="%d 名人类 对 %d 名变异体    ·    含 1 名母体，15 秒后变身"%[g.series.size-n,n]
	if short_game: hint="4 人防守，%d 人进攻，按 E 变身。"%[g.series.size-4]
	var serum_hover=option(h,"block",x,by+315,half,"个人防抓血清",g.block_enabled,FROST)
	var learning=option(h,"learn",mid,by+315,half,"人机本地学习",g.pursuit_model.enabled,GOLD)
	if serum_hover: hint="仅限本人，每回合挡 5 次爪击。换背包和注射解药都不能补充。"
	if learning: hint="追击时学习走位，已采集 %d 次。只在本机保存。"%(g.pursuit_model.counts[0]+g.pursuit_model.counts[1])
	fit(h,hint,x+3,by+84,16,w-6,FROST if serum_hover else GOLD if learning else h.TEXT)
	switch(h,"人数","players_",g.series.SIZES,g.series.size,x,by+104,half)
	switch(h,"回合","rounds_",g.series.LENGTHS,g.series.length,mid,by+104,half,short_game)
	value(h,"team",x,by+157,half,"阵营",["人类","母体","随机"][g.initial_team])
	value(h,"claw_rule",mid,by+157,half,"感染","一爪感染" if g.lethal_claws else "常规")
	if g.ultimate: value(h,"period",x,by+209,half,"时段","最后 45 秒" if short_game else "完整回合")
	else:
		panel(h,x,by+209,half,46,PANEL,DIM)
		h.txt("攻击力满 250% 按 E 变身",x+16,by+231,16,COOL)
	value(h,"locker",mid,by+209,half,"背包 %d"%(g.bag+1),Kit.LABELS[g.primary])
	starters(h,g,x,by+261,half,short_game)
	switch(h,"队友武器","bot_",g.series.TIERS,g.series.TIERS[g.series.arsenal],mid,by+261,half)
	var main_width=231 if g.has_drills else 316
	primary(h,"play","开始战斗",x,by+367,main_width,70)
	var sx=x+main_width+10
	var sw=110.5 if g.has_drills else 146.
	for id in (["train","duel"] if g.has_drills else ["duel"]):
		var hot=h.button(id,sx,by+367,sw,70)
		panel(h,sx,by+367,sw,70,HOT if hot else PANEL,DIM,GOLD if hot else EDGE)
		h.txt("跳箱练习" if id=="train" else "刀战特训",sx+sw*.5,by+391,19,LITE,.5)
		h.txt("重刀迎击" if id=="duel" else ("%d 条路线"%g.courses().size()),sx+sw*.5,by+416,14,GOLD if hot else COOL,.5)
		sx+=sw+10
	for op in [["help","keys","操作说明",0],["settings","gear","对局设置  F2",168],["exit","exit","退出游戏",336]]:
		var xx=x+op[3]+3
		var yy=by+471
		var tint=COOL if not h.button(op[0],xx-4,yy-20,147 if op[0]=="settings" else 130,42) else GOLD
		h.icon(op[1],xx+13,yy,tint,.88)
		h.txt(op[2],xx+36,yy-1,17,tint)

static func clock(h,g,cx):
	var sec=g.seconds_left()
	var final=g.finale
	var upper=Color("46301d") if final else Color("162a3a")
	var tint=GOLD if final else LITE
	var faint=Color("101921b3")
	var rim=Color("d69648") if final else Color("8fb3c475")
	# Mirror team counts and place living-player marks outwards. Respawns
	# stay in the roster as hollow marks until the character returns.
	for side in [-1,1]:
		var enemy=side>0
		var tone=EMBER if enemy else FROST
		var count=g.mutants if enemy else g.humans
		var left=cx+67 if enemy else cx-211
		panel(h,left,13,144,41,Color("492228ed") if enemy else Color("10364ae8"),faint,Color(tone,.4),6)
		h.icon("bio" if enemy else "shield",cx+90*side,33,tone,.75)
		h.txt("%02d"%count,cx+122*side,32,23,LITE,.5)
		var order=0
		for f in g.fighters:
			if f.eliminated or f.infected!=enemy: continue
			var sx=cx+side*(148+posmod(order,8)*7.)
			var sy=25+floori(order/8.)*10
			if f.respawn<=0.: h.rect(sx-2,sy,4,7,GOLD if f==g.player else tone)
			else: h.draw_rect(Rect2(sx-2,sy,4,7),Color(tone,.49),false,1.)
			order+=1
	if g.team_cures>0 and g.ultimate:
		panel(h,cx-201,57,123,26,Color("10364ae6"),DIM,Color(FROST,.28),5.)
		h.txt("解药回人   %02d"%g.team_cures,cx-139,69,14,FROST,.5)
	if g.out_count>0:
		panel(h,cx+78,57,123,26,Color("331f24e6"),DIM,Color(EMBER,.28),5.)
		h.txt("刀杀出局   %02d"%g.out_count,cx+139,69,14,GOLD,.5)
	panel(h,cx-70,6,140,63,upper,DIM,rim,11)
	var stage="第 %d / %d 回合"%[g.series.number,g.series.limit] if g.series.limit>1 else "终局练习"
	if g.strain.trial: stage="技能试用"
	h.txt(stage,cx,20,14,COOL,.5)
	h.txt("%02d:%02d"%[sec/60,sec%60],cx,45,28,Color("ff634a") if sec<=10 else tint,.5)
	h.rect(cx-51,65,102,2,EDGE)
	h.rect(cx-51,65,102*clampf(g.remain/(g.FINAL_WINDOW if final else g.DURATION),0.,1.),2,GOLD if final else FROST)
	var mode=("终极时刻" if final else "终极变异") if g.ultimate else "经典变异"
	h.txt(mode+("   /   一爪感染" if g.lethal_claws else ""),cx,83,14,GOLD if final or g.lethal_claws else LITE,.5,true)
