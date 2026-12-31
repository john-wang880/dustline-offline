extends "res://tests/arsenal16.gd"

const Series=preload("res://shot_series.gd")

func conditions():
	var count=0
	for id in Kit.GUNS:
		var s=Kit.GUNS[id]
		if not s.has("cluster"): continue
		count+=1
		for item in s.cluster:
			var valid=false
			for zone in [1,2,4]:
				for aim in [true,false]:
					if not (item[2] & zone) or (item[3]>=0 and item[3]!=int(aim)): continue
					if Series.window(s.cluster,item[0],zone,aim,Kit.ALT.get(id,"")=="selector")>=item[1]:
						valid=true
			check(valid,"reachable grouped condition %s %s"%[id,item])
	check(count==23,"all 23 observed group profiles")
	for sample in [[6.99,1],[7.,2],[17.9,2],[18.,4]]:
		check(Series.distance_band(sample[0])==sample[1],"boundary %.2f"%sample[0])
	var ak=Kit.GUNS.A002.cluster
	check(Series.window(ak,"tap",4,false,false)==2,"two tight taps at range")
	check(Series.window(ak,"tap",2,false,false)==9,"general rapid taps")
	check(Series.window(ak,"auto",1,false,false)==0,"automatic does not borrow a tap")
	var optic=Kit.GUNS.A063.cluster
	check(Series.window(optic,"auto",2,false,false)==2,"optic closed")
	check(Series.window(optic,"auto",2,true,false)==4,"optic open")
	check(Series.window(Kit.GUNS.A005.cluster,"tap",2,false,false)==2,"opening two taps")
	check(Series.window(Kit.GUNS.A005.cluster,"auto",2,false,false)==0,"holding is not tapping")
	check(Series.window(Kit.GUNS.A053.cluster,"auto",1,false,false)==4,"nearby laser grouping")
	check(Series.window(Kit.GUNS.A053.cluster,"auto",4,false,false)==3,"distant laser grouping")
	check(Series.window(Kit.GUNS.A053.cluster,"tap",4,false,false)==5,"laser rapid taps")
	for mode in ["burst","tap","auto"]:
		check(Series.window(Kit.GUNS.A076.cluster,mode,4,false,true)==5,"trigger-independent "+mode)
	check(Series.window(Kit.GUNS.B037.cluster,"auto",2,false,false)==1,"one mid-distance round")
	check(Series.window(Kit.GUNS.A132.cluster,"auto",2,false,true)==0,"automatic mode obeys selector")
	check(Series.window(Kit.GUNS.A132.cluster,"burst",2,false,true)==3,"three-round mode")
	check(Series.window(Kit.GUNS.B037.cluster,"auto",4,false,false)==0,"unmeasured range")

func range_samples():
	ready_for("A002")
	var series=g.ballistics.opening
	var aim=Transform3D(Basis.IDENTITY,Vector3(0,50,0))
	var gun=Kit.GUNS.A002
	for distance in [5.,12.,23.]:
		primary.position=aim.origin+Vector3.FORWARD*distance-Vector3.UP*1.2
		g.clock+=.35
		series.sample(g,"A002",gun,aim,true,false,false)
		check(series.band==Series.distance_band(distance),"first surface at %.1f"%distance)
		check(series.number==1 and is_equal_approx(series.factor,.34),"rested stance")
	g.player.velocity=Vector3(4,0,0)
	g.clock+=.32
	series.sample(g,"A002",gun,aim,true,false,false)
	check(series.number==2 and is_equal_approx(series.factor,.68),"moving at exact boundary")
	g.clock+=.19
	series.sample(g,"A002",gun,aim,true,false,false)
	check(series.number==3 and series.factor==1.,"tap window spent")
	g.clock+=.321
	series.sample(g,"A002",gun,aim,true,false,false)
	check(series.number==1 and series.factor<1.,"reset on next measured pause")

func firing():
	ready_for("A069")
	var series=g.ballistics.opening
	mouse(L,true)
	advance(1)
	check(series.number==1 and series.mode=="tap" and series.factor<1.,"initial press")
	check(g.kickback.peak.x>.004,"first shot still recoils")
	var early=g.kickback.peak
	advance(12)
	check(series.number==3 and series.mode=="auto" and series.factor<1.,"first three shots held")
	advance(6)
	check(series.number==4 and series.factor==1. and g.mag[0]==g.stock[0]-4,"fourth shot at normal spread")
	mouse(L,false)
	g.kickback.clear()
	g.kickback.fire(g,"A069")
	check(early.x<g.kickback.peak.x and absf(early.y)<absf(g.kickback.peak.y),"climb and drift are both reduced")
	g.select_weapon(1)
	check(series.number==0 and series.factor==1.,"cancel on switch")
	ready_for("A132")
	tap(R)
	tap(L)
	advance(9)
	check(g.mag[0]==g.stock[0]-3 and series.number==3 and series.mode=="burst" and series.factor<1.,"selector fires three in one group")
	advance(4)
	tap(L)
	advance(6)
	check(series.number==1 and series.mode=="burst","trigger resets group even inside 320 ms")
	ready_for("A017")
	mouse(L,true)
	advance(8)
	check(series.number==2 and series.factor==1.,"held trigger no longer counts as tapping")
	mouse(L,false)
	advance(7)
	tap(L)
	check(series.number==3 and series.factor<1.,"third round tapped")
	g.reload_gun()
	check(series.number==0,"reset on reload")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.start()
	await physics_frame
	seed(87939)
	g.ballistics.rng.seed=113
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	primary.change(true)
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	conditions()
	range_samples()
	firing()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
