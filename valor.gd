extends RefCounted

# Ten percentage points per notch. Each life can give each defender
# one contribution award, settled only on defeat by a teammate.
const SHARE=.25
const STEP=2250
const RECENT=8.
const CEILING=250
const SWORD_HEAVY=4070.
const SWORD_LIGHT=2130.
const FANG_HEAVY=3030.
const FANG_LIGHT=1610.
const DRAIN=520.
const HERO_FINISH=1040.
const HIT_STOP=.275

static func hero_damage(multiplier:float,sword:bool,strong:bool):
	var amount=(SWORD_HEAVY if strong else SWORD_LIGHT) if sword else (FANG_HEAVY if strong else FANG_LIGHT)
	return amount*multiplier

static func award(g,a,b,dealt:int,blade:bool,heavy_cut:bool,fang:bool):
	if not b.infected or a.infected or dealt<=0: return
	if a.hero and not g.duel:
		var gain=DRAIN if fang else 0.
		if b.hp<=0.: gain+=HERO_FINISH
		elif heavy_cut and not b.anchored: b.interrupt(HIT_STOP)
		a.hp=minf(a.max_hp,a.hp+gain)
	var classic=not g.ultimate and g.phased and not g.duel and not g.practice
	if classic and a==g.player:
		# Only the local player has a personal charge bar. The squad earns
		# attack through its own confirmed kills regardless of weapon tier.
		a.squad.pressure+=dealt
		while a.squad.pressure>=STEP:
			a.squad.pressure-=STEP
			credit_points(g,a,10,false)
		if g.clock-b.squad.tag_time>RECENT: b.squad.contribution=0
		b.squad.contribution+=dealt
		b.squad.tag_time=g.clock
	if b.hp>0.: return
	if classic and a!=g.player and not g.player.infected:
		if g.clock-b.squad.tag_time<=RECENT and b.squad.contribution>=b.max_hp*SHARE:
			credit_points(g,g.player,10,true)
	credit_points(g,a,20 if blade else 10,false)

# Called exactly once after the victim has changed sides, never at the
# opening draw, on claw contact alone, on redeployment or in drills.
static func infection(g):
	if g.duel or g.practice or g.strain.trial or not g.phased: return
	var gain=g.rules.infection_bonus
	if gain<=0: return
	for human in g.fighters:
		if not human.infected and human.respawn<=0.:
			credit_points(g,human,gain,false,true)

static func credit_points(g,a,points:int,assist:bool,infection_gain=false):
	if a!=g.player:
		a.squad.damage_scale=mini(CEILING,roundi(a.squad.damage_scale*100.)+points)*.01
		return
	var before=g.attack_percent
	g.attack_percent=mini(CEILING,before+points)
	if before==g.attack_percent: return
	g.assist=assist
	g.attack_infection=infection_gain
	g.attack_added=(g.attack_added if g.clock-g.attack_flash<.06 else 0)+(g.attack_percent-before)
	g.attack_flash=g.clock
	if before<CEILING and g.can_evolve(): g.tell("攻击力已满   按 E 变身人类英雄",2.6)
