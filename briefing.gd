extends RefCounted

# Pre-match view of the same geometry and formations that start the fight.
# Previewing a lane never consumes a rotation or rolls a random team.
const SHADOW=Color("0a1925fa")
const ROW=Color("192e3e")
const HOVER=Color("294657")
const SELECTED=Color("254a51")
const TANGERINE=Color("ff6847")
const SIDES=["人类","母体","随机"]

func prompt(h,g,x,y):
	var system=g.final_start
	var target=system.lanes(g)[system.upcoming(g)][0]
	var hot=h.button("briefing",x,y,397,46)
	h.cut(x,y,397,46,HOVER if hot else SHADOW,7)
	h.cut(x+12,y+9,35,28,h.GOLD if hot else h.TEXT,3)
	h.txt("M",x+30,y+22,17,h.INK,.5)
	h.txt("终局选点",x+58,y+22,17,h.WHITE)
	h.line(x+143,y+11,x+143,y+35,h.SOFT)
	h.txt("轮换" if system.choice(g)<0 else "固定",x+159,y+22,15,h.TEXT)
	h.txt(target,x+215,y+21,18,h.GOLD)
	h.icon("next",x+374,y+23,h.GOLD if hot else h.TEXT,.65)

func shortcut(h,g,event)->bool:
	var k=event.physical_keycode
	if not k: k=event.keycode
	if k>=KEY_0 and k<=KEY_9:
		if k-KEY_0<=g.final_start.lanes(g).size(): h.activate("post_"+str(k-KEY_0))
		return true
	if k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		var step=1 if k in [KEY_RIGHT,KEY_DOWN] else -1
		var idx=posmod(g.final_start.choice(g)+1+step,g.final_start.lanes(g).size()+1)
		h.activate("post_"+str(idx))
		return true
	if k in [KEY_ENTER,KEY_KP_ENTER]:
		h.activate("play")
		return true
	if k==KEY_M:
		h.activate("close")
		return true
	if k==KEY_V and g.frontier:
		h.activate("entry")
		return true
	if k==KEY_J and g.intercept.available(g):
		h.activate("intercept")
		return true
	if k==KEY_TAB:
		h.activate("team")
		return true
	return false

func _label(h,p,txt,color):
	h.draw_circle(p,14.,h.INK,true,-1.,true)
	h.draw_circle(p,12.,color,true,-1.,true)
	h.txt(txt,p.x,p.y-1,16,h.INK,.5)

func _scene(h,g,at,mid):
	var chart=h.chart
	var system=g.final_start
	var team=system.formations(g)[at]
	var attackers=system.entries(g,team,at)
	chart.scale=minf(609./(chart.extents.x*2.),540./(chart.extents.y*2.))
	chart.origin=mid
	var a=chart.pos(attackers[0])
	var b=chart.pos(team[0])
	var d=a.direction_to(b)
	var keep_clear=team+attackers
	for k in range(1,8): keep_clear.append(attackers[0].lerp(team[0],k/8.))
	chart._ground(h,g,true,[],keep_clear)
	for side in 2:
		var actors=team if side==0 else attackers
		for k in range(1,actors.size()):
			var pt=actors[k]
			chart._dot(h,chart.pos(pt),h.CYAN if side==0 else TANGERINE,false,pt.y<chart.ABOVE)
	h.draw_line(a,b,h.INK,4.,true)
	h.draw_dashed_line(a,b,h.GOLD,2.2,7.)
	var tip=b-d*22.
	h.poly([tip+d*4.,tip-d*8.+d.orthogonal()*6.,tip-d*8.-d.orthogonal()*6.],h.GOLD)
	_label(h,a,"攻",TANGERINE)
	_label(h,b,"守",h.CYAN)
	if g.initial_team!=2:
		h.draw_circle(b if g.initial_team==0 else a,17.,h.GOLD,false,2.4,true)
	return [team[0],attackers[0]]

func _lines(h,s,x,y,w):
	var line=""
	var measured=h.FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
	if measured>w: w=minf(w,measured*.60)
	for c in s:
		if c not in ["。","，","、"] and h.FONT.get_string_size(line+c,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x>w:
			h.txt(line,x,y,16,h.TEXT)
			y+=23
			line=""
		line+=c
	h.txt(line,x,y,16,h.TEXT)

func draw(h,g):
	var sys=g.final_start
	var fixed=sys.choice(g)
	var at=sys.upcoming(g)
	var lanes=sys.lanes(g)
	var lane=lanes[at]
	var base=h.center-Vector2(524,356)
	var x=base.x+30
	var y=base.y
	var r=x+652
	h.cut(base.x,y,1048,712,SHADOW,16.)
	h.cut(x,y+27,7,31,h.RED,4)
	h.txt("终局选点",x+20,y+41,27,h.WHITE)
	h.line(x+153,y+29,x+153,y+56,h.SOFT)
	h.txt(g.map_title,x+172,y+42,20,h.GOLD)
	h.txt("屋顶层    北  ↑",x+610,y+43,16,h.TEXT,1.)
	h.txt("最后 45 秒",r,y+42,21,h.WHITE)
	var back=h.button("close",r+218,y+21,117,42)
	h.txt("Esc   返回",r+334,y+42,17,h.GOLD if back else h.TEXT,1.)
	h.line(x,y+76,r+334,y+76,h.SOFT)
	h.line(x+630,y+95,x+630,y+679,h.SOFT)
	var group=_scene(h,g,at,base+Vector2(333,367))
	var cy=y+668
	_label(h,Vector2(x+14,cy),"守",h.CYAN)
	h.txt("4 名人类",x+37,cy,16,h.WHITE)
	_label(h,Vector2(x+169,cy),"攻",TANGERINE)
	h.txt("8 名变异体",x+192,cy,16,h.WHITE)
	h.draw_circle(Vector2(x+337,cy),8.,h.GOLD,false,2.,true)
	h.txt("你的起点" if g.initial_team!=2 else "随机阵营",x+355,cy,16,h.WHITE)
	h.txt("空心点在街道层",x+608,cy,15,h.TEXT,1.)
	var heights=sys.formations(g)
	var top=y+96
	var stride=40 if lanes.size()>5 else 47
	var height=stride-5
	for i in range(lanes.size()+1):
		var ty=top+stride*i
		var line_y=ty+height*.5-1.
		var active=fixed==i-1
		var over=h.button("post_"+str(i),r,ty,334,height)
		h.rect(r,ty,334,height,HOVER if over else SELECTED if active else ROW)
		if active: h.rect(r,ty,4,height,h.CYAN)
		h.txt(str(i),r+23,line_y,16,h.GOLD if active or over else h.TEXT,.5)
		h.txt("轮换站位" if i==0 else lanes[i-1][0],r+52,line_y,17,h.WHITE)
		h.txt(("下一站  "+lane[0] if fixed<0 else "自动") if i==0 else ("%.2f m"%heights[i-1][0].y),r+311,line_y,15,h.GOLD if over or active else h.TEXT,1.)
	var section=clampf(top+stride*(lanes.size()+1)+23.,y+320.,y+392.)
	h.txt("守   "+lane[0],r,section,18,h.CYAN)
	var high=sys.from_above(g)
	var source=g.frontier.LEAPS[at].name if high else lane[1]
	h.txt("攻   "+source,r+334,section,18,TANGERINE,1.)
	var rise=group[0].y-group[1].y
	var desc="守点高出" if rise>=0. else "守点低于攻方"
	h.txt("相距 %.1f m     %s %.2f m"%[group[0].distance_to(group[1]),desc,absf(rise)],r,section+35,16,h.GOLD)
	var hint=lane[2+g.initial_team] if g.initial_team!=2 else "开局随机分配阵营。金色箭头从母体指向人类守点。"
	if g.frontier:
		if high:
			hint=["留意飞扑，瞄准母体，用右键重刀迎击。","按 E 狂化，按 F 疾袭。Shift + W 助跑后按空格。","金色箭头为飞扑方向。按 J 可先单独练习。"][g.initial_team]
		var route=h.button("entry",r,y+474,334,44)
		h.rect(r,y+474,334,44,HOVER if route else ROW)
		h.txt("V   进攻路线",r+16,y+495,16,h.TEXT)
		h.txt("高台飞扑" if high else "地面进攻",r+286,y+495,18,h.GOLD if route or high else h.WHITE,1.)
		h.icon("next",r+312,y+496,h.TEXT,.58)
	_lines(h,hint,r,section+71,334)
	var swap=h.button("team",r,y+535,334,44)
	h.rect(r,y+535,334,44,HOVER if swap else ROW)
	h.txt("Tab   阵营",r+16,y+556,16,h.TEXT)
	h.txt(SIDES[g.initial_team],r+286,y+556,19,h.GOLD if swap else h.WHITE,1.)
	h.icon("next",r+312,y+557,h.TEXT,.58)
	if g.intercept.available(g):
		h.action("intercept","J  练飞扑",r,y+599,152,61,false)
		h.action("play","开战",r+161,y+599,173,61)
	else: h.action("play","开始战斗",r,y+599,334,61)
	h.txt("方向键选点     Enter 开战",r+167,y+682,15,h.TEXT,.5)
