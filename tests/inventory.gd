extends SceneTree
const Kit=preload("res://loadouts.gd")
const Cells=preload("res://locker_assets/index.gd")
var checks=0
var failures=0
var g
func expect(ok,label):
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
func _initialize():
	g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child.call_deferred(g)
	run.call_deferred()
func key(code):
	var event=InputEventKey.new()
	event.pressed=true
	event.keycode=code
	event.physical_keycode=code
	g._input(event)
func click(id):
	g.hud.activate(id)
func set_item(slot,id):
	click("cat"+str(slot))
	click("gear"+str(Kit.OPTIONS[slot].find(id)))
func check_packs():
	var soldier=preload("res://infantry.gd").new()
	root.add_child(soldier)
	for variant in [1,2]:
		var key="F02"+str(variant-1)
		expect(g.hud.locker.BADGES[variant].resource_path.ends_with(key+".png"),"backpack icon "+key)
		soldier.setup(variant,1,"A091",false)
		expect(soldier._satchel_code==key and soldier._satchel.mesh!=null,"mounted "+key)
		soldier.animate(.4,.8,0.,0.,0.,true)
		var seat=soldier._global[soldier.CHEST].affine_inverse()*soldier._satchel.transform
		expect(seat.is_equal_approx(soldier._seat),"retains seat in air "+key)
	soldier.setup(3,1,"A091",false,"P002")
	expect(soldier._satchel==null,"no decoration leaks to same skin on a different bot")
	soldier.setup(1,1,"A091",false)
	soldier.setup(1,1,"A091",true)
	expect(soldier._satchel==null,"hero keeps its own silhouette")
	soldier.free()

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	check_packs()
	var legacy=[["rifle","pistol","axe"],["ember","comet","knife"],["frost","jade","thunder"]]
	var bags=Kit.read_bags(legacy)
	for i in 3:
		expect(bags[i].slice(0,3)==legacy[i].map(func(id):return Kit.FROM_OLD[id]) and bags[i][3]==Kit.BASES[i][3],"legacy 3-slot migration")
	expect(Kit.read_bags([[null,0,{},false],[],null])==Kit.BASES,"bad types use defaults")
	expect(Kit.read_bags([["knife","grenade","ember","pistol"],[],null])==Kit.BASES,"bad slots use defaults")
	var count=0
	var originals=0
	g.locker()
	var seen={}
	for slot in 4:
		click("cat"+str(slot))
		expect(g.hud.locker.ids==Kit.OPTIONS[slot],"uncut list")
		var group=Kit.FILTERS[slot]
		for n in group.size():
			click("group"+str(n))
			expect(not g.hud.locker.ids.is_empty(),"filter nonempty "+group[n])
			for id in g.hud.locker.ids:
				expect(n==0 or Kit.FAMILY[id]==group[n] or (group[n]=="特种" and Kit.FAMILY[id]=="弩箭") or (group[n]=="英雄" and id in Kit.HERO),"class "+id)
		click("group0")
		click("standard")
		originals+=g.hud.locker.ids.size()
		for id in g.hud.locker.ids: expect(id not in Kit.META or Kit.META[id].base.is_empty(),"no variants "+id)
		click("standard")
		for id in Kit.OPTIONS[slot]:
			var n=Kit.OPTIONS[slot].find(id)
			expect(id not in seen and id in Cells.CELLS and Cells.CELLS[id]==count,"icon linked "+id)
			seen[id]=true
			count+=1
			expect(not Kit.LABELS[id].is_empty() and not Kit.PERKS[id].is_empty(),"label and perk "+id)
			var readout=g.hud.locker._stats(id)
			expect(readout.size()==4,"four stats "+id)
			expect(readout[0][1]==str(Kit.ENTRIES[id].impact.base[0]),"base stat matches volley "+id)
			if slot==2: expect(readout[1][1]==str(Kit.ENTRIES[id].impact.heavy[0]),"melee stat matches front heavy "+id)
			click("gear"+str(n))
			expect(g.draft[0][slot]==id,"equip index "+str(n))
			g.hud.locker.refresh(g,true)
			expect(g.hud.locker.page==floori(float(n)/12.),"active page "+id)
			expect(Kit.read_bags(g.draft)==g.draft,"serialize "+id)
		click("cat"+str(slot))
		var page=g.hud.locker.page
		key(KEY_D)
		expect(g.hud.locker.page==(page+1)%g.hud.locker.pages(),"page forward")
		key(KEY_A)
		expect(g.hud.locker.page==page,"page backward")
	expect(count==Cells.CELLS.size(),"one tile per option")
	key(KEY_ESCAPE)
	expect(g.bags==Kit.BASES,"discard full browse")
	key(KEY_B)
	set_item(0,"A031")
	click("rotary")
	expect(g.hud.locker.old_rotary and not g.classic_rotary and g.hud.locker._stats("A031")[3][1]=="7.00","classic is a draft")
	key(KEY_ESCAPE)
	key(KEY_B)
	set_item(0,"A031")
	expect(not g.hud.locker.old_rotary and g.hud.locker._stats("A031")[3][1]=="5.32","enhanced after discard")
	key(KEY_K)
	key(KEY_ENTER)
	expect(g.classic_rotary and g.options.get_value("gear","classic_rotary",false),"rotary choice saved")
	key(KEY_B)
	set_item(0,"A031")
	key(KEY_K)
	set_item(0,Kit.BASES[0][0])
	key(KEY_ENTER)
	expect(not g.classic_rotary and g.bags==Kit.BASES,"independent profile reset")
	key(KEY_B)
	set_item(3,"D015")
	click("blast_level")
	expect(g.hud.locker._stats("D015")[0][1]=="342" and not g.low_football,"lower damage is a draft")
	key(KEY_ESCAPE)
	key(KEY_B)
	set_item(3,"D015")
	expect(g.hud.locker._stats("D015")[0][1]=="1300","discard low setting")
	key(KEY_K)
	key(KEY_ENTER)
	expect(g.low_football and g.options.get_value("gear","low_football",false),"conservative blast saved")
	key(KEY_B)
	click("cat3")
	key(KEY_K)
	key(KEY_ENTER)
	expect(not g.low_football,"switch to full damage")
	key(KEY_B)
	key(KEY_3)
	set_item(0,"A068")
	set_item(1,"B020")
	set_item(2,"C006")
	set_item(3,"D013")
	key(KEY_ENTER)
	expect(g.bags[2]==["A068","B020","C006","D013"],"persist all four")
	expect(g.payload=="D013" and g.bag==2,"activate all slots")
	g.start()
	g.mag[0]=17
	g.reserve[1]=5
	g.grenades=0
	key(KEY_B)
	key(KEY_1)
	key(KEY_ENTER)
	expect(g.weapon_id()=="A033" and g.grenades==0,"switch preserves spent utility")
	key(KEY_B)
	key(KEY_3)
	key(KEY_ENTER)
	expect(g.mag[0]==17 and g.reserve[1]==5 and g.grenades==0,"weapon ammo survives switching")
	g.go_menu()
	print(count," entries, ",originals," base, ",count-originals," packages. ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
