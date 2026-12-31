extends "res://tests/weapons.gd"

# Real input, state transitions, hitboxes and first-person rigs. No mock of
# firing, changing weapons, receiving a hit, reloading or collecting ammo.
const L=MOUSE_BUTTON_LEFT
const R=MOUSE_BUTTON_RIGHT

func tap(button):
	mouse(button,true)
	mouse(button,false)
	advance(1)

func ready_for(id):
	g.bags[0]=Kit.BASES[0].duplicate()
	g.saved_ammo.clear()
	setup("ABCD".find(id.left(1)),id)
	# Aim at the chest for baseline damage checks, below the raised
	# bayonet's expanded neck band. Head tests aim explicitly.
	if Kit.ALT.get(id)=="bayonet": g.pitch=-.235
	g.blast_kick=0.
	g.player.hp=100.
	g.player.special=0.
	g.boost=0.
	g.clock+=1.
	g.sfx.cancel_blade()

func contact_ticks(id):
	return ceili(g.aux.timing(id).x/DT-.0001)

func gun_melee():
	var total=0
	for id in Kit.ENTRIES:
		if Kit.ALT.get(id,"") not in g.skills.MELEE: continue
		total+=1
		ready_for(id)
		var slot=g.weapon
		var stock=g.mag[slot]
		reset(primary,1.76)
		reset(rear,2.03)
		var direct=Kit.ENTRIES[id].impact.heavy[0]
		tap(R)
		advance(contact_ticks(id)-1)
		g._camera(DT)
		check(primary.hp==9000. and g.arms.stab>0. and g.aux.stab>0. and not g.zoom,"visible mounted windup "+id)
		advance(1)
		check(primary.hp==9000.-direct and rear.hp==9000.,"single frontal hit, table value "+id+" actual "+str(9000.-primary.hp))
		check(primary.push.is_zero_approx() and primary.mobility()<1. and g.mag[slot]==stock,"melee slows without firing or pushing "+id)
		advance(ceili(g.aux.stab/DT)+1)
		check(primary.hp==9000.-direct and g.aux.stab==0.,"no repeat "+id)
		reset(primary,1.76)
		tap(R)
		g.select_weapon(2)
		advance(16)
		check(primary.hp==9000. and g.aux.stab==0.,"switch cancels jab "+id)
		g.select_weapon(slot)
		advance(ceili(g.shoot_time/DT)+1)
		g.mag[slot]=0
		tap(R)
		advance(contact_ticks(id))
		check(primary.hp<9000. and g.reload_time==0.,"empty magazine still allows melee "+id)
	check(total==22 and Kit.ALT["A077"]=="butt" and Kit.ALT["A108"]=="butt","all melee alternates")
	print("Mounted attacks ",total)

func twins():
	for id in ["A086","A101","A124"]:
		ready_for(id)
		var count=g.mag[0]
		var pair=g.ballistics.hands(id,count)
		var n=count/2
		tap(L)
		check(g.arms.hand_fired==-1 and pair.rounds==Vector2i(n-1,n),"first left "+id)
		tap(R)
		check(g.arms.hand_fired==1 and pair.rounds==Vector2i(n-1,n-1),"independent right "+id)
		advance(9)
		mouse(R,true)
		mouse(L,true)
		advance(1)
		check(g.arms.hand_fired==0 and pair.rounds==Vector2i(n-2,n-2),"paired shot "+id)
		mouse(R,false)
		advance(211)
		mouse(L,false)
		check(g.mag[0]==n-2 and pair.rounds==Vector2i(0,n-2),"left hand runs dry "+id)
		g.equip(1)
		g.equip(0)
		advance(27)
		tap(L)
		check(g.mag[0]==n-2 and pair.rounds==Vector2i(0,n-2),"swapping never redistributes ammo "+id)
		tap(R)
		check(g.mag[0]==n-3 and pair.rounds==Vector2i(0,n-3),"fire after other side dry "+id)
		g.reserve[0]=4
		g.reload_gun()
		advance(160)
		check(g.mag[0]==n+1 and pair.rounds==Vector2i(4,n-3) and g.reserve[0]==0,"partial magazine "+id)
		g.full_ammo()
		check(pair.rounds==Vector2i(n,n) and g.mag[0]==count,"pickup reloads both guns "+id)
	ready_for("A040")
	tap(L)
	var h=g.arms.hand_fired
	advance(10)
	tap(L)
	check(h!=0 and g.arms.hand_fired==-h,"alternating dual pair stays distinct")

func alternates():
	for id in ["A051","A083","A093"]:
		ready_for(id)
		var n=4 if id=="A093" else 5
		check(g.aux.amount(id)==n,"launcher capacity "+id)
		for j in n:
			tap(R)
			check(not g.zoom and g.aux.amount(id)==n-j-1 and g.mag[0]==g.stock[0] and g.missiles.active.size()==(0 if id=="A093" else 1),"attached shot "+id)
			advance(ceili(Kit.GUNS[id].attachment.interval/DT)+2)
		tap(R)
		check(g.missiles.active.is_empty() and g.short_on_ammo(),"dry launcher "+id)
		g.full_ammo()
		check(g.aux.amount(id)==n,"launcher refilled "+id)
	for id in ["A011","A019","A076","A132","B001","B032","B039"]:
		ready_for(id)
		tap(R)
		var slot=g.weapon
		var n=g.mag[slot]
		tap(L)
		advance(35)
		check(g.mag[slot]==n-3 and not g.zoom and g.aux.selected[id],"three-round burst "+id)
		tap(R)
		check(not g.aux.selected[id],"selector restores default "+id)
	g.classic_rotary=true
	for id in ["A023","A031","A049","A068"]:
		ready_for(id)
		mouse(R,true)
		advance(118)
		check(g.spin>.9 and g.spin<1. and g.mag[0]==g.stock[0] and not g.zoom,"spin up without fire "+id)
		mouse(L,true)
		advance(4)
		check(g.spin==1. and g.mag[0]<g.stock[0],"warm fire "+id)
		mouse(R,false)
		mouse(L,false)
		advance(30)
		check(g.spin==0.,"coast down "+id)
	g.classic_rotary=false
	ready_for("B034")
	tap(L)
	check(g.mag[1]==g.stock[1],"manual cock required")
	mouse(R,true)
	mouse(L,true)
	advance(48)
	check(g.aux.cocked and g.mag[1]==g.stock[1]-1,"one shot for one pull")
	mouse(R,false)
	mouse(L,false)
	for id in ["A110","A125","B014","B020","B028"]:
		ready_for(id)
		var bow=g.weapon==0
		if bow: tap(R)
		mouse(L,true)
		advance(47)
		check(g.aux.tension>.5 and g.aux.tension<1. and g.missiles.active.is_empty(),"hold shot "+id)
		advance(36)
		check(g.aux.tension==1. and not g.zoom,"charge cap "+id)
		mouse(L,false)
		advance(11)
		check(g.mag[g.weapon]==g.stock[g.weapon]-1 and primary.hp<9000.,"fire on release "+id)
		if bow: check(g.skills.ice and primary.chill>0.,"ice head "+id)
	for id in ["A041","A054","A077","A089","A119"]:
		ready_for(id)
		g.mag[0]=1
		g.reload_gun()
		advance(ceili(g.reload_max/DT)+1)
		check(g.mag[0]==2 and g.reload_time>0.,"one shell "+id)
		tap(L)
		check(g.mag[0]==1 and g.reload_time==0.,"fire interrupts next shell "+id)


func abilities():
	ready_for("A117")
	tap(R)
	advance(95)
	check(g.zoom and g.ads==1. and g.skills.focus==1. and g.arms.forms.get("A117")=="H002","scope toggles, holds full focus and changes rig")
	g._camera(DT)
	tap(L)
	check(g.skills.focus==0. and g.arms.forms["A117"]=="A117" and primary.hp<8450. and rear.hp<9000.,"charged piercing round")
	tap(R)
	check(g.zoom and g.scope_level==2,"charged scope switches to 8x")
	tap(R)
	check(not g.zoom and g.scope_level==0,"third click toggles off")
	for id in ["A097","A113","A120"]:
		ready_for(id)
		g.power()
		check(g.boost==0. and not g.skills.ready(id),"no early skill "+id)
		for i in 13:
			g.clock+=.132
			g.strike(g.player,primary,1.,false,id)
		check(g.skills.ready(id),"charge on hit "+id)
		reset(primary,3.14)
		g.power()
		check(not g.skills.ready(id),"skill consumes charge "+id)
		if id=="A097":
			check(g.skills.awoken and g.arms.forms[id]=="H003","awakened alternate model")
			g._camera(DT)
			tap(L)
			check(not g.skills.awoken and g.mag[0]==g.stock[0] and g.arms.forms[id]==id,"one empowered shot")
			advance(16)
			tap(L)
			check(g.mag[0]==g.stock[0]-1,"returns to normal")
		elif id=="A113":
			check(g.skills.dragon==8.,"eight-second dragon window")
			g.mag[0]=0
			tap(L)
			check(g.mag[0]==0 and g.reload_time==0. and primary.hp<9000.,"infinite shots even when dry")
			advance(481)
			check(g.skills.dragon==0. and not g.skills.ready(id),"no extension")
		else:
			check(primary.hp==7900. and rear.hp==7900. and g.shoot_time>0.,"storm wide beam")
	ready_for("A118")
	advance(602)
	tap(R)
	check(g.skills.fast>2.4 and not g.skills.ready("A118"),"sprint skill activated")
	advance(152)
	check(g.skills.fast==0.,"sprint expires")
	ready_for("A121")
	for tick in 10:
		g.clock+=.26
		g.strike(g.player,primary,1.,false,"A121")
	check(g.skills.energy["A121"]==3.,"rage cap")
	tap(R)
	tap(L)
	check(g.skills.rage and g.mag[0]==g.stock[0] and g.skills.energy["A121"]==2. and primary in g.ballistics.burns,"fire stored shell")
	var hp=primary.hp
	advance(59)
	check(primary.hp==hp,"burn delayed")
	advance(183)
	check(primary.hp==hp-400. and not primary in g.ballistics.burns and g.skills.energy["A121"]==2.,"four burn ticks without charge farming")
	ready_for("A078")
	g.mag[0]=1
	g.strike(g.player,primary,9100.,false,"A078")
	check(g.mag[0]==6,"five-round refund")
	ready_for("A120")
	g.mag[0]=1
	g.strike(g.player,primary,9100.,true,"A120")
	check(g.mag[0]==3,"two-round headshot refund")
	ready_for("A124")
	g.bags[0]=g.skills.MOON.duplicate()
	g.equip(0)
	g.full_ammo()
	check(g.skills.pieces(g)==4 and g.reserve[0]==Kit.reserve_limit("A124")+(4+g.Gold.magazines(g.bags))*g.stock[0],"full set adds one magazine to mutation reserves")
	g.shoot_time=0.
	tap(L)
	check(9000.-primary.hp>Kit.GUNS.A124.damage*1.6,"four piece multiplier")
	g.strike(g.player,primary,9100.,false,"A124")
	check(g.skills.ash==4.,"set kill grants ashes")
	advance(242)
	check(g.skills.ash==0.,"ashes expire")
	reset(primary,2.,80.)
	reset(rear,15.)
	var blast=primary.position+Vector3.UP*.98
	g.ordnance.detonate(g,blast,"D018")
	check(primary.respawn>0. and g.skills.ash==4. and g.feed[0].id=="D018","moon grenade earns the set bonus after switching to a gun")
	reset(primary,2.,9000.)
	g.ordnance.detonate(g,blast,"D018")
	check(is_equal_approx(9000.-primary.hp,Kit.UTILITY.D018.damage*g.attack_multiplier()*1.12),"moon grenade gains the same ash damage boost")
	g.skills.ash=0.
	reset(primary,2.,80.)
	g.ordnance.detonate(g,blast,"D001")
	check(primary.respawn>0. and g.skills.ash==0. and g.feed[0].id=="D001","ordinary grenade never borrows the currently held set")

func blades():
	ready_for("C035")
	g.reload_gun()
	check(g.skills.joined and g.arms.forms["C035"]=="H001","combine scythes")
	advance(14)
	g.reload_gun()
	check(not g.skills.joined and g.arms.forms["C035"]=="C035","split scythes")
	g.skills.whirlwind=1.
	reset(primary,1.79)
	advance(16)
	tap(R)
	advance(22)
	check(g.skills.whirlwind<.1 and primary.velocity.is_zero_approx() and rear.hp<9000. and rear.push.is_zero_approx() and rear.mobility()<1.,"charged heavy launches cyclone")
	for id in g.skills.DEFLECT:
		ready_for(id)
		reset(primary,1.78)
		tap(R)
		g.strike(primary,g.player,149.,false,"claws")
		check(not g.player.infected and g.skills.riposte and primary.stunned>.4,"counter window "+id)
		advance(22)
		check(not g.skills.riposte and primary.hp==9000.-2.5*Kit.ENTRIES[id].impact.heavy[0],"counter damage "+id)
	ready_for("C038")
	reset(primary,1.73)
	reset(rear,-1.68)
	tap(R)
	advance(26)
	check(primary.hp<9000. and rear.hp<9000.,"whirlwind hits both sides")
	ready_for("C032")
	reset(primary,1.64)
	tap(R)
	advance(26)
	check(primary.hp<9000. and primary.velocity.is_zero_approx() and primary.mobility()<1.,"powered saw slows without lifting")
	for id in g.skills.FORMS:
		ready_for(id)
		for rank in 3:
			reset(primary,2.)
			g.strike(g.player,primary,9700.,false,id)
			g._camera(DT)
			var shape="H%03d"%(g.skills.FORMS[id]+rank)
			check(g.arms.forms[id]==shape and g.arms._current==id,"visual upgrade "+shape)
			if id=="C035" or id=="A117":
				g.skills.joined=id=="C035"
				g.skills.focus=1. if id=="A117" else 0.
				g.skills.shape(g,id)
				g._camera(DT)
				check(g.arms.forms[id]=="H%03d"%(g.skills.FORMS[id]+rank+3),"secondary upgrade "+shape)
				g.skills.joined=false
				g.skills.focus=0.

func flash_and_shock():
	ready_for("D002")
	reset(primary,4.)
	var burst=home+Vector3.UP*1.31
	g.ordnance.detonate(g,burst,"D002")
	check(primary.stunned==2.4 and primary.hp==9000.,"flash in front at eye level")
	primary.rotation.y=0.
	primary.stunned=0.
	g.ordnance.detonate(g,burst,"D002")
	check(primary.stunned==0.,"turn away from flash")
	primary.rotation.y=PI*.62
	g.ordnance.detonate(g,burst,"D002")
	check(primary.stunned<2.4 and primary.stunned>.36,"edge of flash has shorter effect")
	reset(primary,4.)
	g.ordnance.clouds.append({"kind":"smoke","pos":home+Vector3.FORWARD*1.6,"r":2.})
	g.ordnance.detonate(g,burst,"D002")
	check(primary.stunned==0.,"smoke blocks the flash")
	g.ordnance.clouds.clear()
	reset(primary,3.)
	primary.change(true,true)
	reset(primary,3.)
	primary.shield=700.
	g.ordnance.detonate(g,burst,"D017")
	check(primary.stunned==0. and primary.hp==9000. and primary.shield<700.,"armor absorbs glory blast")
	primary.shield=0.
	g.ordnance.detonate(g,burst,"D017")
	check(primary.stunned>.82 and primary.hp<9000.,"glory stuns after inflicting a wound")
	primary.change(true)
	ready_for("B019")
	tap(L)
	check(g.ballistics.rack_delay>.38 and g.mag[1]==4 and g.shoot_time>1.94,"flintlock needs time to reset")
	g.select_weapon(2)
	check(g.ballistics.rack_delay==0.,"switch cancels cocking sound")
	g.select_weapon(1)
	check(g.shoot_time>1.92,"switch cannot bypass flintlock reset")

func under_pressure():
	for id in ["A035","A033"]:
		ready_for(id)
		var reserve=g.reserve[0]
		reset(primary,1.76)
		g.mag[0]=4
		g.reload_gun()
		advance(35)
		var before=g.reload_time
		tap(R)
		advance(contact_ticks(id))
		check(primary.hp==9000.-Kit.ENTRIES[id].impact.heavy[0],"bayonet contact during reload "+id)
		check(g.aux.stab>0. and g.reload_time==before,"bayonet pauses the magazine change "+id)
		check(g.mag[0]==4 and g.reserve[0]==reserve,"no phantom rounds "+id)
		advance(31+ceili(before/DT))
		check(g.mag[0]==g.stock[0] and g.reserve[0]==reserve-(g.stock[0]-4),"resume and move ammo only once "+id)
	ready_for("B032")
	for burst in [false,true,false]:
		if burst!=g.aux.selected.get("B032",false): tap(R)
		g.mag[1]-=2
		g.reload_gun()
		check(is_equal_approx(g.reload_max,2. if burst else 2.2),"93R reload time matches selector")
		tap(R)
		check(g.aux.selected.get("B032",false)==burst,"selector locked while loading")
		advance(140)
		check(g.mag[1]==g.stock[1],"93R reload complete")
	ready_for("A053")
	var view=g.sight_pose()
	var range_m=g.hud.Optics.sample(g,view)
	check(range_m>2.4 and range_m<3.4,"range to nearest visible capsule %s"%range_m)
	g.ordnance.clouds.append({"kind":"smoke","pos":home+Vector3.FORWARD*1.4,"r":2.})
	check(g.hud.Optics.sample(g,view)<0.,"no reading through dense smoke")
	g.ordnance.clouds.clear()
	var downward=Transform3D(Basis(Vector3.RIGHT,-PI*.5),view.origin)
	var floor_m=g.hud.Optics.sample(g,downward)
	check(floor_m>1.2 and floor_m<1.95,"measures the first solid surface")
	var buried=primary.position
	primary.position=view.origin-Vector3.UP*5.
	check(is_equal_approx(floor_m,g.hud.Optics.sample(g,downward)),"cannot see a target below the floor")
	primary.position=buried

func recoil():
	ready_for("A033")
	var rest=g.sight_pose().basis
	mouse(L,true)
	advance(1)
	var opening=g.kickback.offset
	advance(37)
	var peak=g.kickback.offset
	var final=g.sight_pose().basis
	check(opening.x>0. and peak.x>opening.x and absf(peak.y)>.0001,"two-axis recoil builds")
	check(-final.z.y>-rest.z.y+.01,"recoil changes subsequent shot vector")
	mouse(L,false)
	advance(69)
	check(g.kickback.offset==Vector2.ZERO and g.sight_pose().basis.is_equal_approx(rest),"return to original point of aim")
	ready_for("A033")
	tap(L)
	check(primary.stagger>.23 and primary.mobility()<.8,"bullet reliably slows")
	var slowed=primary.mobility()
	for i in 18: primary.tagged(114.,false)
	check(primary.mobility()>=.19999 and primary.mobility()<=slowed+.01,"cannot stack to immobilize")
	for i in 40: primary.tick(DT)
	check(primary.mobility()==1.,"recovers without hits")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	seed(5129)
	g.ballistics.rng.seed=63
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	gun_melee()
	await process_frame
	twins()
	alternates()
	await process_frame
	abilities()
	blades()
	under_pressure()
	flash_and_shock()
	recoil()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
