extends "res://tests/finishes84.gd"

func ledger():
	var counts=[0,0,0,0]
	for id in Kit.ENTRIES:
		var current=Kit.ENTRIES[id]
		var raw=Kit.Archive.ENTRIES[id]
		if not current.gold:
			var blade=id.begins_with("C")
			if blade or current.get("alt") in ["bayonet","butt","saber","fang"]:
				for key in raw.impact:
					for i in raw.impact[key].size():
						var value=raw.impact[key][i]
						if (blade or key=="heavy") and i==1: value=roundi(1.50*value)
						check(current.impact[key][i]==value,"ordinary melee %s %s %d"%[id,key,i])
			elif current.family!="狙击": check(raw.impact==current.impact,"normal damage unchanged "+id)
			continue
		var slot="ABCD".find(id.left(1))
		counts[slot]+=1
		var bonus=(1.8 if raw.stats.period<.7 else 2.3) if raw.family=="狙击" else 1.
		var t=current.stats
		for kind in raw.impact:
			for k in raw.impact[kind].size():
				var correct=2*roundi(raw.impact[kind][k]*bonus)
				if k==1 and (slot==2 or (current.get("alt") in ["bayonet","butt","saber","fang"] and kind=="heavy")): correct=roundi(correct*1.5)
				check(current.impact[kind][k]==correct,"gold %s %s region %d"%[id,kind,k])
		check(is_equal_approx(t.damage*t.get("pellets",1),current.impact.base[0]),"total and pellet damage "+id)
		if slot==2: check(t.strong==current.impact.heavy[0],"strong attack damage "+id)
		var before=current.duplicate(true)
		Kit._tune_damage(id,current)
		check(before==current,"idempotent boost "+id)
		for key in raw.stats:
			if key not in ["damage","strong"]:check(t[key]==raw.stats[key],"timing and handling "+id+" "+key)
	check(counts==[20,5,4,1],"roster includes all 30 gold items")

func live():
	for id in ["A127","A128","B006","C003","C009","C011","C018"]:
		_strike(id,.0,1.67)
		var dealt=roundi(75000.-primary.hp)
		var expected=Kit.ENTRIES[id].impact.heavy[1]
		check(g.hit_crit and dealt==expected,"gold blade / mount %s actual %d expected %d"%[id,dealt,expected])
	for id in ["A127","B006","A055","B015"]:
		ready_for(id)
		g.pitch=atan2(1.18-1.59,3.1)
		rear.position.x+=10.
		tap(L)
		var actual=roundi(9000.-primary.hp)
		check(actual==Kit.ENTRIES[id].impact.base[0],"live single-shot "+id+" "+str(actual))
	ready_for("B020")
	g.pitch=atan2(1.18-1.59,3.1)
	mouse(L,true)
	advance(90)
	mouse(L,false)
	advance(14)
	check(roundi(9000.-primary.hp)==784,"full charge golden slingshot "+str(9000.-primary.hp))
	ready_for("D009")
	g.ordnance.detonate(g,primary.position+UP*.98,"D009")
	check(roundi(9000.-primary.hp)==770 and primary.stunned>0.,"gold blast and daze")
	ready_for("A127")
	g.bags[0]=["A127","B006","C003","D009"]
	g.equip(0)
	check(Kit.GUNS.A127.damage==216. and g.Gold.active(g.bags),"set grants ammunition independently of damage")

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.change_map(true)
	g.ultimate=true
	g.start()
	await physics_frame
	g.phased=true
	g.countdown=0.
	g.motion=false
	seed(791)
	g.ballistics.rng.seed=19
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	ledger()
	live()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
