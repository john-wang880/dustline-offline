extends "res://tests/outpost.gd"

# Use the displayed prompts to choose inputs. The extra grid run varies the
# delay after each prompt, leaving normal movement, attack and AI enabled.
var hits=0
var landings=0
var worst=0.

func _track(defender):
	var delta=defender.upper()-g._eye()
	g.yaw=atan2(-delta.x,-delta.z)
	g.pitch=asin(delta.normalized().y)

func _session(lane:int,reaction:int,release:int,attack:int):
	var tag="%s %d jump +%d coast +%d claw %d"%[g.arena,lane,reaction,release,attack]
	g.final_start.choose(g,lane)
	g.intercept.open(g)
	var mode=g.intercept
	var coach=mode.coach
	var p=g.player
	var enemy=g.fighters[1]
	step(84)
	var valid=mode.waiting and coach.phase==coach.RUN and mode.attacking and enemy.tactics.shots==0
	tap(KEY_F)
	hold(KEY_SHIFT,true)
	hold(KEY_W,true)
	var hop=-1
	var lift=-1
	var strike=-1
	var forecast=Vector3.ZERO
	var landed=false
	var takeoff=false
	var verdict=false
	for tick in 145:
		var message=mode.hint(g)
		if hop<0 and message=="空格起跳": hop=tick+reaction
		if tick==hop: tap(KEY_SPACE)
		if lift<0 and message=="松开前进和疾跑": lift=tick+release
		if tick==lift:
			forecast=coach.prediction
			hold(KEY_W,false)
			hold(KEY_SHIFT,false)
		if lift>0 and tick>lift:
			_track(enemy)
			if attack>=0 and strike<0 and message=="右键重爪": strike=tick+attack
			if tick==strike: _right_click()
		step()
		if tick==hop: takeoff=p.launched and p.has_footing()==false and mode.first_jump>0.
		if attack<0 and takeoff and p.has_footing():
			var error=p.position.distance_to(forecast)
			worst=maxf(worst,error)
			landed=absf(p.position.y-mode.perch.y)<.09 and p.position.distance_to(mode.perch)<2.15 and error<.33
			if landed: landings+=1
			break
		if mode.captures>0 or p.respawn>0.:break
	hold(KEY_SHIFT,false)
	hold(KEY_W,false)
	if attack>=0:
		verdict=strike>lift and p.stats[1]==1 and mode.captures==1 and enemy.infected and p.respawn<=0.
		if verdict: hits+=1
	else: verdict=landed and not enemy.infected
	check(valid and hop>=0 and lift>hop and takeoff and verdict,tag)
	g.go_menu()

func _deviate(i):
	g.final_start.choose(g,i)
	g.intercept.open(g)
	var coach=g.intercept.coach
	step(12)
	tap(KEY_2)
	step()
	check(g.weapon==5 and "利爪" in coach.advice,"return from ranged weapon")
	tap(KEY_3)
	tap(KEY_T)
	step(22)
	tap(KEY_F)
	hold(KEY_SHIFT,true)
	hold(KEY_W,true)
	step(13)
	tap(KEY_SPACE)
	step(21)
	hold(KEY_SHIFT,false)
	hold(KEY_W,false)
	check(g.intercept.first_jump>0. and coach.phase==coach.AIR,"air state")
	g.yaw+=PI
	step(18)
	check(coach.advice!="右键重爪","no hit cue when turned away")
	g.pause()
	var locked=[coach.phase,coach.along,coach.prediction,g.clock]
	step(41)
	check(locked==[coach.phase,coach.along,coach.prediction,g.clock],"pause freezes preview")
	g.resume()
	tap(KEY_T)
	check(g.intercept.attacking and coach.phase==coach.NONE and g.intercept.first_jump<0.,"retry clears air lock")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.initial_team=1
	g.final_start.selected=true
	g.ultimate=true
	var full="grid" in OS.get_cmdline_user_args()
	for key in ["pass","quarry","harbor"]:
		g.select_arena(key)
		await _sync_navigation()
		for i in g.frontier.LEAPS.size():
			_deviate(i)
			await physics_frame
			for delay in range(6) if full else [0,2]:
				for brake in [0,3,6,9,12] if full else [0,6]:
					for hit in [0,4,8,-1] if full else [0,-1]:
						seed(26)
						_session(i,delay,brake,hit)
						await physics_frame
	print("CONTACTS ",hits," LANDINGS ",landings," PEAK OFFSET ",snappedf(worst,.001))
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
