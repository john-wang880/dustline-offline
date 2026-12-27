extends Node3D

const Fighter=preload("res://fighter.gd")
const Character=preload("res://characters.gd")
const Equipment=preload("res://arsenal.gd")
const UP=Vector3.UP
const WEAPONS=["rifle","pistol","knife","claws"]
const NAMES=["你","夜鹰","小北","北风","隼","铁卫","灰狼","赤狐","闪电","岩羊","飞鱼","云雀"]
const POSTS=[
	Vector3(.2,0,13),Vector3(-6,0,10),Vector3(-8.35,3.25,4),Vector3(11,2.6,4),
	Vector3(1,2.35,-16),Vector3(-1,0,-20),Vector3(10.7,2.6,-1.25),Vector3(-8.2,3.25,-1.6),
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
var weapon=0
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
	map=preload("res://fort.gd").new()
	add_child(map)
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
	apply_options()
	for i in 3:
		var actor=Character.new()
		add_child(actor)
		actor.position=[Vector3(-.74,0,9.66),Vector3(5.68,0,-2.95),Vector3(7.14,1.75,5.10)][i]
		actor.rotation.y=PI+[-.13,.25,.75][i]
		actor.setup("alpha" if i==0 else "mutant",i)
		gallery.append(actor)
	go_menu()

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
	cam.position=Vector3(-.65,1.15,13.4)
	cam.rotation=Vector3(.143,0,0)
	cam.fov=61
	arms.visible=true
	for actor in gallery: actor.visible=true

func start():
	cleanup()
	for actor in gallery: actor.visible=false
	clock=0.
	remain=DURATION
	phased=false
	countdown=7.
	finale=false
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
	for i in NAMES.size():
		var f=Fighter.new()
		add_child(f)
		fighters.append(f)
		if i==0: player=f
		f.init(self,i,NAMES[i],START[i],POSTS[i])
	for pos in [Vector3(1,0,7),Vector3(-9.45,3.25,6.3),Vector3(11.2,2.6,-.7),Vector3(-2,2.35,-16),Vector3(-15,0,-2),Vector3(18.7,0,3.3)]:
		spawn_ammo(pos)
	humans=fighters.size()
	mutants=0
	_input_mode(true)
	sfx.play("start")
	_camera(0.)

func _input_mode(capture):
	fire=false
	zoom=false
	scores=false
	jumping=false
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
	mag=STOCK.duplicate()
	reserve=[252,98]
	shoot_time=.18
	melee=0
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
			KEY_R: reload_gun()
			KEY_1: select_weapon(0)
			KEY_2: select_weapon(1)
			KEY_3: select_weapon(2)
			KEY_Q: select_weapon(1 if weapon==0 else 0)
			KEY_SPACE: jumping=true
			KEY_F: power()
			KEY_E: cure()

func select_weapon(slot:int):
	if player.infected or slot==weapon: return
	weapon=slot
	reload_time=0.
	recoil=0.
	melee=0.
	shoot_time=.23
	sfx.play("select",.55)

func reload_gun():
	if weapon>1 or reload_time>0 or mag[weapon]>=STOCK[weapon] or reserve[weapon]==0: return
	reload_max=1.42 if weapon==0 else 1.12
	if player.hero or boost>0: reload_max*=.65
	reload_time=reload_max
	sfx.play("reload",.7)

func power():
	if player.special>0 or player.respawn>0: return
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

func cure():
	if serum>0 and player.infected and not cured and player.respawn<=0 and not finale:
		cured=true
		player.change(false)
		tell("血清已生效   回归人类")
		sfx.play("heal")

func _process(dt):
	t+=dt
	if state=="menu":
		cam.rotation.y=sin(t*.24)*.011
		for i in gallery.size():
			gallery[i].animate(i*.8+.38+.021*sin(t*1.65+i),.98,.27 if i==0 else .0,0,0)
		arms.update_view(t,dt,"rifle",0,0,0,0,0,0)
	elif state=="active":
		for f in fighters: f.draw_actor(clock)
		_camera(dt)
	hud.queue_redraw()

func _camera(dt:float):
	var movement=clampf((player.velocity*Vector3(1,0,1)).length()*.21,0.,1.)
	var target=player.position+UP*(1.59 if not player.infected else 1.64)
	arms.visible=player.respawn<=0
	if player.respawn>0: target.y-=.97
	if not is_zero_approx(dt):
		bob+=movement*dt*(10.+sprint*3.)
		target.y+=sin(bob)*.025*movement*(1.-ads)
	var shake=kick*.013*(.45 if ads>.5 else 1.)
	cam.position=target
	cam.rotation=Vector3(pitch+shake,yaw,-.018*player.hurt+sin(bob*.5)*.006*movement*(1.-ads))
	cam.fov=lerpf(67.,46.,ads)+sprint*4.0+(3.6 if player.run_time>0 else 0.)
	arms.update_view(clock,dt,WEAPONS[weapon],movement,ads,1.-reload_time/reload_max if reload_time>0 else 0.,recoil,1.-melee/.36 if melee>0 else 0.,sprint)

func _physics_process(dt):
	if state!="active": return
	clock+=dt
	if not phased:
		var before=ceili(countdown)
		countdown-=dt
		if countdown<=0:
			phased=true
			fighters[10].change(true,true)
			fighters[[5,9,11].pick_random()].change(true,true)
			sfx.play("roar")
			tell("变异爆发   守住阵地",2.1)
		elif ceili(countdown)<before: sfx.play("tick",.6)
	else:
		remain-=dt
		if ultimate and not finale and remain<30.:
			finale=true
			for f in fighters:
				if f.respawn<=0: f.change(f.infected,true)
				else: f.alpha=true
			sfx.play("transform")
			tell("终极时刻   "+("母体进化" if player.infected else "全员英雄强化"),3.)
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

func _local(dt):
	announce_time=maxf(0.,announce_time-dt)
	hit_time=maxf(0.,hit_time-dt)
	harm_time=maxf(0.,harm_time-dt)
	serum=maxf(0.,serum-dt)
	boost=maxf(0.,boost-dt)
	bot_audio-=dt
	if player.respawn>0: return
	var sideways=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	var forward=float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	var dir=Vector3(sideways,0,forward).normalized().rotated(UP,yaw)
	var running=Input.is_key_pressed(KEY_SHIFT) and dir.length_squared()>0 and not fire and not zoom
	sprint=move_toward(sprint,1. if running else 0.,dt*5.)
	ads=move_toward(ads,1. if zoom and weapon<2 and reload_time<=0 else 0.,dt*6.)
	var speed=[4.65,5.15,5.65,6.][weapon]*(1.+sprint*.38)*(1.-ads*.4)
	if player.run_time>0: speed*=1.55
	player.simulate(dt,dir,speed,jumping)
	jumping=false
	player.step_time-=dt
	if player.is_on_floor() and dir.length()>0 and player.step_time<=0:
		player.step_time=.36-sprint*.114
		sfx.play("step",.24)
	recoil=maxf(0.,recoil-dt*7.6)
	kick=move_toward(kick,0,dt*6)
	shoot_time-=dt
	melee=maxf(0,melee-dt)
	if reload_time>0:
		reload_time=maxf(0,reload_time-dt)
		if reload_time==0:
			var n=mini(STOCK[weapon]-mag[weapon],reserve[weapon])
			reserve[weapon]-=n
			mag[weapon]+=n
	elif fire and shoot_time<=0:
		if weapon>=2: swipe()
		elif mag[weapon]>0: shoot()
		else: reload_gun()

func ray(a:Vector3,b:Vector3):
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func clear(a:Vector3,b:Vector3):
	return ray(a,b).is_empty()

func spawn_for(f):
	var best=-INF
	var choice=RESERVES.front()
	for p in RESERVES:
		var score=32.
		for other in fighters:
			if other==f or other.infected or other.respawn>0: continue
			score=minf(score,other.position.distance_to(p))
		score=minf(score,13.)+randf()*4.
		if score>best:
			best=score
			choice=p
	return choice+UP*.08

func shoot():
	mag[weapon]-=1
	sfx.play(WEAPONS[weapon],.72)
	shoot_time=(.098 if weapon==0 else .225)*(.78 if boost>0 or player.hero else 1.)
	recoil=1.
	var jitter=(.001+kick*.007+sprint*.008)*(1.-.87*ads)
	var from=cam.position
	var dir=(cam.global_basis*Vector3(randf_range(-jitter,jitter),randf_range(-jitter,jitter),-1)).normalized()
	kick=minf(1.42,kick+.83)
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
			passby=Geometry3D.segment_intersects_cylinder(from-f.position-UP*.77*size,end-f.position-UP*.77*size,1.54*size,.425*size)
			if passby.size(): passby[0]+=f.position+UP*.77*size
		if passby.size() and from.distance_to(passby[0])<best:
			best=from.distance_to(passby[0])
			found=f
			crit=head
	if found!=null:
		end=from+dir*best
		var power_hit=(82. if weapon==0 else 130.)*(2.3 if crit else 1.)*(1.78 if player.hero else 1.)
		strike(player,found,power_hit,crit)
		sparks(end,Color("ff5636"))
	elif wall: sparks(end,Color("ffd68e"))
	if ads<.8: trail(from+cam.global_basis*Vector3(.123,-.12,-.83),end,Color("ffe599"),.012)

func swipe():
	shoot_time=.49 if player.infected else .43
	melee=.36
	sfx.play("slash")
	for f in fighters:
		if f.infected==player.infected or f.respawn>0: continue
		var delta=f.position+UP*1.2-cam.position
		if delta.length()<2.56 and delta.normalized().dot(-cam.basis.z)>.54 and clear(cam.position,f.position+UP*1.2):
			strike(player,f,(165. if player.alpha else 109.) if player.infected else (850. if player.hero else 465.),false)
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
		sfx.play("rifle",.17*(1.-offset.length()/21.),clampf(offset.x/8.,-1,1))
		bot_audio=.11

func strike(a,b,amount:float,crit:bool):
	if b.protection>0 or b.respawn>0 or b.infected==a.infected: return
	var dealt=mini(ceili(amount),ceili(b.hp))
	a.stats[2]+=dealt
	b.hp=maxf(0.,b.hp-amount)
	b.hurt=1.
	if b.infected: b.push+=(b.position-a.position).normalized()*(3.3 if a==player else .64)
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
		a.stats[0]+=1
		if a==player: reward("爆头击杀" if crit else ("近战击杀" if weapon==2 else "击杀"),b.title)
	else:
		b.change(true)
		a.stats[1]+=1
		if a==player:
			reward("感染",b.title)
			player.hp=minf(player.max_hp,player.hp+210.)
			if ultimate and not finale and not cured and not player.alpha: serum=6.
	feed.push_front([a.title,b.title,a.infected,clock+4.1])
	if feed.size()>4: feed.pop_back()

func reward(action,victim):
	toasts.push_front([action+"   "+victim,clock+1.54])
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
	core.size=Vector3(.68,.45,.48)
	var box=_visual(core,pos+UP*.65,Color("124555"))
	for i in 4:
		var trim=BoxMesh.new()
		trim.size=Vector3(.687,.052,.488) if i<2 else Vector3(.072,.46,.488)
		var piece=_visual(trim,box.position+((i-.5)*.36*UP if i<2 else (i-2.5)*.48*Vector3.RIGHT),Color("5cf4dd"))
		piece.reparent(box)
	for j in 3:
		var mark=BoxMesh.new()
		mark.size=Vector3(.044,.17,.5)
		var piece=_visual(mark,box.position+Vector3(.085*(j-1),0,0),Color.WHITE)
		piece.reparent(box)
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
		item.node.position.y=item.pos.y+.62+sin(t*2.)*.09
		item.node.rotation.y+=dt*1.9
		if not player.infected and player.position.distance_to(item.pos)<1.45 and (reserve[0]<252 or reserve[1]<98 or player.hp<player.max_hp):
			item.delay=19.
			reserve=[252,98]
			player.hp=minf(player.max_hp,player.hp+32)
			sfx.play("ammo")
			tell("补给   弹药装满  ·  恢复生命",1.25)
