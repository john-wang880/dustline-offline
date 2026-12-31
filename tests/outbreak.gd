extends "res://tests/astral.gd"

func openings():
	seed(2037)
	var pool={}
	var was_mother=[0,0,0]
	var legal=true
	for side in 3:
		g.initial_team=side
		for i in 1200:
			var selected=g.outbreak.choose(g)
			legal=legal and selected.size()==1
			if g.player in selected: was_mother[side]+=1
			if side==0: pool[selected[0].id]=true
			g.outbreak.previous=[selected[0].id]
	check(legal,"one mother per draw")
	check(pool.size()==11,"all 11 bots eligible")
	check(was_mother[0]==0 and was_mother[1]==1200 and abs(was_mother[2]-100)<32,"initial team settings %s"%str(was_mother))
	g.initial_team=0
	g.fighters[3].position=g.player.position
	for i in 70:
		if g.fighters[3] in g.outbreak.choose(g):
			check(false,"point-blank choice")
			return
	check(true,"prefers a safe gap for a forced human start")
	g.countdown=.01
	g._physics_process(DT)
	check(g.phased and g.mutants==6 and g.outbreak.previous.size()==6,"actual seeded outbreak")
	for i in g.outbreak.previous: check(g.fighters[i].infected and g.fighters[i].alpha==(i==g.outbreak.previous[0]),"initial role %d"%i)

func in_place():
	# Reproduce the previous 3.8 m condition: a runner next to a surviving
	# human must never be sent to a different street on the reveal frame.
	for side in [0,1,2]:
		g.initial_team=side
		g.rules.starters=10
		g.start()
		var booked=g.outbreak.booked.duplicate()
		var before={}
		var tucked=g.fighters[booked[1]]
		var target
		for f in g.fighters:
			f.position=Vector3(-4.+(f.id%4)*1.03,5.4,12.+floori(f.id/4.)*.94)
			f.velocity=Vector3(2.1,-1.12,-.6)
			f.rotation.y=.12+f.id*.124
			if not f.id in booked: target=f
			if f==tucked: f._set_tuck(.10,true,false)
			before[f.id]=[f.transform,f.velocity,f.tuck_ratio]
		g.yaw=.73
		g.pitch=-.13
		g.phased=true
		g.outbreak.begin(g)
		var exact=true
		for f in g.fighters:
			exact=exact and before[f.id]==[f.transform,f.velocity,f.tuck_ratio] and f.infected==(f.id in booked)
		check(exact and tucked.tuck_ratio>.9 and g.outbreak.recent.is_empty(),"all starters and neighbours stay in place, side "+str(side))
		check(g.yaw==.73 and g.pitch==-.13 and g.attack_percent==100,"no view snap or bonus on reveal")
		var m=g.fighters[booked[0]]
		target.protection=0.
		g.strike(m,target,300.,false,"claws")
		check(target.infected and before[target.id]==[target.transform,target.velocity,target.tuck_ratio] and g.attack_percent==125,"mid-round infection stays at contact")
		g.go_menu()
	# Force the player to be an ordinary starting mutant and then cover
	# a later conversion of the local human, both with a live camera.
	g.initial_team=0
	g.start()
	g.phased=true
	g.outbreak.booked=[1,0]
	var p=g.player
	var here=p.transform
	g.yaw=1.125
	g.pitch=-.25
	g.outbreak.begin(g)
	check(p.infected and not p.alpha and p.transform==here and g.yaw==1.125 and g.pitch==-.25,"local ordinary starter stays put")
	p.change(false)
	p.protection=0.
	g.block_left=0
	g.strike(g.fighters[1],p,300.,false,"claws")
	check(p.infected and p.transform==here and g.yaw==1.125 and g.pitch==-.25 and g.attack_percent==125,"local mid-round contact stays put")
	g.go_menu()

func revivals():
	var h=g.player
	var a=g.fighters[2]
	var b=g.fighters[3]
	h.change(false)
	a.change(true)
	b.change(true)
	for f in g.fighters:
		if f!=h and f!=a and f!=b: f.respawn=3.
	h.position=Vector3(.2,0,18.1)
	b.position=Map.RESERVES[0]
	var spots=[b.position,Map.RESERVES[1],h.position+Vector3.RIGHT*3.]
	var safe=true
	for i in 64:
		var spot=g.outbreak.spawn(g,a,spots)
		if spot.distance_to(spots[1])>.1: safe=false
	check(safe,"avoid occupied origin and melee range")
	h.position=Vector3(1.,0,4.6)
	spots=[Vector3(1.,0,-13.51),Vector3(-15.,0,8.35)]
	check(g.clear(h.position+UP*1.45,spots[0]+UP*1.24) and not g.clear(h.position+UP*1.45,spots[1]+UP*1.24),"test open and screened approaches")
	safe=true
	for i in 32:
		g.outbreak.recent.clear()
		if g.outbreak.spawn(g,a,spots).distance_to(spots[1])>.1: safe=false
	check(safe,"pick covered location at same range")
	g.ordnance.clouds.append({"kind":"fire","pos":spots[1],"r":4.})
	check(g.outbreak.spawn(g,a,spots).distance_to(spots[0])<.1,"avoid active fire")
	g.ordnance.clouds.clear()
	g.outbreak.recent.clear()
	var prev=Vector3.ZERO
	var changed=true
	for i in 12:
		var spot=g.spawn_for(a)
		if spot.distance_to(prev)<.1:changed=false
		prev=spot
	check(changed and g.outbreak.recent.size()==2,"do not always reuse one reserve")
	a.protection=0.
	g.strike(h,a,5000.,false,"knife")
	check(a.eliminated and g.knife_kills==1,"knife finish eliminates a mutant")
	a.tick(90.)
	check(a.respawn>0. and a.hp<=0. and a.collision_layer==0,"no late respawn or collision")
	a.change(true)
	a.protection=0.
	g.strike(h,a,1e5,false,g.primary)
	check(not a.eliminated and a.respawn==4.,"guns retain four-second respawn")
	a.tick(3.99)
	check(a.respawn>0.,"timer cannot expire early")
	a.tick(.011)
	check(a.respawn==0. and a.infected and a.hp==a.max_hp and a.protection==0.,"full vulnerable revival after a gun kill")
	g.strike(h,a,100.,false,g.primary)
	check(a.hp<a.max_hp and a.stagger>0. and a.respawn==0.,"first bullet after revival immediately damages and slows")
	g.strike(h,a,1e5,false,"knife")
	check(a.eliminated and a.hp==0.,"immediate close finish removes revived target for this round")

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.start()
	for i in 5: await physics_frame
	openings()
	revivals()
	g.go_menu()
	in_place()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
