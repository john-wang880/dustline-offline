extends SceneTree

var failures := 0
var checks := 0
var game

func check(value:bool,why:String):
	checks+=1
	if not value:
		failures+=1
		printerr("FAIL ",why)
	else:
		print("OK ",why)

func _initialize():
	game=load("res://main.gd").new()
	root.add_child.call_deferred(game)
	test.call_deferred()

func frames(n):
	for i in n: await physics_frame

func test():
	await frames(4)
	seed(173)
	var g=game
	check(g.state=="menu","title screen")
	g.ultimate=true
	g.start()
	await frames(6)
	check(g.fighters.size()==12 and g.humans==12 and g.supply.size()==6,"12 participants and 6 supply points")
	var map=g.get_world_3d().navigation_map
	for dest in [Vector3(-8.4,3.25,4),Vector3(11,2.6,5),Vector3(1,2.35,-15.5),Vector3(18,0,-12)]:
		var path=NavigationServer3D.map_get_path(map,g.player.position,dest,true)
		check(path.size()>=2 and path[-1].distance_to(dest)<.42,"connected route to "+str(dest))
	g.jumping=true
	await frames(19)
	check(g.player.position.y>1.2,"vault height")
	await frames(36)
	g.countdown=.01
	await frames(3)
	check(g.humans==10 and g.mutants==2 and g.phased,"infection begins with two alphas")
	var target=g.fighters[10]
	target.protection=0
	target.position=g.player.position+Vector3.FORWARD*6
	target.rotation.y=PI
	g.pitch=-.116
	g._camera(0.)
	g.shoot()
	check(target.hp<target.max_hp and not g.hit_crit and g.mag[0]==35,"rifle damage to torso")
	g.pitch=.049
	g._camera(0.)
	g.shoot()
	check(g.hit_crit and g.last_damage>160,"headshot critical")
	target.position=Vector3(-4.86,0,4.5)
	g.cam.look_at(target.position+Vector3.UP,Vector3.UP)
	var hp=target.hp
	g.shoot()
	check(is_equal_approx(target.hp,hp),"cargo blocks bullets")
	g.reload_gun()
	await frames(95)
	check(g.mag[0]==36 and g.reserve[0]==249,"reload moves ammunition")
	g.select_weapon(1)
	g.shoot()
	check(g.mag[1]==13 and g.mag[0]==36,"sidearm")
	g.select_weapon(2)
	target.position=g.player.position+Vector3.FORWARD*1.35
	target.protection=0
	target.hp=45
	g.swipe()
	check(target.respawn>0. and g.player.stats[0]>0,"knife and mutant respawn timer")
	target.respawn=.01
	await frames(2)
	check(target.hp>0 and target.respawn<=0,"respawn completed")
	g.player.hp=24
	g.power()
	check(g.boost>0 and g.player.hp>24,"human healing skill")
	g.player.position=g.supply[0].pos
	await frames(2)
	check(g.reserve[0]==252 and g.supply[0].delay>0,"ammunition pickup")
	g.strike(target,g.player,1000.,false)
	check(g.player.infected and g.weapon==3,"infection changes player faction")
	g.power()
	check(g.player.run_time>0,"mutant sprint")
	var victim=g.fighters[1]
	victim.protection=0
	victim.position=g.player.position+Vector3.FORWARD*1.4
	g._camera(0.)
	g.swipe()
	check(victim.infected and g.serum>0,"infection earns serum")
	g.cure()
	check(g.cured and not g.player.infected and g.weapon==0,"serum returns player to humans")
	g.pause()
	var old=g.clock
	await frames(4)
	check(is_equal_approx(old,g.clock),"pause stops timer")
	g.resume()
	g.remain=29.96
	await frames(3)
	check(g.finale and g.player.hero and victim.alpha,"final transformation")
	g.remain=.01
	await frames(3)
	check(g.state=="end" and g.human_win,"successful defense ends the round")
	g.ultimate=false
	g.start()
	await frames(3)
	g.countdown=.001
	g.remain=20
	await frames(3)
	check(not g.finale and not g.player.hero,"classic has no final transformation")
	g.player.change(true)
	g.fighters[2].protection=0
	g.strike(g.player,g.fighters[2],1000,false)
	check(g.serum==0,"no serum in classic")
	for f in g.fighters: f.change(true)
	await frames(3)
	check(g.state=="end" and not g.human_win,"infection victory")
	g.go_menu()
	await frames(3)
	check(g.state=="menu" and g.fighters.is_empty() and g.supply.is_empty(),"clean return")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
