extends "res://tests/arsenal16.gd"

# Use the actual two trigger queues. A right-hand pulse must not make a
# left muzzle fire, nor should recorded burst tails create another shot.
const Events=preload("res://action_marks.gd")
const Traces=preload("res://tracer.gd")

func flashes():
	var result=[]
	var pose=g.hands.pose
	var n=pose._graph.parts.size()
	for i in pose._graph.extras.size():
		var tag=pose._graph.extras[i]
		if int(tag[2])!=1: continue
		var mesh=pose._mounts[n+i][0]
		if mesh.visible:
			var side=1 if int(tag[1])==Events.shot(pose.code).fx else -1
			result.append(side)
			var muzzle=Traces.barrel(g,pose.code,side)
			check(muzzle!=null and mesh.global_position.distance_to(muzzle)<.00001,"muzzle follows moving trigger "+pose.code)
			check(mesh.scale.length_squared()>.0001,"bright visible pulse "+pose.code)
	result.sort()
	return result

func trigger():
	for id in ["A086","A101","A124"]:
		var right=Events.shot(id)
		var left=Events.shot(id,-1)
		for side in [1,-1,0]:
			ready_for(id)
			g.motion=false
			var before=g.mag[0]
			g._camera(DT)
			var pair=g.hands.pose
			var hold=pair.span("aim")
			var middle=(hold[0]+hold[1])*.5
			var idleR=pair._world[right.weapon]
			var idleL=pair._world[left.weapon]
			if side>=0: mouse(R,true)
			if side<=0: mouse(L,true)
			advance(1)
			mouse(L,false)
			mouse(R,false)
			g._camera(DT)
			var cnt=2 if side==0 else 1
			check(g.mag[0]==before-cnt and g.arms.hand_fired==side,"correct trigger "+id)
			check(g.hands.segment=="shoot","one active pair "+id)
			check(flashes()==([-1,1] if side==0 else [side]),"correct light "+id)
			check(pair._left_frame==0.,"no sampling state leaked "+id)
			advance(2)
			g._camera(DT)
			var driftR=pair._world[right.weapon].origin.distance_to(idleR.origin)
			var driftL=pair._world[left.weapon].origin.distance_to(idleL.origin)
			check(driftR>.003 if side>=0 else driftR<.002,"right wrist "+id+" "+str(side)+" "+str(driftR))
			check(driftL>.003 if side<=0 else driftL<.002,"left wrist "+id+" "+str(side)+" "+str(driftL))
			advance(2)
			g._camera(DT)
			check(flashes().is_empty(),"short flash "+id)
			advance(25)
			g._camera(DT)
			check(g.mag[0]==before-cnt and flashes().is_empty(),"no phantom rounds "+id)
			check(g.hands.segment=="aim" and is_equal_approx(pair.frame,middle),"back to idle "+id)
	g.motion=true

func all_guns():
	var total=0
	var mount=0
	for id in Kit.ENTRIES:
		if not id in Kit.GUNS: continue
		var spec=Kit.GUNS[id]
		ready_for(id)
		if id=="B034": mouse(R,true)
		if spec.get("charge",false):
			mouse(L,true)
			advance(32)
			g._camera(DT)
			check(g.hands.segment==("shoot" if id=="B028" else "pull") and flashes().is_empty(),"build pressure before release "+id)
			mouse(L,false)
			advance(1)
		elif spec.effect=="spin":
			g.spin=1.
			mouse(L,true)
			advance(1)
			mouse(L,false)
		else: tap(L)
		g._camera(DT)
		check(g.arms.shot_age<DT and g.hands.visible,"weapon discharged "+id)
		var shot=Events.shot(id)
		check(g.hands.segment==shot.clip,"recoil clip "+id+" "+g.hands.segment)
		if not g.hands._dual:
			var at=76. if id in ["A023","A031","A049","A068"] else shot.tail
			check(absf(g.hands.pose.frame-at)<.001,"single pulse timing "+id)
		var silent=spec.effect in ["snow","stone","arrow"]
		var n=flashes().size()
		check(n==int(not silent),"visible muzzle "+id+" "+str(n))
		var p=Traces.barrel(g,id,g.arms.hand_fired)
		check(p!=null and p.is_finite() and not g.cam.is_position_behind(p),"barrel in front "+id)
		advance(3)
		g._camera(DT)
		if g.arms.shot_age>=.042: check(flashes().is_empty(),"end pulse "+id)
		if id=="B034": mouse(R,false)
		g.select_weapon(2)
		g._camera(DT)
		check(Traces.barrel(g,id,1)==null,"clear trace on switch "+id)
		total+=1
		if Kit.ALT.get(id,"") in ["launcher","scatter"]:
			mount+=1
			ready_for(id)
			tap(R)
			g._camera(DT)
			check(g.hands.segment=="alt" and flashes()==[1],"underbarrel "+id)
			check((id=="A093")==g.missiles.active.is_empty(),"shot pattern or launched grenade "+id)
		if total%8==0: await process_frame
	check(total==181 and mount==3 and Kit.ALT["A093"]=="scatter","all firearms, two grenade launchers and one scattergun")
	print(total," guns, ",mount," underbarrel weapons")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	seed(703)
	g.ballistics.rng.seed=820
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	g.field_animation=true
	trigger()
	await all_guns()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
