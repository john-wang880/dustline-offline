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

# Keep the firearm ray and its hit zones independent of the melee window.
const HEAD_LOW=1.33
const HEAD_HIGH=2.23

static func blade_height(origin:Vector3,facing:Vector3,target)->float:
	var feet=target.upper(0.)
	var radius=Vector2(feet.x-origin.x,feet.z-origin.z).length()
	var along=radius/maxf(.25,Vector2(facing.x,facing.z).length())
	return (origin.y+facing.y*along-feet.y)/(1.13 if target.alpha else 1.)

const BAYONET_HEAD_LOW=1.24
const BAYONET_HEAD_HIGH=2.46

static func head_band(origin:Vector3,facing:Vector3,target,bayonet:bool=false)->bool:
	var y=blade_height(origin,facing,target)
	if bayonet:
		if y<BAYONET_HEAD_LOW or y>BAYONET_HEAD_HIGH: return false
	elif y<HEAD_LOW or y>HEAD_HIGH: return false
	return target.game.clear(origin,target.upper((1.13 if target.alpha else 1.)*clampf(y,1.46,1.80)))

static func blade(id,origin:Vector3,facing:Vector3,target,strong:bool,mounted:bool=false):
	var delta=target.position-origin
	var bayonet=mounted and Kit.ALT.get(id,"")=="bayonet"
	var area=zone(blade_height(origin,facing,target),head_band(origin,facing,target,bayonet))
	var rear=not mounted and delta.normalized().dot(-target.basis.z)>.57
	var key=("ambush" if strong else "rear") if rear else ("heavy" if strong else "base")
	var table=Kit.ENTRIES[id].impact
	var amounts=table.get(key,table.get("heavy",table.base) if strong else table.base)
	return Vector2(amounts[area],1. if area==1 else 0.)
