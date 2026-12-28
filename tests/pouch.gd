extends "res://tests/inventory.gd"

func toss(secondary=false):
	g.shoot_time=0.
	var event=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_RIGHT if secondary else MOUSE_BUTTON_LEFT
	event.pressed=true
	g._input(event)
	expect(g.pin_down and g.windup<=0.,"pull pin")
	event.pressed=false
	g._input(event)
	g._local(.02)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.equip(0)
	g.start()
	key(KEY_3)
	key(KEY_5)
	expect(g.weapon==4 and g.weapon_id()=="D002","five chooses spare flash")
	key(KEY_4)
	expect(g.weapon_id()=="D001" and g.grenade_back==2,"switching pockets remembers last non-throwable")
	key(KEY_Q)
	expect(g.weapon_id()=="D002","quick toggle restores backup pocket")
	toss(true)
	key(KEY_4)
	expect(g.weapon_id()=="D002" and g.windup>0.,"cannot change payload mid-throw")
	g._local(.25)
	expect(g.ordnance.live.size()==1 and g.ordnance.live[0].id=="D002" and g.pouch==0 and g.grenades==1,"flash snapshot and separate count")
	expect(g.ordnance.live[0].velocity.length()<10.,"right click short throw")
	g._local(.45)
	expect(g.weapon==2,"returns to knife")
	key(KEY_5)
	expect(g.weapon==2,"empty pouch blocked")
	g.bags[1][3]="D002"
	g.equip(1)
	expect(g.grenades==0 and g.pouch==1 and g.backup_throw()=="D003","flash count follows the slot")
	key(KEY_4)
	expect(g.weapon!=4,"spent flash cannot be duplicated")
	key(KEY_G)
	expect(g.weapon_id()=="D003","G skips spent primary pocket")
	toss()
	g._local(.25)
	expect(g.ordnance.live.size()==2 and g.ordnance.live[1].id=="D003" and g.ordnance.live[1].velocity.length()>18.,"long throw uses second pocket")
	g._local(.46)
	g.equip(0)
	key(KEY_G)
	expect(g.weapon!=4 and g.pouch==0 and g.grenades==0,"switches do not replenish either pocket")
	g.player.position=g.supply[0].pos
	g._update_items(.01)
	expect(g.pouch==1 and g.grenades==1,"green crate refills both")
	key(KEY_G)
	key(KEY_G)
	expect(g.weapon_id()=="D002","repeat G cycles to flash")
	g.player.change(true)
	key(KEY_5)
	expect(g.weapon==3 and not g.belt_active,"mutant cannot use human utility")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
