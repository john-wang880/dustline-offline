extends "res://tests/astral.gd"

var grouped=0
var observed=0
var crowded=0
var covered=0
var units_of_five=0
var arrivals=0
var slots=0
var maximum_step=0.

func _walk(frames:int):
	var last=[]
	for f in g.fighters: last.append(f.position)
	for i in frames:
		g._physics_process(DT)
		for f in g.fighters:
			if f.id: maximum_step=maxf(maximum_step,f.position.distance_to(last[f.id]))
			last[f.id]=f.position

func _near(f,friend)->bool:
	return friend!=f and friend.respawn<=0. and not friend.infected and absf(f.position.y-friend.position.y)<1.72 and f.position.distance_squared_to(friend.position)<36. and g.clear(f.upper(),friend.upper())

func _measure(tag:String):
	var count=0
	var spots=[]
	var sound=true
	for b in g.fireteam.posts:
		if b.members.size()<5 or 0 in b.members: sound=false
		for id in b.members:
			if g.fighters[id].infected: sound=false
			var r=g.fireteam.assignments[id].point
			if r in spots: sound=false
			spots.append(r)
	check(sound and spots.size()==g.fighters.size()-1,tag+" reserve all defenders in groups of five or more AI")
	for f in g.fighters:
		if not f.id: continue
		observed+=1
		var beside=0
		var close=false
		for other in g.fighters:
			if not _near(f,other): continue
			beside+=1
			if not other.id: covered+=1
			if f.position.distance_squared_to(other.position)<.94: close=true
		if beside>0:
			count+=1
			grouped+=1
		if beside-int(_near(f,g.player))>=4: units_of_five+=1
		if close: crowded+=1
	print("WATCH ",tag," friends ",count,"/",g.fighters.size()-1," posts ",g.fireteam.posts.size()," paths ",g.fireteam.routes)
	check(count*2>=g.fighters.size()-1,tag+" majority close to visible allies")

func _move_post(index:int):
	var p=g.player
	var deck=g.map.strongpoints[index]
	# Move only the local test driver. Helpers must reach the site without
	# a jump in position or use of any infected-only navigation link.
	p.position=deck.guard(1)+UP*.04
	p.velocity=Vector3.ZERO
	g.countdown=40.
	_walk(48)
	check(g.fireteam.posts.is_empty() or g.fireteam.posts[0].center.distance_to(p.position)>3.1,"no convoy after moving for less than a second")
	_walk(162)
	var team=g.fireteam.posts[0] if not g.fireteam.posts.is_empty() else {}
	var assigned=not team.is_empty() and team.escort and team.center.distance_to(p.position)<1. and team.members.size()>=5
	check(assigned,"recruit on "+deck.title)
	if not assigned: return
	for id in team.members:
		if not id: continue
		slots+=1
		check(g.fighters[id].squad.station.distance_to(p.position)>1.03,"clear firing lane "+deck.title)
	# Include the rear stair at West Warehouse. The longest legal approach
	# starts across the yard and must traverse three flights and a bridge.
	var elapsed=3.5
	for tick in 36:
		_walk(30)
		elapsed+=.5
		var arrived_ids=0
		for id in team.members:
			var guard=g.fighters[id]
			if deck.deck_contains(guard.position) and _near(guard,p): arrived_ids+=1
		if arrived_ids==team.members.size(): break
	_walk(45)
	var arrived=0
	for f in g.fighters:
		if f.id in team.members and deck.deck_contains(f.position) and _near(f,p):
			arrivals+=1
			arrived+=1
		elif f.id and f.id in team.members:
			print("OFF ROUTE ",deck.title," ",f.id," at ",f.position," toward ",f.destination," stuck ",f.stuck)
	print("DECK ",deck.title," ",arrived," / ",team.members.size()," time ",elapsed)
	check(arrived>=5,"physical five-bot escort arrives at "+deck.title)

func _loss():
	var member
	var home
	for b in g.fireteam.posts:
		if b.members.size()>=6:
			member=g.fighters[b.members[-1]]
			home=b
			break
	check(member!=null,"one team has enough reserves to maintain five")
	if not member: return
	var a=g.fighters[home.members[0]]
	var previous=home.center
	member.change(true)
	g.fireteam.next_refresh=0.
	g.fireteam.step(g,DT)
	check(not member.squad.formation and not g.fireteam.assignments.has(member.id),"infection releases watch")
	check(a.id in g.fireteam.assignments and g.fireteam.assignments[a.id].post.center==previous,"surviving group keeps firing position")
	var reduced=0
	for f in g.fighters:
		if not f.id or f.infected: continue
		f.change(true)
		reduced+=1
		g.fireteam.next_refresh=0.
		g.fireteam.step(g,DT)
		var n=10-reduced
		var teams=g.fireteam.posts
		check(teams.size()==1 and teams[0].members.size()==n and g.fireteam.assignments.size()==n,"merge or stay together at "+str(n))
		if n<=3: break
	for f in g.fighters:
		if f.id and f.infected: f.change(false)
	g.fireteam.next_refresh=0.
	g.fireteam.step(g,DT)
	check(member.squad.formation and member.id in g.fireteam.assignments,"cured defender rejoins the team")
	member.squad.formation=true
	member.reload_time=0.
	member.ammo=1
	member.attack=0.
	member.aim=false
	member.position=a.position+Vector3.LEFT*1.5
	member.position.y=a.position.y
	g.phased=true
	if a.id: a.reload_time=1.
	else: g.reload_time=1.
	member.squad.cover(member)
	check(member.reload_time==0.,"cover partner through the reload")
	if a.id: a.reload_time=0.
	else: g.reload_time=0.
	member.squad.cover(member)
	check(member.reload_time>0.,"take turns loading")
	g.phased=false

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.initial_team=0
	g.ultimate=true
	for key in ["city","pass","depot","quarry","harbor","fort"]:
		g.select_arena(key)
		await _sync_navigation()
		for size in [12,16]:
			g.series.size=size
			seed(1273+size)
			g.ballistics.rng.seed=1273+size
			g.start()
			var p=g.player
			var start=p.position
			var booked=g.outbreak.booked.duplicate()
			_walk(416)
			check(not g.fireteam.opened,"existing opening routes finish first")
			_walk(424)
			var tag=key+" "+str(size)
			check(not g.phased and g.outbreak.booked==booked and g.fighters[booked[0]].infected==false,tag+" pre-outbreak secrecy")
			check(start.distance_to(p.position)<.15,tag+" local control preserved")
			_measure(tag)
			if key=="city" and size==12: _loss()
			if size==16:
				for index in 3:
					if index:
						g.go_menu()
						seed(1273+size+index)
						g.start()
						_walk(840)
					_move_post(index)
			g.go_menu()
			check(g.fireteam.posts.is_empty() and g.fireteam.assignments.is_empty(),tag+" round state cleared")
			await physics_frame
	check(maximum_step<.34,"ordinary locomotion without warps "+str(maximum_step))
	check(grouped*100>=observed*74,"at least 74% within support distance")
	check(units_of_five*100>=observed*38,"already in position with four visible AI partners before the draw")
	check(crowded*100<observed*7,"fewer than 7% shoulder-to-shoulder")
	check(covered>=12,"allied support near local player")
	print("WATCH TOTAL ",grouped," of ",observed,", 5 nearby ",units_of_five,", close ",crowded,", player ",covered,", arrivals ",arrivals," / ",slots)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
