extends "res://tests/weapons.gd"

func press(code):
	var key=InputEventKey.new()
	key.physical_keycode=code
	key.keycode=code
	key.pressed=true
	g._input(key)

func type_line(s:String):
	for c in s.to_upper(): press(c.unicode_at(0))
	press(KEY_ENTER)

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	var c=g.console
	check(not (c.god or c.ammo or c.flying),"all controls start disabled")
	press(KEY_QUOTELEFT)
	check(g.panel=="console" and g.state=="menu","open before entering a match")
	type_line("god on")
	check(c.god and not c.ammo and not c.flying and not c.error and c.line=="","keyboard command")
	type_line("god off extra")
	check(c.error and c.god,"reject invalid arguments without mutation")
	c.execute(g,"unknown")
	check(c.error and c.god,"only named commands accepted")
	type_line("help")
	check(not c.error and "reset" in c.result,"help and line reset")
	press(KEY_F3)
	check(g.panel=="" and g.state=="menu","correct parent screen")
	g.initial_team=0
	g.start()
	await physics_frame
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true,true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	g.phased=true
	setup(0,"aug_a3")
	var p=g.player
	g.block_left=g.PERSONAL_CHARGES
	var hp=p.hp
	g.strike(primary,p,99999.,true,"claws")
	g.strike(primary,p,99999.,true,"spore")
	check(not p.infected and p.hp==hp and g.block_left==5,"invincibility takes precedence over infection, damage and serum")
	g.strike(p,primary,100.,false,"rifle")
	check(primary.hp<primary.max_hp and primary.stagger>0.,"AI remains vulnerable")
	press(KEY_F2)
	var origin=g.tuning.preview
	g.hud.activate("console")
	press(KEY_2)
	press(KEY_ESCAPE)
	check(c.god and c.ammo and g.panel=="settings" and origin==g.tuning.preview,"settings returns to staged map")
	press(KEY_F2)
	check(g.state=="active" and g.panel=="","return to active after F2")
	var count=g.aux.amount(g.primary)
	mouse(MOUSE_BUTTON_RIGHT,true)
	advance(1)
	mouse(MOUSE_BUTTON_RIGHT,false)
	check(g.missiles.active.size()==1 and g.aux.amount(g.primary)==count and g.shoot_time>0.,"launcher reserves stay full, cooldown remains")
	setup(0,"A033")
	var mag=g.mag[0]
	mouse(MOUSE_BUTTON_LEFT,true)
	advance(2)
	mouse(MOUSE_BUTTON_LEFT,false)
	check(g.mag[0]==mag and g.shoot_time>0. and primary.hp<primary.max_hp,"real shot, no ammunition lost")
	setup(0,"A086")
	var twin=g.ballistics.hands(g.primary,g.mag[0])
	var rounds=twin.rounds
	g.fire=true
	g.zoom=true
	g.shoot()
	g.fire=false
	g.zoom=false
	check(g.mag[0]==g.stock[0] and twin.rounds==rounds and twin.ready.x>0. and twin.ready.y>0.,"left and right FMG clocks preserved")
	for slot in [4,g.BELT]:
		g.select_weapon(slot,true)
		g.shoot_time=0.
		mouse(MOUSE_BUTTON_LEFT,true)
		mouse(MOUSE_BUTTON_LEFT,false)
		advance(23)
		check(g.ordnance.live.size()>0 and g.grenades==1 and g.pouch==1,"thrown payload retained "+str(slot))
		advance(38)
	g.player.change(true,true,true)
	var energy=p.ray_cells
	g.missiles.release(g)
	check(p.ray_cells==energy and g.missiles.cooldown>0.,"beam respects its own cooldown")
	hp=p.hp
	g.strike(primary,p,100.,false,"rifle")
	var human=all[3]
	human.protection=0.
	g.strike(human,p,10000.,false,"rifle")
	check(hp==p.hp and p.infected,"invincibility for selected mother")
	p.change(false)
	setup(0,"A033")
	g._camera(0.)
	var angle=g.yaw
	var body=p.position
	var eye=g.cam.position
	press(KEY_F3)
	check(g.state=="paused" and g.panel=="console","F3 pauses and releases input")
	press(KEY_4)
	press(KEY_ESCAPE)
	check(g.state=="active" and c.flying and c.god and c.ammo and g.panel=="","one button activates all and resumes")
	g._process(DT)
	check(g.cam.position.distance_to(eye)>3. and not g.arms.visible and not g.hands.visible and p.model and p.silhouette,"free camera replaces hands with a body")
	var mouse_move=InputEventMouseMotion.new()
	mouse_move.screen_relative=Vector2(135,-140)
	g.mouse_capture_frame=-10
	g._input(mouse_move)
	mouse(MOUSE_BUTTON_LEFT,true)
	mouse(MOUSE_BUTTON_RIGHT,true)
	var old=c.pace
	mouse(MOUSE_BUTTON_WHEEL_UP,true)
	g._process(.03)
	check(g.yaw==angle and c.azimuth!=angle and not g.fire and not g.zoom and c.pace==old+1 and p.position==body,"observation never fires or moves the actor")
	var view=c.eye
	press(KEY_V)
	var deck=g.map.strongpoint.center-g.cam.position
	check(g.cam.global_basis.z.dot(deck.normalized())<-.90 and view!=c.eye and p.position==body,"V looks along the bridge without teleporting the player")
	for slot in [1,2,0]:
		press(KEY_V)
		deck=g.map.strongpoints[slot].center-g.cam.position
		check(c.site==slot and g.cam.global_basis.z.dot(deck.normalized())<-.9 and p.position==body,"cycle post "+str(slot))
	press(KEY_R)
	check(c.eye.is_equal_approx(view) and p.position==body,"R returns observation to our own character")
	p.change(true,true)
	g._process(DT)
	check(is_instance_of(p.model,preload("res://characters.gd")),"free camera follows a role change")
	press(KEY_ESCAPE)
	check(not c.flying and not p.model and not p.silhouette and g.cam.position.distance_to(g._eye())<.2 and c.ammo and c.god,"Esc returns without resetting other controls")
	p.change(false)
	setup(0,"A033")
	press(KEY_F3)
	press(KEY_0)
	press(KEY_ESCAPE)
	check(not (c.god or c.ammo or c.flying) and g.state=="active","one button disables all")
	g.shoot()
	check(g.mag[0]==g.stock[0]-1,"regular magazine consumption restored")
	g.block_left=0
	p.protection=0.
	g.strike(primary,p,99999.,false,"claws")
	check(p.infected,"normal infection restored")
	g.fighters=all
	g.go_menu()
	press(KEY_F3)
	type_line("ALL 1")
	press(KEY_F3)
	g.select_arena("depot")
	g.start()
	check(c.flying and c.god and c.ammo and g.player.model and c.eye.distance_to(g.player.position)<25.,"lobby selection and map camera reset")
	press(KEY_F3)
	g.hud.activate("reset")
	g.hud.activate("back_quick")
	check(g.state=="active" and g.panel=="" and not g.player.model,"mouse commands resume correctly")
	g.go_menu()
	await process_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
