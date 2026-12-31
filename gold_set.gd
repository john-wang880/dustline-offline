extends RefCounted

# Archive16, 2016 bio profile. Only the permanent bag slots qualify.
# Challenge skills are labels for the locker and manual, never F actions.
const Kit=preload("res://loadouts.gd")
const CHALLENGE={
	"步枪":"战场急救","冲锋":"战场急救","狙击":"强力跳跃",
	"弩箭":"强力跳跃","霰弹":"撼地震击","机枪":"狂怒咆哮"}
const POOL_UNIT=100
# The 2016 pouches grant one magazine, except shotguns and two weapons
# with documented two-magazine gains (Type 56 and the twin SMGs).
const DOUBLE_POUCH=["A060","A086"]

static func pieces(bag):
	var count=0
	for slot in mini(4,bag.size()):
		var id=bag[slot]
		if Kit.is_gold(id) and id[0]=="ABCD"[slot]: count+=1
	return count

# Each gold slot in the best single set grants one independent spare
# magazine on every permanent gun. Copies in other bags never stack.
static func magazines(bags):
	var n=0
	for bag in bags: n=maxi(n,pieces(bag))
	return n

static func active(bags):
	return magazines(bags)>0

const QUICK_SETS=[
	["A127","B006","C003","D009"],
	["A030","B009","C011","D009"],
	["A031","B015","C009","D009"]]

static func complete(bag,index):
	var result=bag.duplicate()
	for i in 4:
		if not Kit.is_gold(bag[i]): result[i]=QUICK_SETS[index][i]
	return result

static func challenge(id):
	if not Kit.is_gold(id) or id[0]!="A": return ""
	return CHALLENGE.get(Kit.FAMILY[id],"")

# Keep the spare magazines separate from saved_ammo[id] = [loaded, reserve].
# This lets H issue a temporary copy of the same gun without spending its
# set bonuses. A locker edit replaces g.bags *before* the old guns are saved,
# so remember which bonuses were mounted when the guns were loaded.
var mounted={}
var remaining={}

func reset():
	mounted.clear()
	remaining.clear()

# Ordinary personal gun in either mutation mode. The ledger tracks each
# pouch independently across bag changes. The catalog uses the same rule.
static func personal_pouches(id):
	var sources=["family","mutation"]
	# Continuous feed uses two extensions and has no spare magazine.
	if Kit.GUNS[id].effect=="cell": return sources
	# A069 already includes the 180 rounds granted by the mode.
	if id!="A069": sources.append("round")
	if Kit.FAMILY[id]=="霰弹" or id in DOUBLE_POUCH: sources.append("family2")
	return sources

static func _bonuses(g,id):
	var result=[]
	if id not in Kit.ENTRIES or (g.cache.equipped and id==g.primary): return result
	if g.player and (g.player.hero or g.player.infected): return result
	if g.player and not g.practice and not g.duel: result=personal_pouches(id)
	if id in Kit.MOON and g.skills.pieces(g)>=2: result.append("moon")
	for i in magazines(g.bags): result.append("gold%d"%i)
	return result

static func capacity(g,id):
	if Kit.GUNS[id].effect=="cell": return 0
	return Kit.reserve_limit(id)+_bonuses(g,id).size()*Kit.GUNS[id].stock

static func load_ammo(g):
	var ledger=g.skills.gold
	ledger.mounted.clear()
	for slot in 2:
		var id=[g.primary,g.sidearm][slot]
		var gun=Kit.GUNS[id]
		var limit=Kit.reserve_limit(id)
		var counts=g.saved_ammo.get(id,[gun.stock,limit])
		g.stock[slot]=gun.stock
		g.mag[slot]=mini(counts[0],gun.stock)
		g.reserve[slot]=mini(counts[1],limit)
		var bonuses=_bonuses(g,id)
		if bonuses.is_empty(): continue
		ledger.mounted[id]=bonuses
		var available=ledger.remaining.get(id,{})
		for source in bonuses:
			if gun.effect=="cell":
				g.stock[slot]+=POOL_UNIT
				g.mag[slot]+=available.get(source,POOL_UNIT)
			else:
				g.reserve[slot]+=available.get(source,gun.stock)

static func remember_ammo(g):
	var ledger=g.skills.gold
	for slot in 2:
		var id=[g.primary,g.sidearm][slot]
		var counts=[g.mag[slot],g.reserve[slot]]
		if id in ledger.mounted:
			var gun=Kit.GUNS[id]
			var pool=gun.effect=="cell"
			var index=0 if pool else 1
			var unit=POOL_UNIT if pool else gun.stock
			var limit=gun.stock if pool else Kit.reserve_limit(id)
			var base=g.saved_ammo[id][index] if id in g.saved_ammo else limit
			var full=counts[index]==limit+unit*ledger.mounted[id].size()
			var available=ledger.remaining.get_or_add(id,{})
			# The gun may already have been nearly empty when a set was
			# equipped. Spend bonus rounds first, then its original rounds.
			# Only a real refill can increase a previously used magazine.
			for source in ledger.mounted[id]:
				var cap=unit if full else available.get(source,unit)
				available[source]=clampi(counts[index]-base,0,cap)
				counts[index]-=available[source]
		g.saved_ammo[id]=counts
