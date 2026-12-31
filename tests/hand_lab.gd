extends "res://tests/resolution.gd"

const Player=preload("res://first_person.gd")
var demo

func flow():
	g.bags[0]=["A127","B036","C002","D009"]
	g.equip(0)
	g.locker()
	check(g.panel=="locker","enter draft")
	var menu=g.hud.locker
	menu.select_tab(g,2)
	var before=g.draft.duplicate(true)
	key(KEY_I)
	check(g.panel=="showroom" and demo.view.code=="C002","jump from locker to active model")
	var v=demo.view
	check(v.playing and v.loop and v.segment=="Preview","full motion on open")
	key(KEY_4)
	check(v.segment=="power" and v.frame==45. and demo.index==4,"choose heavy by key")
	key(KEY_SPACE)
	check(not v.playing,"pause motion")
	key(KEY_RIGHT)
	check(is_equal_approx(v.frame,46.),"one frame forward")
	key(KEY_LEFT)
	check(v.frame==45.,"one frame back")
	key(KEY_END)
	check(v.frame==70.,"end of active heavy")
	key(KEY_SPACE)
	check(v.playing and v.frame==45.,"resume at end restarts")
	key(KEY_S)
	demo.tick(g,2./24.)
	check(is_equal_approx(v.frame,46.) and v.speed==.5,"half-speed")
	key(KEY_L)
	demo.tick(g,3.)
	check(not v.playing and v.frame==70.,"non-looping playback ends")
	key(KEY_L)
	key(KEY_V)
	demo.tick(g,.24)
	check(demo.aiming and v.entry.ads and v.sight==1. and not g.zoom,"dedicated C002 close camera in viewer only")
	key(KEY_V)
	demo.tick(g,.24)
	check(not demo.aiming and v.sight==0.,"return to wide camera")
	key(KEY_D)
	check(v.code!="C002" and g.draft==before,"browsing is nondestructive")
	key(KEY_TAB)
	check(v.code=="E002" and demo.exhibit==0,"exhibits")
	for id in demo.EXHIBITS:
		check(v.code==id and not id in Kit.ENTRIES,"exhibition model "+id)
		key(KEY_D)
	key(KEY_B)
	check(g.panel=="locker" and g.draft==before,"exhibits cannot be equipped")
	key(KEY_I)
	key(KEY_A)
	var selected=v.code
	key(KEY_ENTER)
	check(g.panel=="locker" and g.draft[0][2]==selected and g.blade=="C002","only draft changes")
	check(not v.playing and not demo.voice.playing,"no hidden motion or sound")
	key(KEY_ESCAPE)
	check(g.blade=="C002" and g.panel=="","discard draft")
	g.locker()
	menu.select_tab(g,1)
	var cursor=menu.page
	key(KEY_I)
	check(v.code=="B036" and v.entry.ads,"gun has second view")
	key(KEY_V)
	demo.tick(g,.24)
	check(demo.aiming and v.sight==1.,"sight blends in")
	key(KEY_M)
	check(not demo.sound,"silence demonstration")
	key(KEY_ESCAPE)
	check(g.panel=="locker" and menu.page==cursor,"return to locker")
	key(KEY_ESCAPE)

func battle_pause():
	g.start()
	g.phased=true
	g.clock=31.
	g.mag[0]=7
	var before=[g.clock,g.mag.duplicate(),g.reserve.duplicate(),g.fighters[1].position,g.shoot_time,g.attack_percent,g.ballistics.rng.state]
	key(KEY_B)
	key(KEY_I)
	check(g.panel=="showroom" and g.state=="paused","match paused")
	for frame in 80:
		demo.tick(g,DT)
		g._physics_process(DT)
	var after=[g.clock,g.mag.duplicate(),g.reserve.duplicate(),g.fighters[1].position,g.shoot_time,g.attack_percent,g.ballistics.rng.state]
	check(before==after,"preview does not use combat clock, inventory, enemy input or RNG")
	key(KEY_ESCAPE)
	check(g.panel=="locker" and g.state=="paused","first escape only leaves demonstration")
	key(KEY_ESCAPE)
	check(g.panel=="" and g.state=="active" and g.mag[0]==7,"resume with same weapon")
	g.go_menu()

func gallery():
	g.locker()
	key(KEY_I)
	var count=0
	var takes=0
	var frames=0
	var ads=0
	var roles={}
	var v=demo.view
	for list in [Kit.OPTIONS[0],Kit.OPTIONS[1],Kit.OPTIONS[2],Kit.OPTIONS[3],demo.EXHIBITS]:
		for id in list:
			count+=1
			check(Player.has(id) and demo._select(g,id),"load "+id)
			var data=v.entry
			roles[data.rig]=true
			if data.ads: ads+=1
			if id in ["C032","D002","D016"]: check(data.ads,"alternate edition camera "+id)
			frames+=int(data.frames)
			for i in data.clips.size():
				var item=data.clips[i]
				demo.play(g,i+1)
				takes+=1
				check(item.start<=item.end and v.frame==item.start and v.segment==item.key,id+" opens "+item.key)
				v.set_sights(.5)
				v.seek_frame(lerpf(item.start,item.end,.48))
				check(v.pose.transform.is_finite() and v.pose._skeleton.get_bone_count()==47 and v.pose._mounts.size()>0,id+" finite pose")
				v.seek_frame(item.end)
				check(v.frame==item.end and v.eye.fov>1. and v.eye.fov<170. and v.eye.near>0.,id+" end")
			for cue in demo._cues: check(cue[1] in g.sfx._bank,id+" has foley "+cue[1])
			if count%8==0: await process_frame
	check(count==248 and frames==33696 and takes==1317,"complete archive motion coverage")
	check(ads==191 and roles.size()==39,"all camera and soldier profiles")
	check(not Player.has("V001") and not Player.has("missing"),"no rejected creature previews")
	print("Loaded ",count," models, ",takes," clips, ",frames," frames, ",ads," second views.")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	demo=g.hud.demo
	flow()
	battle_pause()
	await gallery()
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
