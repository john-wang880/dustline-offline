extends SceneTree

const DT=1./60.
var g
var checks=0
var failures=0

func check(value,title):
	checks+=1
	if value: print("OK ",title)
	else:
		failures+=1
		printerr("FAIL ",title)

func _initialize():
	g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child.call_deferred(g)
	run.call_deferred()

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(false,true)
	g.ultimate=true
	g.initial_team=0
	g.start()
	await physics_frame
	var me=g.player
	var foe=g.fighters[2]
	var ally=g.fighters[3]
	g.clock=10.
	g.phased=true
	me.protection=0.
	g.mag=[3,2]
	g.reserve=[9,3]
	g.saved_ammo["awm"]=[1,5]
	g.grenades=0
	foe.change(true,true)
	g.strike(foe,me,200.,false)
	check(me.infected and not me.alpha and g.weapon==3,"new infection equips claws")
	ally.protection=0.
	g.strike(me,ally,250.,false)
	check(is_equal_approx(g.serum,15.),"serum available for fifteen seconds")
	g._local(1.)
	var other=g.fighters[4]
	other.protection=0.
	g.strike(me,other,250.,false)
	check(is_equal_approx(g.serum,15.),"further infections refresh instead of stacking")
	g.use_action()
	check(g.cure_time==2. and g.serum==0.,"injection consumes the charge")
	g.pause()
	g._physics_process(2.1)
	check(g.cure_time==2. and me.infected,"pause suspends serum")
	g.resume()
	g._local(2.1)
	check(g.cured and not me.infected and g.weapon==0,"cure restores the human loadout")
	check(g.mag==g.stock and g.reserve==[g.skills.capacity(g,g.primary),g.skills.capacity(g,g.sidearm)],"both equipped firearms replenished")
	check(g.saved_ammo["awm"]==[1,5] and g.grenades==0,"serum cannot restock other bags or grenades")
	me.change(true)
	me.protection=0.
	g.fighters[5].protection=0.
	g.strike(me,g.fighters[5],250.,false)
	check(g.serum==15.,"another infection earns a fresh dose")
	me.change(true,true,true)
	me.protection=0.
	me._recover(15.)
	check(me.shield==180. and not me.anchored,"no traction bonus before finale")
	g.finale=true
	me.change(true,true,true)
	me.protection=0.
	me._recover(11.99)
	check(not me.anchored,"shell is not early")
	me._recover(.01)
	check(me.anchored and me.fracture==0.,"amber shell acquired after twelve seconds")
	var hp=me.hp
	var gunner=g.fighters[6]
	gunner.change(false)
	g.strike(gunner,me,300.,false)
	check(me.shield==0. and me.hp==hp-120. and me.push.is_zero_approx(),"shell does not prevent damage")
	check(me.fracture==2.5,"first hit starts fracture")
	me._recover(2.)
	g.strike(gunner,me,60.,false)
	check(me.fracture==.5 and me.push.is_zero_approx(),"later hits do not extend the timer")
	var guarded=me.mobility()
	me._recover(.5)
	g.strike(gunner,me,60.,false)
	check(not me.anchored and me.push.is_zero_approx() and me.mobility()<guarded,"full slow resumes after fracture without knockback")
	me._recover(12.)
	check(me.anchored,"shell can be regained")
	me.change(true)
	check(not me.anchored and me.fracture==0.,"new life clears the shell")
	g.ultimate=false
	g.finale=false
	me._recover(20.)
	check(not me.anchored and me.shield==0.,"no shield or shell in classic")
	g.ultimate=true
	g.start(false,0,true)
	me=g.player
	foe=g.fighters[1]
	g.finale=true
	me.evolve()
	g.blade="thunder"
	g.select_weapon(2,true)
	foe.change(true,true,true)
	foe.position=me.position+Vector3.FORWARD*2.17
	foe.protection=0.
	foe._recover(12.)
	g.swipe(true)
	g._local(.31)
	check(g.knife_kills==1 and foe.respawn>0.,"a heavy kill still cuts through the shell")
	foe.tick(4.01)
	check(foe.infected and foe.ascended and foe.respawn<=0. and not foe.anchored,"knife kill respawns an evolved mutant")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
