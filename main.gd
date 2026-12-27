extends Node3D

const Depot=preload("res://depot.gd")
const Fort=preload("res://fort.gd")
const Fighter=preload("res://fighter.gd")
const Character=preload("res://characters.gd")
const Equipment=preload("res://arsenal.gd")
const UP=Vector3.UP
const WEAPONS=["rifle","pistol","knife","claws"]
const NAMES=["你","夜鹰","小北","北风","隼","铁卫","灰狼","赤狐","闪电","岩羊","飞鱼","云雀"]
const POSTS=[
	Vector3(.2,0,13),Vector3(-6,0,10),Vector3(-8.35,3.25,4),Vector3(11,2.6,4),
	Vector3(1,2.35,-16),Vector3(-1,0,-20),Vector3(5.15,4.65,-2.2),Vector3(-4.6,4.65,-2.45),
	Vector3(5,0,8),Vector3(16.5,0,-12),Vector3(3,0,-2),Vector3(-12,0,-11)]
const START=[
	Vector3(.3,.04,13.8),Vector3(-5,0,12),Vector3(-9,0,14.5),Vector3(13,0,12.6),
	Vector3(9,0,-13),Vector3(-6,0,-12),Vector3(12,0,14),Vector3(-7,0,16),
	Vector3(4,0,11),Vector3(18,0,-10),Vector3(3,0,-3),Vector3(-10,0,-11)]
const RESERVES=[Vector3(-20,0,2),Vector3(19,0,17),Vector3(2,0,-21),Vector3(4,0,18),Vector3(3,0,-2),Vector3(-13,0,-18),Vector3(20,0,-10)]
const STOCK=[36,14]
const DURATION=75.
const respawn_delay=4.
var map
var depot=true
var practice=false
var drill=0
var progress=0
var landed=0.
var map_title:String:
	get: return "沙港货场" if depot else "日灼要塞"
var cam=Camera3D.new()
var arms=Equipment.new()
var sfx=preload("res://sfx.gd").new()
var hud=preload("res://hud.gd").new()
var player
var fighters=[]
var gallery=[]
var t=0.
var clock=0.
var phased=false
var countdown=7.
var remain=DURATION
var finale=false
var state="menu"
var panel=""
var ultimate=true
var humans=12
var mutants=0
var mag=[36,14]
var reserve=[252,98]
var primary="carbine"
var initial_team=0  # Human, initial infected, or random.
var weapon=0
var previous=2
var heavy=false
var melee_length=.36
var windup=0.
var cure_time=0.
var combo=0
var last_kill=-10.
var warning=false
var ads=0.
var reload_time=0.
var reload_max=1.42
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
var zoom=false
var hit_time=0.
var hit_crit=false
var hit_fatal=false
var last_damage=0
var harm_angle=0.
var harm_time=0.
var toasts=[]
var announcement=""
var announce_time=0.
var feed=[]
var FX=[]
var supply=[]
var serum=0.
var cured=false
var win=false
var human_win=false
var survival=0.
var bot_audio=0.
var boost=0.
var sensitivity=1.0
var volume=.72
var fullscreen=false
var quality=true
var reticle=0
var scores=false
var font=preload("res://display.ttf")
var options=ConfigFile.new()

func _ready():
	randomize()
	DisplayServer.window_set_min_size(Vector2i(900,540))
	add_child(cam)
	cam.near=.025
	cam.far=165.
	cam.add_child(arms)
	add_child(sfx)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(hud)
	hud.init(self)
	if options.load("user://prefs.cfg")==OK:
		sensitivity=options.get_value("aim","speed",1.)
		volume=options.get_value("audio","effects",.72)
		quality=options.get_value("display","shadows",true)
		fullscreen=options.get_value("display","fullscreen",false)
		reticle=options.get_value("aim","color",0)
		ultimate=options.get_value("game","ultimate",true)
		primary=options.get_value("game","primary","carbine")
		initial_team=options.get_value("game","team",0)
		depot=options.get_value("game","depot",true)
	change_map(depot)
	apply_options()
	for i in 3:
		var actor=Character.new()
		add_child(actor)
		actor.rotation.y=PI+[-.13,.25,.75][i]
		actor.setup("alpha" if i==0 else "mutant",i)
		gallery.append(actor)
	go_menu()

func change_map(use_depot:bool):
	if map and depot==use_depot: return
	if map:
		remove_child(map)
		map.queue_free()
	depot=use_depot
	map=Depot.new() if depot else Fort.new()
	add_child(map)
	map.sun.shadow_enabled=quality
	if not gallery.is_empty(): go_menu()

func apply_options():
	map.sun.shadow_enabled=quality
	get_viewport().msaa_3d=Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,.0001)))
	AudioServer.set_bus_mute(0,volume<=0.)
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	options.set_value("aim","speed",sensitivity)
	options.set_value("aim","color",reticle)
	options.set_value("display","shadows",quality)
	options.set_value("display","fullscreen",fullscreen)
	options.set_value("audio","effects",volume)
	options.set_value("game","ultimate",ultimate)
	options.set_value("game","primary",primary)
	options.set_value("game","team",initial_team)
	options.set_value("game","depot",depot)
	options.save("user://prefs.cfg")

func cleanup():
	for f in fighters: f.queue_free()
	fighters.clear()
	player=null
	for i in FX: i.node.queue_free()
	FX.clear()
	for i in supply: i.node.queue_free()
	supply.clear()
	toasts.clear()
	feed.clear()

func go_menu():
	state="menu"
	panel=""
	_input_mode(false)
	cleanup()
	practice=false
	arms.position=Vector3.ZERO
	var poses=[Vector3(-.74,0,9.66),Vector3(5.68,0,-2.95),Vector3(7.14,1.75,5.10)]
	if depot: poses=[Vector3(-2.39,0,17.5),Vector3(3.54,0,11.8),Vector3(.24,2.44,14.75)]
	for i in gallery.size(): gallery[i].position=poses[i]
	cam.position=Vector3(-2.3,1.15,21.24) if depot else Vector3(-.65,1.15,13.4)
	cam.rotation=Vector3(.143,0,0)
	cam.fov=61
	arms.visible=true
	for actor in gallery: actor.visible=true

func start(training:bool=false,route:int=0):
	if training and not depot: change_map(true)
	var training_weapon=weapon if practice else 2
	practice=training
	drill=route
	progress=0
	landed=0.
	bob=0.
	cleanup()
	for actor in gallery: actor.visible=false
	clock=0.
	remain=DURATION
	phased=false
	countdown=0. if practice else 7.
	finale=false
	warning=false
	combo=0
	last_kill=-10.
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
	var starts=Depot.START if depot else START
	var posts=Depot.POSTS if depot else POSTS
	for i in range(1 if practice else NAMES.size()):
		var f=Fighter.new()
		add_child(f)
		fighters.append(f)
		if i==0: player=f
		var spawn=Depot.DRILLS[drill].start if practice else starts[i]
		f.init(self,i,NAMES[i],spawn,posts[i])
	var ammo=Depot.AMMO if depot else [Vector3(1,0,7),Vector3(-9.45,3.25,6.3),Vector3(2.15,4.65,-3.12),Vector3(-2,2.35,-16),Vector3(-17,0,-2),Vector3(18.7,0,3.3)]
	if not practice:
		for pos in ammo: spawn_ammo(pos)
	else:
		weapon=training_weapon
		previous=0 if weapon==2 else 2
		pitch=-.09
	humans=fighters.size()
	mutants=0
	_input_mode(true)
	if not practice: sfx.play("start")
	_camera(0.)

func _input_mode(capture):
	fire=false
	zoom=false
	scores=false
	jumping=false
	# Window systems can report the pointer warp to the centre as real motion.
	# Filter the initial capture only. T / Y never recapture a locked cursor.
	if capture and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		mouse_capture_frame=Engine.get_process_frames()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE

func pause():
	state="paused"
	panel=""
	_input_mode(false)

func resume():
	state="active"
	panel=""
	_input_mode(true)

func on_change():
	weapon=3 if player.infected else 0
	previous=2
	cure_time=0.
	heavy=false
	combo=0
	zoom=false
	mag=STOCK.duplicate()
	reserve=[252,98]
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
		if player.infected: tell("已变异   靠近人类并挥爪感染",3.)

func tell(msg:String,seconds:float=1.95):
	announcement=msg
	announce_time=seconds

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="active": pause()

func _input(event):
	if event is InputEventKey and event.keycode==KEY_TAB:
		scores=event.pressed
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F11:
				fullscreen=not fullscreen
				apply_options()
				return
			KEY_ESCAPE:
				if panel!="": panel=""
				elif state=="active": pause()
				elif state=="paused": resume()
				elif state=="end": go_menu()
				return
			KEY_ENTER,KEY_KP_ENTER:
				if panel!="": panel=""
				elif state=="menu" or state=="end": start()
				elif state=="paused": resume()
				return
	if state!="active":
		hud.menu_input(event)
		return
	if event is InputEventMouseMotion:
		if Engine.get_process_frames()-mouse_capture_frame<=2: return
		var f=.0022*sensitivity*(1.-ads*.4)
		yaw-=event.screen_relative.x*f
		pitch=clampf(pitch-event.screen_relative.y*f,-1.46,1.46)
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT: fire=event.pressed
		if event.button_index==MOUSE_BUTTON_RIGHT: zoom=event.pressed
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			select_weapon(posmod(weapon+(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1),3))
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_T:
				if practice: start(true,drill)
			KEY_Y:
				if practice: start(true,(drill+1)%Depot.DRILLS.size())
			KEY_R: reload_gun()
			KEY_1: select_weapon(0)
			KEY_2: select_weapon(1)
			KEY_3: select_weapon(2)
			KEY_Q: select_weapon(previous)
			KEY_SPACE: jumping=true
			KEY_F: power()
			KEY_E: use_action()

func select_weapon(slot:int):
	if player.infected or slot==weapon: return
	previous=weapon
	weapon=slot
	heavy=false
	zoom=false
	ads=0.
	reload_time=0.
	recoil=0.
	melee=0.
	windup=0.
	shoot_time=.11 if weapon==2 else .165
	sfx.play("select",.55)

func reload_gun():
	if weapon>1 or reload_time>0 or mag[weapon]>=STOCK[weapon] or reserve[weapon]==0: return
	reload_max=1.42 if weapon==0 else 1.12
	if player.hero or boost>0: reload_max*=.65
	reload_time=reload_max
	sfx.play("reload",.7)

func power():
	if player.special>0 or player.respawn>0 or cure_time>0: return
	if player.infected:
		player.run_time=3.2
		player.special=12
		sfx.play("dash")
		tell("疾袭   移速提升",1.25)
	else:
		player.special=22
		boost=5.5
		sfx.play("heal")
		player.hp=minf(player.max_hp,player.hp+45)
		tell("战斗强化   治疗并提升射速",1.6)

func use_action():
	if player.respawn>0: return
	if finale and not player.ascended:
		player.evolve()
		tell("母体狂化   生命与爪击强化" if player.infected else "英雄觉醒   射击与刀锋强化")
	elif serum>0 and not cured and player.infected and cure_time<=0.:
		cure_time=2.
		serum=0.
		player.run_time=0.
		windup=0.
		sfx.play("heal",.62)

func _process(dt):
	t+=dt
	if state=="menu":
		cam.rotation.y=sin(t*.24)*.011
		for i in gallery.size():
			gallery[i].animate(i*.8+.38+.021*sin(t*1.65+i),.98,.27 if i==0 else .0,0,0)
		arms.update_view(t,dt,primary,0,0,0,0,0,0)
	elif state=="active":
		for f in fighters: f.draw_actor(clock)
		_camera(dt)
	hud.queue_redraw()

func _camera(dt:float):
	var movement=clampf((player.velocity*Vector3(1,0,1)).length()*.21,0.,1.)
	var target=player.position+UP*(1.59 if not player.infected else 1.64)
	target.y-=player.tuck_ratio*Fighter.TUCK_HEIGHT+player.landing_impact*.053
	arms.position.y=-.019*player.landing_impact-.01*player.tuck_ratio
	arms.visible=player.respawn<=0
	if player.respawn>0: target.y-=.97
	if not is_zero_approx(dt):
		if player.has_footing(): bob+=movement*dt*(10.+sprint*3.)
		target.y+=sin(bob)*.025*movement*(1.-ads)
	var shake=kick*(.016 if weapon==0 and primary=="carbine" else .010)*(.45 if ads>.5 else 1.)
	cam.position=target
	cam.rotation=Vector3(pitch+shake,yaw,-.018*player.hurt+sin(bob*.5)*.006*movement*(1.-ads))
	cam.fov=lerpf(67.,46.,ads)+sprint*4.0+(3.6 if player.run_time>0 else 0.)
	arms.update_view(clock,dt,primary if weapon==0 else WEAPONS[weapon],movement,ads,1.-reload_time/reload_max if reload_time>0 else 0.,recoil,1.-melee/melee_length if melee>0 else 0.,sprint,heavy)

func _physics_process(dt):
	if state!="active": return
	clock+=dt
	if practice:
		player.tick(dt)
		_local(dt)
		_update_items(dt)
		_check_drill()
		return
	if not phased:
		var before=ceili(countdown)
		countdown-=dt
		if countdown<=0:
			phased=true
			var as_alpha=initial_team==1 or (initial_team==2 and randf()<1./6.)
			fighters[10].change(true,true)
			if as_alpha: player.change(true,true)
			else: fighters[[5,9,11].pick_random()].change(true,true)
			sfx.play("roar")
			tell("你是母体   按 F 加速追击" if as_alpha else "变异爆发   守住阵地",2.1)
		elif ceili(countdown)<before: sfx.play("tick",.6)
	else:
		remain-=dt
		if ultimate and not warning and remain<=35.:
			warning=true
			tell("终极时刻即将来临",3.8)
			sfx.play("tick")
		if ultimate and not finale and remain<=30.:
			finale=true
			cure_time=0.
			serum=0.
			announce_time=0.
			sfx.play("transform")
	for f in fighters: f.tick(dt)
	_local(dt)
	_update_items(dt)
	humans=0
	for f in fighters:
		if not f.infected: humans+=1
	mutants=fighters.size()-humans
	if humans==0 or remain<=0:
		human_win=humans>0
		win=human_win!=player.infected
		state="end"
		sfx.play("win" if win else "lose")
		_input_mode(false)

func _check_drill():
	if not player.has_footing(): return
	var pos=player.position
	landed=maxf(0.,pos.y)
	var route=Depot.DRILLS[drill]
	if progress==route.heights.size(): return
	if landed<.1:
		progress=0
		return
	if absf(landed-route.heights[progress])>.06: return
	if absf(pos.x-route.start.x)>1.63: return
	if absf(pos.z-route.centers[progress])>3.1: return
	progress+=1
	sfx.play("ammo" if progress==route.heights.size() else "tick",.38)

func _local(dt):
	announce_time=maxf(0.,announce_time-dt)
	hit_time=maxf(0.,hit_time-dt)
	harm_time=maxf(0.,harm_time-dt)
	serum=maxf(0.,serum-dt)
	boost=maxf(0.,boost-dt)
	bot_audio-=dt
	if player.respawn>0: return
	if cure_time>0:
		cure_time=maxf(0.,cure_time-dt)
		if cure_time<=0:
			cured=true
			player.change(false)
			tell("血清已生效   回归人类")
			sfx.play("heal")
	var sideways=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var forward=float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	var dir=Vector3(sideways,0,forward).normalized().rotated(UP,yaw)
	var running=Input.is_key_pressed(KEY_SHIFT) and dir.length_squared()>0 and not fire and not zoom
	sprint=move_toward(sprint,1. if running else 0.,dt*5.)
	ads=move_toward(ads,1. if zoom and weapon<2 and reload_time<=0 else 0.,dt*6.)
	var speed=[4.92,5.55,6.28,6.4][weapon]*(1.+sprint*.38)*(1.-ads*.4)
	if player.run_time>0: speed*=1.55
	if cure_time>0: speed*=.35
	var grounded=player.has_footing()
	player.simulate(dt,dir,speed,jumping or Input.is_physical_key_pressed(KEY_SPACE),Input.is_physical_key_pressed(KEY_CTRL))
	if not grounded and player.has_footing() and player.landing_impact>.05:
		player.step_time=.19
		sfx.play("step",.26+player.landing_impact*.58)
	jumping=false
	player.step_time-=dt
	if player.has_footing() and dir.length()>0 and player.step_time<=0:
		player.step_time=.36-sprint*.114
		sfx.play("step",.24)
	recoil=maxf(0.,recoil-dt*7.6)
	kick=move_toward(kick,0,dt*6)
	shoot_time-=dt
	melee=maxf(0,melee-dt)
	if windup>0:
		windup=maxf(0.,windup-dt)
		if windup<=0: _contact()
	if reload_time>0:
		reload_time=maxf(0,reload_time-dt)
		if reload_time==0:
			var n=mini(STOCK[weapon]-mag[weapon],reserve[weapon])
			reserve[weapon]-=n
			mag[weapon]+=n
	elif (fire or (zoom and weapon>=2)) and shoot_time<=0 and cure_time<=0:
		if weapon>=2: swipe(zoom)
		elif mag[weapon]>0: shoot()
		else: reload_gun()

func ray(a:Vector3,b:Vector3):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func clear(a:Vector3,b:Vector3):
	return ray(a,b).is_empty()

func spawn_for(f):
	var best=-INF
	var points=Depot.RESERVES if depot else RESERVES
	var choice=points.front()
	for p in points:
		var score=32.
		for other in fighters:
			if other==f or other.infected or other.respawn>0: continue
			score=minf(score,other.position.distance_to(p))
		score=minf(score,13.)+randf()*4.
		if score>best:
			best=score
			choice=p
	return choice+UP*.08

func torso_hit(from:Vector3,end:Vector3,feet:Vector3,size:float):
	# Geometry3D cylinders are Z-aligned. Swap Y and Z for upright actors.
	var center=feet+UP*.77*size
	var a=from-center
	var b=end-center
	var contact=Geometry3D.segment_intersects_cylinder(Vector3(a.x,a.z,a.y),Vector3(b.x,b.z,b.y),1.54*size,.425*size)
	if contact.size():
		var p=contact[0]
		contact[0]=Vector3(p.x,p.z,p.y)+center
	return contact

func shoot():
	mag[weapon]-=1
	var wood=weapon==0 and primary=="carbine"
	sfx.play(primary if weapon==0 else WEAPONS[weapon],.72)
	shoot_time=((.108 if wood else .086) if weapon==0 else .215)*(.78 if boost>0 or player.hero else 1.)
	recoil=1.
	var jitter=(.001+kick*(.0085 if wood else .005)+sprint*.009)*(1.-.87*ads)
	var from=cam.position
	var dir=(cam.global_basis*Vector3(randf_range(-jitter,jitter),randf_range(-jitter,jitter),-1)).normalized()
	kick=minf(1.42,kick+(.98 if wood else .77))
	var end=from+dir*80.
	var wall=ray(from,end)
	if wall: end=wall.position
	var best=from.distance_to(end)
	var found
	var crit=false
	for f in fighters:
		if not f.infected or f.respawn>0: continue
		var size=1.13 if f.alpha else 1.
		var face=f.position+(UP*1.65-f.basis.z*.24)*size
		var passby=Geometry3D.segment_intersects_sphere(from,end,face,.314*size)
		var head=not passby.is_empty()
		if not head:
			passby=torso_hit(from,end,f.position,size)
		if passby.size() and from.distance_to(passby[0])<best:
			best=from.distance_to(passby[0])
			found=f
			crit=head
	if found!=null:
		end=from+dir*best
		var power_hit=((98. if wood else 78.) if weapon==0 else 130.)*(2.3 if crit else 1.)*(1.78 if player.hero else 1.)
		strike(player,found,power_hit,crit)
		sparks(end,Color("91ceff") if found.shield>0 else Color("ff5636"))
	elif wall: sparks(end,Color("ffd68e"))
	if ads<.8: trail(from+cam.global_basis*Vector3(.123,-.12,-.83),end,Color("ffe599"),.012)

func swipe(strong:bool=false):
	heavy=strong
	shoot_time=(.81 if heavy else .41) * (.85 if player.ascended else 1.)
	melee_length=.54 if heavy else .32
	melee=melee_length
	sfx.play("heavy" if heavy else ("claw" if player.infected else "slash"))
	windup=.203 if heavy else .078

func _contact():
	var reach=(2.78 if heavy else 2.38)+(.47 if player.ascended else 0.)
	var damage=(150. if player.alpha else 104.) if player.infected else (895. if player.hero else 430.)
	if player.infected and player.ascended: damage*=1.4
	if heavy: damage*=2.05
	for f in fighters:
		if f.infected==player.infected or f.respawn>0: continue
		var delta=f.position+UP*1.2-cam.position
		if delta.length()<reach and delta.normalized().dot(-cam.basis.z)>(.72 if heavy else .47) and clear(cam.position,f.position+UP*1.2):
			strike(player,f,damage,false)
			sparks(f.position+UP*1.22,Color("ff6138"))

func bot_shot(a,b,dist):
	var startpos=a.position-a.basis.z*.69+UP*1.41
	var target=b.position+UP*1.29
	var success=randf()<clampf(.80-.023*dist,.23,.75)
	if success:
		strike(a,b,(53. if a.hero else 34.),false)
	else: target+=Vector3(randf_range(-.9,.9),randf_range(-.73,1.05),randf_range(-.5,.5))
	trail(startpos,target,Color("ffde80"),.018)
	var offset=cam.to_local(a.position)
	if bot_audio<=0 and offset.length()<17:
		sfx.play("distant",.26*(1.-offset.length()/21.),clampf(offset.x/8.,-1,1))
		bot_audio=.11

func strike(a,b,amount:float,crit:bool):
	if b.protection>0 or b.respawn>0 or b.infected==a.infected: return
	b.safe_time=0.
	var absorbed=minf(b.shield,amount)
	if absorbed>0:
		b.shield-=absorbed
		amount-=absorbed
		if b.shield<=0:
			sparks(b.position+UP*1.31,Color("88c8ff"))
			if a==player or b==player: sfx.play("shield",.65)
	var dealt=ceili(absorbed+minf(amount,b.hp))
	a.stats[2]+=dealt
	b.hp=maxf(0.,b.hp-amount)
	b.hurt=1.
	if b.infected and b.shield<=0:
		var impulse=1.05
		if a==player:
			impulse=[4.42 if primary=="carbine" else 3.55,5.1,8.2 if heavy else 5.2,0.][weapon]
			if crit: impulse*=1.28
		var outward=((b.position-a.position)*Vector3(1,0,1)).normalized()
		b.push=(b.push+outward*impulse).limit_length(8.6)
	if b==player:
		sfx.play("hurt")
		harm_time=.66
		var dir=cam.to_local(a.position)
		harm_angle=atan2(dir.x,-dir.z)
	if a==player:
		hit_time=.25
		hit_crit=crit
		hit_fatal=b.hp<=0
		last_damage=dealt
		sfx.play("kill" if hit_fatal else ("headshot" if crit else "hit"),.61)
	if b.hp>0: return
	if b.infected:
		b.respawn=respawn_delay
		if b==player:
			windup=0.
			serum=0.
			cure_time=0.
		a.stats[0]+=1
		if a==player: reward("爆头击杀" if crit else ("近战击杀" if weapon==2 else "击杀"),b.title)
	else:
		b.change(true)
		a.stats[1]+=1
		if a==player:
			reward("感染",b.title)
			player.hp=minf(player.max_hp,player.hp+210.)
			if ultimate and not finale and not cured and not player.alpha: serum=10.
	feed.push_front([a.title,b.title,a.infected,clock+4.1])
	if feed.size()>4: feed.pop_back()

func reward(action,victim):
	combo=combo+1 if clock-last_kill<4.2 else 1
	last_kill=clock
	var lead=(str(combo)+" 连击   ") if combo>1 else ""
	toasts.push_front([lead+action+"   "+victim,clock+1.54])
	if toasts.size()>3: toasts.pop_back()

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

func trail(a,b,color,w):
	var line=BoxMesh.new()
	line.size=Vector3(w,w,a.distance_to(b))
	var obj=_visual(line,(a+b)*.5,color)
	if a.distance_to(b)>.01: obj.look_at(b,UP)
	FX.append({"node":obj,"vel":Vector3.ZERO,"end":clock+.043})

func sparks(pos,color):
	for i in 6:
		var cube=BoxMesh.new()
		cube.size=Vector3.ONE*randf_range(.025,.069)
		var obj=_visual(cube,pos,color)
		var vel=Vector3(randf_range(-1.8,1.8),randf_range(-1.,2.),randf_range(-1.8,1.8))
		FX.append({"node":obj,"vel":vel,"end":clock+randf_range(.09,.25)})

func spawn_ammo(pos):
	var core=BoxMesh.new()
	core.size=Vector3(.71,.4,.47)
	var box=_visual(core,pos+UP*.39,Color("374239"))
	for i in 2:
		var beam=BoxMesh.new()
		beam.size=Vector3(.054,.41,.482)
		var strap=_visual(beam,box.position+Vector3.RIGHT*(i-.5)*.54,Color("93cb82"))
		strap.reparent(box)
	for face in [-1,1]:
		for i in 2:
			var mark=BoxMesh.new()
			mark.size=Vector3(.23,.07,.01) if i==0 else Vector3(.07,.23,.01)
			var piece=_visual(mark,box.position+Vector3.BACK*face*.239,Color("c6ff99"))
			piece.reparent(box)
	var lid=BoxMesh.new()
	lid.size=Vector3(.73,.065,.5)
	var cap=_visual(lid,box.position+UP*.144,Color("606f51"))
	cap.reparent(box)
	supply.append({"node":box,"pos":pos,"delay":0.})

func _update_items(dt):
	for i in range(FX.size()-1,-1,-1):
		var fx=FX[i]
		if fx.end<=clock:
			fx.node.queue_free()
			FX.remove_at(i)
		elif not fx.vel.is_zero_approx():
			fx.vel.y-=dt*9.8
			fx.node.position+=fx.vel*dt
	for item in supply:
		item.delay=maxf(0.,item.delay-dt)
		item.node.visible=item.delay<=0.
		if not item.node.visible: continue
		item.node.position.y=item.pos.y+.36+sin(t*2.)*.063
		item.node.rotation.y+=dt*.76
		if not player.infected and player.position.distance_to(item.pos)<1.45 and (reserve[0]<252 or reserve[1]<98 or player.hp<player.max_hp):
			item.delay=19.
			reserve=[252,98]
			player.hp=minf(player.max_hp,player.hp+32)
			sfx.play("ammo")
			tell("补给   弹药装满  ·  恢复生命",1.25)
