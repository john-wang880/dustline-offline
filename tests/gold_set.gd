extends "res://tests/inventory.gd"

const Gold=preload("res://gold_set.gd")
const PLAIN=["A012","B001","C002","D001"]
const SET=["A127","B006","C003","D009"]
const SUPPORT=["B006","B009","B015","B020","B025","C003","C009","C011","C018","D009"]
const SKILLS={
	"战场急救":["A055","A058","A082","A087","A094","A101","A104","A127","A128","A135","A138"],
	"强力跳跃":["A028","A030","A056"],
	"撼地震击":["A057","A134"],
	"狂怒咆哮":["A029","A031","A103","A137"]}

func roster():
	for slot in 4:
		for id in Kit.OPTIONS[slot]:
			var bag=PLAIN.duplicate()
			bag[slot]=id
			var label=""
			for skill in SKILLS:
				if id in SKILLS[skill]: label=skill
			var gold=id in SUPPORT or label!=""
			expect(Gold.pieces(bag)==int(gold),"2016 eligibility "+id)
			expect(Gold.challenge(id)==label,"challenge label "+id)
	for mask in 16:
		var bag=PLAIN.duplicate()
		var count=0
		for slot in 4:
			if mask & (1<<slot):
				bag[slot]=SET[slot]
				count+=1
		expect(Gold.pieces(bag)==count and Gold.magazines([bag])==count and Gold.active([bag])==(count>0),"threshold "+str(mask))
	expect(Gold.magazines([["A125","B009","C011","D001"],["A101","B001","C002","D009"]])==2,"no cross-bag pooling, double-counted pairs or 2017 bow")
	expect(Gold.magazines(Kit.BASES)==2,"default bag contains two permanent gold items")

# Exercise every playable primary and sidearm first without the set, then
# again with a qualifying loadout in another bag, including the odd reserve
# size on A069 and the continuous ammunition pool on A095.
func all_guns():
	for enabled in [false,true]:
		g.bags[2]=(SET if enabled else PLAIN).duplicate()
		for slot in 2:
			g.bags[0]=PLAIN.duplicate()
			for id in Kit.OPTIONS[slot]:
				g.bags[0][slot]=id
				g.equip(0)
				var stock=Kit.GUNS[id].stock
				var double_pouch=Kit.FAMILY[id]=="霰弹" or id in ["A060","A086"]
				var loaded=stock
				var n=4 if enabled else int(Kit.is_gold(id))
				var spare=Kit.reserve_limit(id)+stock*(3+int(double_pouch)+n)
				if id=="A069": spare=770+180*n
				if id=="A095":
					spare=0
					loaded=500+100*n
				expect(g.stock[slot]==loaded and g.mag[slot]==loaded,"loaded %s %s"%[id,enabled])
				expect(g.reserve[slot]==spare and not g.short_on_ammo(),"reserve %s %s"%[id,enabled])

func edit_set(items):
	# Follow real locker ordering. The new bags replace the old ones before
	# equipment is stowed, even when the selected bag didn't change.
	g.locker()
	g.draft[2]=items.duplicate()
	g.close_locker(true)

func recharge():
	var box=g.supply[0]
	box.delay=0.
	g.player.position=box.pos
	g._update_items(1./60.)
	expect(box.delay>0. and not g.short_on_ammo() and g.reload_time==0.,"pickup fills carried weapons and cancels reload")

# One additional magazine per gold slot, counted in a single bag.
func stow():
	g.equip(2)
	expect(g.mag==[38,10] and g.reserve==[342,110],"four pieces award four magazines")
	g.shoot()
	g.reload_gun()
	g._local(g.reload_max+.05)
	expect(g.mag==[38,10] and g.reserve==[341,110],"real AK reload")
	g.reserve[1]-=6
	edit_set(["A127","B006","C003","D001"])
	expect(g.reserve==[304,100],"removing the partial fourth magazine preserves the other three")
	edit_set(["A127","B006","C002","D001"])
	expect(g.reserve==[266,90],"two pieces give two magazines")
	edit_set(SET)
	expect(g.reserve==[341,104],"reattach unspent rounds only")
	g.reserve=[0,0]
	for swap in 4:
		edit_set(PLAIN)
		edit_set(SET)
		g.equip(1)
		g.equip(2)
		expect(g.reserve==[0,0],"empty magazines stay empty "+str(swap))
	g.reserve[0]=1
	g.mag[0]=0
	g.reload_gun()
	expect(g.reload_time>0.,"reload pending")
	recharge()
	expect(g.mag==[38,10] and g.reserve==[342,110],"resupply restores both bonuses")
	g.equip(1)
	edit_set(PLAIN)
	g.reserve[0]=7
	edit_set(SET)
	expect(g.reserve[0]==127,"set equipped on a partly spent weapon")
	g.reserve[0]-=6
	edit_set(PLAIN)
	expect(g.reserve[0]==7,"unused bonus cannot leak into ordinary reserve")
	edit_set(SET)
	expect(g.reserve[0]==121,"only 114 bonus rounds left")
	g.reserve[0]=0
	edit_set(PLAIN)
	recharge()
	edit_set(SET)
	expect(g.reserve[0]==150 and g.short_on_ammo(),"ordinary pickup leaves detached bonus empty")
	recharge()
	expect(g.reserve[0]==270,"active pickup replenishes bonus rounds")

func attachments():
	g.bags[1]=["A051","B006","C003","D009"]
	edit_set(PLAIN)
	expect(g.reserve==[280,100] and g.aux.amount("A051")==5,"three support slots qualify, launcher capacity unchanged")
	g.aux.counts["A051"]=1
	g.grenades=0
	g.pouch=0
	g.equip(0)
	g.equip(1)
	expect(g.aux.amount("A051")==1 and g.grenades==0 and g.pouch==0,"switching never grants explosives")
	expect(g.reserve==[280,100],"spent grenade still counts as equipment")
	recharge()
	expect(g.aux.amount("A051")==5 and g.grenades==1 and g.pouch==1,"normal supply limits")
	g.bags[1]=PLAIN.duplicate()
	edit_set(SET)

func pool():
	g.bags[0]=["A095","B006","C003","D009"]
	g.equip(0)
	expect(g.stock[0]==900 and g.mag[0]==900 and g.reserve[0]==0,"no stacking from multiple sets")
	g.shoot()
	g.reload_gun()
	expect(g.mag[0]==899 and g.reload_time==0.,"continuous fire never requires reload")
	g.bags[0][3]="D001"
	edit_set(PLAIN)
	expect(g.stock[0]==700 and g.mag[0]==700,"detach extra pool")
	edit_set(SET)
	expect(g.mag[0]==899,"restore only remaining extra pool")
	g.mag[0]=0
	edit_set(PLAIN)
	edit_set(SET)
	expect(g.mag[0]==0 and g.reserve[0]==0,"pool cannot refill from swapping")
	recharge()
	expect(g.mag[0]==900 and Kit.GUNS.A095.stock==300,"green box fills 900 without changing base data")

func moon():
	g.bags[0]=["A124","B037","C002","D001"]
	g.equip(0)
	expect(g.reserve==[700,168] and g.skills.pieces(g)==2,"gold plus moon")
	g.reserve[0]-=7
	edit_set(PLAIN)
	expect(g.reserve==[420,112],"moon without gold")
	g.reserve[0]-=4
	edit_set(SET)
	expect(g.reserve[0]==689,"partially spent bonuses stack")
	g.bags[0][1]="B001"
	g.equip(0)
	expect(g.reserve[0]==623,"gold and moon balances remain independent")
	g.bags[0][1]="B037"
	g.equip(0)
	expect(g.reserve[0]==689,"return to the pair")

func cache_and_roles():
	g.bags[0]=["A012","B006","C003","D001"]
	g.equip(0)
	edit_set(PLAIN)
	g.cache.create(g,g.player.position,"A030")
	key(KEY_H)
	expect(g.cache.equipped and g.primary=="A030" and g.reserve==[30,90],"temporary gold cannot complete a set")
	key(KEY_H)
	edit_set(SET)
	key(KEY_H)
	expect(g.cache.equipped and g.reserve==[30,110],"temporary gun excluded, permanent sidearm benefits")
	g.bags[0][0]="A030"
	g.equip(0)
	expect(g.reserve[0]==135,"own copy receives pouches and four set magazines")
	g.reserve[0]-=4
	key(KEY_H)
	expect(g.reserve[0]==30,"cache has no access to permanent bonus")
	g.reserve[0]-=6
	key(KEY_H)
	expect(g.reserve[0]==125,"shared normal reserve plus 101 permanent rounds")
	g.player.evolve()
	key(KEY_H)
	key(KEY_B)
	expect(g.player.hero and g.weapon==2 and g.panel=="" and g.cache.issued=="" and g.reserve==[24,40],"heroes have no active firearm bonuses")
	g.player.change(true)
	expect(g.weapon==3 and g.reserve==[24,40],"infected cannot claim bonuses")
	g.player.change(false)
	expect(g.reserve==[125,110],"restore remaining ammo without a refill")
	for skill in SKILLS:
		g.bags[0][0]=SKILLS[skill][0]
		g.equip(0)
		g.player.hp=20.
		g.player.special=0.
		g.boost=0.
		key(KEY_F)
		expect(g.boost==5.5 and g.player.hp==65. and g.player.special==22.,"normal F instead of "+skill)

func mode_allowances():
	g.bags=[["A086","B001","C002","D001"],["A060","B001","C002","D001"],["A095","B001","C002","D001"]]
	for ultimate in [false,true]:
		g.ultimate=ultimate
		g.equip(0)
		g.start()
		expect(g.mag==[70,17] and g.reserve==[420,102],"mode + both pouches for primary and pistol "+str(ultimate))
		g.equip(1)
		expect(g.mag[0]==20 and g.reserve[0]==160,"Type 56 keeps its 80 base rounds and gains 4 magazines")
		g.equip(2)
		expect(g.mag[0]==500 and g.reserve[0]==0,"G11 has two extensions and no reloadable spares")
		g.go_menu()
	g.equip(0)
	for training in [true,false]:
		g.start(training,0,not training)
		expect(g.mag==[70,17] and g.reserve==[140,51],"standard reserves in training and sparring "+str(training))
		g.go_menu()

func presets():
	var saved=g.bags.duplicate(true)
	for i in 3:
		g.equip(i)
		key(KEY_B)
		var original=g.draft[i].duplicate()
		key(KEY_G)
		expect(g.panel=="locker" and Gold.pieces(g.draft[i])==4 and g.bags==saved,"quick gold draft "+str(i))
		for slot in 4:
			if Kit.is_gold(original[slot]): expect(g.draft[i][slot]==original[slot],"preserve chosen gold slot")
		key(KEY_G)
		expect(g.draft[i]==original,"undo within the current bag")
		key(KEY_G)
		key(KEY_ESCAPE)
		expect(g.bags==saved,"can cancel quick equip")
	g.equip(0)
	key(KEY_B)
	key(KEY_G)
	key(KEY_B)
	expect(Gold.pieces(g.bags[0])==4 and g.bags[1]==saved[1],"commit only selected bag")
	g.start()
	await physics_frame
	g.steps.local(g,.3)
	var prints=g.FX.filter(func(fx):return fx.has("boot"))
	expect(prints.size()>0,"gold footsteps on active human")
	g.player.change(true)
	g._update_items(.02)
	if prints.size()>0: expect(not prints[-1].node.visible,"footprint hidden on infection")
	g.go_menu()

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	roster()
	g.bags=Kit.BASES.duplicate(true)
	await presets()
	g.bags=[PLAIN.duplicate(),PLAIN.duplicate(),PLAIN.duplicate()]
	g.equip(0)
	g.start()
	await physics_frame
	g.clock=1.
	all_guns()
	stow()
	attachments()
	pool()
	moon()
	cache_and_roles()
	g.equip(2)
	g.mag=[1,0]
	g.reserve=[0,0]
	g.start()
	expect(g.mag==[38,10] and g.reserve==[342,110],"round reset")
	g.go_menu()
	mode_allowances()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
