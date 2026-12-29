extends SceneTree

var g
var checks=0
var failures=0
const DT=1./60.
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

func tap(code):
	var k=InputEventKey.new()
	k.keycode=code
	k.physical_keycode=code
	k.pressed=true
	g._input(k)

func click():
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)

func advance(frames:int):
	for i in frames:
		g.clock+=DT
		g._local(DT)
		g._update_items(DT)
		g._camera(DT)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.change_map(true)
	g.ultimate=true
	g.start()
	check(is_equal_approx(g.remain,180.),"ultimate round length")
	g.player.position=g.DUEL_POS[0]
	g.player.change(true,true)
	tap(KEY_2)
	check(g.weapon==3,"ordinary infected cannot fire ranged attack")
	g.finale=true
	g.player.evolve()
	g.player.protection=0.
	var target=g.fighters[1]
	for f in g.fighters.slice(2):
		f.change(true)
		f.position.x=31.
	target.position=g.DUEL_POS[1]
	target.protection=0.
	g.yaw=0.
	g.pitch=-.05
	tap(KEY_2)
	click()
	advance(11)
	check(g.weapon_id()=="spore" and g.arms._nucleus.visible,"ranged form has visible energy core")
	check(g.windup>0. and g.missiles.active.is_empty(),"press during switch buffers and begins charge")
	var frozen=g.windup
	g.pause()
	g._physics_process(.8)
	check(g.windup==frozen,"pause holds charge")
	g.resume()
	tap(KEY_3)
	advance(32)
	check(g.weapon==3 and not g.arms._nucleus.visible and not target.infected,"claws cancel a cast")
	tap(KEY_Q)
	click()
	advance(30)
	check(g.windup>0 and target.hp==100.,"target can move while charged beams wind up")
	advance(7)
	tap(KEY_3)
	tap(KEY_2)
	click()
	advance(18)
	check(target.infected and g.player.stats[1]==1,"ranged attack infects ordinary human")
	check(g.windup==0. and g.missiles.cooldown>.8,"switching cannot reset cooldown")
	target.change(false,true,true)
	target.protection=0.
	advance(160)
	click()
	advance(53)
	check(target.hp==6500. and not target.infected,"one cell damages a hero once even when both lanes connect")
	var wall=StaticBody3D.new()
	var hit=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	hit.shape.size=Vector3(2.,3.,.15)
	wall.add_child(hit)
	wall.position=Vector3(1,1.2,0)
	g.add_child(wall)
	await physics_frame
	g.missiles.cooldown=0.
	click()
	advance(55)
	check(target.hp==6500. and g.missiles.active.is_empty(),"thin cover stops fast bolts")
	wall.queue_free()
	await physics_frame
	g.missiles.cooldown=0.
	click()
	advance(20)
	target.position.x+=2.
	advance(31)
	check(target.hp==6500.,"can dodge during charge")
	g.missiles.cooldown=0.
	click()
	advance(20)
	g.strike(target,g.player,50000.,false)
	advance(15)
	check(g.player.respawn>0 and g.missiles.active.is_empty(),"dying cancels the pending attack")
	g.start()
	g.player.position=g.DUEL_POS[0]
	g.player.protection=0.
	var caster=g.fighters[1]
	caster.position=g.DUEL_POS[1]
	caster.change(true,true,true)
	caster.foe=g.player
	caster.protection=0.
	caster.aim=true
	caster.time_alive=10.
	g.missiles.prepare(g,caster)
	check(g.missiles.casting.has(caster),"AI cast telegraph")
	caster.change(true,true,true)
	advance(48)
	check(g.missiles.casting.is_empty() and g.missiles.active.is_empty(),"transformation invalidates prepared shot")
	g.go_menu()
	check(g.missiles.active.is_empty() and g.missiles.cooldown==0.,"cleanup releases all attacks")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
