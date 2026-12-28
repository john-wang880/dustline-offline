extends RefCounted

const Kit=preload("res://loadouts.gd")
const Display=preload("res://showroom.gd")
const WEAPONS=["jack","barrett","gatling","mg3"]
const SPAWNS=[
	[Vector3(1.17,0,.41),Vector3(-6.52,3.65,.374),Vector3(6.834,3.65,-7.68),
	 Vector3(22.61,4.454,-9.457),Vector3(10.31,0,15.31),Vector3(-17.9,0,-4.31)],
	[Vector3(1.,0,-4.),Vector3(1.,3.65,9.6),Vector3(5.58,0,16.6),
	 Vector3(-20.,0,-12.2),Vector3(2.45,0,-18.),Vector3(19.1,4.85,9.64)],
	[Vector3(3.3,0,2.5),Vector3(.42,2.35,-16.61),Vector3(10.,0,13.25),
	 Vector3(-13.426,0,-11.976),Vector3(16.75,0,-7.4),Vector3(1.46,4.65,-2.38)]]
const LIFETIME=19.
var last=""
var pos=Vector3.ZERO
var gear=""
var crate:Node3D
var turn:Node3D
var available=0.
var due=0.
var issued=""
var equipped=false

func reset(g):
	remove()
	disarm(g)
	issued=""
	gear=""
	pos=Vector3.ZERO
	last=""
	due=11.

func disarm(g):
	if equipped: g.primary=g.bags[g.bag][0]
	equipped=false

func remove():
	if is_instance_valid(crate): crate.queue_free()
	crate=null
	turn=null
	available=0.

func points(g):
	return g.frontier.CACHE if g.frontier else SPAWNS[0 if g.city else (1 if g.depot else 2)]

func tick(g,dt):
	if not g.phased or g.practice or g.duel: return
	due-=dt
	if available>0.:
		available-=dt
		if available<=0.:
			remove()
			return
		turn.rotation.y+=dt*1.165
		turn.position.y=.91+sin(g.clock*2.84)*.075
	elif due<=0. and g.remain>8.:
		var locations=points(g).duplicate()
		locations.erase(pos)
		var options=WEAPONS.duplicate()
		options.erase(last)
		options.erase(g.primary)
		create(g,locations.pick_random(),options.pick_random())
		due=28.

func reachable(g):
	if available<=0. or g.player.infected or g.player.respawn>0.: return false
	if g.player.position.distance_squared_to(pos)>1.74*1.74: return false
	return g.clear(g._eye(),pos+Vector3.UP*.66)

func take(g):
	if g.player.infected or g.player.respawn>0. or g.practice or g.duel: return
	var pickup=reachable(g)
	if not pickup and issued.is_empty(): return
	if g.melee>0. or g.windup>0. or g.aux.stab>0.:
		g.tell("动作结束后再领用",.77)
		return
	if g.hero_kit:
		g.tell("先按 V 收起英雄装备",.83)
		return
	g._remember_ammo()
	if pickup:
		issued=gear
		equipped=true
		remove()
		var size=Kit.GUNS[issued].stock
		var carried=g.saved_ammo.get(issued,[0,0])
		g.saved_ammo[issued]=[size,maxi(carried[1],mini(Kit.reserve_limit(issued),size*3))]
		g.sfx.play("ammo")
	else:
		equipped=not equipped
	g.primary=issued if equipped else g.bags[g.bag][0]
	g._load_ammo()
	g.fire=false
	g.select_weapon(0,true)
	g.tell("补给武器   "+Kit.LABELS[issued]+"   H 切回" if equipped else "切回背包   H 重新装备补给武器",1.28)

func create(g,at,id):
	remove()
	gear=id
	last=id
	pos=at
	available=LIFETIME
	crate=Node3D.new()
	g.add_child(crate)
	crate.position=pos
	var shell=Display.DisplayModel.new()
	shell._opaque=g.arms._opaque
	crate.add_child(shell)
	shell.scale=Vector3.ONE*.1
	var copper=0xe58429
	var hinge=0x27333e
	var face=0x3b4a4b
	var enamel=0xf6c857
	# Metal flight case. Hinges, extrusion and locks share one mesh.
	shell._box(face,0,2.19,0,10.92,3.72,5.67,.3)
	shell._box(hinge,0,.39,0,11.22,.63,5.98,.12)
	shell._box(copper,0,3.99,0,11.37,1.,5.96,.18)
	shell._box(hinge,0,4.55,0,10.48,.21,5.26,.07)
	for i in [-1.,1.]:
		shell._box(hinge,4.46*i,2.47,0,.853,4.5,6.041,.145)
		shell._box(copper,4.46*i,2.47,0,.406,4.51,6.112,.105)
		for j in [-1.,1.]:
			shell._box(hinge,4.46*i,2.97,3.096*j,.968,1.373,.271,.046)
			shell._box(enamel,4.46*i,3.21,3.264*j,.589,.316,.062,.018)
			shell._box(hinge,5.514*i,2.528,1.76*j,.268,1.761,.44,.023)
		shell._box(hinge,0,2.075,i*2.89,4.21,2.35,.21,.047)
		for j in 3:
			shell._box(enamel,(j-1)*.979,2.16,i*3.06,.49,1.4,.16,.021)
			shell._box(enamel,(j-1)*.979,3.01,i*3.06,.382,.222,.16,.026)
			shell._box(face,5.59*i,2+j*.418,0,.25,.261,2.4,.067)
	for i in 11:
		shell._box(enamel,i*.664-3.32,4.736,0,.493,.102,4.381,.025)
	shell._commit(shell)
	turn=Node3D.new()
	crate.add_child(turn)
	var weapon=Display.DisplayModel.new()
	turn.add_child(weapon)
	weapon.build(id,g.arms._opaque)
	var bounds=AABB()
	for part in weapon.get_children():
		if not part.mesh: continue
		var bb=part.transform*part.get_aabb()
		bounds=bb if bounds.size.is_zero_approx() else bounds.merge(bb)
	weapon.position=-bounds.get_center()
	turn.scale=Vector3.ONE*(1.32/maxf(.1,bounds.size.z))
	turn.position.y=.92
	turn.rotation.y=1.07
	g.sfx.play("ammo",.51)

func marker(h,p,size=9.):
	var u=Vector2.UP*size
	var v=Vector2.RIGHT*size
	h.poly([p+u,p+v,p-u,p-v],h.GOLD)
	for i in 3:
		var x=p.x+(i-1)*size*.293
		h.line(x,p.y-size*.34,x,p.y+size*.34,h.INK,size*.178)

func status(h,g):
	if g.practice or g.duel or g.player.infected: return
	if available>0.:
		var pickup=reachable(g)
		var distance=g.player.position.distance_to(pos)
		var label=Kit.LABELS[gear]
		h.cut(19,220,212,35,h.PLATE,6)
		marker(h,Vector2(42,237),11.)
		h.txt(label,64,236,16,h.GOLD)
		h.txt("%dm"%roundi(distance),162,236,15,h.WHITE,1.)
		h.txt("%ds"%ceili(available),215,236,15,h.GOLD,1.)
		if pickup and g.clock-g.slash_time>1.08:
			h.cut(h.center.x-157,h.height-198,314,43,h.PLATE)
			h.txt("先按 V 收起英雄装备" if g.hero_kit else "[ H ]   领用  "+label,h.center.x,h.height-178,19,h.GOLD,.5)
		elif distance>2.35 and not g.cam.is_position_behind(pos) and g.clear(g._eye(),pos+Vector3.UP):
			var q=g.cam.unproject_position(pos+Vector3.UP*1.427)
			if h.get_rect().has_point(q) and q.distance_to(h.center)>56.: marker(h,q,10.)
	if not issued.is_empty() and not g.hero_kit:
		h.cut(25,h.height-154,223,28,h.PLATE,6)
		h.txt("H   切回背包主武器" if equipped else "H   领用  "+Kit.LABELS[issued],42,h.height-141,15,h.GOLD)
