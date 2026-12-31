extends "res://tests/arsenal16.gd"

# Drive real R / right-click events through the player, including the
# animation clock and the normal magazine and shell transfer paths.
func load_key():
	var e=InputEventKey.new()
	e.physical_keycode=KEY_R
	e.pressed=true
	g._input(e)

func finish_reload():
	var ticks=0
	while g.reload_time>0. and ticks<460:
		advance(1)
		ticks+=1
	check(g.reload_time==0.,"reload completes "+g.weapon_id())

func interrupt_reload(id,empty,at):
	ready_for(id)
	var slot=g.weapon
	var amount=0 if empty else g.stock[slot]-3
	g.mag[slot]=amount
	var spare=g.reserve[slot]
	var label=id+" "+str(at)
	reset(primary,1.76)
	load_key()
	advance(floori(at*g.reload_max/DT))
	var before=g.reload_time
	check(before>0. and g.mag[slot]==amount,"still loading "+label)
	g._camera(DT)
	var reload_frame=g.hands.pose.frame
	var grip=g.hands.pose._world[49]
	tap(R)
	g._camera(DT)
	check(g.hands.segment=="alt" and g.hands.visible and g.hands.pose._world[49].is_equal_approx(grip),"continuous grip on first frame "+label)
	check(is_equal_approx(g.hands.pose.blend_frame,reload_frame) and g.hands.pose.blend_weight==0.,"sampled and cleared frozen pose "+label)
	check(not g.zoom and g.aux.stab>0. and g.reload_time==before,"right click takes priority "+label)
	load_key()
	advance(contact_ticks(id)-1)
	check(primary.hp==9000. and g.reload_time==before,"no early damage or ammo "+label)
	advance(1)
	g._camera(DT)
	var damage=Kit.ENTRIES[id].impact.heavy[0]
	check(g.aux.connected and primary.hp==9000.-damage and primary.push.is_zero_approx(),"contact "+label)
	check(g.aux.reload_weight()==0. and g.hands.segment=="alt" and g.hands.pose.transform.is_finite(),"full contact pose "+label)
	check(g.cam.basis.z.is_equal_approx(g.sight_pose().basis.z),"sight line "+label)
	advance(maxi(0,ceili(g.aux.stab/DT-.0001)-1))
	check(g.mag[slot]==amount and g.reserve[slot]==spare and g.reload_time==before,"no rounds transferred during strike "+label)
	advance(1)
	g._camera(DT)
	check(g.aux.stab==0. and is_equal_approx(g.reload_time,maxf(0.,before-DT)),"resume from the same tick "+label)
	if g.reload_time>0.:
		check(g.hands.segment=="reload" and g.hands.pose.frame>=reload_frame,"resume loaded hand "+label)
	finish_reload()
	advance(8)
	check(g.mag[slot]==g.stock[slot] and g.reserve[slot]==spare-(g.stock[slot]-amount),"move ammo once "+label)
	check(primary.hp==9000.-damage,"one hit per click "+label)

func edges():
	# Slow shotgun: a click in the post-shot delay survives until the first
	# legal tick. A second bash between loose rounds keeps the current shell.
	ready_for("A077")
	g.mag[0]=4
	tap(L)
	load_key()
	tap(R)
	check(g.shoot_time>.2 and g.aux.stab==0.,"last shot recovery respected")
	advance(ceili(g.shoot_time/DT)+1)
	check(g.aux.stab>0. and g.reload_time>0. and g.mag[0]==3,"buffered bash after last shot")
	advance(ceili(g.aux.stab/DT)+ceili(g.reload_time/DT)+2)
	var before=g.reload_time
	check(g.mag[0]==4 and g.shell_index==1,"single shell loaded")
	tap(R)
	advance(12)
	tap(L)
	advance(14)
	check(g.shell_index==1 and g.reload_time==before and g.mag[0]==4,"no lost shell when left tapped mid-bash")
	finish_reload()
	check(g.mag[0]==7,"shotgun returns to capacity")

	ready_for("A080")
	g.mag[0]=0
	g.reserve[0]=2
	load_key()
	advance(18)
	var paused=g.reload_time
	tap(R)
	tap(R)
	advance(ceili(g.aux.stab/DT-.0001)-6)
	tap(R)
	advance(6)
	check(g.aux.stab>.95 and g.reload_time==paused,"late buffered strike stays in the same reload")
	finish_reload()
	check(g.mag[0]==2 and g.reserve[0]==0,"partial reserve exhausted once")

	ready_for("A113")
	reset(primary,1.76)
	g.mag[0]=1
	load_key()
	tap(R)
	advance(11)
	g.select_weapon(2)
	advance(86)
	check(primary.hp==9000. and g.aux.stab==0. and g.reload_time==0. and g.mag[0]==1,"switch cancels both actions")

	ready_for("B006")
	g.mag[1]=0
	load_key()
	tap(R)
	g.full_ammo()
	var filled=g.reserve[1]
	advance(150)
	check(g.reload_time==0. and g.mag[1]==g.stock[1] and g.reserve[1]==filled,"supply cancels outstanding refill")

	for id in ["A051","A120","B036"]:
		ready_for(id)
		g.mag[g.weapon]-=1
		var stock=g.aux.amount(id)
		load_key()
		tap(R)
		advance(15)
		check(g.aux.stab==0. and g.aux.pending==0. and g.aux.amount(id)==stock and g.reload_time>0.,"other secondary stays blocked "+id)

func finishing_hits():
	for mode in [false,true]:
		g.ultimate=mode
		for id in ["A080","A113","B006"]:
			primary.change(true)
			ready_for(id)
			reset(primary,1.76,1.)
			g.mag[g.weapon]=0
			var prior=g.knife_kills
			load_key()
			advance(12)
			tap(R)
			advance(contact_ticks(id)+1)
			g._camera(DT)
			check(g.arms.visible and g.arms.stab>0. and g.reload_time>0.,"classic hands on contact "+id)
			check(primary.eliminated and g.knife_kills==prior+1 and g.feed[0].action=="斩杀","knife elimination "+id)
			finish_reload()
			primary.tick(5.)
			check(primary.eliminated and primary.respawn>0. and g.mag[g.weapon]==g.stock[g.weapon],"no respawn and full magazine "+id)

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
	g.field_animation=true
	var counts={"butt":0,"bayonet":0}
	for id in Kit.ENTRIES:
		var mode=Kit.ALT.get(id,"")
		if mode not in counts: continue
		counts[mode]+=1
		interrupt_reload(id,true,.06)
		interrupt_reload(id,false,.49)
		interrupt_reload(id,true,.92)
	check(counts.butt==5 and counts.bayonet==15,"all playable rifles, shotgun and pistol")
	edges()
	g.field_animation=false
	finishing_hits()
	g.fighters=all
	g.go_menu()
	print(counts,"  ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
