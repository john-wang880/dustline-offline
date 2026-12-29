extends "res://tests/astral.gd"

func distance(eye,yaw):
	var segment=g.ray(eye,eye+N.rotated(UP,yaw)*16.)
	return eye.distance_to(segment.position) if segment else 16.

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	seed(64882)
	var total=0
	var improved=0
	for key in g.MAPS:
		g.select_arena(key)
		g.start()
		await _sync_navigation()
		var arena=g.frontier if g.frontier else g.Astral if g.city else g.Depot if g.depot else g
		var base=arena.RESERVES+arena.START
		var samples=base+g.outbreak.ground_pads(g,base)
		var old=0
		var new_count=0
		var blocked=0
		var minimum=INF
		var minimum_path=INF
		var worst=""
		for pos in samples:
			for elevation in [1.59,1.64]:
				var eye=pos+UP*(elevation+.08)
				var angle=g.outbreak.departure(g,eye)
				var seen=distance(eye,angle)
				var clear=distance(eye-UP*.96,angle)
				minimum_path=minf(clear,minimum_path)
				if minimum>seen:
					worst=str(pos)
					minimum=seen
				if distance(eye,atan2(pos.x,pos.z))<4.: old+=1
				if seen<4.: new_count+=1
				if clear<2.35: blocked+=1
				total+=1
		print("SECTORS ",key," pads=",samples.size()," before<4=",old," now<4=",new_count," path<2.35=",blocked," minimum=",minimum," path=",minimum_path," worst=",worst)
		improved+=old-new_count
		check(new_count==0 and blocked==0 and minimum_path>=2.35,"open camera on "+key)
		check(g.outbreak.departure(g,g._eye())==g.outbreak.departure(g,g._eye()),"reproducible facing on "+key)
		g.player.change(true)
		g.player.respawn=DT
		g.yaw=6.
		g.pitch=-1.5
		g.player.tick(DT)
		check(g.pitch==0. and is_equal_approx(g.yaw,g.outbreak.departure(g,g._eye())),"mutant returns facing a lane on "+key)
		g.go_menu()
	check(improved>0,"fewer obstructed views across %d camera samples"%total)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
