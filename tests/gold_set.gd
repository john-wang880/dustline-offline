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
		expect(Gold.pieces(bag)==count and Gold.active([bag])==(count>=3),"threshold "+str(mask))
	expect(not Gold.active([["A125","B009","C011","D001"],["A101","B001","C002","D009"]]),"no cross-bag pooling, double-counted pairs or 2017 bow")
	expect(not Gold.active(Kit.BASES),"unchanged default bags")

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
				var extra=stock if enabled and id!="A095" else 0
				var loaded=stock+(100 if enabled and id=="A095" else 0)
				expect(g.stock[slot]==loaded and g.mag[slot]==loaded,"loaded %s %s"%[id,enabled])
				expect(g.reserve[slot]==Kit.reserve_limit(id)+extra and not g.short_on_ammo(),"reserve %s %s"%[id,enabled])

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

func stow():
	g.equip(2)
	expect(g.mag==[38,10] and g.reserve==[114,50],"four pieces award only one magazine")
	g.shoot()
	g.reload_gun()
	g._local(g.reload_max+.05)
	expect(g.mag==[38,10] and g.reserve==[113,50],"real AK reload")
	g.reserve[1]-=6
	edit_set(["A127","B006","C003","D001"])
	expect(g.reserve==[113,44],"three pieces keep partial bonuses")
	edit_set(["A127","B006","C002","D001"])
	expect(g.reserve==[76,40],"two pieces cannot use set magazines")
	edit_set(SET)
	expect(g.reserve==[113,44],"reattach unspent rounds only")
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
	expect(g.mag==[38,10] and g.reserve==[114,50],"resupply restores both bonuses")
	g.equip(1)
	edit_set(PLAIN)
	g.reserve[0]=7
	edit_set(SET)
	expect(g.reserve[0]==37,"set equipped on a partly spent weapon")
	g.reserve[0]-=6
	edit_set(PLAIN)
	expect(g.reserve[0]==7,"unused bonus cannot leak into ordinary reserve")
	edit_set(SET)
	expect(g.reserve[0]==31,"only 24 bonus rounds left")
	g.reserve[0]=0
	edit_set(PLAIN)
	recharge()
	edit_set(SET)
	expect(g.reserve[0]==60 and g.short_on_ammo(),"ordinary pickup leaves detached bonus empty")
	recharge()
	expect(g.reserve[0]==90,"active pickup replenishes bonus rounds")

func attachments():
	g.bags[1]=["A051","B006","C003","D009"]
	edit_set(PLAIN)
	expect(g.reserve==[105,50] and g.aux.amount("A051")==5,"three support slots qualify, launcher capacity unchanged")
	g.aux.counts["A051"]=1
	g.grenades=0
	g.pouch=0
	g.equip(0)
	g.equip(1)
	expect(g.aux.amount("A051")==1 and g.grenades==0 and g.pouch==0,"switching never grants explosives")
	expect(g.reserve==[105,50],"spent grenade still counts as equipment")
	recharge()
	expect(g.aux.amount("A051")==5 and g.grenades==1 and g.pouch==1,"normal supply limits")
	g.bags[1]=PLAIN.duplicate()
	edit_set(SET)

func pool():
	g.bags[0]=["A095","B006","C003","D009"]
	g.equip(0)
	expect(g.stock[0]==400 and g.mag[0]==400 and g.reserve[0]==0,"no stacking from multiple sets")
	g.shoot()
	g.reload_gun()
	expect(g.mag[0]==399 and g.reload_time==0.,"continuous fire never requires reload")
	g.bags[0][3]="D001"
	edit_set(PLAIN)
	expect(g.stock[0]==300 and g.mag[0]==300,"detach extra pool")
	edit_set(SET)
	expect(g.mag[0]==399,"restore only remaining extra pool")
	g.mag[0]=0
	edit_set(PLAIN)
	edit_set(SET)
	expect(g.mag[0]==0 and g.reserve[0]==0,"pool cannot refill from swapping")
	recharge()
	expect(g.mag[0]==400 and Kit.GUNS.A095.stock==300,"green box fills 400 without changing base data")

func moon():
	g.bags[0]=["A124","B037","C002","D001"]
	g.equip(0)
	expect(g.reserve==[280,84] and g.skills.pieces(g)==2,"gold plus moon")
	g.reserve[0]-=7
	edit_set(PLAIN)
	expect(g.reserve==[210,70],"moon without gold")
	g.reserve[0]-=4
	edit_set(SET)
	expect(g.reserve[0]==269,"partially spent bonuses stack")
	g.bags[0][1]="B001"
	g.equip(0)
	expect(g.reserve[0]==203,"gold and moon balances remain independent")
	g.bags[0][1]="B037"
	g.equip(0)
	expect(g.reserve[0]==269,"return to the pair")

func cache_and_roles():
	g.bags[0]=["A012","B006","C003","D001"]
	g.equip(0)
	edit_set(PLAIN)
	g.cache.create(g,g.player.position,"A030")
	key(KEY_H)
	expect(g.cache.equipped and g.primary=="A030" and g.reserve==[30,40],"temporary gold cannot complete a set")
	key(KEY_H)
	edit_set(SET)
	key(KEY_H)
	expect(g.cache.equipped and g.reserve==[30,50],"temporary gun excluded, permanent sidearm benefits")
	g.bags[0][0]="A030"
	g.equip(0)
	expect(g.reserve[0]==45,"own copy receives one magazine")
	g.reserve[0]-=4
	key(KEY_H)
	expect(g.reserve[0]==30,"cache has no access to permanent bonus")
	g.reserve[0]-=6
	key(KEY_H)
	expect(g.reserve[0]==35,"shared normal reserve plus 11 permanent rounds")
	g.player.evolve()
	key(KEY_H)
	key(KEY_B)
	expect(g.player.hero and g.weapon==2 and g.panel=="" and g.cache.issued=="" and g.reserve==[24,40],"heroes have no active firearm bonuses")
	g.player.change(true)
	expect(g.weapon==3 and g.reserve==[24,40],"infected cannot claim bonuses")
	g.player.change(false)
	expect(g.reserve==[35,50],"restore remaining ammo without a refill")
	for skill in SKILLS:
		g.bags[0][0]=SKILLS[skill][0]
		g.equip(0)
		g.player.hp=20.
		g.player.special=0.
		g.boost=0.
		key(KEY_F)
		expect(g.boost==5.5 and g.player.hp==65. and g.player.special==22.,"normal F instead of "+skill)

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	roster()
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
	expect(g.mag==[38,10] and g.reserve==[114,50],"round reset")
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
