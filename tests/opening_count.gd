extends "res://tests/settings_round.gd"

func controls():
	var rules=g.rules
	g.hud.activate("players_16")
	check(rules.starters==6,"new and pre-setting profiles start at six")
	for i in 15: g.hud.activate("starters+")
	check(rules.starters==15,"sixteen-player upper bound")
	g.hud.activate("players_12")
	check(rules.starters==11 and g.options.get_value("mutation","starters")==11,"shrinking room leaves one human")
	for i in 15: g.hud.activate("starters-")
	check(rules.starters==1,"one mother minimum")
	g.hud.activate("starters+")
	var copy=rules.get_script().new()
	copy.read(g.options)
	check(copy.starters==2,"lobby setting persisted")
	g.ultimate=true
	g.final_start.selected=true
	g.hud.activate("starters+")
	check(rules.starters==2,"short mode cannot overwrite full rounds")
	g.final_start.selected=false
	press(KEY_F2)
	press(KEY_TAB)
	drag_speed("starters",210,820)
	check(rules.starters==11,"rules slider uses the room limit")
	drag_speed("starters",197,0)
	check(rules.starters==1,"rules slider lower bound")
	g.hud.activate("rule_reset")
	check(rules.starters==6,"restore six")
	press(KEY_ESCAPE)
	var malformed=ConfigFile.new()
	malformed.set_value("mutation","starters","wrong type")
	copy.read(malformed)
	check(copy.starters==6,"invalid profile fallback")

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	controls()
	seed(15487)
	for size in [12,16]:
		g.hud.activate("players_"+str(size))
		for mode in [true,false]:
			g.ultimate=mode
			for side in [0,1,2]:
				g.initial_team=side
				for wanted in [1,2,6,8,size-1]:
					g.rules.starters=wanted
					g.start()
					await physics_frame
					var tag="%d players, ultimate %s, team %d, %d starters "%[size,mode,side,wanted]
					var booked=g.outbreak.booked.duplicate()
					check(g.fighters.size()==size and booked.size()==wanted and g.mutants==0,tag+"reserved")
					check(side==2 or ((0 in booked)==(side==1) and (booked.front()==0)==(side==1)),tag+"forced side")
					if wanted==8 and side==0:
						press(KEY_F2)
						press(KEY_TAB)
						g.hud.activate("starters-")
						press(KEY_ESCAPE)
						check(g.rules.starters==7 and g.outbreak.booked==booked,tag+"no live reroll")
					g.countdown=DT
					g._physics_process(DT)
					check(g.state=="active" and g.humans==size-wanted and g.mutants==wanted,tag+"actual teams")
					var alpha=0
					var valid=true
					for f in g.fighters:
						if f.infected!=(f.id in booked) or f.alpha!=(f.id==booked.front()): valid=false
						if f.alpha: alpha+=1
						elif f.infected and (f.guard_time>0. or f.shield>0.): valid=false
					check(alpha==1 and valid and g.attack_percent==100,tag+"one mother and no fake kills")
					g.go_menu()
					await physics_frame
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
