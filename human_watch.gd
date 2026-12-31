extends RefCounted

# Form small defensive groups on the walkable surface. Reserve different
# positions, never issue a movement or aim command to the local player.
# All references to fighters are IDs so a map change cannot retain actors.
const UP=Vector3.UP
const OPENING=7.
const SPACING=12.0
const MIN_SEPARATION=1.62
const SEARCH=[Vector3.RIGHT,Vector3.LEFT,Vector3.BACK,Vector3.FORWARD,
	Vector3(.707,0,.707),Vector3(-.707,0,-.707),Vector3(-.707,0,.707),Vector3(.707,0,-.707)]
var posts=[]
var assignments={}
var next_refresh=0.
var opened=false
var player_mark=Vector3.INF
var stopped=0.
var roster=0
var next_escort=0.
var routes=0
var regrouped=0
var active_size=0

func clear():
	posts.clear()
	assignments.clear()
	next_refresh=0.
	opened=false
	player_mark=Vector3.INF
	stopped=0.
	roster=0
	next_escort=0.
	routes=0
	regrouped=0
	active_size=0

func _available(f)->bool:
	return not f.infected and not f.eliminated and not f.hero and f.respawn<=0.

func _standing(g,pos:Vector3)->Vector3:
	var nav=g.get_world_3d().navigation_map
	var p=NavigationServer3D.map_get_closest_point(nav,pos)
	if absf(p.y-pos.y)>.42 or (p-pos).length_squared()>.59: return Vector3.INF
	var floor_hit=g.ray(p+UP*.41,p-UP*.7)
	if floor_hit.is_empty() or floor_hit.normal.y<.985: return Vector3.INF
	return floor_hit.position

func _on_entry(g,p:Vector3)->bool:
	for ladder in g.map.ladders:
		if (ladder.foot+UP*ladder.top).distance_squared_to(p)<1.93: return true
	for deck in g.map.strongpoints:
		if deck.lane_contains(p,.27) and not deck.deck_contains(p,-.56): return true
	return false

func _deck(g,pos):
	for platform in g.map.strongpoints:
		if platform.deck_contains(pos): return platform
	return null

# The rear row enters first. The entrance and the middle of the ramp
# stay clear even when several defenders cover the same doorway.
func _deck_seats(g,platform,center:Vector3,cap:int,local:bool)->Array:
	var best=[]
	var w=platform.width*.5-.72
	var d=platform.depth*.5-.72
	for columns in [3,4]:
		var seats=[]
		for z in [1.,0.,-1.]:
			for j in range(columns):
				var i=int(j/2) if j%2==0 else columns-1-int(j/2)
				var x=lerpf(-w,w,float(i)/(columns-1))
				if z<0. and absf(x+platform.offset)<.70: continue
				var pos=platform.center+platform.side*x+platform.forward*(d*z)
				var where=_standing(g,pos)
				if not where.is_finite() or not platform.deck_contains(where,-.54): continue
				if local and where.distance_squared_to(center)<1.15: continue
				var valid=true
				for other in seats:
					if other.distance_squared_to(where)<1.01:
						valid=false
						break
				if valid: seats.append(where)
				if seats.size()>=cap: return seats
		if seats.size()>best.size(): best=seats
	return best

func _seats(g,middle:Vector3,cap:int,local:bool)->Array:
	var platform=_deck(g,middle)
	if platform: return _deck_seats(g,platform,middle,cap,local)
	var seats=[] if local else [middle]
	if seats.size()>=cap: return seats
	# Sample the floor, body clearance and sight to the centre. Keep
	# more space in courtyards than inside a fortified room.
	for radius in [2.04,3.66,4.82]:
		for side in SEARCH:
			var p=_standing(g,middle+side*radius)
			if not p.is_finite() or _on_entry(g,p): continue
			if absf(p.y-middle.y)>.34 or not g.clear(middle+UP*1.06,p+UP*1.06): continue
			if local and p.distance_squared_to(middle)<2.12: continue
			var empty=true
			for other in seats:
				if other.distance_squared_to(p)<MIN_SEPARATION*MIN_SEPARATION:
					empty=false
					break
			if not empty: continue
			seats.append(p)
			if seats.size()>=cap: return seats
	return seats

func _travel(g,f,to:Vector3)->float:
	var from=f.position
	if absf(to.y-from.y)<.38 and from.distance_squared_to(to)<16. and g.clear(from+UP,to+UP): return from.distance_to(to)
	var nav=g.get_world_3d().navigation_map
	# Layer 5 includes the ladders for humans, excluding mutant leap links.
	var path=NavigationServer3D.map_get_path(nav,from,to,true,5)
	routes+=1
	if path.size()<2 or path[-1].distance_squared_to(to)>.46: return INF
	var length=0.
	for i in range(1,path.size()): length+=path[i-1].distance_to(path[i])
	return length

func _camp(g,middle:Vector3,needed:int,local:bool):
	if not middle.is_finite() or _on_entry(g,middle): return {}
	var seats=_seats(g,middle,needed,local)
	if seats.size()<needed: return {}
	return {"center":middle,"seats":seats,"members":[],"escort":local,"deck":_deck(g,middle)!=null}

func _rank(f,bots:Array)->float:
	var score=minf(5.,f.position.y)*1.85
	for mate in bots:
		var d=f.position.distance_to(mate.position)+absf(f.position.y-mate.position.y)
		score+=maxf(0.,1.-d/19.)*3.3
	return score

func _find(g,bots:Array,count:int,built:Array):
	# Retain occupied ground when possible. Limit each post independently
	# rather than merging all survivors after a single infection.
	var ranked=[]
	for old in posts:
		var keep=0
		for f in bots:
			if f.id in old.members: keep+=1
		if keep: ranked.append([100.+keep,old.center])
	for f in bots:
		if f.climbing or not f.has_footing() or f.pursuit.timer>0.: continue
		ranked.append([_rank(f,bots),f.position])
	for f in bots: ranked.append([-2.,f.guard])
	# Street centres remain reachable if the last guards are on ladders.
	for point in g.map.strongpoints:
		ranked.append([-4.,point.center])
	var starts=g.frontier.START if g.frontier else g.Astral.START if g.city else g.Depot.START if g.depot else g.START
	for pos in starts: ranked.append([-6.,pos])
	ranked.sort_custom(func(a,b): return a[0]>b[0])
	# Compare against every earlier camp, including the player's current
	# lane. Prefer a different raised deck or a separate street. If there
	# is no full-width gap, use the widest valid perimeter still available.
	var alternative={}
	var widest=2.1
	for candidate in ranked:
		var center=_standing(g,candidate[1])
		if not center.is_finite(): continue
		var gap=INF
		if _available(g.player) and not g.player.concealed:
			gap=center.distance_to(g.player.position)
		var platform=_deck(g,center)
		for other in built:
			gap=minf(gap,center.distance_to(other.center))
			if platform and other.deck and platform==_deck(g,other.center):
				gap=0.
				break
		if gap<=widest: continue
		var b=_camp(g,center,count,false)
		if b.is_empty(): continue
		if gap>=SPACING: return b
		widest=gap
		alternative=b
	return alternative

func _fill(g,b,bots:Array,amount:int,next:Dictionary):
	var costs=[]
	for f in bots:
		var old=assignments.get(f.id,{})
		var travel=_travel(g,f,b.center) if amount<bots.size() else f.position.distance_to(b.center)
		if old and old.post.center.distance_squared_to(b.center)<1.: travel-=46.
		if f.aim and f.foe and f.position.distance_squared_to(f.foe.position)<64.: travel+=6.
		costs.append([travel,f])
	costs.sort_custom(func(a,c): return a[0]<c[0])
	var unused=b.seats.duplicate()
	var arrivals=[]
	# Reserve existing slots before allocating replacements.
	for i in amount:
		var f=costs[i][1]
		var old=assignments.get(f.id,{})
		if old and old.point in unused:
			next[f.id]={"point":old.point,"post":b,"since":old.since}
			unused.erase(old.point)
		else: arrivals.append(f)
		b.members.append(f.id)
		bots.erase(f)
	for f in arrivals:
		var best=0
		if not b.deck:
			for k in range(1,unused.size()):
				if f.position.distance_squared_to(unused[k])<f.position.distance_squared_to(unused[best]): best=k
		next[f.id]={"point":unused.pop_at(best),"post":b,"since":g.clock}

func _assemble(g,bots:Array,local:Vector3):
	var groups=[]
	var next={}
	var limit=g.rules.squad_size
	var left=bots.duplicate()
	# A stationary player counts as one slot. A cap of one means there
	# is no escort. Keep the last odd defender on a separate firing line.
	if limit>1 and local.is_finite() and not left.is_empty():
		var escorts=mini(limit-1,left.size())
		var escort=_camp(g,local,escorts,true)
		if not escort.is_empty():
			groups.append(escort)
			_fill(g,escort,left,escorts,next)
	while not left.is_empty():
		var count=mini(limit,left.size())
		if count>=3 and left.size()==count+1: count-=1
		var b=_find(g,left,count,groups)
		# A small rooftop may have room for just one guard. Never solve
		# a navigation failure by assigning a fifth gun to a nearby group.
		while b.is_empty() and count>1:
			count-=1
			b=_find(g,left,count,groups)
		if b.is_empty(): return false
		groups.append(b)
		_fill(g,b,left,count,next)
	for f in g.fighters:
		if not f.id: continue
		if not next.has(f.id):
			f.squad.formation=false
			continue
		var where=next[f.id].point
		if f.squad.formation and f.squad.station.distance_squared_to(where)<.02: continue
		f.squad.formation=true
		f.squad.station=where
		f.squad.regrouping=false
		f.think=0.
		if g.phased: regrouped+=1
	assignments=next
	posts=groups
	active_size=limit
	return true

func step(g,dt:float):
	if g.practice or g.duel or g.final_start.active or g.fighters.size()<5: return
	var player=g.player
	if player.position.distance_squared_to(player_mark)>.81 or not player.has_footing():
		player_mark=player.position
		stopped=0.
	else: stopped+=dt
	if g.clock<OPENING or g.clock<next_refresh: return
	if not g.map.navigation_ready(player.position): return
	next_refresh=g.clock+.36
	var bots=[]
	var mask=0
	var lost=false
	for f in g.fighters:
		if f.id==0 or not _available(f): continue
		bots.append(f)
		mask|=1<<f.id
		if not f.squad.formation: lost=true
	var local=Vector3.INF
	if g.rules.squad_size>1 and _available(player) and not player.concealed and stopped>=1.28:
		local=_standing(g,player.position)
	var move_camp=false
	if opened and mask==roster and not lost and active_size==g.rules.squad_size:
		if not local.is_finite() or g.clock<next_escort or not bots: return
		for b in posts:
			if b.escort and b.center.distance_squared_to(local)<22. and g.clear(b.center+UP,local+UP): return
		if _on_entry(g,local): return
		# Do not send a whole squad after every two steps.
		move_camp=true
		next_escort=g.clock+3.
	if _assemble(g,bots,local):
		opened=true
		roster=mask
		if move_camp: next_escort=g.clock+7.
