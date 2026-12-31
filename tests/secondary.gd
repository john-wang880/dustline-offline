extends "res://tests/weapons.gd"

func right_down():
	mouse(MOUSE_BUTTON_RIGHT,true)
	advance(1)

func tap_alt():
	right_down()
	mouse(MOUSE_BUTTON_RIGHT,false)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.start()
	await physics_frame
	seed(1820)
	g.ballistics.rng.seed=31
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	for id in ["aug_a3","saw_field","f2k_breach"]:
		setup(0,id)
		var count=g.aux.amount(id)
		var before=g.mag[0]
		tap_alt()
		check(not g.zoom and g.aux.report>0.,"right click bypasses ADS "+id)
		check(g.aux.amount(id)==count-1 and g.mag[0]==before and g.grenades==1,"independent ammo "+id)
		g._camera(.028)
		check(g.arms.attachment and g.arms.families[id].has("secondary_tip"),"separate muzzle "+id)
		if id=="f2k_breach":
			check(primary.hp<8400. and g.missiles.active.is_empty(),"grouped short-range scatter")
		else:
			check(is_equal_approx(primary.hp,9000.) and g.missiles.active.size()==1,"detonation waits for travel "+id)
			advance(13)
			check(primary.hp<8500. and rear.hp<9000. and g.missiles.active.is_empty(),"explosive splash "+id)
		g.select_weapon(2)
		g.select_weapon(0)
		check(g.shoot_time>.24 and g.aux.amount(id)==count-1,"switch preserves recovery and ammo "+id)
		g.equip(1)
		g.equip(0)
		check(g.aux.amount(id)==count-1,"bag cannot reload attachment "+id)
		g.aux.counts[id]=0
		advance(66)
		g.mag[0]=0
		tap_alt()
		check(g.missiles.active.is_empty() and g.reload_time==0. and g.aux.amount(id)==0,"dry auxiliary "+id)
		g.supply[0].delay=0.
		g.player.position=g.supply[0].pos
		g._update_items(DT)
		check(g.aux.amount(id)==count and g.supply[0].delay>0.,"pickup restocks attachment "+id)
		check(g.mag[0]==g.stock[0],"pickup fills the rifle as well "+id)
		g.player.position=home
		g.mag[0]=0
		tap_alt()
		check(g.mag[0]==0 and g.aux.amount(id)==count-1,"empty rifle still uses attachment "+id)
	for id in ["ak_field","ak_gilt","type56","ak_battle"]:
		primary.change(true)
		setup(0,id)
		reset(primary,1.92)
		reset(rear,2.33)
		var before=g.knife_kills
		tap_alt()
		advance(8)
		g._camera(.028)
		check(primary.hp==9000. and g.arms.stab>0. and g.aux.stab>0.,"mounted attack has wind-up "+id)
		advance(3)
		check(primary.hp==8409. and rear.hp==9000. and primary.push.is_zero_approx() and primary.mobility()<1.,"one thrust contacts one body "+id)
		advance(25)
		check(primary.hp==8409. and g.mag[0]==g.stock[0],"thrust cannot double hit "+id)
		primary.hp=130.
		tap_alt()
		g.select_weapon(2)
		advance(20)
		check(primary.hp==130.,"draw knife cancels bayonet "+id)
		g.select_weapon(0)
		advance(24)
		tap_alt()
		advance(14)
		check(primary.eliminated and g.knife_kills==before+1 and g.feed[0].action=="斩杀","legacy bayonet grants one knife stamp "+id)
	primary.change(true)
	for id in ["fal","g18"]:
		var slot=0 if id=="fal" else 1
		setup(slot,id)
		tap_alt()
		check(g.aux.selected[id] and not g.zoom,"fire selector "+id)
		mouse(MOUSE_BUTTON_LEFT,true)
		advance(1)
		mouse(MOUSE_BUTTON_LEFT,false)
		advance(31)
		check(g.mag[slot]==g.stock[slot]-3 and g.ballistics.burst==0,"three shots per tap "+id)
		tap_alt()
		mouse(MOUSE_BUTTON_LEFT,true)
		advance(1)
		mouse(MOUSE_BUTTON_LEFT,false)
		advance(22)
		check(g.mag[slot]==g.stock[slot]-4,"single trigger after toggle "+id)
	for id in ["sling","sling_gilt","snow"]:
		setup(1,id)
		right_down()
		advance(50)
		check(g.mag[1]==g.stock[1] and g.aux.tension==1. and g.missiles.active.is_empty(),"charged but not launched "+id)
		mouse(MOUSE_BUTTON_RIGHT,false)
		advance(1)
		var shot=g.missiles.active.front()
		check(shot.damage>Kit.GUNS[id].damage*1.7 and shot.velocity.length()>51. and shot.gravity<5.,"higher speed flatter shot "+id)
		advance(52)
		check(g.mag[1]==g.stock[1]-1 and primary.hp<9000.,"one charged impact "+id)
		right_down()
		g.select_weapon(2)
		mouse(MOUSE_BUTTON_RIGHT,false)
		advance(30)
		check(g.mag[1]==g.stock[1]-1 and not g.aux.trigger,"switch interrupts hold "+id)
	setup(0,"whirl")
	for n in 5: g.shoot()
	check(rear.hp==9000.,"five ordinary rounds")
	g.kick=0.
	g.shoot()
	check(rear.hp<9000. and primary.push.is_zero_approx() and primary.mobility()<1.,"sixth round penetrates without pushing")
	setup(0,"m4_ice")
	g.shoot()
	check(primary.chill>0.,"cold receiver")
	setup(2,"sunblade")
	reset(primary,1.71)
	reset(rear,2.24)
	g.player.hp=20.
	tap_alt()
	advance(24)
	check(g.player.hp==56.,"multi-contact blade restores health once")
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
