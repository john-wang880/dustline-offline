extends Node3D

const Astral=preload("res://astral.gd")
const Depot=preload("res://depot.gd")
const Fort=preload("res://fort.gd")
const Strongpoint=preload("res://strongpoint.gd")
const Fighter=preload("res://fighter.gd")
const Character=preload("res://characters.gd")
const Blade=preload("res://blade_feedback.gd")
const Equipment=preload("res://arsenal.gd")
const UP=Vector3.UP
const Kit=preload("res://loadouts.gd")
const Gold=preload("res://gold_set.gd")
const Blast=preload("res://blast_fx.gd")
const Ordnance=preload("res://ordnance.gd")
const DUEL_POS=[Vector3(1,.04,4.65),Vector3(1,.04,-4.7)]
const NAMES=["你","夜鹰","小北","北风","隼","铁卫","灰狼","赤狐","闪电","岩羊","飞鱼","云雀","斑鸠","流沙","哨兵","孤山"]
var series=preload("res://series.gd").new()
const POSTS=[
	Vector3(.2,0,13),Vector3(-6,0,10),Vector3(-8.35,3.25,4),Vector3(11,2.6,4),
	Vector3(1,2.35,-16),Vector3(-1,0,-20),Vector3(5.15,4.65,-2.2),Vector3(-4.6,4.65,-2.45),
	Vector3(5,0,8),Vector3(16.5,0,-12),Vector3(3,0,-2),Vector3(-12,0,-11)]
const START=[
	Vector3(.3,.04,13.8),Vector3(-5,0,12),Vector3(-9,0,14.5),Vector3(13,0,12.6),
	Vector3(9,0,-13),Vector3(-6,0,-12),Vector3(12,0,14),Vector3(-7,0,16),
	Vector3(4,0,11),Vector3(18,0,-10),Vector3(3,0,-3),Vector3(-10,0,-11)]
const RESERVES=[Vector3(-20,0,2),Vector3(19,0,17),Vector3(2,0,-21),Vector3(4,0,18),Vector3(3,0,-2),Vector3(-13,0,-18),Vector3(20,0,-10)]
var stock=[36,14]
var bags=Kit.BASES.duplicate(true)
var bag=0
var hero_kit=false
var pending_bag=0
var draft=[]
var locker_tab=0
var saved_ammo={}
var ordnance=Ordnance.new()
const Tracer=preload("res://tracer.gd")
const Gilding=preload("res://gilding.gd")
const Valor=preload("res://valor.gd")
const Impact=preload("res://impact.gd")
var skills=preload("res://weapon_skills.gd").new()
var strain=preload("res://strain.gd").new()
var skill_stage=preload("res://skill_stage.gd").new()
var kickback=preload("res://kickback.gd").new()
var aux=preload("res://secondary_action.gd").new()
var ballistics=preload("res://ballistics.gd").new()
var missiles=preload("res://projectiles.gd").new()
var pin_down=false
var toss_requested=false
var low_football=false
var classic_rotary=false
var toss_short=false
var grenades=1
var payload="grenade"
const BELT=6
var pouch=1
var belt_active=false
var grenade_back=0
var blast_kick=0.
var motion=true
var field_animation=true
var sway=Vector2.ZERO
var lean=0.
var lift=0.
var spin=0.
var ember_shots=0
var attack_flash=-10.
var attack_added=0
var attack_percent=100
var knife_kills=0
var slash_time=-10.
var blade_streak=0
var edge=Blade.new()
var duel=false
var outpost=preload("res://outpost.gd").new()
var circuit=preload("res://skyline.gd").new()
var rush_drill=false
var lethal_claws=false
# Only a new round grants the personal blocker. Neither a bag change,
# ordinary respawn nor a cured redeployment restores its charges.
const PERSONAL_CHARGES=5
var block_enabled=true
var block_left=0
var block_ready:bool:
	get: return block_left>0
var blocked_at=-20.
var cures_this_round=0
var team_cures=0
var out_count=0
var watching=-1
var end_at=-20.
var pursuit_model=preload("res://pursuit_model.gd").new()
var cuts_stopped=0
var launch_gap=-1.
var last_claw=-10.
var drill_hint=""
var drill_until=-1.
var defeats=0
var blade="thunder"
var sidearm="comet"
# Both PC mutation playlists run down from 03:00. The 15 s opening is
# part of this clock, as is the 45 s final phase in ultimate mode.
const DURATION=180.
const WARMUP=15.
const FINAL_WINDOW=45.
const SERUM_TIME=15.
const INJECTION_TIME=2.
const respawn_delay=4.
var map
# Keep one sky RID alive across transitions, including before the first frame.
var sky:=Sky.new()
var depot=false
var city=true
const PassMap=preload("res://passage.gd")
const QuarryMap=preload("res://quarry.gd")
const Frontier=preload("res://frontier.gd")
const MAPS=["pass","quarry","city","depot","fort","harbor"]
const FIELDS={"pass":PassMap,"quarry":QuarryMap,"harbor":preload("res://harbor.gd")}
var arena="city"
var frontier
var high_routes:bool:
	get: return city or frontier!=null
var has_drills:bool:
	get: return high_routes or depot
var daylight=true
var practice=false
var trial=preload("res://traversal.gd").new()
var coach=preload("res://coach.gd").new()
var drill=0
var progress=0
var landed=0.
var map_title:String:
	get: return frontier.TITLE if frontier else "星井古城" if city else ("沙港货场" if depot else "日灼要塞")
var cam=Camera3D.new()
var arms=Equipment.new()
var hands=preload("res://combat_hands.gd").new()
var sfx=preload("res://sfx.gd").new()
var hud=preload("res://hud.gd").new()
var player
var fighters=[]
var gallery=[]
var t=0.
var clock=0.
var phased=false
var countdown=WARMUP
var remain=DURATION
var finale=false
var state="menu"
var panel=""
var ultimate=true
var intercept=preload("res://intercept.gd").new()
var final_start=preload("res://final_start.gd").new()
var humans=12
var mutants=0
var mag=[36,14]
var reserve=[252,98]
var primary="carbine"
var fireteam=preload("res://human_watch.gd").new()
var outbreak=preload("res://outbreak.gd").new()
var initial_team=0  # Human, initial infected, or random.
var weapon=0
var previous=2
var heavy=false
var melee_length=.36
var windup=0.
var cure_time:float:
	get: return player.injection if player else 0.
	set(value):
		if player: player.injection=value
var combo=0
var last_kill=-10.
var warning=false
var ads=0.
var reload_time=0.
var reload_max=1.42
var shell_index=0
const Motion=preload("res://weapon_motion.gd")
var recoil=0.
var kick=0.
var shoot_time=0.
var melee=0.
var sprint=0.
var yaw=0.
var pitch=0.
var bob=0.
var mouse_capture_frame=-10
var jumping=false
var fire=false
# Sniper optics latch on click. The common reset path (bag, weapon,
# pause, form change) always clears the selected magnification too.
var scope_down:=false
var scope_level:=0
var scope_blend:=0.
var zoom:=false:
	set(value):
		zoom=value
		if not value: scope_level=0
var hit_time=0.
var hit_armor=false
var impact_pulse=0.
var impact_weight=0.
var hit_crit=false
var hit_fatal=false
var last_damage=0
var harm_angle=0.
var harm_time=0.
var announcement=""
var announce_time=0.
var feed=[]
var reports=[]
var chains={}
const REPORT_LIFETIME=4.2 # Display duration only. Round counters have no timeout.
var FX=[]
var burst_texture:GradientTexture2D
var supply=[]
var steps=preload("res://steps.gd").new()
var cache=preload("res://weapon_cache.gd").new()
var serum:float:
	get: return player.antidote if player else 0.
	set(value):
		if player: player.antidote=value
var cured=false
var win=false
var human_win=false
var survival=0.
var bot_audio=0.
var boost=0.
var console=preload("res://local_console.gd").new()
var rules=preload("res://battle_rules.gd").new()
var tuning=preload("res://battle_settings.gd").new()
var sensitivity=1.0
var scope_sensitivity=1.0
var volume=.72
var fullscreen=false
var restore_mode=DisplayServer.WINDOW_MODE_WINDOWED
var quality=true
var reticle=0
var scores=false
var map_open=false
var map_upper=false
var font=preload("res://display.ttf")
var options=ConfigFile.new()
var prefs_path="user://prefs.cfg"

func _ready():
	randomize()
	DisplayServer.window_set_min_size(Vector2i(900,540))
	add_child(cam)
	cam.near=.025
	cam.far=165.
	cam.add_child(arms)
	cam.add_child(hands)
	hands.reset()
	add_child(sfx)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.init(self)
	get_viewport().size_changed.connect(_reframe_menu)
	var loaded=options.load(prefs_path)==OK
	if loaded:
		rules.read(options)
		sensitivity=tuning.read_speed(options,"speed")
		scope_sensitivity=tuning.read_speed(options,"scope_speed")
		volume=options.get_value("audio","effects",.72)
		sfx.calls_enabled=options.get_value("audio","calls",true)==true
		quality=options.get_value("display","shadows",true)
		motion=options.get_value("display","motion",true)
		field_animation=options.get_value("display","field_animation",true)
		fullscreen=options.get_value("display","fullscreen",false)
		reticle=options.get_value("aim","color",0)
		ultimate=options.get_value("game","ultimate",true)
		lethal_claws=options.get_value("game","lethal_claws",false)
		block_enabled=options.get_value("game","personal_serum",true)==true
		pursuit_model.read(options)
		classic_rotary=options.get_value("gear","classic_rotary",false)==true
		low_football=options.get_value("gear","low_football",false)==true
		bags=Kit.read_bags(options.get_value("gear","bags",Kit.BASES))
		bag=clampi(int(options.get_value("gear","bag",0)),0,2)
		initial_team=options.get_value("game","team",0)
		series.load_rules(options)
		strain.load_choice(options)
		depot=options.get_value("game","depot",true)
		city=options.get_value("game","city",true)
		daylight=options.get_value("game","sun",true)
		sfx.personal.enabled=options.get_value("game","personal",true)
	if not prefs_path.is_empty(): sfx.personal.apply(sfx._bank,sfx.loose)
	equip(bag)
	# Preserve saved map preferences. A new installation opens at the dry dock.
	var previous="city" if city else "depot" if depot else "fort"
	if not loaded and not prefs_path.is_empty(): previous="harbor"
	var key=options.get_value("game","arena",previous)
	select_arena(key if key is String and key in MAPS else previous)
	if fullscreen and not is_fullscreen(): set_fullscreen(true)
	fullscreen=is_fullscreen()
	apply_options()
	for i in 3:
		var actor=Fighter.Infantry.new() if i==1 else Character.new()
		add_child(actor)
		actor.rotation.y=PI+[.27,-.88,.75][i]
		if i!=1: actor.setup("alpha" if i==0 else "mutant",i)
		gallery.append(actor)
	go_menu()

func courses():
	return frontier.COURSES if frontier else Astral.COURSES if city else Depot.DRILLS

func cycle_light():
	if not high_routes or state!="menu": return
	daylight=not daylight
	map.illuminate(daylight)
	apply_options()

func next_map():
	select_arena(MAPS[(MAPS.find(arena)+1)%MAPS.size()])

func change_map(use_depot:bool,use_city:bool=false):
	select_arena("city" if use_city else "depot" if use_depot else "fort")

func select_arena(key:String):
	if not key in MAPS or (map and arena==key): return
	if map:
		remove_child(map)
		map.queue_free()
	arena=key
	city=key=="city"
	depot=key=="depot"
	cam.far=295. if key=="harbor" else 165.
	frontier=FIELDS.get(key)
	map=Frontier.new(frontier) if frontier else Astral.new() if city else Depot.new() if depot else Fort.new()
	for n in Strongpoint.POSTS.size(): map.strongpoints.append(Strongpoint.new(key,n))
	map.strongpoint=map.strongpoints[0]
	map.sky=sky
	if high_routes:
		daylight=options.get_value("light",arena,options.get_value("game","sun",true) if city else arena!="quarry")
		map.daylight=daylight
	add_child(map)
	map.sun.shadow_enabled=quality
	hud.chart.build(self)
	if not gallery.is_empty(): go_menu()

# A gear save, pause, focus change or map selection must never resize the OS
# window. Respect --fullscreen and keep maximised windows maximised after F11.
func is_fullscreen():
	if DisplayServer.get_name()=="headless": return fullscreen
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func set_fullscreen(value:bool):
	if DisplayServer.get_name()!="headless" and value!=is_fullscreen():
		if value:
			restore_mode=DisplayServer.WINDOW_MODE_MAXIMIZED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_MAXIMIZED else DisplayServer.WINDOW_MODE_WINDOWED
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value else restore_mode)
	fullscreen=value

func apply_options():
	map.sun.shadow_enabled=quality
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,.0001)))
	AudioServer.set_bus_mute(0,volume<=0.)
	rules.save(options)
	options.set_value("aim","speed",sensitivity)
	options.set_value("aim","scope_speed",scope_sensitivity)
	options.set_value("aim","color",reticle)
	options.set_value("display","shadows",quality)
	options.set_value("display","motion",motion)
	options.set_value("display","field_animation",field_animation)
	options.set_value("display","fullscreen",fullscreen)
	options.set_value("audio","effects",volume)
	options.set_value("audio","calls",sfx.calls_enabled)
	series.save_rules(options)
	options.set_value("game","strain",strain.SAVE_ID[strain.choice])
	options.set_value("mutation","extra_life",strain.enhanced)
	options.set_value("game","ultimate",ultimate)
	options.set_value("game","lethal_claws",lethal_claws)
	options.set_value("game","personal_serum",block_enabled)
	pursuit_model.write(options)
	options.set_value("gear","low_football",low_football)
	options.set_value("gear","classic_rotary",classic_rotary)
	options.set_value("gear","bags",bags)
	options.set_value("gear","bag",bag)
	options.set_value("game","team",initial_team)
	options.set_value("game","depot",depot)
	options.set_value("game","city",city)
	options.set_value("game","arena",arena)
	if high_routes: options.set_value("light",arena,daylight)
	if city: options.set_value("game","sun",daylight)
	options.set_value("game","personal",sfx.personal.enabled)
	if prefs_path!="": options.save(prefs_path)

func weapon_id():
	return [primary,sidearm,blade,"claws",held_throw(),"spore"][weapon]

func backup_throw():
	if payload in Kit.ENTRIES: return "D003" if payload=="D002" else "D002"
	return "grenade" if payload=="flash" else "flash"

func held_throw():
	return backup_throw() if belt_active else payload

func throw_count():
	return pouch if belt_active else grenades

func current_slot():
	return BELT if weapon==4 and belt_active else weapon

func attack_multiplier():
	return attack_percent*.01

func _remember_ammo():
	Gold.remember_ammo(self)

func _load_ammo():
	Gold.load_ammo(self)
	console.refill(self)

func full_ammo():
	# Top off the weapons currently carried. Each unequipped weapon keeps
	# its own rounds and attachment state, even across team changes.
	reload_time=0.
	for slot in 2:
		var id=[primary,sidearm][slot]
		ballistics.top_off(id,mag[slot],stock[slot]-mag[slot])
		mag[slot]=stock[slot]
		reserve[slot]=skills.capacity(self,id)
		aux.replenish(id)
	_remember_ammo()

func short_on_ammo():
	for slot in 2:
		var id=[primary,sidearm][slot]
		if mag[slot]<stock[slot] or reserve[slot]<skills.capacity(self,id) or aux.depleted(id): return true
	return false

func equip(index:int):
	if player and player.hero: return
	ballistics.interrupt(self)
	edge.reset()
	if player: _remember_ammo()
	cache.disarm(self)
	hero_kit=false
	zoom=false
	scope_blend=0.
	bag=index
	primary=bags[bag][0]
	sidearm=bags[bag][1]
	blade=bags[bag][2]
	# Each round has one flash and one other throwable. Changing which
	# one is on key 4 moves the charges with them instead of refilling.
	if (payload in ["flash","D002"])!=(bags[bag][3] in ["flash","D002"]):
		var swap=grenades
		grenades=pouch
		pouch=swap
	payload=bags[bag][3]
	if not player and not gallery.is_empty(): _arm_sentry()
	belt_active=false
	_load_ammo()
	if player:
		reload_time=0.
		ads=0.
		spin=0.
		shoot_time=maxf(shoot_time,.26)
		weapon=weapon if weapon<=2 else 0
		previous=0 if weapon==2 else 2
		shoot_time=maxf(shoot_time,ballistics.reserve_time.get(weapon_id(),0.))

func switch_hero_kit(slot:int=-1):
	if not player.hero or player.respawn>0.: return
	var next="hero_knife" if slot==0 else ("claymore" if slot==1 or blade=="hero_knife" else "hero_knife")
	if blade==next: return
	if melee>0. or windup>0. or aux.stab>0.:
		tell("动作结束后再切换刀剑",.7)
		return
	blade=next
	fire=false
	select_weapon(2,true)
	tell("英雄利刃   命中回血" if blade=="hero_knife" else "英雄剑   重击横扫",.86)

func reset_hero_kit():
	if not hero_kit: return
	hero_kit=false
	primary=bags[bag][0]
	blade=bags[bag][2]

func locker():
	if coach.running: return
	if panel=="locker":
		close_locker(true)
		return
	if panel!="" or not state in ["menu","active"]: return
	if player and player.hero:
		tell("英雄只使用刀剑   按 V 切换",1.2)
		return
	if player and (player.infected or player.respawn>0.):
		tell("变异体使用利爪",.8)
		return
	if player and (melee>0. or windup>0. or aux.stab>0.):
		tell("动作完成后再切换背包",.72)
		return
	if state=="active": pause()
	panel="locker"
	draft=bags.duplicate(true)
	pending_bag=bag
	hud.locker.open(self)

func close_locker(accept:bool):
	hud.locker.index.blur()
	hud.locker.index.field.visible=false
	if accept:
		drill_until=-1.
		low_football=hud.locker.lower_blast
		classic_rotary=hud.locker.old_rotary
		bags=draft.duplicate(true)
		equip(pending_bag)
		apply_options()
	panel=""
	if state=="paused": resume()

func cleanup():
	hud.demo.stop()
	coach.running=false
	cache.reset(self)
	steps.cooldown=0.
	reset_hero_kit()
	if duel: blade=bags[bag][2]
	drill_hint=""
	drill_until=-1.
	sfx.clear_match()
	ordnance.clear()
	ballistics.reset(self)
	skills.reset(self)
	strain.reset(self)
	skill_stage.clear()
	kickback.clear()
	missiles.clear()
	for f in fighters: f.queue_free()
	fighters.clear()
	player=null
	for i in FX: i.node.queue_free()
	FX.clear()
	for i in supply: i.node.queue_free()
	supply.clear()
	feed.clear()
	reports.clear()
	chains.clear()
	impact_pulse=0.

# Display the equipment actually selected in the locker. No first-person
# arms overlap the map control while the menu camera is active.
func _arm_sentry():
	var item=primary if primary in Kit.ENTRIES else Kit.FROM_OLD.get(primary,"A033")
	var guard=gallery[1]
	guard.setup([2,16,7][bag],1,item,false)
	guard._tilt=-.19
	guard._bend=guard._tilt
	guard.animate(t,0.,0.,0.,0.)

func store_training():
	if prefs_path=="" or not pursuit_model.dirty: return
	pursuit_model.write(options)
	if options.save(prefs_path)==OK: pursuit_model.dirty=false

func go_menu():
	fireteam.clear()
	store_training()
	series.begin(false)
	state="menu"
	final_start.active=false
	intercept.active=false
	panel=""
	_input_mode(false)
	cleanup()
	practice=false
	duel=false
	outpost.active=false
	circuit.begin(self)
	arms.position=Vector3.ZERO
	arms.rotation=Vector3.ZERO
	var poses=[Vector3(-.74,0,9.66),Vector3(5.68,0,-2.95),Vector3(7.14,1.75,5.10)]
	if depot: poses=[Vector3(-2.39,0,17.5),Vector3(3.54,0,11.8),Vector3(.24,2.44,14.75)]
	if city: poses=[Vector3(-.412,0,17.581),Vector3(7.848,0,14.1),Vector3(14.09,4.85,8.193)]
	if frontier: poses=frontier.GALLERY
	gallery[0].position=poses[0]+Vector3(.22 if arena=="harbor" else -.13,0.,-.45)
	gallery[2].position=poses[2]
	cam.position=Vector3(-2.3,1.15,21.24) if depot else Vector3(-.65,1.15,13.4)
	if city: cam.position=Vector3(-.487,1.144,21.496)
	if frontier: cam.position=frontier.CAMERA
	cam.rotation=Vector3(.058,0,0)
	cam.fov=61
	arms.visible=false
	hands.reset()
	_reframe_menu()
	if not gallery.is_empty(): _arm_sentry()
	for actor in gallery: actor.visible=true

func _reframe_menu():
	if state!="menu" or gallery.size()<2: return
	var ratio=get_viewport().get_visible_rect().size.aspect()
	var x_offset=1.158*clampf(ratio*9./16.,.89,1.21)
	gallery[1].position=cam.position+Vector3(x_offset,-cam.position.y,-1.76)

func _trial_blade(step:int=1):
	if weapon==4 and melee>0.: return
	var order=Kit.trial_order()
	blade=order[posmod(order.find(blade)+step,order.size())]
	fire=false
	select_weapon(2,true)
	drill_hint=Kit.LABELS[blade]+"    "+Kit.PERKS[blade]
	drill_until=clock+1.4

func next_round():
	if state=="end" and series.advance(): start(false,0,false,false,false,false,true)

func start(training:bool=false,route:int=0,sparring:bool=false,retry:bool=false,holding:bool=false,aerial:bool=false,continuing:bool=false):
	fireteam.clear()
	if not continuing: series.begin(not training and not sparring and not (ultimate and final_start.selected))
	if (training or sparring) and not has_drills: change_map(true)
	# T replaces both actors without rebuilding the training map. Keep
	# their scorecards and the trial weapon outside the persistent loadout.
	var trial_blade=blade
	var tally=[]
	if retry and sparring and duel:
		for f in fighters: tally.append(f.stats.duplicate())
	else:
		defeats=0
		cuts_stopped=0
		rush_drill=false
		attack_percent=100
		knife_kills=0
	launch_gap=-1.
	last_claw=-10.
	slash_time=-10.
	edge.reset()
	grenades=1
	pouch=1
	belt_active=false
	ember_shots=0
	blast_kick=0.
	sway=Vector2.ZERO
	lean=0.
	lift=0.
	saved_ammo.clear()
	var keep_chart=_viewing_route() and (training or holding)
	var training_weapon=weapon if practice and weapon<=2 else 2
	if coach.running: training_weapon=coach.prior_weapon
	if training and outpost.active: training_weapon=outpost.route_slot
	if holding: outpost.remember(self,route,training_weapon)
	practice=training
	drill=route
	progress=0
	landed=0.
	bob=0.
	cleanup()
	duel=sparring
	watching=-1
	out_count=0
	end_at=-20.
	block_left=PERSONAL_CHARGES if block_enabled and not training and not sparring else 0
	blocked_at=-20.
	cures_this_round=0
	team_cures=0
	intercept.active=aerial and duel and high_routes and ultimate
	outpost.begin(self,holding,retry)
	circuit.begin(self)
	for actor in gallery: actor.visible=false
	clock=0.
	remain=DURATION
	phased=false
	countdown=0. if practice or duel else WARMUP
	finale=false
	warning=false
	combo=0
	blade_streak=0
	last_kill=-10.
	attack_flash=-10.
	attack_added=0
	state="active"
	panel=""
	serum=0.
	survival=0.
	cured=false
	announce_time=0.
	yaw=0.
	pitch=0.
	harm_time=0.
	hit_time=0.
	arms.visible=true
	hands.reset()
	var starts=frontier.START if frontier else Astral.START if city else (Depot.START if depot else START)
	var posts=frontier.POSTS if frontier else Astral.POSTS if city else (Depot.POSTS if depot else POSTS)
	if high_routes and not practice and not sparring and not (ultimate and final_start.selected): posts=map.opening()
	var ammo=frontier.AMMO if frontier else Astral.AMMO if city else Depot.AMMO if depot else [Vector3(1,0,7),Vector3(-9.45,3.25,6.3),Vector3(2.15,4.65,-3.12),Vector3(-2,2.35,-16),Vector3(-17,0,-2),Vector3(18.7,0,3.3)]
	if not practice and not duel and starts.size()<series.size:
		starts=starts.duplicate()
		posts=posts.duplicate()
		var reserve_points=frontier.RESERVES if frontier else Astral.RESERVES if city else Depot.RESERVES if depot else RESERVES
		series.expand(starts,posts,reserve_points,ammo)
	for i in range(1 if practice else (2 if duel else series.size)):
		var f=Fighter.new()
		add_child(f)
		fighters.append(f)
		if i==0: player=f
		var spawn=courses()[drill].start if practice else starts[i]
		if duel: spawn=DUEL_POS[i]
		if outpost.active: spawn=outpost.perch() if i==0 else outpost.entry()
		f.init(self,i,NAMES[i],spawn,posts[i])
	if not practice and not circuit.active:
		for pos in ammo: spawn_ammo(pos)
	else:
		weapon=training_weapon
		previous=0 if weapon==2 else 2
		pitch=-.09
		yaw=courses()[drill].get("yaw",0.)
		trial.begin(self)
	humans=fighters.size()
	mutants=0
	if duel:
		fighters[1].change(true,rush_drill)
		if not tally.is_empty():
			blade=trial_blade
			for i in tally.size(): fighters[i].stats=tally[i]
		weapon=2
		shoot_time=Blade.READY
		edge.drawn=clock
		previous=0
		humans=1
		mutants=1
		phased=true
		pitch=-.07
		if circuit.active:
			yaw=circuit.COURSE.yaw
			pitch=-.14
		elif outpost.active: outpost.restore_view(self)
	final_start.begin(self)
	outbreak.reserve(self)
	if intercept.active: intercept.begin(self)
	_input_mode(true)
	if not practice and not retry: sfx.play("start")
	if keep_chart:
		map_open=true
		sfx.pause_match(true)
	_camera(0.)
	console.reset_view(self)

func _input_mode(capture):
	skills.saw.stop(self)
	aux.wipe_input()
	pin_down=false
	toss_requested=false
	ballistics.buffered=0.
	ballistics.right_buffer=0.
	edge.pending=0
	missiles.primed=false
	fire=false
	zoom=false
	scores=false
	map_open=false
	jumping=false
	# Window systems can report the pointer warp to the centre as real motion.
	# Filter the initial capture only. T / Y never recapture a locked cursor.
	if capture and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		mouse_capture_frame=Engine.get_process_frames()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func pause():
	sfx.pause_match(true)
	state="paused"
	panel=""
	_input_mode(false)

func resume():
	sfx.pause_match(false)
	state="active"
	panel=""
	_input_mode(true)

func _viewing_route():
	return map_open and (practice or outpost.active)

func on_change():
	kickback.clear()
	skills.faction(self)
	strain.faction(self)
	ballistics.interrupt(self)
	missiles.primed=false
	missiles.cooldown=0.
	sfx.cancel_blade()
	edge.reset()
	if clock>0.: _remember_ammo()
	pin_down=false
	toss_requested=false
	if player.infected or player.hero:
		cache.disarm(self)
		cache.issued=""
	reset_hero_kit()
	weapon=3 if player.infected else 2 if player.hero else 0
	if player.hero:
		hero_kit=true
		blade="hero_knife"
		edge.drawn=clock
	belt_active=false
	previous=2
	cure_time=0.
	heavy=false
	# A new body still belongs to the same player and round.
	zoom=false
	spin=0.
	_load_ammo()
	shoot_time=.18
	melee=0
	windup=0.
	sprint=0.
	recoil=0.
	kick=0.
	reload_time=0
	ads=0.
	boost=0.
	serum=0.
	if clock>0:
		sfx.play("transform")
		fire=false
		if player.hero: sfx.blade("draw",blade)
		elif player.alpha and player.ascended: tell("按 2 切换双束射线，按 3 切回利爪",2.2)
		elif player.infected and player.ascended: tell("终极强化   生命、攻击、跳跃和移速提升",2.2)
		elif strain.active>strain.WIND: tell("已变异   F "+strain.NAMES[strain.active]+"    挥爪感染人类",3.)
		elif player.infected: tell("已变异   靠近人类并挥爪感染",3.)

func tell(msg:String,seconds:float=1.95):
	announcement=msg
	announce_time=seconds

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		scope_down=false
		if tuning and tuning.drag!="": tuning.end_drag(self)
		if state=="active": pause()
		elif state=="end": series.suspended=true
	if what==NOTIFICATION_APPLICATION_FOCUS_IN: series.suspended=false
	if what==NOTIFICATION_WM_CLOSE_REQUEST: sfx.clear_match()

func _input(event):
	# Always disarm repeat on release, even if a practice overlay, a
	# countdown, or a status effect consumes this event below.
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not event.pressed:
		scope_down=false
		aux.held_melee=""
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		set_fullscreen(not is_fullscreen())
		apply_options()
		return
	if console.handle(self,event): return
	if tuning.key_input(self,event): return
	if panel=="showroom":
		hud.demo.handle(self,event)
		return
	if state=="menu" and event is InputEventKey and event.pressed and not event.echo:
		if panel=="strain":
			hud.strains.shortcut(hud,event)
			return
		elif panel=="" and ultimate and (event.physical_keycode==KEY_Z or event.keycode==KEY_Z):
			hud.activate("strain")
			return
		elif panel=="atlas":
			if hud.atlas.shortcut(hud,self,event): return
		elif panel=="" and event.physical_keycode==KEY_N:
			hud.activate("map")
			return
		elif panel=="briefing":
			if hud.briefing.shortcut(hud,self,event): return
		elif panel=="" and ultimate and final_start.selected and event.physical_keycode==KEY_M:
			hud.activate("briefing")
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if panel=="locker":
			if hud.locker.shortcut(self,event): return
			match event.keycode:
				KEY_1,KEY_2,KEY_3: hud.activate("bag"+str(event.keycode-KEY_1))
				KEY_A,KEY_LEFT,KEY_PAGEUP: hud.activate("prev")
				KEY_D,KEY_RIGHT,KEY_PAGEDOWN: hud.activate("next")
				KEY_B,KEY_ENTER,KEY_KP_ENTER: close_locker(true)
				KEY_ESCAPE: close_locker(false)
			return
		if event.physical_keycode==KEY_B or event.keycode==KEY_B:
			locker()
			return
	if event is InputEventKey and event.physical_keycode==KEY_M and state=="active":
		if not event.echo:
			map_open=event.pressed
			if map_open: map_upper=practice or player.position.y>=hud.chart.ABOVE
			if practice or outpost.active: sfx.pause_match(map_open)
		return
	if _viewing_route() and not scores and event is InputEventKey:
		var index=event.physical_keycode-KEY_1
		if index>=0 and index<9:
			# Route keys belong to the practice map only. Keep the overlay
			# open between selections and preserve the blade and scores.
			if event.pressed and not event.echo and index<courses().size() and index!=drill:
				if practice: start(true,index)
				else: start(false,index,true,true,true)
			return
	if map_open and event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed: map_upper=event.button_index==MOUSE_BUTTON_WHEEL_UP
		return
	if _viewing_route():
		if event is InputEventMouseMotion or (event is InputEventMouseButton and event.pressed): return
		if event is InputEventKey and event.physical_keycode==KEY_SPACE: return
	if event is InputEventKey and (event.keycode==KEY_TAB or event.physical_keycode==KEY_TAB):
		scores=event.pressed and state in ["active","end"] and panel==""
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F8:
				if state=="menu" and panel=="":
					sfx.clear_match()
					sfx.personal.apply(sfx._bank,sfx.loose)
					hud.media_notice=t+3.
					sfx.play("select",.5)
				return
			KEY_ESCAPE:
				if panel!="": panel=""
				elif state=="active": pause()
				elif state=="paused": resume()
				elif state=="end": go_menu()
				return
			KEY_ENTER,KEY_KP_ENTER:
				if panel!="": panel=""
				elif state=="end" and strain.trial: strain.try_now(self)
				elif state=="end" and series.has_next(): next_round()
				elif state=="menu" or state=="end": start()
				elif state=="paused": resume()
				return
	if state!="active":
		hud.menu_input(event)
		return
	if player.eliminated:
		if event is InputEventMouseButton and event.pressed:
			watch_next(-1 if event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_WHEEL_UP] else 1)
		elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE,KEY_LEFT,KEY_RIGHT]:
			watch_next(-1 if event.keycode==KEY_LEFT else 1)
		return
	if intercept.active and event is InputEventKey and event.pressed and not event.echo:
		if intercept.action(self,event.physical_keycode): return
	if intercept.active and intercept.reset_delay>0.: return
	if circuit.stopped:
		if not (event is InputEventKey and event.physical_keycode in [KEY_T,KEY_Y,KEY_J,KEY_V,KEY_C,KEY_Z]): return
	if practice:
		if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_J:
			var watching=coach.running
			var section=coach.section if watching else (trial.retry_index if frontier and trial.practice_from>=0 else -1)
			trial.restart(self,section)
			if not watching: coach.begin(self,section)
			return
		if coach.running and not (event is InputEventKey and event.physical_keycode in [KEY_T,KEY_Y,KEY_C]): return
	if event is InputEventMouseMotion:
		if Engine.get_process_frames()-mouse_capture_frame<=2: return
		# Preserve each weapon's normal zoom ratio at a multiplier of 1.
		var scoped=(.256/(1.+scope_blend) if Kit.is_scope(weapon_id()) else .60)*scope_sensitivity
		var f=.0022*sensitivity*lerpf(1.,scoped,ads)
		if motion:
			sway=(sway+event.screen_relative*f*.39).limit_length(.058)
		yaw-=event.screen_relative.x*f
		pitch=clampf(pitch-event.screen_relative.y*f,-1.46,1.46)
	elif event is InputEventMouseButton:
		if cure_time>0. or strain.cast>0.: return
		if weapon==4 and held_throw() in Kit.ENTRIES and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			var short=event.button_index==MOUSE_BUTTON_RIGHT
			if event.pressed:
				if not pin_down and not toss_requested and melee<=0. and throw_count()>0 and player.respawn<=0.:
					pin_down=true
					toss_short=short
					sfx.play("clink",.66)
			elif pin_down and short==toss_short:
				pin_down=false
				toss_requested=true
				ordnance.arm(self)
			return
		if event.button_index==MOUSE_BUTTON_LEFT and aux.left(self,event.pressed):
			fire=false
			return
		if event.button_index==MOUSE_BUTTON_RIGHT and aux.pointer(self,event.pressed):
			zoom=false
			return
		if event.pressed: ballistics.pressed(self,event.button_index)
		if weapon==5 and player.ray_cells>0 and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and missiles.cooldown<=0 and windup<=0 and player.respawn<=0:
			missiles.primed=true
		if weapon in [2,3] and player.respawn<=0. and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
			edge.queue_cut(event.button_index==MOUSE_BUTTON_RIGHT,shoot_time)
		if event.button_index==MOUSE_BUTTON_LEFT: fire=event.pressed
		if event.button_index==MOUSE_BUTTON_RIGHT:
			if weapon<2 and Kit.is_scope(weapon_id()):
				if event.pressed and not scope_down and player.respawn<=0. and cure_time<=0.:
					scope_down=true
					scope_level=(scope_level+1)%3
					zoom=scope_level>0
					sfx.play("clink",.32,0.,[.83,1.10,1.36][scope_level])
			else: zoom=event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			if player.infected:
				select_weapon(1 if weapon==3 else 2)
				return
			if player.hero:
				switch_hero_kit()
				return
			var slots=[0,1,2]
			if grenades>0: slots.append(4)
			if pouch>0: slots.append(BELT)
			select_weapon(slots[posmod(slots.find(current_slot())+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),slots.size())])
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_C:
				if practice: start(false,drill,true,false,true)
				elif outpost.active: trial.restart(self,outpost.route_step)
			KEY_K:
				if practice: trial.retry(self)
			KEY_T:
				if practice: start(true,drill)
				elif duel: start(false,drill,true,true,outpost.active)
			KEY_Z:
				if duel:
					rush_drill=not rush_drill
					start(false,drill,true,true,outpost.active)
			KEY_Y:
				if practice: start(true,posmod(drill+(-1 if event.shift_pressed else 1),courses().size()))
				elif duel: _trial_blade(-1 if event.shift_pressed else 1)
			KEY_R: reload_gun()
			KEY_1: select_weapon(0)
			KEY_2: select_weapon(1)
			KEY_3: select_weapon(2)
			KEY_4: select_weapon(4)
			KEY_5: select_weapon(BELT)
			KEY_G: select_weapon(BELT if grenades<=0 or (weapon==4 and not belt_active and pouch>0) else 4)
			KEY_Q:
				if player.hero: switch_hero_kit()
				else: select_weapon(previous)
			KEY_SPACE: jumping=true
			KEY_F: power()
			KEY_E: use_action()
			KEY_V:
				if outpost.active:
					outpost.alternate=not outpost.alternate
					start(false,drill,true,true,true)
				else: switch_hero_kit()
			KEY_H: cache.take(self)

func select_weapon(slot:int,redraw:bool=false):
	if player.hero and not (redraw and slot==2):
		if slot in [0,1,2]: switch_hero_kit(slot)
		return
	if player.infected:
		if not player.alpha or not player.ascended or player.respawn>0.: return
		if slot not in [1,2,3,5]: return
		var next=5 if slot in [1,5] else 3
		if next==weapon: return
		previous=weapon
		weapon=next
		edge.reset()
		missiles.primed=false
		sfx.cancel_charge()
		heavy=false
		melee=0.
		windup=0.
		shoot_time=maxf(.13,ballistics.reserve_time.get(weapon_id(),0.))
		recoil=0.
		fire=false
		zoom=false
		sfx.play("select",.62)
		return
	var current=current_slot()
	if (slot==current and not redraw) or not slot in [0,1,2,4,BELT]: return
	if weapon==4 and melee>0: return
	if slot in [4,BELT]:
		if (pouch if slot==BELT else grenades)<=0:
			var alternate=grenades if slot==BELT else pouch
			tell(("此槽已空   按 %d 切换投掷物"%(4 if slot==BELT else 5)) if alternate>0 else "手雷已用完，寻找绿色补给箱")
			return
		if weapon!=4: grenade_back=weapon
		fire=false
	# Never transfer a held starter to a live firearm, or a gun press to
	# the saw. Each requires a new trigger after changing away or back.
	if blade=="C032" and (slot==2 or weapon==2): fire=false
	spin=0.
	ballistics.interrupt(self)
	if weapon==2: sfx.cancel_blade()
	if slot!=current:
		previous=current if weapon!=4 or throw_count()>0 else (0 if slot==2 else 2)
	pin_down=false
	toss_requested=false
	if slot!=2: drill_until=-1.
	belt_active=slot==BELT
	weapon=4 if belt_active else slot
	heavy=false
	zoom=false
	ads=0.
	reload_time=0.
	recoil=0.
	melee=0.
	windup=0.
	edge.reset()
	shoot_time=maxf(Blade.READY if weapon==2 else .165,ballistics.reserve_time.get(weapon_id(),0.))
	if weapon==2:
		edge.drawn=clock
		sfx.blade("draw",blade)
	else: sfx.play("select",.55)

func load_rounds(slot:int,one:bool):
	var id=primary if slot==0 else sidearm
	var n=mini(stock[slot]-mag[slot],reserve[slot])
	if n<=0: return
	if one: n=1
	if mag[slot]==0 and Kit.GUNS[id].has("first_empty"):
		ballistics.first_reload_used[id]=true
	reserve[slot]-=n
	ballistics.top_off(id,mag[slot],n)
	mag[slot]+=n

func last_shell():
	return mag[weapon]+1>=stock[weapon] or reserve[weapon]<=1

func reload_gun():
	if skills.link(self): return
	if weapon>1 or aux.stab>0. or reload_time>0 or mag[weapon]>=stock[weapon] or reserve[weapon]==0: return
	if ballistics.feed(self): return
	# R can arrive in the same physics tick as a mounted attack press.
	var held=aux.held_melee
	var queued=aux.pending if aux.reload_melee(weapon_id()) else 0.
	ballistics.interrupt(self)
	if held==weapon_id(): aux.held_melee=held
	if queued>0.: aux.pending=clampf(shoot_time+.02,.20,.45)
	var spec=Kit.GUNS[weapon_id()]
	reload_max=2. if weapon_id()=="B032" and aux.selected.get("B032",false) else spec.reload
	if classic_rotary and spec.has("rotary"): reload_max=spec.rotary.reload
	if spec.get("shell",false): reload_max=clampf(spec.reload/spec.stock,.34,.83)+.12
	if mag[weapon]==0 and spec.has("first_empty") and not ballistics.first_reload_used.has(weapon_id()):
		reload_max*=spec.first_empty
	if player.hero or boost>0: reload_max*=.65
	reload_time=reload_max
	shell_index=0
	if weapon_id() in Motion.ROWS:
		sfx.play("unlatch",.54,.09,clampf(1.18-.047*Motion.ROWS[weapon_id()][Motion.DRIVE],.8,1.2))
	else: sfx.play("reload",.7)

func free_fire():
	return boost>0. and not player.infected and not player.hero

func power():
	if player.respawn>0 or cure_time>0 or skills.activate(self): return
	if player.infected:
		if player.stunned>0.:
			tell("眩晕中   恢复后再用技能",.68)
			return
		if strain.activate(self) or player.special>0.: return
		player.rush()
		sfx.play("dash")
		if not intercept.active: tell("母体护盾   减伤 50%" if player.alpha else "加速   持续 3 秒    冷却 30 秒",1.25)
	else:
		if player.special>0.: return
		player.special=22
		boost=5.5
		sfx.play("heal")
		player.hp=minf(player.max_hp,player.hp+(540. if player.hero and not duel else 45.))
		tell("战斗强化   恢复生命" if player.hero else "战斗强化   5.5 秒内射击不耗弹",1.6)

func can_evolve():
	if player.respawn>0. or player.ascended: return false
	if ultimate: return finale and (not player.infected or player.alpha)
	return not practice and not duel and phased and not player.infected and attack_percent>=250

func use_action():
	if player.respawn>0: return
	if can_evolve():
		if weapon==4 and melee>0.: return
		player.evolve()
		tell("母体狂化    2 双束射线    3 利爪" if player.infected else "英雄觉醒    1 利刃    2 英雄剑    V 切换")
	elif player.begin_injection():
		strain.cancel(self)
		melee=0.
		windup=0.
		fire=false
		zoom=false
		edge.pending=0
		sfx.play("clink",.63,.26,1.23)

func _process(dt):
	t+=dt
	if panel=="showroom": hud.demo.tick(self,dt)
	if state=="menu":
		if frontier: map.animate(t)
		cam.rotation.y=sin(t*.24)*.011
		if not gallery.is_empty():
			gallery[0].animate(.69+.026*sin(t*1.53),.72,.116+.022*sin(t*1.31),0.,0.)
			gallery[2].animate(2.17+.047*sin(t*1.65),.97,0.,0.,0.)
			var guard=gallery[1]
			guard.rotation.y=PI-.899+.035*sin(t*.764)
			guard._tilt=-.193+.01*sin(t*1.673)
			guard.animate(t,0.,0.,0.,0.)
	elif state=="active" and not _viewing_route() and not circuit.stopped:
		for f in fighters:
			if f!=player or f.eliminated: f.draw_actor(clock)
		if city:
			map.hand.indicate(self)
			map.windwheel.rotation.z=clock*1.326+.18*sin(clock*1.947)
		elif frontier:
			map.animate(clock)
		if console.flying: console.move_camera(self,dt)
		else: _camera(dt)
	elif state=="end":
		# The winning blow may end the simulation on the frame it lands.
		# Let its fall finish during the end-of-round ribbon.
		for f in fighters:
			if f.eliminated: f.draw_actor(clock)
	hud.queue_redraw()

# Melee is resolved in a physics tick. Mouse input and movement can both
# change between that tick and the last rendered camera transform.
func _eye() -> Vector3:
	return player.upper(1.64 if player.infected else 1.59)

# Read input and eye position when the shot leaves, even if the renderer
# has not caught up. Recoil from this shot is applied after sampling.
func sight_pose() -> Transform3D:
	var movement=clampf(Vector2(player.velocity.x,player.velocity.z).length()*.21,0.,1.)
	var weight=1. if motion else 0.
	var anim=weight*(1.-ads)
	var target=_eye()
	target.y-=player.landing_impact*.053*weight
	target.y+=sin(bob)*.025*movement*anim
	var shake=kickback.offset.x
	if not weapon_id() in Kit.ENTRIES: shake+=kick*(.016 if weapon==0 and primary=="carbine" else .010)*(.45 if ads>.5 else 1.)
	shake+=sin(clock*71)*blast_kick*.026*weight
	var roll=(sin(clock*54)*blast_kick*.022-.018*player.hurt)*weight+(sin(bob*.5)*.006*movement+lean)*anim
	return Transform3D(Basis.from_euler(Vector3(clampf(pitch+shake,-1.535,1.535),yaw+kickback.offset.y,roll)),target)

func watch_next(step:int):
	for i in fighters.size():
		watching=posmod(watching+step,fighters.size())
		var f=fighters[watching]
		if f!=player and f.infected and f.respawn<=0.: return
	watching=-1

func _observe():
	arms.visible=false
	hands.visible=false
	cam.fov=68.
	if watching<0 or fighters[watching].respawn>0. or not fighters[watching].infected:
		watch_next(1)
	if watching<0: return
	var f=fighters[watching]
	var pivot=f.upper(1.46)
	var axis=f.basis.z
	var eye=pivot+axis*3.05+UP*1.24
	var wall=ray(pivot,eye)
	if wall: eye=wall.position.lerp(pivot,.13)
	cam.global_position=eye
	cam.look_at(pivot-axis*2.1-UP*.23,UP)

func _camera(dt:float):
	if player.eliminated:
		_observe()
		return
	var movement=clampf(Vector2(player.velocity.x,player.velocity.z).length()*.21,0.,1.)
	# Only the weapon lags behind a mouse turn. The aiming ray stays centred.
	var weight=1. if motion else 0.
	var anim=weight*(1.-ads)
	var lateral=player.velocity.dot(Vector3.RIGHT.rotated(UP,yaw))
	lean=lerpf(lean,clampf(-lateral*.0018,-.013,.013),1.-exp(-dt*12.))
	lift=lerpf(lift,clampf(player.velocity.y*.0009,-.009,.008),1.-exp(-dt*13.))
	sway*=exp(-dt*12.)
	arms.position=Vector3(-sway.x*.09,-.012*player.landing_impact-.009*player.tuck_ratio-lift+sway.y*.09,0.)*anim
	arms.rotation=Vector3(sway.y*.49,sway.x*.65,lean*1.6+sway.x*.44)*anim
	if player.has_footing(): bob+=movement*dt*(10.+sprint*3.)
	var sight=sight_pose()
	if player.respawn>0: sight.origin.y-=.97
	var phase=1.-melee/melee_length if melee>0 else 0.
	var cut=Vector2.ZERO
	if weapon==4 and pin_down: phase=.146
	if weapon==2:
		phase=skills.saw.pose(motion) if skills.saw.active else edge.pose(phase,clock,heavy,blade=="axe",melee_length)
		var contact_phase=Equipment.HEAVY_HIT if heavy else Equipment.LIGHT_HIT
		var sway_weight=smoothstep(.037,.15,absf(phase-contact_phase))
		arms.position*=sway_weight
		arms.rotation*=sway_weight
		if motion:
			cut=edge.camera(clock,phase,heavy,Kit.gesture(blade))
			sight.origin+=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(UP,yaw)*cut.y
			sight.basis*=Basis(Vector3.BACK,cut.x)
	if impact_pulse>0. and motion and weapon in [0,1] and not player.infected:
		# A fast compression and softer return. Roll and axial movement
		# only, so the aiming ray, sensitivity and shot pattern stay put.
		var age=.134-impact_pulse
		var impulse=(1.-smoothstep(.012,.069,age))-.25*sin(PI*smoothstep(.037,.134,age))
		impulse*=impact_weight*anim
		sight.origin-=sight.basis.z*.017*impulse
		sight.basis*=Basis(Vector3.BACK,-.0023*impulse)
		arms.position.z+=.009*impulse
		arms.rotation.x+=.012*impulse
	cam.transform=sight
	cam.fov=lerpf(67.,ballistics.zoom_fov(weapon_id(),scope_blend),ads)+sprint*4.0*weight+(3.6*weight if player.run_time>0 else 0.)
	arms.rotary=spin
	arms.charge=aux.tension if not aux.cocked else .21
	arms.stab=1.-aux.phase()
	if aux.stab>0. and motion and aux.knife_finish(aux.last_id):
		aux.Mounted.camera(self,1.-arms.stab)
	arms.attachment=aux.report>0. and weapon_id()==aux.last_id
	arms.injecting=1.-cure_time/INJECTION_TIME if cure_time>0. else 0.
	arms.cast_amount=clampf(1.-windup/missiles.CHARGE,0.,1.) if weapon==5 and windup>0. else 0.
	var load_phase=1.-reload_time/reload_max if reload_time>0. else 0.
	var classic_phase=load_phase
	if aux.stab>0. and load_phase>0.:
		# Fade toward the nearer resting pose. Late interruptions must
		# not take the magazine out a second time on the way to a hit.
		classic_phase=lerpf(1. if load_phase>.5 else 0.,load_phase,aux.reload_weight())
	arms.update_view(clock,dt,weapon_id(),movement,ads,classic_phase,recoil,phase,sprint,heavy)
	var staged=hands.present(self,dt,movement,load_phase,phase,sprint)
	if not staged and weapon_id()=="A110": arms.rotation+=Vector3(-.105,-.19,-.07)
	arms.visible=not staged and player.respawn<=0
	for fx in FX:
		if fx.has("trace"): Tracer.paint(self,fx)

# Normalise only round-off at exact second boundaries. HUD, tactical map
# and simulation all use the same remaining time, including the last tick.
static func after_tick(seconds:float,dt:float)->float:
	var value=maxf(0.,seconds-dt)
	var boundary=roundf(value)
	return boundary if absf(boundary-value)<.000001 else value

func seconds_left()->int:
	return ceili(maxf(0.,remain))

func _physics_process(dt):
	if state=="end" and series.has_next() and not series.suspended:
		series.wait=after_tick(series.wait,dt)
		if series.wait<=0.: next_round()
		return
	if state!="active" or _viewing_route() or circuit.stopped: return
	if not final_start.ready(self,dt): return
	if intercept.active and intercept.hold(self,dt): return
	clock+=dt
	blast_kick=maxf(0.,blast_kick-dt*3.7)
	if duel:
		# Start the chase with the first movement. Holding the map or
		# looking around at the start cannot cost a player the attempt.
		for f in fighters:
			if circuit.active and trial.began<0. and f!=player: continue
			if intercept.active and intercept.waiting and f!=player:
				# Let spawn protection expire while the defender holds fire.
				f.protection=maxf(0.,f.protection-dt)
				f.simulate(dt,Vector3.ZERO,0.,false)
				continue
			f.tick(dt)
			if circuit.stopped: return
		_local(dt)
		_update_items(dt)
		if intercept.active: intercept.after(self)
		if circuit.active: circuit.step(self)
		return
	if practice:
		if coach.running:
			coach.drive(self)
			if coach.rest>=83:
				trial.restart(self,coach.section)
				return
		player.tick(dt)
		_local(dt)
		_update_items(dt)
		if circuit.active: circuit.step(self)
		else: trial.step(self)
		return
	remain=after_tick(remain,dt)
	if not phased:
		var before=ceili(countdown)
		countdown=after_tick(countdown,dt)
		if countdown<=0:
			phased=true
			outbreak.begin(self)
		elif ceili(countdown)<before: sfx.play("tick",.6)
	else:
		if ultimate and not warning and remain<=FINAL_WINDOW+5.:
			warning=true
			tell("终极时刻即将来临",3.8)
			sfx.play("tick")
		if ultimate and not finale and remain<=FINAL_WINDOW:
			finale=true
			for f in fighters: f.antidote=0.
			announce_time=0.
			sfx.play("transform")
	fireteam.step(self,dt)
	for f in fighters: f.tick(dt)
	_local(dt)
	_update_items(dt)
	humans=0
	out_count=0
	var committed_return=false
	team_cures=0
	for f in fighters:
		team_cures+=f.conversions
		if f.injection>0.: committed_return=true
		if f.eliminated: out_count+=1
		elif not f.infected: humans+=1
	mutants=fighters.size()-humans-out_count
	# A mutant waiting for an ordinary respawn is still on its team.
	if (humans==0 and not committed_return) or remain<=0 or (phased and mutants==0):
		human_win=humans>0
		win=human_win!=player.infected
		state="end"
		end_at=t
		series.finish(self)
		store_training()
		sfx.play("win" if win else "lose")
		sfx.outcome(series.winning_side(self))
		_input_mode(false)

func _local(dt):
	announce_time=maxf(0.,announce_time-dt)
	hit_time=maxf(0.,hit_time-dt)
	impact_pulse=maxf(0.,impact_pulse-dt)
	harm_time=maxf(0.,harm_time-dt)
	serum=after_tick(serum,dt)
	boost=after_tick(boost,dt)
	bot_audio-=dt
	missiles.cooldown=after_tick(missiles.cooldown,dt)
	kickback.tick(dt)
	skills.tick(self,dt)
	strain.tick(self,dt)
	ballistics.tick(self,dt)
	if cure_time>0:
		var dose_at=INJECTION_TIME*(1.-FieldSupply.STICK)
		if cure_time>dose_at and cure_time-dt<=dose_at: sfx.play("heal",.75,-.21,1.12)
		if player.advance_injection(dt):
			cured=true
			cures_this_round+=1
			face_exit()
			full_ammo()
			tell("解药生效   已恢复人类身份，弹药补满")
			sfx.play("heal")
	if player.respawn>0: return
	var sideways=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var forward=float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	var jump_held=jumping or Input.is_physical_key_pressed(KEY_SPACE)
	var tuck=Input.is_physical_key_pressed(KEY_CTRL)
	if coach.running:
		sideways=0.
		forward=coach.forward
		jump_held=coach.jump
		tuck=coach.crouch
	if aux.support(self,dt):
		sideways=0.
		forward=0.
		jump_held=false
	if console.flying:
		sideways=0.
		forward=0.
		jump_held=false
		tuck=false
	var dir=Vector3(sideways,0,forward).normalized().rotated(UP,yaw)
	# Shift has no movement binding.
	# Authored roof-jump drills supply their own run-up. The F ward
	# never affects ground speed, acceleration, handling or jump distance.
	var aerial_start=player.alpha and player.ascended and (intercept.active or (final_start.active and final_start.from_above(self)))
	var running=aerial_start and forward<0. and not tuck
	sprint=move_toward(sprint,1. if running else 0.,dt*5.)
	scope_blend=move_toward(scope_blend,1. if scope_level==2 else 0.,dt*10.) if Kit.is_scope(weapon_id()) else 0.
	ads=move_toward(ads,1. if zoom and weapon<2 and not ballistics.split(self) and reload_time<=0 else 0.,dt*6.)
	var pace=[Fighter.RIFLE_PACE,5.55,6.28,preload("res://pounce.gd").CLAW_PACE,5.86,5.75][weapon]*(1. if practice or duel else ballistics.speed(weapon_id()))
	var speed=Fighter.stride(pace,sprint,ads,player.infected and player.ascended,aerial_start or (duel and not player.alpha and player.run_time>0.))
	if player.infected and not player.alpha and not duel and player.run_time>0. and player.stagger<=0.:
		speed*=lerpf(2.3327,1.8626,player.hp/player.max_hp)
	if strain.active>=0: speed*=strain.pace(player)
	if skills.fast>0. and weapon_id()=="A118": speed*=1.4
	if cure_time>0: speed*=.35
	var grounded=player.has_footing()
	player.simulate(dt,dir,speed,jump_held,tuck)
	if not grounded and player.has_footing() and player.landing_impact>.05:
		player.step_time=.19
		steps.local(self,.26+player.landing_impact*.58)
	jumping=false
	player.step_time-=dt
	if player.climbing and player.step_time<=0.:
		player.step_time=.246
		steps.local(self,.32)
	elif player.has_footing() and (player.velocity*Fighter.MASK_XZ).length()>1. and dir.length()>0 and player.step_time<=0.:
		player.step_time=.36-sprint*.114+.14*player.tuck_ratio
		steps.local(self,.24-.16*player.tuck_ratio)
	recoil=maxf(0.,recoil-dt*7.6)
	kick=move_toward(kick,0,dt*6)
	shoot_time=after_tick(shoot_time,dt)
	var secondary=aux.tick(self,dt)
	if (not fire and not aux.warm) or reload_time>0: spin=move_toward(spin,0.,dt*2.4)
	var was_throwing=weapon==4 and melee>0
	melee=maxf(0,melee-dt)
	if windup>0:
		windup=maxf(0.,windup-dt)
		if edge.flick_due and weapon==2 and windup<=Equipment.LIGHT_HIT*Equipment.LIGHT_LENGTH:
			edge.flick_due=false
			sfx.blade("flick",blade)
		if windup<.000001:
			windup=0.
			if weapon==5:
				missiles.release(self)
				recoil=1.
			elif weapon==4:
				ordnance.launch(self,heavy,dt)
				if not console.ammo:
					if belt_active: pouch-=1
					else: grenades-=1
			else: _contact()
	if was_throwing and melee<=0:
		fire=false
		zoom=false
		select_weapon(grenade_back)
		return
	if weapon==2 and blade=="C032" and skills.saw.drive(self,dt): return
	# Pause the weapon clock before any shell cancellation or ammo
	# transfer. The same magazine or individual shell resumes on recovery.
	if reload_time>0. and aux.stab>0.: return
	if reload_time>0. and mag[weapon]>0 and Kit.GUNS[weapon_id()].get("shell",false) and (fire or ballistics.buffered>0.):
		reload_time=0.
	if reload_time>0:
		var start=1.-reload_time/reload_max
		reload_time=after_tick(reload_time,dt)
		Motion.reload_tick(self,weapon_id(),start,1.-reload_time/reload_max)
		if reload_time==0:
			var shell=Kit.GUNS[weapon_id()].get("shell",false)
			load_rounds(weapon,shell)
			if shell and mag[weapon]<stock[weapon] and reserve[weapon]>0 and not fire:
				var spec=Kit.GUNS[weapon_id()]
				reload_max=clampf(spec.reload/spec.stock,.34,.83)*(.65 if boost>0 else 1.)
				reload_time=reload_max
				shell_index+=1
	elif weapon==5:
		if player.ray_cells>0 and (fire or missiles.primed) and shoot_time<=0. and windup<=0. and missiles.cooldown<=0.:
			missiles.primed=false
			windup=missiles.CHARGE
			sfx.play("prime",.63)
	elif not secondary and strain.cast<=0. and (toss_requested or (ballistics.wants_fire(self) if weapon<2 else fire) or (zoom and weapon>=2) or (weapon in [2,3] and edge.pending!=0)) and shoot_time<=0 and cure_time<=0:
		if weapon==4:
			if throw_count()>0:
				player.concealed=false
				heavy=toss_short if toss_requested else zoom
				toss_requested=false
				melee_length=.67
				melee=melee_length
				windup=melee_length*.37
				shoot_time=.78
				sfx.play("clink",.73)
		elif weapon>=2: swipe(edge.pending==2 if edge.pending!=0 else zoom)
		elif mag[weapon]>0 or free_fire() or skills.magazine_free(weapon_id()): shoot()
		else: reload_gun()

func ray(a:Vector3,b:Vector3):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func clear(a:Vector3,b:Vector3):
	return ray(a,b).is_empty()

func sightline(a:Vector3,b:Vector3) -> bool:
	return clear(a,b) and not ordnance.obscured(a,b)

func face_exit():
	yaw=outbreak.departure(self,_eye())
	pitch=0.
	sway=Vector2.ZERO
	lean=0.

func spawn_for(f,as_human=false):
	if intercept.active: return intercept.spawn(self,f)
	if circuit.active and f!=player: return circuit.revive_at(self)
	if outpost.active: return outpost.respawn(self,f)
	if duel:
		if player.position.distance_to(DUEL_POS[1])>=5: return DUEL_POS[1]
		if player.position.distance_to(DUEL_POS[0])>=5: return DUEL_POS[0]
		return Vector3(1,.04,-7.6)
	var points=frontier.RESERVES if frontier else Astral.RESERVES if city else (Depot.RESERVES if depot else RESERVES)
	var starts=frontier.START if frontier else Astral.START if city else Depot.START if depot else START
	var base=points+starts
	return outbreak.spawn(self,f,base+outbreak.ground_pads(self,base),as_human or not f.infected)

func torso_hit(from:Vector3,end:Vector3,feet:Vector3,size:float,compression:float=0.):
	# Geometry3D cylinders are Z-aligned. Swap Y and Z for upright actors.
	var height=1.54*size-compression
	var center=feet+UP*(height*.5)
	var a=from-center
	var b=end-center
	var contact=Geometry3D.segment_intersects_cylinder(Vector3(a.x,a.z,a.y),Vector3(b.x,b.z,b.y),height,.425*size)
	if contact.size():
		var p=contact[0]
		contact[0]=Vector3(p.x,p.z,p.y)+center
	return contact

func shoot():
	ballistics.shoot(self)

func swipe(strong:bool=false):
	player.concealed=false
	if player.infected: strain.attack(self)
	edge.pending=0
	if intercept.active and strong and weapon==2: intercept.strike(self)
	if duel and rush_drill and strong: launch_gap=player.position.distance_to(fighters[1].position)
	heavy=strong
	shoot_time=(.81 if heavy else .41) * (.85 if player.ascended else 1.)
	var duration=Equipment.AXE_LENGTH if player.infected else Kit.EDGES[blade].wind/Equipment.HEAVY_HIT
	melee_length=duration if heavy else Equipment.LIGHT_LENGTH
	if not player.infected and blade in Kit.META:
		shoot_time=(maxf(.52,duration) if heavy else clampf(.25+Kit.EDGES[blade].wind*.47,.33,.46))*(.85 if player.ascended else 1.)
	if weapon==2 and blade in Kit.ENTRIES:
		if not strong:
			# Commit the hand at input time, even when the wind-up spans
			# zero rendered frames or the camera is sampled repeatedly.
			if Kit.EDGES[blade].style=="pair": arms._attacker=1-arms._attacker
			shoot_time=clampf(Kit.EDGES[blade].period,.245,.66)
			# Carry the blade through a complete rhythm instead of resetting
			# to an idle grip between successive light attacks.
			melee_length=shoot_time
		elif blade in skills.DEFLECT: skills.ward=.165
		if blade=="C035" and skills.joined:
			shoot_time*=1.22
			melee_length*=1.22
	# Allow switching to cancel a swing, but keep its recovery on the same
	# item. Start at wind-up so a parry cannot be refreshed with Q twice.
	if not practice and not duel:
		ballistics.reserve_time[weapon_id()]=shoot_time
	melee=melee_length
	if player.infected:
		sfx.play("heavy" if heavy else "claw")
		windup=Equipment.CLAW_HEAVY if heavy else Equipment.CLAW_LIGHT
	else:
		edge.reset()
		windup=melee_length*(Equipment.HEAVY_HIT if heavy else Equipment.LIGHT_HIT)
		edge.flick_due=not heavy and melee_length>Equipment.LIGHT_LENGTH
		if not edge.flick_due: sfx.blade("swing" if heavy else "flick",blade)

func _contact():
	var volley=Impact.Volley.new(self)
	var reach=(2.78 if heavy else 2.38)+(.47 if player.ascended else 0.)
	var damage=(150. if player.alpha else 104.) if player.infected else (895. if player.hero else 430.)
	var profile=Kit.EDGES[blade]
	if not player.infected:
		reach=profile.reach-(0. if heavy else .4)+(.47 if player.ascended else 0.)
		damage*=profile.damage/430.*volley.power
	if player.infected and player.ascended: damage*=1.4
	if heavy: damage*=2.05
	var joined=blade=="C035" and not player.infected and skills.joined
	if joined: reach+=.72
	var sweep=not player.infected and heavy and (profile.style=="wide" or joined)
	var spin_cut=not player.infected and blade=="C038" and heavy
	if not player.infected and blade=="C035" and heavy and skills.whirlwind>=1.:
		skills.whirlwind=0.
		skills.storm(self,true,volley)
	var eye=_eye()
	var facing=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(UP,yaw)
	var result=Blade.MISS
	var arc=.41 if sweep else (.72 if heavy else .47)
	# A thrust can graze a shoulder but cannot cut a second body far
	# to the side. Measure lateral offset in metres, independent of pitch.
	var powered=blade=="C032" and skills.saw.active and not heavy and not player.infected
	var thrust=powered or (heavy and not player.infected and not joined and profile.style in ["point","pair"])
	var side=Vector3.RIGHT.rotated(UP,yaw)
	var targets=[]
	var first=INF
	if duel: drill_until=-1.
	for f in fighters:
		if f.infected==player.infected or f.respawn>0: continue
		var target=f.upper()
		var delta=target-eye
		var gap=delta.length()-reach
		var aligned=spin_cut or delta.normalized().dot(facing)>arc
		if thrust and absf(delta.dot(side))>(.735 if Impact.head_band(eye,facing,f) else .60): aligned=false
		if f.protection>0 or gap>=0 or not aligned or not clear(eye,target):
			if duel:
				drill_until=clock+1.08
				if f.protection>0: drill_hint="对手仍在复活保护中"
				elif gap>=0: drill_hint="挥空    距离还差 %.2f 米"%maxf(.01,gap)
				elif not aligned: drill_hint="挥空    准星偏离对手"
				else: drill_hint="挥空    前方有掩体"
			continue
		if thrust:
			# A thrust stops on the first body. Never pierce an entire
			# column just because the farthest opponent spawned first.
			if gap>=first: continue
			first=gap
			targets.clear()
		targets.append(f)
	for f in targets:
		if not player.infected and heavy:
			if profile.effect=="chill": f.chill=maxf(f.chill,1.2)
			elif profile.effect=="stun": f.interrupt(.68)
		var shielded=f.shield>0.
		var impact=damage
		var crit=false
		if not duel and player.infected and f.hero: impact=player.claw_damage(heavy)
		if not player.infected and blade in Kit.ENTRIES:
			var wound=Impact.blade(blade,eye,facing,f,heavy)
			impact=wound.x*volley.power
			crit=wound.y>0.
			if powered: impact*=.45
			if skills.riposte: impact*=2.5
			if joined: impact*=1.48
		elif not player.infected:
			crit=Impact.head_band(eye,facing,f)
			if crit: impact*=1.65*Kit.MELEE_HEAD_POWER
		# Training judges the timing and reach of a single committed cut.
		# Match damage always follows the equipped weapon's profile.
		if duel and not player.infected and (blade in Kit.ENTRIES or (intercept.active and blade=="claymore")) and heavy:
			# Preserve the practice drill's one-hit timing target. Ordinary
			# match damage and the shield's timer are unaffected.
			var ratio=Fighter.RUSH_FACTOR if f.alpha and f.guard_time>0. else 1.
			impact=maxf(impact,(f.max_hp+f.shield)/ratio)
		if player.hero and not duel:
			impact=Valor.hero_damage(volley.power,blade=="claymore",heavy)*(1.65*Kit.MELEE_HEAD_POWER if crit else 1.)
		strike(player,f,impact,crit,weapon_id(),Vector3.ZERO,"",volley)
		if player.infected:
			sparks(f.upper(1.22),Color("ff6138"))
		else:
			var outcome=Blade.FINISH if f.hp<=0 else (Blade.GUARD if shielded else Blade.HIT)
			result=maxi(outcome,result)
			if duel and player.hero and blade=="hero_knife": player.hp=minf(player.hp+24.,player.max_hp)
			var mark=f.upper(1.29)
			var depth=maxf(.32,(mark-eye).dot(facing)-.38)
			mark.y=clampf(eye.y+facing.y*depth,mark.y-.46,mark.y+.41)
			_edge_sparks(mark,outcome)
			if Kit.is_gold(blade): Gilding.accent(self,mark+Vector3.BACK.rotated(UP,yaw)*.37,outcome==Blade.FINISH,1.15)
	volley.display(self)
	skills.riposte=false
	if not player.infected and heavy and profile.effect=="sun" and targets.size()>=2:
		player.hp=minf(player.max_hp,player.hp+36.)
		sfx.play("heal",.352)
	# A sweep may hit several targets. Give it one accent, not stacked audio.
	if result!=Blade.MISS:
		edge.land(clock,result)
		if powered and result!=Blade.FINISH: sfx.play("hit",.255,.06,1.43)
		else: sfx.blade(["","guard","bite","finish"][result],blade,heavy)

# A short bloom in world space follows the point of impact, not the HUD.
# Depth testing keeps it behind cover when the player turns or moves past.
const BURST_LIFE := .094

func _edge_burst(pos:Vector3):
	if not burst_texture:
		burst_texture=GradientTexture2D.new()
		burst_texture.width=128
		burst_texture.height=128
		burst_texture.fill=GradientTexture2D.FILL_RADIAL
		burst_texture.fill_from=Vector2(.5,.5)
		burst_texture.fill_to=Vector2(1.,.5)
		burst_texture.gradient=Gradient.new()
		burst_texture.gradient.offsets=PackedFloat32Array([0.,.09,.26,.54,1.])
		burst_texture.gradient.colors=PackedColorArray([Color("fffceaff"),Color("fff7a0d8"),Color("ffaa3a70"),Color("ff5e143c"),Color("fc200000")])
	var pulse=Sprite3D.new()
	pulse.texture=burst_texture
	pulse.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	pulse.pixel_size=clampf(pos.distance_to(_eye())*.0034,.001,.0062)
	pulse.position=pos
	add_child(pulse)
	FX.append({"node":pulse,"end":clock+BURST_LIFE,"burst":true})

func _edge_sparks(pos:Vector3,outcome:int):
	var side=Vector3.RIGHT.rotated(UP,yaw)
	var forward=Vector3.BACK.rotated(UP,yaw)
	var tangent=(side+UP*(.39 if heavy else -.31)).normalized()
	var along=tangent.cross(forward)
	var near_scale=clampf(pos.distance_to(_eye())*.44,.11,1.)
	var tint=Color("7bdcff") if outcome==Blade.GUARD else Color("ffa22b")
	if outcome==Blade.FINISH:
		_edge_burst(pos+forward*.38)
		tint=Color("ffc154")
	# Thin hot shards leave in the plane of the edge. Fixed offsets avoid
	# changing bot choices by consuming random numbers during a hit.
	for i in (13 if outcome==Blade.FINISH else 7):
		var spread=sin(i*4.11)*(.22 if i%3 else .68)
		var dir=tangent*(-1. if i%3 else 1.)+along*spread+forward*(.18+.12*cos(i))
		var shard=BoxMesh.new()
		shard.size=Vector3(.008,.007,.063+.034*(i%4))*near_scale
		var spark=_visual(shard,pos+forward*.32+dir*(.07+.042*(i%5))*near_scale,tint if i%3 else Color("fff9db"))
		spark.look_at(spark.position+dir,UP)
		FX.append({"node":spark,"vel":dir*(2.3+.66*(i%6))*near_scale,"end":clock+.041+.011*(i%6)})

const BotArms=preload("res://bot_armory.gd")

func bot_shot(a,b,dist):
	BotArms.shot(self,a,b,dist)

func _lost_post(attacker):
	# Recovery happens inside the enemy's hit frame. An unfinished jump,
	# swing or burst must not fire when we place the player back on the roof.
	defeats+=1
	player.hp=player.max_hp
	player.protection=1.25
	player.velocity=Vector3.ZERO
	player.reset_motion()
	player.position=outpost.perch() if outpost.active else DUEL_POS[0]
	attacker.change(true,rush_drill)
	attacker.position=outpost.entry() if outpost.active else DUEL_POS[1]
	attacker.velocity=Vector3.ZERO
	drill_until=-1.
	last_claw=-10.
	launch_gap=-1.
	fire=false
	jumping=false
	melee=0.
	kick=0.
	bob=0.
	lean=0.
	lift=0.
	sprint=0.
	sway=Vector2.ZERO
	select_weapon(2,true)
	yaw=0.
	pitch=-.07
	if outpost.active: outpost.restore_view(self)
	_camera(0.)
	tell("失守   注意重击前摇",1.05)

func strike(a,b,amount:float,crit:bool,source:String="",origin:Vector3=Vector3.ZERO,item_id:String="",volley=null):
	if b==player and console.god: return
	if b.protection>0 or b.respawn>0 or b.infected==a.infected: return
	if b==player and skills.ward>0. and source=="claws" and weapon==2 and blade in skills.DEFLECT:
		skills.ward=0.
		skills.riposte=true
		a.interrupt(.63)
		sparks(a.upper(),Color("7decee"))
		sfx.play("shield",.81,.0,1.38)
		tell("一闪   反击强化",.8)
		return
	if source=="claws" and a.infected and amount>0. and not practice and not duel:
		if b==player and block_ready:
			block_left-=1
			blocked_at=clock
			sfx.play("shield",.83,0.,1.12)
			sparks(b.upper(1.12),Color("5ef6d9"))
			tell("防抓血清已拦截   剩余 %d 次"%block_left if block_left>0 else "已抵挡第 5 次爪击   血清耗尽",1.5)
			return
		a.earn_antidote()
	# Use the source of a confirmed hit. An airborne projectile can outlive
	# its shooter changing sides, and must never inherit a claw's infection.
	if lethal_claws and (not duel or circuit.active) and not practice and a.infected and source=="claws" and not b.hero:
		amount=maxf(amount,b.hp)
	# An explosive retains the thrown kit ID. Keep the damage category
	# separate so a grenade can trigger its set without granting gun skills.
	var credit=item_id if item_id!="" else aux.last_id if source=="mounted" else source
	if a==player and not player.infected and credit in skills.MOON:
		var ash_active=volley.ash if volley!=null else skills.ash>0.
		if ash_active: amount*=1.12
	var is_blade=a==player and source in Kit.EDGES
	# A mounted finisher earns knife credit without inheriting a drawn
	# blade's on-hit effects or heavy attack state.
	var mounted_cut=source=="mounted" and (a==player or item_id==a.gun) and aux.knife_finish(credit)
	var knife_credit=is_blade or mounted_cut or source=="hero_cut"
	# The practice swing can land just after the ward expires at normal
	# running speed. Still report a late counter without extending the ward.
	if b.alpha and duel and rush_drill and a==player and is_blade and heavy:
		var clean=b.guard_time>0. and last_claw<clock-(Fighter.RUSH_GUARD-b.guard_time)-.001
		if clean: cuts_stopped+=1
		var result="无伤命中" if clean else "命中前已受伤   提前出刀" if last_claw>=0. else "护盾外命中"
		drill_hint=result+"    起手 %.2f 米"%launch_gap
		drill_until=clock+1.4
	if b.alpha and b.guard_time>0.:
		amount*=Fighter.WARD_RATIO
	if b==player and player.infected:
		if player.veiled>0.: strain.after_damage(self)
	amount=Impact.snapped_damage(amount)
	b.struck()
	if b.infected and amount>0.: b.tagged(amount,crit,(source in Kit.GUNS or source=="bot_round") and origin==Vector3.ZERO)
	var technique=Kit.EDGES[source].effect if is_blade and heavy else ""
	var absorbed=minf(b.shield,amount*(.12 if technique=="bypass" else 1.))
	if absorbed>0:
		b.shield=Impact.snapped_damage(b.shield-absorbed)
		amount=Impact.snapped_damage(amount-absorbed)
		if b.shield<=0:
			sparks(b.position+UP*1.31,Color("88c8ff"))
			if (a==player and not is_blade) or b==player: sfx.play("shield",.65)
	var dealt=ceili(Impact.snapped_damage(absorbed+minf(amount,b.hp)))
	a.stats[2]+=dealt
	b.hp=maxf(0.,Impact.snapped_damage(b.hp-amount))
	b.hurt=1.
	Valor.hero_contact(self,a,b,dealt,(heavy and is_blade) or source=="hero_cut",source=="hero_knife")
	if b==player:
		if duel and rush_drill: last_claw=clock
		sfx.play("hurt")
		harm_time=.66
		var dir=cam.to_local(a.position)
		harm_angle=atan2(dir.x,-dir.z)
	if a==player:
		var fresh=hit_time<.24999
		hit_time=.25
		hit_armor=absorbed>0.
		hit_crit=crit
		hit_fatal=b.hp<=0
		last_damage=dealt
		if volley!=null: volley.record(dealt,hit_fatal,crit,hit_armor)
		if b.infected:
			skills.landed(self,credit,dealt,crit,b.hp<=0,source!="heat")
		if source in Kit.GUNS or mounted_cut:
			var weight=1.48 if mounted_cut else 1.24 if hit_fatal else 1. if crit else .68 if hit_armor else .46
			impact_weight=weight if fresh else maxf(impact_weight,weight)
			impact_pulse=.134
		if fresh and not is_blade and not mounted_cut and not hit_fatal:
			sfx.play("headshot" if crit else "hit",.72 if crit else .63,0.,1.25 if hit_armor else 1.)
	if b.hp>0: return
	if b.infected:
		if intercept.active: intercept.stop(self,b)
		if b.alpha and not duel:
			b.shield=0.
			b.guard_time=0.
			b.run_time=0.
		b.eliminated=not duel and not practice and not strain.trial and knife_credit and b.injection<=0.
		b.antidote=0.
		b.respawn=maxf(respawn_delay,b.injection+.2)
		if b.eliminated:
			b.velocity=Vector3.ZERO
			b.collision_layer=0
			if b==player:
				fire=false
				zoom=false
				watch_next(1)
		if b==player:
			strain.cancel(self)
			edge.pending=0
			sfx.cancel_charge()
			missiles.primed=false
			windup=0.
			serum=0.
		a.stats[0]+=1
		if mounted_cut and a!=player: a.tactics.slays+=1
		if knife_credit: b.react_to_blade(mounted_cut or heavy or source=="hero_cut")
		var bayonet_head=mounted_cut and crit and Kit.ALT.get(credit)=="bayonet"
		_report(a,b,credit,"斩杀" if knife_credit else "爆头" if crit else "击杀",bayonet_head)
		if a==player:
			if source=="jade": mag[1]=mini(stock[1],mag[1]+5)
			if knife_credit:
				knife_kills+=1
				blade_streak+=1
				slash_time=clock
				if source=="thunder": player.hp=minf(player.hp+25.,player.max_hp)
			var label="斩杀" if knife_credit else "爆头" if crit else "爆破" if source=="grenade" else "击杀"
			var via=item_id if item_id!="" else credit
			if source=="cyclone": label="烈风"
			if source=="mounted" and not mounted_cut: label=Kit.ENTRIES[via].action if via in Kit.ENTRIES else "近战"
			reward(label,via if via in Kit.LABELS else weapon_id(),crit,knife_credit,bayonet_head)
	else:
		if intercept.active:
			intercept.defeated(self,a,b)
			return
		if duel and b==player:
			if circuit.active:
				defeats+=1
				circuit.lose(self,"被变异体追上")
				return
			_lost_post(a)
			return
		_report(a,b,"spore" if source=="spore" else "claws","感染")
		b.change(true)
		# Commit the AI decision against the health at contact, before the infection heal.
		if source!="claws": a.earn_antidote()
		a.confirm_infection()
		if not a.alpha: a.hp=a.max_hp
		a.stats[1]+=1
		Valor.infection(self)
		if a==player:
			reward("感染",source if source=="spore" else "claws")

# Snapshot both teams at impact. Victims can change sides immediately,
# and a new weapon or respawn should never rewrite an earlier event.
func _report(a,b,item,action,bayonet_head=false):
	if duel or practice: return
	if a==player: return
	var count=round_chain(a)+1
	chains[a.id]=count
	if item=="hero_cut": item="claymore"
	elif item not in ["claws","spore"] and item not in Kit.LABELS: item=a.gun
	reports.push_front({"at":clock,"killer":a.title,"victim":b.title,"infected":a.infected,
		"mine":b==player,"id":item,"combo":count,"action":action,"bayonet_head":bayonet_head})
	if reports.size()>4: reports.pop_back()

func round_chain(actor)->int:
	return combo if actor==player else chains.get(actor.id,0)

func stamp_age() -> float:
	# Six 60 Hz ticks may undershoot the exact audio cue by a few ulps.
	var age=clock-slash_time-Blade.STAMP_DELAY
	if state=="end": age+=maxf(0.,t-end_at)
	return 0. if absf(age)<1.e-8 else age

func finishing():
	if state!="end": return false
	if clock-slash_time<.35 and stamp_age()<preload("res://slash.gd").DURATION: return true
	return hud.Medal.active(self) and clock-last_kill<.35 and hud.Medal.age(self)<hud.Medal.lifetime(feed[0].combo)

func reward(action,via,critical=false,blade_finish=false,bayonet_head=false):
	combo+=1
	var simultaneous=absf(clock-last_kill)<.05
	last_kill=clock
	if not duel and not practice: sfx.announce(combo,action)
	# The personal ribbon is independent of the four teammate rows.
	feed=[{"action":action,"id":via,"at":clock,"combo":combo,"infected":player.infected,"bayonet_head":bayonet_head}]
	if not blade_finish and not simultaneous: sfx.confirm(combo,critical,player.infected)

func _visual(mesh_instance,position_arg,color):
	var obj=MeshInstance3D.new()
	obj.mesh=mesh_instance
	var material=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color=color
	obj.material_override=material
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.position=position_arg
	add_child(obj)
	return obj

func trail(a,b,color,w,life=.043):
	var line=BoxMesh.new()
	line.size=Vector3(w,w,a.distance_to(b))
	var obj=_visual(line,(a+b)*.5,color)
	if a.distance_to(b)>.01: obj.look_at(b,Vector3.RIGHT if absf(a.direction_to(b).y)>.989 else UP)
	FX.append({"node":obj,"vel":Vector3.ZERO,"end":clock+life})

func sparks(pos,color):
	for i in 6:
		var cube=BoxMesh.new()
		cube.size=Vector3.ONE*randf_range(.025,.069)
		var obj=_visual(cube,pos,color)
		var vel=Vector3(randf_range(-1.8,1.8),randf_range(-1.,2.),randf_range(-1.8,1.8))
		FX.append({"node":obj,"vel":vel,"end":clock+randf_range(.09,.25)})

const FieldSupply=preload("res://supply_kit.gd")

func spawn_ammo(pos):
	supply.append(FieldSupply.create(self,pos))

func _update_items(dt):
	cache.tick(self,dt)
	steps.tick(self,dt)
	ordnance.tick(self,dt)
	missiles.tick(self,dt)
	skill_stage.tick(self)
	for i in range(FX.size()-1,-1,-1):
		var fx=FX[i]
		if fx.end<=clock:
			fx.node.queue_free()
			FX.remove_at(i)
		elif fx.has("wave"): strain.wave(fx,clock)
		elif fx.has("burst_start"): Blast.move(fx,clock)
		elif fx.has("boot"):
			fx.node.visible=not player.infected and not player.hero
			fx.node.transparency=1.-smoothstep(0.,.68,fx.end-clock)
		elif fx.has("trace"): continue
		elif fx.has("shine") or fx.has("foil"):
			Gilding.move(fx,clock,dt)
		elif fx.has("burst"):
			var remaining=(fx.end-clock)/BURST_LIFE
			fx.node.modulate.a=remaining*remaining
			fx.node.scale=Vector3.ONE*(1.+.64*(1.-remaining))
		elif not fx.vel.is_zero_approx():
			fx.vel.y-=dt*9.8
			fx.node.position+=fx.vel*dt
	for item in supply:
		if not FieldSupply.tick(self,item,dt): continue
		if (not player.hero and (short_on_ammo() or grenades==0 or pouch==0)) or player.hp<player.max_hp:
			item.delay=19.
			item.node.visible=false
			if not player.hero:
				full_ammo()
				grenades=1
				pouch=1
			player.hp=minf(player.max_hp,player.hp+(480. if player.hero and not duel else 32.))
			sfx.play("ammo")
			tell("补给   恢复生命" if player.hero else "补给   弹匣与备弹已补满  ·  恢复生命",1.25)
