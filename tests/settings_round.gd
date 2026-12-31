extends "res://tests/squad.gd"

func press(code):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	g._input(e)

func drag_speed(id,start,stop):
	# The real panel registers one disjoint track per row on redraw.
	g.hud.buttons.clear()
	g.hud.buttons["track_"+id]=Rect2(100,120,300,40)
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=Vector2(start,130)
	g._input(e)
	var move=InputEventMouseMotion.new()
	move.position=Vector2(stop,60)
	move.button_mask=MOUSE_BUTTON_MASK_LEFT
	g._input(move)
	e.pressed=false
	e.position=move.position
	g._input(e)

func sensitivity():
	var mouse=InputEventMouseMotion.new()
	mouse.screen_relative=Vector2(100,0)
	g.mouse_capture_frame=-20
	g.motion=false
	g.ads=0.
	g.yaw=0.
	g._input(mouse)
	check(is_equal_approx(g.yaw,-.22),"default turn unchanged")
	press(KEY_EQUAL)
	g.yaw=0.
	g._input(mouse)
	check(is_equal_approx(g.yaw,-.231),"live + affects hip rotation")
	g.ads=1.
	g.zoom=true
	g.primary="A117"
	press(KEY_KP_SUBTRACT)
	g.yaw=0.
	g._input(mouse)
	check(is_equal_approx(g.yaw,-.231*.256*.95),"scope multiplier independent of base turn")
	check(is_equal_approx(g.sensitivity,1.05) and is_equal_approx(g.scope_sensitivity,.95),"numeric keypad adjusts the active scale")
	press(KEY_F2)
	drag_speed("sens",240,10)
	check(is_equal_approx(g.sensitivity,.10) and g.tuning.drag=="","released outside the track at minimum")
	drag_speed("scope",130,820)
	check(g.scope_sensitivity==4. and g.tuning.drag=="","released outside the track at maximum")
	drag_speed("sens",300,200)
	check(is_equal_approx(g.sensitivity,1.40) and g.tuning.read_speed(g.options,"speed")==g.sensitivity,"slider value saved")
	check(g.tuning.read_speed(g.options,"scope_speed")==4.,"scope speed saved")
	g.hud.activate("aim_reset")
	check(g.sensitivity==1. and g.scope_sensitivity==1.,"reset both")
	var broken=ConfigFile.new()
	broken.set_value("aim","speed","bad")
	broken.set_value("game","mutant_ai",7)
	var clean=load("res://series.gd").new()
	clean.load_rules(broken)
	check(clean.mutant_ai==1 and g.tuning.read_speed(broken,"speed")==1.,"safe old config")
	press(KEY_ESCAPE)
	check(g.state=="active","quick close resumes")

func maps():
	var old=g.map
	g.reward("击杀","A033")
	var score=g.combo
	var tick=g.clock
	press(KEY_F2)
	check(g.state=="paused" and g.panel=="settings","open from round")
	for i in g.MAPS.size():
		press(KEY_1+i)
		check(g.tuning.preview==g.MAPS[i] and old==g.map,"numeric key changes preview only "+str(i))
	press(KEY_F2)
	check(g.state=="active" and g.clock==tick and g.combo==score and g.map==old,"cancel keeps match")
	g.pause()
	g.hud.activate("settings")
	g.hud.activate("hunter_困难")
	g.hud.activate("apply_battle")
	check(g.state=="active" and g.map==old and g.combo==score and g.series.mutant_ai==2,"apply AI resumes same round")
	for id in ["pass","quarry","city","fort","harbor","depot"]:
		press(KEY_F2)
		g.hud.activate("field_"+id)
		g.hud.activate("apply_battle")
		check(g.state=="active" and g.arena==id and g.panel=="" and g.series.number==1 and g.combo==0,"switch live map "+id)
		check(g.series.mutant_ai==2 and g.options.get_value("game","arena")==id and g.fighters.size()==g.series.size,"map keeps rules "+id)
		await physics_frame
		await physics_frame

func hunters():
	await _sync_navigation()
	var all=g.fighters
	var p=g.player
	var b=all[1]
	g.fighters=[p,b]
	g.phased=true
	var times=[]
	var waits=[]
	var leads=[]
	var hp=[]
	for level in 3:
		press(KEY_F2)
		g.hud.activate("hunter_"+g.series.HUNTERS[level])
		g.hud.activate("apply_battle")
		var fresh=load("res://series.gd").new()
		fresh.load_rules(g.options)
		check(g.series.mutant_ai==level and fresh.mutant_ai==level and fresh.arsenal==1,"hunter setting independent of human arsenal")
		floor_actor(p,Vector3(1.,.01,5.),false)
		floor_actor(b,Vector3(1.,.01,3.36),true)
		hp.append(b.hp)
		b.rotation.y=PI
		b.foe=p
		b.aim=true
		b.cooldown=0.
		p.velocity=Vector3.RIGHT*3.
		seed(917)
		b._plan()
		times.append(b.think)
		check(b.squad.can_rush(b,10.,0.)==(level!=0) and b.squad.can_rush(b,13.,0.)==(level==2),"difficulty dependent dash window")
		b.tick(DT)
		waits.append(b.cooldown)
		leads.append(absf(b._claw_face.x))
		check(b._claw_target==p and b.attack==b.CLAW_LENGTH,"committed claw with the normal windup")
	g.fighters=all
	print("AI plan ",times," recovery ",waits," lead ",leads)
	check(times[0]>times[1] and times[1]>times[2],"faster target acquisition")
	check(waits[0]>waits[1] and waits[1]>waits[2],"shorter claw recovery")
	check(leads[0]<leads[1] and leads[1]<leads[2],"different aim lead on moving target")
	check(hp[0]==hp[1] and hp[0]==hp[2],"health unchanged")

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	press(KEY_F2)
	g.hud.activate("field_depot")
	press(KEY_ENTER)
	check(g.state=="menu" and g.arena=="depot" and g.panel=="","change map before starting")
	g.start()
	await physics_frame
	sensitivity()
	await maps()
	await hunters()
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
