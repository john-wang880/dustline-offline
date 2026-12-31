extends "res://tests/arsenal16.gd"

class Overlay:
	var text=[]
	var width=1280.
	var center=Vector2(640,360)
	var FONT=ThemeDB.fallback_font
	func txt(word,_x,_y,_sz,_c,_k=1.,_g=0): text.append(str(word))
	func rect(_x,_y,_w,_h,_c): pass
	func draw_polygon(_t,_c): pass
	func cut(_x,_y,_w,_h,_c,_r): pass

func key(button):
	var event=InputEventKey.new()
	event.physical_keycode=button
	event.keycode=button
	event.pressed=true
	g._input(event)

func prepare_item(id):
	ready_for(id)
	g.previous=0 if g.weapon==2 else 2
	g.weapon=[0,1,2,4]["ABCD".find(id.left(1))]
	g.reload_time=0.
	g.announcement=""
	g.feed.clear()
	g.combo=0
	g.last_kill=-10.
	g.slash_time=-10.
	g.knife_kills=0
	g.heavy=false
	g.cache.due=1000.
	primary.guard_time=0.
	rear.guard_time=0.
	reset(primary,1.76)
	reset(rear,10.)

func display():
	var h=Overlay.new()
	g.hud.Combat.ability(h,g,680)
	return h.text

# Run with real inputs, regular match rules, no bot movement. This prevents
# the knife drill's guaranteed finishing blow from hiding rounding errors.
func precise_hits():
	for id in Kit.GUNS:
		if id not in Kit.ENTRIES: continue
		var spec=Kit.GUNS[id]
		for zone in 4:
			var total=0.
			for pellet in spec.pellets: total+=spec.damage*g.Impact.multiplier(id,zone)
			check(g.Impact.snapped_damage(total)==Kit.ENTRIES[id].impact.base[zone],id+" zone "+str(zone))
		if spec.pellets<2: continue
		prepare_item(id)
		var expect=Kit.ENTRIES[id].impact.base[1]
		reset(primary,.93,expect)
		g.pitch=0.
		tap(L)
		check(primary.hp==0. and primary.respawn>0. and g.last_damage==expect,id+" exact lethal group")
		if id.begins_with("A"):
			prepare_item(id)
			reset(primary,.93,8000.)
			g.pitch=-.55
			tap(L)
			check(g.last_damage==Kit.ENTRIES[id].impact.base[0],id+" chest display")
	check(g.Impact.snapped_damage(39999.997)==39999.997,"large amounts retain fractional damage")
	prepare_item("C002")
	primary.change(true,true)
	primary.hp=100.
	primary.shield=120.
	g.strike(g.player,primary,119.999999,false,"A001")
	check(primary.shield==0. and primary.hp==100. and g.last_damage==120,"shield break without spill")
	g.strike(g.player,primary,99.999,false,"A001")
	check(primary.hp>0. and primary.respawn==0.,"nonlethal fractional damage survives")
	primary.change(true)

func recovery():
	for id in ["C002","C025","C035","C032"]:
		var delays=[]
		for redraw in [false,true]:
			prepare_item(id)
			tap(R)
			advance(ceili(g.windup/DT))
			var before=primary.hp
			check(before<primary.max_hp,id+" first heavy hit")
			var at=g.clock
			if redraw:
				key(KEY_Q)
				check(g.weapon==0,id+" can still switch to primary")
				key(KEY_Q)
			mouse(R,true)
			for step in 120:
				advance(1)
				if primary.hp<before: break
			mouse(R,false)
			check(primary.hp<before,id+" second heavy hit")
			delays.append(roundi((g.clock-at)/DT))
		check(delays[0]==delays[1],id+" recovery survives quick switch")
	prepare_item("C025")
	tap(R)
	g.strike(primary,g.player,101.,false,"claws")
	check(g.skills.riposte and g.player.hp==100.,"successful defense")
	key(KEY_Q)
	key(KEY_Q)
	tap(R)
	advance(10)
	check(g.skills.ward==0. and g.shoot_time>.54,"no second parry on redraw")

func burn_credit():
	for switched in [false,true]:
		prepare_item("A121")
		g.skills.energy.A121=2.
		reset(primary,1.76,1090.)
		g.pitch=0.
		tap(R)
		tap(L)
		check(primary.hp>0. and primary.hp<=100.,"rage impact leaves one burn pulse")
		if switched: key(KEY_2)
		advance(66)
		check(primary.hp==0. and g.skills.level("A121")==1 and g.arms.forms.get("A121")=="H022","burn unlocks original model")
		check(g.feed.size()==1 and g.feed[0].id=="A121" and g.skills.energy.A121==1.,"burn counts once without recharging")

func simultaneous_hits():
	for guard in [true,false]:
		for reverse in [true,false]:
			prepare_item("C035")
			primary.change(true,guard)
			rear.change(true,guard)
			reset(primary,11.,1000.)
			reset(rear,12.,2000.)
			if guard:
				primary.guard_time=3.
				rear.guard_time=3.
			g.fighters=[g.player,rear,primary] if reverse else [g.player,primary,rear]
			g.skills.whirlwind=1.
			g.pitch=-.021
			tap(R)
			advance(21)
			check(g.knife_kills==0,"cyclone is not a drawn blade contact")
			if guard:
				check(primary.hp==868. and rear.hp==1868. and primary.guard_time>0. and rear.guard_time>0.,"cyclone obeys mother guard")
			else:
				check(primary.hp==0. and rear.hp==680. and g.attack_percent==110,"cyclone starts at one power level")
				check(g.skills.level("C035")==1 and g.feed[0].action=="烈风","cyclone retains scythe credit")
				check(g.hit_fatal and g.last_damage==1000,"fatal marker takes priority")
	g.fighters=[g.player,primary,rear]
	prepare_item("D018")
	g.primary="A124"
	g.sidearm="B037"
	reset(primary,2.,40.)
	reset(rear,4.,9000.)
	var center=home+Vector3.UP*.98+Vector3.FORWARD*3.
	g.ordnance.detonate(g,center,"D018")
	check(primary.hp==0. and g.skills.ash>0. and g.hit_fatal,"moon blast activates set and shows fatal hit")
	var damage=9000.-rear.hp
	prepare_item("D018")
	reset(primary,2.,9000.)
	reset(rear,4.,9000.)
	g.ordnance.detonate(g,center,"D018")
	check(damage>0. and is_equal_approx(9000.-rear.hp,damage),"same blast ignores newly earned set and attack bonuses")

func states():
	for id in ["A097","A113","A120"]:
		prepare_item(id)
		g.skills.energy[id]=1.
		g.reload_time=1.
		key(KEY_F)
		check("换弹中" in display() and g.skills.ready(id),id+" blocked reload")
		g.reload_time=0.
		g.aux.stab=.45
		key(KEY_F)
		check("收招中" in display() and g.skills.ready(id),id+" blocked thrust")
		g.aux.stab=0.
		if id=="A120":
			g.shoot_time=.1
			key(KEY_F)
			check("收招中" in display() and g.skills.ready(id),id+" blocked recovery")
			g.shoot_time=0.
		check("就绪" in display(),id+" release ready")
	prepare_item("C035")
	for frame in 1439: g.skills.tick(g,DT)
	check(g.skills.whirlwind<1.,"unready at 1439")
	g.skills.tick(g,DT)
	check(g.skills.whirlwind==1.,"ready at 24 seconds")
	prepare_item("A113")
	g.skills.energy.A113=1.
	key(KEY_F)
	for frame in 479: g.skills.tick(g,DT)
	check("0.1 秒" in display() and g.skills.dragon>0.,"active until last tick")
	g.skills.tick(g,DT)
	check(not g.skills.magazine_free("A113"),"free ammo ends on 8-second boundary")

func mother():
	var p=g.player
	p.change(true,true)
	p.protection=0.
	p.interrupt(.275)
	key(KEY_F)
	check("眩晕中" in display() and p.guard_time==0.,"stun blocks activation and HUD")
	for step in 17: p.tick(DT)
	key(KEY_F)
	check(p.guard_time==3. and p.stunned==0.,"mother recovers input")
	for step in 179: p.tick(DT)
	check(p.guard_time>0. and p.run_time>0.,"ward penultimate tick")
	p.tick(DT)
	check(p.guard_time==0. and p.run_time==0. and p.special==27.,"ward and sprint expire on the same frame")
	g.cure_time=.5
	check("注射中" in display(),"disabled while injecting")
	g.cure_time=0.
	p.respawn=1.
	check("复活中" in display(),"disabled on respawn")
	p.change(true,true,true)
	g.shoot_time=0.
	tap(R)
	var recovery_left=g.shoot_time
	key(KEY_2)
	key(KEY_3)
	check(g.weapon==3 and recovery_left>.4 and g.shoot_time==recovery_left,"beam swap preserves claw cooldown")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.ultimate=true
	g.start()
	await physics_frame
	g.phased=true
	g.clock=15.
	seed(5129)
	g.ballistics.rng.seed=63
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	precise_hits()
	recovery()
	burn_credit()
	await process_frame
	simultaneous_hits()
	states()
	mother()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
