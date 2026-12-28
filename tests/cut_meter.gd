extends "res://tests/outpost.gd"

# Treat the coach as a player would. Read the displayed cue, tap and
# release the right button between physics steps, then wait for impact.
func _play(lane:int,blade:String,phase:int,offset:int=-1)->int:
	g.final_start.choose(g,lane)
	g.intercept.open(g)
	g.blade=blade
	g.select_weapon(2,true)
	var f=g.fighters[1]
	var mode=g.intercept
	var meter=mode.meter
	var left=-1
	var when=-1
	var stamp=INF
	var held=INF
	for i in 164:
		step()
		if meter.cue()=="右键重击" and when<0:
			if left<0: left=i
			var due=(phase==0 or (phase==1 and meter.relative>=(meter.window.x+meter.window.y)*.5-.0001)
					or meter.relative+DT>meter.window.y+.0001)
			if (i-left==offset if offset>=0 else due):
				when=i
				stamp=g.clock
				held=meter.relative
				_right_click()
		if f.respawn>0.: break
	var timing=left>=0 and when>=left and absf(stamp-mode.first_jump-mode.last_tick)<.0001 and absf(held-meter.pressed)<.0001
	if phase==2: timing=timing and when-left>=10
	if offset>=0: timing=timing and when-left==offset
	var kill=f.respawn==4. and g.knife_kills==1 and mode.counters==1 and not f.has_footing()
	check(timing and kill,"%s %s phase %s offset %s (%s..%s)"%[lane,blade,phase,offset,left,when])
	g.go_menu()
	return maxi(when-left+1,1)

func _conditions(lane:int):
	g.final_start.choose(g,lane)
	g.intercept.open(g)
	var mode=g.intercept
	var meter=mode.meter
	step(48)
	check(meter.available and meter.relative<meter.window.x and meter.blade==g.blade,"upcoming flight")
	g.yaw+=PI
	step(2)
	check(not meter.available and meter.cue()!="右键重击","looking away")
	g.yaw-=PI
	step(2)
	check(meter.available,"turn to face")
	tap(KEY_Y)
	step()
	check(meter.available and meter.blade==g.blade and meter.blade!="claymore","different profile")
	g.pause()
	var frozen=[g.clock,meter.relative,meter.window]
	step(42)
	check(frozen==[g.clock,meter.relative,meter.window],"pause freezes the window")
	g.resume()
	tap(KEY_J)
	step()
	check(not mode.hints,"coach optional")
	tap(KEY_1)
	step()
	check(meter.available and g.weapon==2 and g.blade=="hero_knife" and meter.blade==g.blade,"hero key 1 keeps the knife meter")
	g.go_menu()
	g.intercept.open(g)
	step(19)
	_right_click()
	step()
	var early=mode.swing_at
	var second=0.
	for i in 130:
		step()
		if mode.hint(g)=="右键重击" and g.shoot_time<=0. and second==0.:
			second=g.clock-mode.first_jump
			_right_click()
		if mode.counters>0: break
	check(mode.counters==1 and second>0. and early<mode.first_jump and absf(mode.last_tick-second)<.0001,"second strike replaces miss")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	g.initial_team=0
	g.ultimate=true
	g.final_start.selected=true
	var args=OS.get_cmdline_user_args()
	var full="grid" in args
	var attempted=0
	for key in ["city","pass","quarry","harbor"]:
		if full and (key=="city" or (args.size()>1 and key not in args)): continue
		g.select_arena(key)
		if g.frontier: await _sync_navigation()
		for lane in range(g.frontier.LEAPS.size()) if g.frontier else [1,5]:
			print("Attack ",key," ",lane)
			_conditions(lane)
			await physics_frame
			for blade in g.Kit.OPTIONS[2]:
				if full:
					# The last cue measures the width and tests that frame once.
					var count=_play(lane,blade,2)
					attempted+=count
					await physics_frame
					for offset in count-1:
						_play(lane,blade,-1,offset)
						await physics_frame
				else:
					for phase in 3:
						_play(lane,blade,phase)
						await physics_frame
	if full:
		check(attempted>0,"no matching frontier map")
		print("CUE FRAMES ",attempted)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
