extends RefCounted
# The archive stores total damage to chest, head, legs and abdomen, in
# that order. One projectile of a shotgun contributes only its own share.
const Kit=preload("res://loadouts.gd")

# An exact full group can be slightly off after pellet and hit-zone
# arithmetic. A fixed tolerance preserves real falloff even at high HP.
static func snapped_damage(amount:float)->float:
	var closest=roundf(amount)
	return closest if absf(amount-closest)<.0001 else amount

# All hits made by one trigger, swing or blast use the same starting
# bonuses. A fatal contact takes priority in the reticle even when the
# last enemy in the roster only takes glancing damage.
class Volley:
	var power:float
	var ash:bool
	var damage:=0
	var fatal:=false
	var critical:=false
	var armor:=false

	func _init(g):
		power=g.attack_multiplier()
		ash=g.skills.ash>0.

	func record(amount:int,kill:bool,head:bool,shielded:bool=false):
		if kill!=fatal:
			if not kill: return
		elif amount<damage or (amount==damage and not head): return
		damage=amount
		fatal=kill
		critical=head
		armor=shielded

	func display(g):
		if damage<=0: return
		g.last_damage=damage
		g.hit_fatal=fatal
		g.hit_crit=critical
		g.hit_armor=armor

static func zone(height:float,head:bool):
	if head: return 1
	if height<.79: return 2
	if height<1.11: return 3
	return 0

static func multiplier(id,area:int,charge:float=0.):
	if id not in Kit.ENTRIES: return 2.3 if area==1 else 1.
	var table=Kit.ENTRIES[id].impact
	var base=table.base
	if base[0]<=0: return 1.
	var value=float(base[area])
	if charge>0. and table.has("full"): value=lerpf(value,float(table.full[area]),clampf(charge,0.,1.))
	return value/base[0]

static func blade(id,origin:Vector3,facing:Vector3,target,strong:bool,mounted:bool=false):
	var size=1.13 if target.alpha else 1.
	var delta=target.position-origin
	var flat=Vector2(delta.x,delta.z)
	var at=flat.length()/maxf(.25,Vector2(facing.x,facing.z).length())
	var point=origin+facing*at
	var height=(point.y-target.position.y)/size
	var area=zone(height,height>1.45 and height<2.04)
	var rear=not mounted and delta.normalized().dot(-target.basis.z)>.57
	var key=("ambush" if strong else "rear") if rear else ("heavy" if strong else "base")
	var table=Kit.ENTRIES[id].impact
	var amounts=table.get(key,table.get("heavy",table.base) if strong else table.base)
	return Vector2(amounts[area],1. if area==1 else 0.)
