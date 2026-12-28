extends "res://tests/inventory.gd"

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	var box=g.cache
	var up=Vector3.UP
	for i in 3:
		g.change_map(i==1,i==0)
		for j in 4: await physics_frame
		for pos in box.points(g):
			var check=PhysicsShapeQueryParameters3D.new()
			check.shape=BoxShape3D.new()
			check.shape.size=Vector3(1.42,1.44,1.42)
			check.collision_mask=1
			check.transform=Transform3D(Basis.IDENTITY,pos+up*.74)
			var users=g.get_world_3d().direct_space_state.intersect_shape(check,1)
			expect(users.is_empty() and not g.clear(pos+up*.19,pos-up*.18),"clear cache on floor %d %s"%[i,pos])
	g.change_map(false,true)
	g.equip(0)
	g.start()
	for i in 4: await physics_frame
	g.clock=1.
	var saved=g.bags.duplicate(true)
	var p=g.player
	box.tick(g,17.)
	expect(box.available==0.,"none before outbreak")
	g.phased=true
	box.tick(g,11.1)
	expect(box.gear in box.WEAPONS and box.crate and box.available>18.,"random weapon issue")
	box.tick(g,19.1)
	expect(box.available==0. and box.crate==null,"unclaimed case expires")
	var old=box.pos
	var gun=box.gear
	box.tick(g,9.01)
	expect(box.pos!=old and box.gear!=gun,"rotate supply point and gun")
	box.create(g,Vector3(1.,0,0),"mg3")
	g.mag=[2,3]
	g.reserve=[21,32]
	key(KEY_H)
	expect(g.primary=="A033" and box.available>0.,"remote cannot take")
	p.position=Vector3(1.,0,1.42)
	key(KEY_H)
	expect(box.equipped and box.issued=="mg3" and g.primary=="mg3" and g.mag==[100,3] and g.reserve==[300,32] and box.available==0.,"issued fresh gun")
	g.shoot()
	key(KEY_H)
	expect(g.primary=="A033" and g.mag==[2,3] and g.reserve[0]==21,"restore previous ammo")
	key(KEY_H)
	expect(g.primary=="mg3" and g.mag[0]==99 and g.shoot_time>0.,"reuse cannot duplicate ammo")
	g.equip(1)
	expect(g.primary=="A069" and not box.equipped and box.issued=="mg3","normal bag intact")
	key(KEY_H)
	expect(g.mag[0]==99 and box.equipped,"spare survives B until infection")
	g.finale=true
	p.evolve()
	key(KEY_V)
	expect(g.weapon==2 and g.blade=="claymore" and g.hero_kit and not box.equipped,"hero takes priority")
	key(KEY_H)
	expect(g.weapon==2 and g.blade=="claymore" and g.hero_kit,"cannot overwrite active hero kit")
	key(KEY_V)
	key(KEY_H)
	expect(g.weapon==2 and g.blade=="hero_knife" and box.issued=="" and not box.equipped,"heroes cannot reclaim a gun via H or V")
	p.change(true)
	expect(not box.equipped and box.issued=="" and g.primary=="A069" and g.weapon==3,"infection forfeits claim")
	box.create(g,p.position,"barrett")
	key(KEY_H)
	expect(box.available>0. and g.weapon==3,"mutants cannot claim")
	g.go_menu()
	expect(not box.crate and box.issued=="" and g.bags==saved,"cleanup and permanent loadout")
	g.start(false,0,true)
	box.tick(g,30.)
	expect(not box.crate,"no special drops in training")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
