extends "res://tests/trials.gd"

# Each K runway and J rehearsal must use the same entry and normal physics.
# Test the entire path through the input handler, including early exit and
# the automatic return to the same takeoff with the original weapon.
func run():
	g.set_process(false)
	g.set_physics_process(false)
	for key in ["pass","quarry","harbor"]:
		g.select_arena(key)
		await _sync_navigation()
		for i in g.courses().size():
			var course=g.courses()[i]
			for j in course.heights.size():
				for knife in g.Kit.OPTIONS[2] if "gear" in OS.get_cmdline_user_args() else [g.bags[0][2]]:
					g.bags[0][2]=knife
					g.equip(0)
					g.start(true,i)
					g.select_weapon(1)
					g.trial.retry_index=j
					tap(KEY_K)
					var at=g.player.position
					var name="%s %d %s"%[course.title,j+1,knife]
					tap(KEY_J)
					var coach=g.coach
					check(coach.running and coach.leg==j and g.weapon==2 and g.blade==knife,"show "+name)
					await physics_frame
					for tick in 411:
						if coach.rest>0: break
						step()
					check(not g.trial.failed and g.progress==j+1 and g.trial.splits.size()==1,"land "+name+" at "+str(g.player.position))
					if j%2:
						tap(KEY_J)
					else:
						step(83)
					check(not coach.running and g.weapon==1 and g.progress==j and g.trial.practice_from==j and g.player.position.distance_to(at)<.08,"return "+name)
					check(not g.options.has_section_key("time_trials",g.trial.key) and g.trial.splits.is_empty(),"no best "+name)
					g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
