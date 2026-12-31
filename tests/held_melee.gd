extends "res://tests/reload_melee.gd"

# One button down for four full attacks. Compare contact ticks against
# separate last-moment manual clicks, including paused shell reloads.
func series(id,loading,holding):
	ready_for(id)
	reset(primary,1.76,100000.)
	var w=g.weapon
	var mag=g.stock[w]-2
	var reserve=g.reserve[w]
	g.mag[w]=mag
	if loading:
		load_key()
		advance(7)
	var remaining=g.reload_time
	var label="%s load=%s hold=%s"%[id,loading,holding]
	var span=ceili(g.aux.timing(id).y/DT-.0001)
	var wind=contact_ticks(id)
	var hits=[]
	var starts=[]
	var ammo_ok=true
	var pressure_ok=true
	var hp=primary.hp
	mouse(R,true)
	if not holding: mouse(R,false)
	for i in range(5*span+1):
		if not holding and i<3*span and i%span==span-2:
			mouse(R,true)
			mouse(R,false)
		if holding and i==4*span: mouse(R,false)
		advance(1)
		if g.aux.stab==g.aux.cycle:
			starts.append(i)
			g._camera(DT)
			pressure_ok=pressure_ok and (g.hands.segment=="alt" if g.field_animation else g.arms.visible)
		if primary.hp<hp:
			hits.append(i)
			hp=primary.hp
			g._camera(DT)
			pressure_ok=pressure_ok and g.aux.connected and g.aux.hit_pause>0.
		if i<4*span:
			ammo_ok=ammo_ok and g.reload_time==remaining and g.mag[w]==mag and g.reserve[w]==reserve
	var expected=[0,span,span*2,span*3]
	check(starts==expected,"exact attack intervals "+label+" "+str(starts))
	check(hits==[wind,wind+span,wind+2*span,wind+3*span],"one contact per stroke "+label+" "+str(hits))
	check(ammo_ok and not g.zoom,"same ammunition, original frozen reload "+label)
	check(pressure_ok,"both hands and contact pause "+label)
	check(g.aux.held_melee=="" and g.aux.stab==0. and g.aux.pending==0.,"release at last legal tick "+label)
	if loading:
		finish_reload()
		check(g.mag[w]==g.stock[w] and g.reserve[w]==reserve-2,"resume interrupted reload only once "+label)
	return hits

func release_at_edges():
	for moment in [0,1,5,14,22,31,32,33,34,44,57,63,64,65,95,96,97]:
		ready_for("A033")
		reset(primary,1.76,100000.)
		var damage=Kit.ENTRIES["A033"].impact.heavy[0]
		var period=ceili(g.aux.timing("A033").y/DT-.0001)
		mouse(R,true)
		advance(moment)
		mouse(R,false)
		advance(period+5)
		var expected=maxi(1,ceili(float(moment)/period))
		check(g.aux.stab==0. and primary.hp==100000.-expected*damage,"release commits just the current stroke "+str(moment))
	ready_for("A080")
	reset(primary,1.76)
	mouse(R,true)
	advance(9)
	g.pause()
	g.resume()
	advance(150)
	check(g.aux.stab==0. and g.aux.held_melee=="" and primary.hp==9000.-Kit.ENTRIES["A080"].impact.heavy[0],"pause disarms hold but preserves committed swing")
	ready_for("A033")
	mouse(R,true)
	advance(5)
	g.select_weapon(2)
	g.select_weapon(0)
	advance(120)
	check(g.aux.held_melee=="" and g.aux.stab==0.,"re-equip requires fresh press")
	ready_for("A113")
	mouse(R,true)
	advance(20)
	g.player.change(true)
	g.player.change(false)
	advance(140)
	check(g.aux.held_melee=="" and g.aux.stab==0.,"infection resets held input")
	ready_for("A033")
	reset(primary,1.76)
	mouse(R,true)
	advance(6)
	# A held button must not create a second buffered click if the OS
	# delivers another down without an intervening release.
	advance(24)
	mouse(R,true)
	mouse(R,false)
	advance(75)
	check(primary.hp==9000.-Kit.ENTRIES["A033"].impact.heavy[0],"duplicate down cannot force next strike")
	ready_for("A033")
	reset(primary,1.76)
	tap(R)
	advance(4)
	mouse(R,true)
	advance(55)
	mouse(R,false)
	advance(60)
	check(primary.hp==9000.-2.*Kit.ENTRIES["A033"].impact.heavy[0],"hold begun early during previous stab repeats")
	ready_for("B006")
	reset(primary,1.76)
	reset(rear,3.8)
	mouse(R,true)
	advance(19)
	primary.position.x+=2.
	reset(rear,1.78)
	advance(23)
	mouse(R,false)
	advance(40)
	check(primary.hp==rear.hp and primary.hp<9000.,"each stroke acquires current target")
	ready_for("A077")
	g.mag[0]=3
	tap(L)
	mouse(R,true)
	load_key()
	advance(77)
	check(g.aux.stab>0. and g.reload_time>0. and g.mag[0]==2,"R on same frame still allows held attack after shot lock")
	mouse(R,false)
	finish_reload()
	ready_for("A033")
	g.mag[0]=11
	reset(primary,1.76)
	mouse(R,true)
	mouse(R,false)
	load_key()
	advance(42)
	check(primary.hp==9000.-Kit.ENTRIES["A033"].impact.heavy[0] and g.reload_time>0.,"same-frame click and reload keep one stab")
	finish_reload()

func unrelated():
	for id in ["A051","A083","A093","A120","B036","A011","A117"]:
		ready_for(id)
		var count=g.aux.amount(id)
		var stock=g.mag[g.weapon]
		reset(primary,1.76,100000.)
		mouse(R,true)
		advance(186)
		mouse(R,false)
		check(g.aux.held_melee=="","no auto melee "+id)
		if id in ["A051","A083","A093"]: check(g.aux.amount(id)==count-1,"single attachment "+id)
		if id in ["A120","B036"]: check(primary.hp==100000.-Kit.ENTRIES[id].impact.heavy[0],"no extra special strike "+id)
		if id=="A011": check(g.aux.selected.get(id,false),"single selector toggle")
		if id=="A117": check(g.zoom and g.mag[g.weapon]==stock,"one scope toggle")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	g.phased=true
	g.countdown=0.
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	var totals={"bayonet":0,"butt":0}
	for id in Kit.ENTRIES:
		if not g.aux.knife_finish(id): continue
		totals[Kit.ALT[id]]+=1
		for loading in [false,true]:
			g.field_animation=true
			var manual=series(id,loading,false)
			for precise in [true,false]:
				g.field_animation=precise
				var held=series(id,loading,true)
				check(manual==held,"manual and held attacks match "+id)
		await process_frame
	check(totals.bayonet==15 and totals.butt==5,"all twenty physical weapon attacks covered")
	release_at_edges()
	unrelated()
	g.fighters=all
	g.go_menu()
	print(totals," ",checks," checks, ",failures," failures")
	quit(int(failures>0))
