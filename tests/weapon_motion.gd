extends "res://tests/combat_hands.gd"
const M=preload("res://weapon_motion.gd")

class Recorder:
	var events=[]
	func play(key,_gain,_pan,_pitch): events.append(key)

class Loader:
	const Kit=preload("res://loadouts.gd")
	var sfx=Recorder.new()
	var shell_index=0
	var final=false
	func last_shell(): return final

func anchors():
	var both=0
	var count=0
	var loader=Loader.new()
	for id in Kit.ENTRIES:
		var p=M.ROWS[id]
		check(p.size()==8 and View.raise_time(id)==p[M.DRAW],"draw time "+id)
		check(is_zero_approx(M.impulse(0.,p[M.SETTLE])) and is_zero_approx(M.impulse(p[M.SETTLE],p[M.SETTLE])),"kick endpoints "+id)
		if id not in Kit.GUNS: continue
		if id in ["A095","B028"]:
			check(Kit.GUNS[id].reload==0.,"automatic feed "+id)
			continue
		var spec=Kit.GUNS[id]
		if spec.shell:
			for ordinal in spec.stock:
				var point=M.shell_seat(p,ordinal==0,ordinal==spec.stock-1)
				var frame=M.shell(p,point,spec.stock,ordinal,ordinal==spec.stock-1)
				var expected=.105+.801*(ordinal+.84)/spec.stock
				check(absf(frame-expected)<.00001,"one insertion per cartridge "+id)
			continue
		var marks=M.seat_times(p)
		check(p[M.SOURCE]>0. and absf(M.magazine(p,marks.x)-p[M.SOURCE])<.00001,"first anchor "+id)
		count+=1
		if marks.y>0.:
			check(marks.y>marks.x and absf(M.magazine(p,marks.y)-p[M.SECOND])<.00001,"second anchor "+id)
			both+=1
		loader.sfx.events.clear()
		var previous=-1.
		var good=true
		for j in 61:
			var u=j/60.
			var pose=M.magazine(p,u)
			if pose<previous or pose<-.00001 or pose>1.00001: good=false
			previous=pose
			if j: M.reload_tick(loader,id,(j-1)/60.,u)
		check(good and is_equal_approx(previous,1.),"continuous reload "+id)
		var hits=loader.sfx.events.count("mag_seat")+loader.sfx.events.count("round_seat")
		check(hits==(2 if marks.y>0. else 1),"one cue per anchor "+id)
	check(count==174 and both==12,"measured magazine inventory")
	print("Magazine profiles ",count,", double ",both)

func tube():
	for id in ["A041","A054","A077","A089","A119"]:
		for count in [1,3,Kit.GUNS[id].stock]:
			place(id)
			g.mag[0]-=count
			var before=g.mag[0]
			var reserve=g.reserve[0]
			g.reload_gun()
			var steps=0
			while g.reload_time>0. and steps<=count:
				check(g.shell_index==steps and g.last_shell()==(steps==count-1),"shell stage "+id)
				advance(ceili(g.reload_time/DT)-1)
				g._camera(DT)
				check(g.hands.segment=="reload" and g.mag[0]==before+steps,"no early round "+id)
				advance(1)
				steps+=1
			check(g.mag[0]==g.stock[0] and g.reserve[0]==reserve-count and steps==count,"final round "+id)
			g._camera(DT)
			check(g.hands.segment=="aim","return to shoulder "+id)

func alternating():
	var count=0
	for id in Kit.ENTRIES:
		if not id.begins_with("C") or Kit.EDGES[id].style!="pair": continue
		place(id)
		var previous=-1
		for n in 2:
			tap(L)
			g._camera(DT)
			var hand=g.arms._attacker
			check(previous!=hand,"alternate "+id)
			previous=hand
			advance(ceili(g.windup/DT))
			g._camera(DT)
			var p=g.hands.pose
			check(g.hands.segment=="slash" and hand==g.arms._attacker,"active light take "+id)
			var active=p.transform*p._world[49+hand].origin
			var guard=p.transform*p._world[50-hand].origin
			check(active.z<guard.z-.012,"one attacking wrist "+id)
			advance(ceili(g.melee/DT)+3)
			g._camera(DT)
		count+=1
	check(count==9,"paired coverage")
	print("Left and right light cuts ",count)

func equipment():
	var seen=0
	for id in Kit.ENTRIES:
		ready_for(id)
		var p=M.ROWS[id]
		g.hands._seated=false
		g.hands.entered=g.clock
		g.arms.shot_age=10.
		for pct in [.0,.38,.73,.96]:
			g.clock=g.hands.entered+p[0]*pct
			g._camera(DT)
			check(g.hands.current==id and g.hands.segment=="draw" and g.hands.transform.is_finite(),"draw "+id)
		g.clock+=.1
		g._camera(DT)
		check(g.hands.segment=="aim" and g.hands.visible,"settled "+id)
		if g.weapon<2 and Kit.GUNS[id].reload>0.:
			g.reload_max=Kit.GUNS[id].reload
			g.shell_index=0
			for t in [.05,.4,.71,.89,.98]:
				g.reload_time=g.reload_max*(1.-t)
				g._camera(DT)
				check(g.hands.segment in ["reload","nock"] and g.hands.visible and g.hands.pose.transform.is_finite(),"reload pose "+id)
			g.reload_time=0.
		elif g.weapon==2:
			for strong in [false,true]:
				g.heavy=strong
				g.melee_length=.82
				for t in [.12,.35,.67,.91]:
					g.melee=(1.-t)*g.melee_length
					g._camera(DT)
					check(g.hands.visible and g.hands.segment==("power" if strong else "slash"),"blade pose "+id)
			g.melee=0.
		elif g.weapon==4:
			mouse(L,true)
			advance(10)
			g._camera(.17)
			var pin=g.hands.progress
			mouse(L,false)
			advance(2)
			g._camera(DT)
			check(g.hands.progress>=pin and g.hands.segment=="throw" and g.grenades==1,"held grenade "+id)
			advance(15)
			g._camera(DT)
			check(g.grenades==0 and g.hands.segment=="throw","release "+id)
			advance(40)
		seen+=1
		if seen%8==0: await process_frame
	check(seen==240,"inventory")
	print("Draws and actions ",seen)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	seed(732)
	g.ballistics.rng.seed=948
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	g.field_animation=true
	anchors()
	await equipment()
	tube()
	alternating()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
