extends RefCounted

# World markers are independent of the hit timer and the radar. A mother on
# either team is identified as soon as she can be seen, including at range.
const Front=preload("res://front.gd")
const WARN=Color("ff552f")
const GOLD=Color("ffc670")
const INK=Color("08131df2")
const FRIEND=Color("51e6d4")

static func tag(f)->String:
	return "终极母体" if f.ascended else "母体"

static func projected(g,f,size:Vector2,scoped:bool):
	if not f.alpha or not f.infected or f.respawn>0. or f.eliminated or f.hidden_from(g.player): return null
	if f==g.player and not g.console.flying: return null
	if not g.console.flying and g.player.eliminated and g.watching==f.id: return null
	var eye=g.cam.position
	var top=f.upper(2.44 if f.ascended else 2.30)
	var head=f.upper(1.87)
	if g.cam.is_position_behind(head) or not g.sightline(eye,head): return null
	var point=g.cam.unproject_position(top)
	var face=g.cam.unproject_position(head)
	if not Rect2(Vector2.ZERO,size).has_point(face): return null
	if scoped:
		if g.weapon_id()=="A106":
			if absf(face.y-size.y*.5)>size.y*.315 or absf(face.x-size.x*.5)>size.x*.348: return null
		elif face.distance_to(size*.5)>size.y*.408: return null
	var dist=eye.distance_to(head)
	var span=143. if f.ascended else 113.
	var at=Vector2(clampf(point.x,span*.5+4,size.x-span*.5-4),clampf(point.y-8.,43.,size.y-8.))
	return {"f":f,"at":at,"width":span,"distance":dist}

static func before(a,b):
	return a.distance<b.distance

static func layout(g,size:Vector2,scoped:bool):
	var result=[]
	for f in g.fighters:
		if not f.alpha: continue
		var marker=projected(g,f,size,scoped)
		if marker: result.append(marker)
	result.sort_custom(before)
	var used=[]
	for mark in result:
		var r=Rect2(mark.at-Vector2(mark.width*.5,31.),Vector2(mark.width,32.))
		for row in used.size():
			var moved=false
			for rect in used:
				if not r.grow(2.).intersects(rect): continue
				if rect.position.y>48.: r.position.y=rect.position.y-36.
				elif rect.end.x+r.size.x+5.<size.x: r.position.x=rect.end.x+4.
				else: r.position.x=maxf(4.,rect.position.x-r.size.x-4.)
				moved=true
			if not moved: break
		used.append(r)
		mark.box=r
	return result

static func paint(h,g,scoped=false):
	for mark in layout(g,h.size,scoped):
		var f=mark.f
		var r:Rect2=mark.box
		var x=roundf(r.position.x)
		var y=roundf(r.position.y)
		var w=r.size.x
		var badge=72. if f.ascended else 42.
		var tint=FRIEND if g.player.infected else WARN
		var center=x+w*.5
		if absf(r.end.y-mark.at.y)>6. or absf(center-mark.at.x)>10.:
			h.draw_line(Vector2(center,r.end.y),mark.at,Color(tint,.54),1.3,true)
		Front.panel(h,x-1,y-1,w+2,27,INK,INK,Color(tint,.76),5)
		h.cut(x+1,y+1,badge,22,tint,4)
		h.txt(tag(f),x+badge*.5+1,y+11,15,h.INK if g.player.infected else h.WHITE,.5)
		Front.fit(h,f.title,x+badge+(w-badge)*.5,y+11,15,w-badge-6,h.WHITE,.5)
		h.rect(x,y+25,w,5,INK)
		h.rect(x+1,y+26,(w-2.)*clampf(f.hp/f.max_hp,0.,1.),3,tint)
		if f.shield>0.: h.rect(x+1,y+30,(w-2.)*minf(1.,f.shield/180.),2,Color("83ceff"))
		var state=""
		if f.stunned>0.: state="眩晕"
		elif f.guard_time>0.: state="疾袭护盾"
		elif f.anchored: state="金甲" if f.fracture<=0. else "碎甲 %.1f"%f.fracture
		elif f.chill>0. or f.stagger>.07: state="减速"
		if state!="" and y>24.: h.txt(state,center,y-14,14,GOLD if f.anchored else h.CYAN,.5,true)
