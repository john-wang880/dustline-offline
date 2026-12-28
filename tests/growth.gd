extends "res://tests/finale.gd"

func key(k):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=k
	e.physical_keycode=k
	g._input(e)

func infect(a,b):
	b.protection=0.
	g.strike(a,b,400.,false)

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.ultimate=true
	g.start()
	await physics_frame
	g.clock=1.
	var p=g.player
	p.change(true)
	key(KEY_X)
	check(p.role()=="变异体" and not p.can_promote(),"no early promotion")
	infect(p,g.fighters[1])
	infect(p,g.fighters[2])
	key(KEY_X)
	check(p.infections==2 and not p.alpha and g.serum>0.,"two infections earn serum")
	p.respawn=.12
	p.tick(.127)
	check(p.infections==2 and not p.can_promote(),"progress survives respawn")
	infect(p,g.fighters[3])
	check(p.can_promote() and g.serum>0. and p.stats[1]==3,"third infection gives a choice")
	key(KEY_E)
	key(KEY_X)
	check(not p.alpha and g.cure_time>0.,"cannot promote during injection")
	g._local(2.1)
	check(not p.infected and p.infections==0 and p.stats[1]==3,"cure clears progress but keeps points")
	p.change(true)
	for i in [4,5,6]: infect(p,g.fighters[i])
	key(KEY_X)
	check(p.alpha and not p.ascended and p.max_hp>1200. and not p.can_promote() and g.serum==0.,"promoted mother drops serum")
	key(KEY_2)
	check(g.weapon==3,"no projectile before final")
	var hp=p.hp
	g.finale=true
	g.remain=44.
	key(KEY_E)
	key(KEY_2)
	check(p.alpha and p.ascended and g.weapon==5 and p.max_hp>hp,"evolved mother ranged access")
	key(KEY_3)
	check(g.weapon==3,"return to claws")
	p.change(false)
	p.change(true)
	var before=p.max_hp
	p.tick(DT)
	check(p.ascended and not p.alpha and p.hp>before and p.role()=="强化变异体","ordinary mutant automatic buff")
	key(KEY_2)
	check(g.weapon==3,"enhanced mutant cannot borrow mother attack")
	var n=g.missiles.active.size()
	g.missiles.release(g)
	check(g.missiles.active.size()==n,"ranged release also checks role")
	g.use_action()
	check(not p.alpha,"E does not bypass infection goal")
	for i in [7,8,9]: infect(p,g.fighters[i])
	key(KEY_X)
	check(p.alpha and p.ascended and not p.can_promote(),"mid-finale promotion")
	p.hp-=200.
	var hurt=p.hp
	key(KEY_X)
	check(p.hp==hurt,"no promotion refill loop")
	var bot=g.fighters[1]
	bot.change(true)
	bot.infections=3
	bot.tick(DT)
	check(bot.alpha and bot.ascended,"AI follows infection goal")
	g.start(false,0,true)
	p=g.player
	var target=g.fighters[1]
	target.protection=0.
	target.position=p.position+Vector3.FORWARD*1.62
	g.yaw=0.
	g.pitch=-.05
	g.select_weapon(2)
	g.swipe(true)
	g._local(.32)
	check(g.knife_kills==1 and p.merit()==40+floori(p.stats[2]/200.),"blade honor credited once")
	g.start()
	check(g.player.infections==0 and g.player.merit()==0,"new round resets progress and points")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
