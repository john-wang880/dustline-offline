extends "res://tests/trials.gd"

func _all_blades(i):
	var course=g.courses()[i]
	for knife in g.Kit.OPTIONS[2]:
		g.bags[0][2]=knife
		g.equip(0)
		g.start(true,i)
		tap(KEY_J)
		await physics_frame
		for j in (1560 if g.circuit.active else 730):
			if g.coach.rest>0: break
			step()
		check(g.blade==knife and g.progress==course.heights.size() and not g.trial.failed and not g.trial.faster,course.title+" with "+knife+" at "+str(g.player.position))
		g.go_menu()

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	for name in ["city","depot","pass","quarry","harbor"]:
		g.select_arena(name)
		await physics_frame
		for i in g.courses().size():
			if "gear" in OS.get_cmdline_user_args():
				await _all_blades(i)
				continue
			var course=g.courses()[i]
			g.start(true,i)
			g.select_weapon(1)
			tap(KEY_J)
			check(g.coach.running and g.weapon==2 and g.progress==0,"watch "+course.title)
			await physics_frame
			step(63)
			g.pause()
			step(90)
			check(g.coach.elapsed==63,"paused demo clock")
			g.resume()
			hold(KEY_D,true)
			hold(KEY_SHIFT,true)
			tap(KEY_B)
			tap(KEY_1)
			for j in (1560 if g.circuit.active else 700):
				if g.coach.rest>0: break
				step()
			hold(KEY_D,false)
			hold(KEY_SHIFT,false)
			check(g.progress==course.heights.size() and not g.trial.failed,"completed "+course.title+" at "+str(g.player.position))
			check(g.weapon==2 and not g.trial.faster and not g.options.has_section_key("time_trials",g.trial.key),"no record for "+course.title)
			step(83)
			check(not g.coach.running and g.weapon==1 and g.progress==0 and g.trial.began<0.,"back to sidearm at start")
			tap(KEY_J)
			step(61)
			tap(KEY_J)
			check(not g.coach.running and g.weapon==1 and g.drill==i,"exit J")
			tap(KEY_J)
			tap(KEY_T)
			check(not g.coach.running and g.weapon==1 and g.drill==i,"cancel T")
			tap(KEY_J)
			tap(KEY_Y)
			check(not g.coach.running and g.weapon==1 and g.drill==(i+1)%g.courses().size(),"cycle Y")
			await physics_frame
		g.go_menu()
	g.start()
	tap(KEY_J)
	check(not g.coach.running and not g.practice and g.fighters.size()==12,"unavailable in a live match")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
