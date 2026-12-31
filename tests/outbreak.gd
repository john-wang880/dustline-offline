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
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
