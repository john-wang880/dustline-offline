extends RefCounted

# Team attack advances only on a confirmed human-to-mutant conversion.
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

static func hero_contact(g,a,b,dealt:int,heavy_cut:bool,fang:bool):
	if not a.hero or g.duel or not b.infected or a.infected or dealt<=0: return
	var gain=DRAIN if fang else 0.
	if b.hp<=0.: gain+=HERO_FINISH
	elif heavy_cut and not b.anchored: b.interrupt(HIT_STOP)
	a.hp=minf(a.max_hp,a.hp+gain)

# Called exactly once after the victim has changed sides, never at the
# opening draw, on claw contact alone, on redeployment or in drills.
static func infection(g):
	if g.duel or g.practice or g.strain.trial or not g.phased: return
	var gain=g.rules.infection_bonus
	if gain<=0: return
	# The meter belongs to the human side. Returning players rejoin at
	# the current value. Claws never use this multiplier.
	var before=g.attack_percent
	g.attack_percent=mini(CEILING,before+gain)
	if before==g.attack_percent: return
	g.attack_added=(g.attack_added if g.clock-g.attack_flash<.06 else 0)+(g.attack_percent-before)
	g.attack_flash=g.clock
	if before<CEILING and g.can_evolve(): g.tell("攻击力已满   按 E 变身人类英雄",2.6)
