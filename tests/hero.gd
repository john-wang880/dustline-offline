extends "res://tests/inventory.gd"

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.equip(0)
	for ultimate in [true,false]:
		g.ultimate=ultimate
		g.start()
		await physics_frame
		g.clock=15.
		g.phased=true
		g.mag=[4,3]
		g.reserve=[18,8]
		var bags=g.bags.duplicate(true)
		for letter in [KEY_V,KEY_E]: key(letter)
		expect(not g.hero_kit and g.weapon==0 and not g.player.hero,"no early awakening")
		g.attack_percent=240
		key(KEY_E)
		expect(not g.player.hero,"partial bar cannot awaken a hero")
		var target=g.fighters[1]
		target.change(true)
		target.protection=0.
		g.strike(g.player,target,5000.,false,g.primary)
		key(KEY_E)
		expect(g.attack_percent==240 and not g.player.hero,"kill cannot unlock a hero")
		target.change(true,true)
		var victim=g.fighters[2]
		victim.change(false)
		victim.protection=0.
		g.strike(target,victim,200.,false,"claws")
		key(KEY_E)
		expect(g.attack_percent==250 and g.player.hero!=ultimate,"full bar only works before finale in classic")
		if ultimate:
			g.finale=true
			key(KEY_E)
		expect(g.player.hero and g.weapon==2 and g.blade=="hero_knife" and g.hero_kit and g.player.max_hp==7000.,"awake with hero blades")
		for code in [KEY_V,KEY_V,KEY_Q,KEY_1,KEY_2,KEY_3,KEY_4,KEY_G,KEY_5,KEY_R,KEY_B,KEY_H,KEY_X]:
			key(code)
			expect(g.weapon==2 and g.weapon_id() in ["claymore","hero_knife"] and g.panel=="" and g.reload_time==0. and g.state=="active","hero control "+str(code))
		key(KEY_1)
		expect(g.weapon_id()=="hero_knife","1 draws vampire knives")
		var wheel=InputEventMouseButton.new()
		wheel.button_index=MOUSE_BUTTON_WHEEL_UP
		wheel.pressed=true
		g._input(wheel)
		expect(g.weapon_id()=="claymore","wheel switches blade")
		g.swipe(true)
		key(KEY_V)
		expect(g.windup>0. and g.blade=="claymore","cannot cancel the windup")
		g._local(1.4)
		key(KEY_Q)
		expect(g.blade=="hero_knife","Q swaps after recovery")
		g.equip(1)
		g.shoot()
		expect(g.bags==bags and g.bag==0 and g.weapon==2 and g.mag==[4,3],"all gun and loadout paths blocked")
		g.player.change(true)
		expect(g.weapon==3 and not g.hero_kit and g.blade==bags[0][2],"infection clears hero blades")
		g.player.change(false)
		expect(g.mag==[4,3] and g.reserve==[18,8],"human ammunition retained")
		g.go_menu()
		expect(g.bags==bags and g.blade==bags[0][2],"no hero gear leaks to locker")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
