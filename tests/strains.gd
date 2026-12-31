extends "res://tests/resolution.gd"

const S=preload("res://strain.gd")
var kit
var p
var wall

func _turn(kind:int):
	kit.select(kind)
	p.change(true)
	p.position=home
	p.velocity=Vector3.ZERO
	p.protection=0.
	p.special=0.
	p.support=0
	g.yaw=0.
	g.pitch=-.067
	g.shoot_time=0.
	g.cure_time=0.
	g.fire=false
	g.zoom=false
	g.kick=0.
	g.announce_time=0.
	g.attack_percent=100
	g._camera(0.)
	for f in [primary,rear]:
		f.change(false)
		reset(f,4. if f==primary else 7.,100.)

func _advance(ticks):
	for frame in ticks:
		g.clock+=DT
		p.tick(DT)
		g._local(DT)
		g._update_items(DT)
		g._camera(DT)

func _wall(at):
	wall=StaticBody3D.new()
	wall.collision_layer=1
	var face=CollisionShape3D.new()
	face.shape=BoxShape3D.new()
	face.shape.size=Vector3(2.,4.,.11)
	wall.add_child(face)
	g.add_child(wall)
	wall.position=at
	await physics_frame
	await physics_frame

func _options():
	var cfg=ConfigFile.new()
	for bad in [null,99,-1,.62,"2",[]]:
		cfg.set_value("game","strain",bad)
		kit.load_choice(cfg)
		check(kit.choice==S.WIND,"bad preference resets")
	check(not kit.enhanced,"fresh wind profile starts without a health item")
	cfg.set_value("game","strain_boost",true)
	cfg.set_value("game","strain",S.LEAP)
	kit.load_choice(cfg)
	check(not kit.enhanced and S.maximum(kit.choice,kit.enhanced)==3000.,"old auto-equipped booster does not override the 3000 default")
	cfg.set_value("mutation","extra_life",true)
	kit.load_choice(cfg)
	check(kit.enhanced and S.maximum(kit.choice,kit.enhanced)==4000.,"read explicit item choice")
	kit.select(S.WIND)
	g.ultimate=false
	key(KEY_Z)
	check(g.panel=="","no specials in classic")
	g.ultimate=true
	key(KEY_Z)
	check(g.panel=="strain","skill page")
	key(KEY_V)
	check(not g.hud.strains.bonus and kit.enhanced,"booster pending until confirmation")
	key(KEY_6)
	check(g.hud.strains.pending==S.GATE,"direct selection")
	key(KEY_RIGHT)
	check(g.hud.strains.pending==S.WIND,"wraps")
	key(KEY_DOWN)
	check(g.hud.strains.pending==S.FADE,"second row")
	key(KEY_ESCAPE)
	check(g.panel=="" and kit.choice==S.WIND and kit.enhanced,"cancel pending choice and booster")
	g.hud.activate("strain")
	g.hud.activate("strain_4")
	key(KEY_V)
	key(KEY_ENTER)
	check(not kit.enhanced and not g.options.get_value("mutation","extra_life"),"save booster preference")
	check(g.panel=="" and kit.choice==S.LEAP and g.options.get_value("game","strain")==S.LEAP,"save choice")
	g.initial_team=1
	g.final_start.selected=true
	key(KEY_Z)
	key(KEY_T)
	check(kit.trial and g.series.limit==1 and g.state=="active" and g.phased,"isolated trial")
	check(g.countdown==0. and g.remain==165. and g.mutants==2 and g.humans==g.series.size-2,"standalone post-countdown clock")
	check(g.player.max_hp==3000. and kit.active==S.LEAP and g.player.infected and not g.player.alpha,"start as ordinary mutant")
	check(g.final_start.selected and g.initial_team==1 and not g.final_start.active,"trial preserves prior settings")
	key(KEY_ESCAPE)
	check(g.state=="paused","trial pause")
	g.hud.activate("again")
	check(g.state=="active" and kit.trial and kit.active==S.LEAP and g.series.limit==1,"trial retry")
	g.go_menu()
	check(not kit.trial and kit.active==-1 and kit.choice==S.LEAP,"clear trial, preserve selection")
	g.final_start.selected=false
	g.initial_team=0

func _forms():
	var base=[3000.,3000.,3000.,3000.,3000.,3000.]
	for i in 6:
		kit.enhanced=true
		_turn(i)
		check(p.hp==base[i]+1000. and p.max_hp==p.hp,"ordinary health item "+str(i))
		p.change(true,false,true)
		check(is_equal_approx(p.hp,base[i]+1000.),"no late life growth "+str(i))
		p.change(true,true)
		check(p.hp==11000.,"no mother health item "+str(i))
		p.change(true,true,true)
		check(p.hp==40000.,"no final mother health item "+str(i))
		kit.enhanced=false
	for i in 6:
		_turn(i)
		check(kit.active==i and p.max_hp==S.HP[i] and p.hp==p.max_hp,"strain hp "+str(i))
		check(S.NAMES[i] in display(),"ability label "+str(i))
		p.change(true,false,true)
		check(kit.active==i and is_equal_approx(p.hp,S.HP[i]),"late role preserves health cap "+str(i))
		p.change(true,true)
		check(kit.active==-1 and p.max_hp==11000. and "母体护盾" in display(),"mother has precedence")
		p.change(false)
		check(kit.active==-1 and not p.infected,"kit inactive on human")
	g.ultimate=false
	p.change(true)
	check(kit.active==-1 and p.max_hp==g.Fighter.RUNNER,"classic ordinary loadout")
	g.ultimate=true
	_turn(S.WIND)
	var pace=kit.pace(p)
	p.hp=p.max_hp*.05
	check(pace==1. and is_equal_approx(kit.pace(p),1.2079),"low health movement")
	key(KEY_F)
	check(p.run_time==6. and p.special==12.,"wind sprint unchanged")

func _howl():
	_turn(S.HOWL)
	key(KEY_F)
	check(primary.howled==6. and rear.howled==6. and p.support==4,"howl radius and award")
	check(p.merit()>=4 and p.special==12.,"merit and cooldown")
	key(KEY_F)
	check(p.support==4,"no repeat while cooling")
	for step in 360:
		primary.stunned=.07
		primary.tick(DT)
	check(primary.howled==0.,"daze ends on tick 360")
	rear.change(true)
	check(rear.howled==0.,"infection clears slow")
	_turn(S.HOWL)
	primary.protection=1.
	reset(rear,8.01)
	key(KEY_F)
	check(p.support==0 and rear.howled==0. and primary.howled==0.,"range and protection")
	_turn(S.HOWL)
	await _wall(home+Vector3(0.,1.,-5.))
	key(KEY_F)
	check(primary.howled==6. and rear.howled==0. and p.support==2,"howl cannot pass through concrete")
	_turn(S.SNARE)
	primary.position+=Vector3.RIGHT*3.
	key(KEY_F)
	_advance(17)
	check(not kit.bolt and rear.snared==0. and p.support==0,"wire blocked by wall")
	wall.queue_free()
	await physics_frame

func _snare():
	_turn(S.SNARE)
	g.fighters=[p,rear,primary]
	key(KEY_F)
	check(kit.bolt!=null and p.special==12.,"bolt launched")
	_advance(3)
	check(primary.snared==0.,"travel time")
	_advance(10)
	check(primary.snared==6. and rear.snared==0. and p.support==3,"first body regardless of iteration order")
	g.fighters=[p,primary,rear]
	var count=primary.ammo
	g.bot_shot(primary,p,4.)
	check(primary.ammo==count and primary.attack==0.,"sealed rifle")
	primary.change(true)
	check(primary.snared==0.,"infection clears snare")
	_turn(S.SNARE)
	primary.change(false,true,true)
	reset(primary,4.,3000.)
	key(KEY_F)
	_advance(15)
	check(primary.hp==2000. and primary.snared==0. and p.support==0,"hero loses HP, no gun seal")
	_turn(S.SNARE)
	key(KEY_F)
	p.change(false)
	check(kit.bolt==null and kit.active==-1,"changing sides cancels projectile")

func _stealth():
	_turn(S.FADE)
	primary.foe=p
	primary.aim=true
	primary.think=8.
	key(KEY_F)
	check(p.veiled==6. and p.special==16. and p.hidden_from(primary),"veil masks at range")
	for arm in g.arms._mutant_arms+g.arms._talons:
		check(arm.material_override==g.arms._ghost,"veil covers arm and hand")
	primary._bot(DT)
	check(primary.foe!=p and not primary.aim,"veil invalidates cached aim")
	var ammo=primary.ammo
	g.bot_shot(primary,p,4.)
	check(primary.ammo==ammo,"cached shot blocked")
	primary.position=p.position+Vector3.FORWARD*2.6
	check(not p.hidden_from(primary),"nearby enemies reveal")
	g.strike(primary,p,32.,false,primary.gun)
	check(p.veiled==0. and p.hp==2968.,"damage breaks concealment")
	for arm in g.arms._mutant_arms+g.arms._talons:
		check(arm.material_override==g.arms._opaque,"opaque restored")
	_turn(S.FADE)
	key(KEY_F)
	tap(R)
	check(p.veiled==0. and g.windup>0.,"claw attack reveals on wind-up")
	_turn(S.FADE)
	key(KEY_F)
	_advance(359)
	check(p.veiled>0.,"last concealed tick")
	_advance(1)
	check(p.veiled==0. and p.special==10.,"six second expiration")

func _leap():
	_turn(S.LEAP)
	_advance(5)
	var floor_y=p.position.y
	var peak=floor_y
	key(KEY_F)
	check(kit.leap>0. and p.special>0. and p.shield==0.,"fifth strain queues one jump, no shield")
	for i in 81:
		_advance(1)
		peak=maxf(p.position.y,peak)
		if i==11:
			check(kit.leap==0. and p.velocity.y>8.,"one strong takeoff")
			var hp=p.hp
			g.strike(primary,p,100.,false,"A001")
			check(p.hp==hp-100. and p.shield==0.,"airborne ordinary mutant takes full damage")
	check(peak-floor_y>3.75 and peak-floor_y<3.95 and p.has_footing(),"returns to the ground after a single boosted jump")
	p._recover(18.)
	check(p.shield==0. and not p.anchored,"does not recharge a hidden shield")

func _gate():
	_turn(S.GATE)
	key(KEY_F)
	check(kit.cast==0. and p.special==0.,"no target no cooldown")
	primary.change(true)
	rear.change(true)
	primary.position=home+Vector3(-3.,0.,-4.)
	rear.position=home+Vector3(0.,0.,-6.)
	check(kit.acquire(g)==rear,"lock by aim")
	key(KEY_F)
	check(kit.partner==rear and kit.cast>0.,"partner locked")
	_advance(10)
	rear.change(true)
	_advance(1)
	check(p.special==0. and kit.cast==0. and kit.partner==null,"changed form cancels cast")
	p.hp-=800.
	rear.hp-=180.
	key(KEY_F)
	tap(R)
	check(g.melee==0.,"wind-up blocks claws")
	_advance(23)
	check(p.position.distance_to(home)<.3 and kit.cast>0.,"no early arrival")
	_advance(1)
	check(p.position.distance_to(rear.position)<1.25 and p.phase==3. and kit.cast==0.,"safe landing")
	check(is_equal_approx(p.hp,p.max_hp-500.) and rear.hp==rear.max_hp and kit.pace(p)==1.35,"healing caps and phase speed")
	check(p.special==12. and not kit.partner,"cooldown starts on arrival")
	_advance(180)
	check(p.phase==0. and p.special==9.,"phase expires")
	_turn(S.GATE)
	rear.change(true)
	rear.position=home+Vector3.FORWARD*6.
	key(KEY_F)
	rear.position+=Vector3.UP*25.
	_advance(27)
	check(kit.cast==0. and p.special==0. and p.position.distance_to(home)<.3,"no floor no teleport")

func _transitions():
	for i in range(1,6):
		_turn(i)
		rear.change(true)
		key(KEY_F)
		g.serum=15.
		key(KEY_E)
		check(g.cure_time==2. and not is_instance_valid(kit.bolt) and kit.leap==0. and p.veiled==0. and kit.cast==0.,"serum interrupts "+S.NAMES[i])
		_advance(120)
		check(not p.infected and kit.active==-1 and g.weapon==0,"return to human")
		_turn(i)
		key(KEY_F)
		g.strike(primary,p,999999.,false,primary.gun)
		check(p.respawn>0. and kit.leap==0. and not is_instance_valid(kit.bolt) and p.veiled==0.,"KO clears effects")
		p.respawn=DT
		p.tick(DT)
		check(kit.active==i and p.hp==S.HP[i] and kit.leap==0.,"respawn restores chosen loadout")
		p.stats[1]=8
		key(KEY_X)
		check(not p.alpha and kit.active==i and p.max_hp==3000.,"no promotion or growth from infection count")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	kit=g.strain
	_options()
	g.start()
	await physics_frame
	g.phased=true
	g.clock=15.
	seed(5129)
	all=g.fighters.duplicate()
	p=g.player
	primary=all[1]
	rear=all[2]
	g.fighters=[p,primary,rear]
	_forms()
	await _howl()
	_snare()
	_stealth()
	_leap()
	_gate()
	await process_frame
	_transitions()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
