extends RefCounted

const Kit=preload("res://loadouts.gd")
const UP=Vector3.UP
var burst=0
var buffered=0.
var right_buffer=0.
var next_hand=1
var actions={}
var burns={}
var rack_delay=0.
var rack_kind=""
var reserve_time={}
var timing_error=0.
var rng=RandomNumberGenerator.new()

func _init():
	rng.randomize()

func reset(g):
	interrupt(g)
	g.aux.reset()
	actions.clear()
	burns.clear()
	reserve_time.clear()

func interrupt(g):
	g.aux.interrupt()
	burst=0
	buffered=0.
	right_buffer=0.
	next_hand=1
	rack_delay=0.
	rack_kind=""
	timing_error=0.
	g.arms.shot_age=10.
	g.arms.hand_fired=1

func split(g):
	return g.weapon<2 and Kit.GUNS[g.weapon_id()].effect=="split"

func pressed(g,button):
	if g.weapon>=2 or g.cure_time>0. or g.player.respawn>0.: return
	if button==MOUSE_BUTTON_LEFT: buffered=.12
	if button==MOUSE_BUTTON_RIGHT and split(g): right_buffer=.12

func wants_fire(g):
	return burst>0 or g.fire or buffered>0. or (split(g) and (g.zoom or right_buffer>0.))

func zoom_fov(id):
	if id not in Kit.GUNS: return 46.
	match Kit.GUNS[id].sight:
		"scope": return 18.5
		"optic": return 36.
		"dual","hip": return 56.
	return 46.

func speed(id):
	if id not in Kit.META: return 1.
	if id in Kit.EDGES:
		return {"短刃":1.035,"双持":1.043,"工具":.974}.get(Kit.FAMILY[id],1.)
	if id not in Kit.GUNS: return 1.
	var agility={"冲锋":1.087,"机枪":.877,"霰弹":.952,"狙击":.897,"弩箭":.942,"左轮":.972,"双持":.968}.get(Kit.FAMILY[id],1.)
	if id in ["scout","kac"]: agility+=.09
	if id=="mgl": agility=.861
	if Kit.META[id].form=="gat": agility-=.064
	if Kit.GUNS[id].tune=="light": agility+=.035
	return agility

func tick(g,dt):
	g.arms.shot_age+=dt
	buffered=maxf(0.,buffered-dt)
	right_buffer=maxf(0.,right_buffer-dt)
	if g.weapon>=2 or g.reload_time>0. or not wants_fire(g):
		timing_error=0.
	elif g.shoot_time>0. and g.shoot_time<=dt:
		timing_error=dt-g.shoot_time
	if rack_delay>0.:
		rack_delay-=dt
		if rack_delay<=0. and g.weapon<2: g.sfx.play(rack_kind,.62,.14)
	for id in reserve_time.keys():
		reserve_time[id]-=dt
		if reserve_time[id]<=0.: reserve_time.erase(id)
	if burns.is_empty(): return
	for target in burns.keys():
		var burn=burns[target]
		if not is_instance_valid(target) or target.respawn>0. or not target.infected or target._form!=burn.form or g.player.infected:
			burns.erase(target)
			continue
		burn.next-=dt
		if burn.next>0.: continue
		burn.next+=.29
		burn.count-=1
		g.sparks(target.position+UP*1.077,Color("ff8b27"))
		g.strike(g.player,target,burn.damage,false,"heat")
		if burn.count<=0: burns.erase(target)

# Each trigger operation consumes rounds once. One damage event per target
# preserves shotgun hit markers, armour, kill rewards and knockback.
func shoot(g,charge:float=-1.):
	if g.player.hero or g.player.infected or g.weapon>1 or g.mag[g.weapon]<=0: return
	var id=g.weapon_id()
	var spec=Kit.GUNS[id]
	var kind=spec.effect
	var rounds=1
	var double=spec.sight=="dual"
	var hand=next_hand if double else 1
	if kind=="split":
		var left=g.fire or buffered>0.
		var right=g.zoom or right_buffer>0.
		if left and right and g.mag[g.weapon]>=2:
			hand=0
			rounds=2
		else: hand=-1 if left or not right else 1
	elif double: next_hand=-next_hand
	buffered=0.
	right_buffer=0.
	g.mag[g.weapon]-=rounds
	g.arms.hand_fired=hand
	g.arms.shot_age=0.
	g.arms.shot_step+=1
	actions[id]=actions.get(id,0)+1
	if id=="ember": g.ember_shots+=1
	if id=="frost" or kind=="spin":
		g.spin=minf(1.,g.spin+(.125 if id=="frost" else .067))
	var surge=id=="ember" and g.ember_shots%5==0
	var linked=kind=="arc" and actions[id]%4==0
	var ripple=kind=="ripple" and actions[id]%6==0
	var interval=spec.period
	if kind in ["pair","burst"] or g.aux.selected.get(id,false):
		if kind not in ["pair","burst"]: interval*=.632
		if burst<=0: burst=2 if kind=="pair" else 3
		burst=mini(burst-1,g.mag[g.weapon])
		if burst<=0: interval=.164 if kind=="pair" else .173
	else: burst=0
	var heat_factor=1.-.35*g.spin if id=="frost" or kind=="spin" else 1.
	interval*=heat_factor*(.78 if g.boost>0 or g.player.hero else 1.)
	g.shoot_time=maxf(.012,interval-minf(timing_error,.016667))
	reserve_time[id]=g.shoot_time
	timing_error=0.
	g.recoil=1.
	_report(g,id,spec,surge,linked,hand)
	var sight=g.sight_pose()
	var power=spec.damage*g.attack_multiplier()*(1.78 if g.player.hero else 1.)*(2. if surge else 1.)
	var jitter=(.001+g.kick*spec.jitter+g.sprint*.009)*(1.-.87*g.ads)
	if spec.sight=="scope": jitter+=.017*pow(1.-g.ads,2.)
	var dir=Vector3(rng.randf_range(-jitter,jitter),rng.randf_range(-jitter,jitter),-1.)
	g.kick=minf(1.42,g.kick+spec.kick)
	if kind=="mortar":
		g.missiles.launch_human(g,id,sight.origin,(sight.basis*dir).normalized(),power,-1.,true)
		return
	if kind in ["stone","snow","arrow"]:
		g.missiles.launch_human(g,id,sight.origin,(sight.basis*dir).normalized(),power,charge)
		return
	if ripple:
		g.sfx.play("jump_arc",.44,.12,1.194)
		power*=1.45
	group(g,id,spec,power,dir,sight,rounds,hand,surge,linked,ripple)

func group(g,id,spec,power,dir,sight,rounds=1,hand=1,surge=false,linked=false,ripple=false):
	var from=sight.origin
	var double=spec.sight=="dual"
	var kind=spec.effect
	var pellets=spec.pellets*rounds
	var cap=1
	if kind=="heavy" or ripple: cap=3
	elif id=="comet" or kind=="pierce" or (kind=="bolt" and g.ads>.77): cap=2
	var tint=Color.hex((Kit.PAINT[id]<<8)+255) if id in Kit.HERO else Color("ffe599")
	var victims={}
	var impacts=[]
	var angle=rng.randf_range(0.,TAU)
	var visible=g.ads<.8
	for n in pellets:
		var spread=Vector2.ZERO
		if n>0 and spec.pellets>2:
			var radius=spec.jitter*2.21*sqrt(float(n)/float(pellets-1))*(1.-g.ads*.224)
			spread=Vector2.from_angle(angle+n*2.39996)*radius
		elif pellets==2:
			spread.x=(-.004 if n==0 else .004)
		var ray=(sight.basis*(dir+Vector3(spread.x,spread.y,0))).normalized()
		var end=from+ray*84.
		var wall=g.ray(from,end)
		if wall: end=wall.position
		var hits=_contacts(g,from,end)
		for i in mini(hits.size(),cap):
			var hit=hits[i]
			var f=hit.target
			var crit=hit.crit
			end=hit.point
			if not f in victims: victims[f]={"amount":0.,"crit":false,"point":end}
			var item=victims[f]
			var scale=1.
			if spec.pellets>2: scale=lerpf(1.,.38,smoothstep(7.,31.,hit.distance))
			item.amount+=power*scale*(2.3 if crit else 1.)
			item.crit=item.crit or crit
		if hits.is_empty() and wall and (n==0 or n==pellets-1):
			# Starting an occlusion ray exactly on the surface may put it
			# inside a thin wall. Keep the blast on the side it struck.
			impacts.append(end+wall.normal*.041)
			g.sparks(end,Color("ffd68e"))
		if visible and (n<3 or n==pellets-1):
			var side=(1 if n==0 else -1) if hand==0 else hand
			var offset=Vector3((.226 if double else .123)*side,-.12,-.83)
			var start=from+sight.basis*offset
			if not g.clear(from,start): start=from
			g.trail(start,end,tint,.034 if surge else .012)
	var best=0
	var critical=false
	var fatal=false
	var conduct=null
	for f in victims:
		var hit=victims[f]
		if f.protection>0.:
			g.sparks(hit.point,Color("91ceff"))
			continue
		g.strike(g.player,f,hit.amount,hit.crit,id)
		var dead=f.respawn>0.
		if best==0 or (dead and not fatal) or (dead==fatal and g.last_damage>best):
			best=g.last_damage
			critical=hit.crit
			fatal=dead
		if id=="frost" or spec.tune=="ice": f.chill=maxf(f.chill,.56 if id=="frost" else .352)
		if (ripple or kind=="scatter") and not f.anchored and f.shield<=0. and not dead:
			var planar=(f.position-g.player.position)*Vector3(1,0,1)
			f.push=(f.push+planar.normalized()*(5.1 if ripple else 4.41)).limit_length(9.3)
		if spec.tune=="burn" and not dead:
			burns[f]={"form":f._form,"next":.29,"count":3,"damage":power*.082}
		g.sparks(hit.point,Color("91ceff") if f.shield>0 or id=="frost" else Color("ff5636"))
		if surge: g.sparks(hit.point,Color("ffbf42"))
		if kind=="nova": splash(g,hit.point,power*.43,3.41,id,f,false)
		if linked and conduct==null: conduct=f
	if kind=="nova" and victims.is_empty() and not impacts.is_empty(): splash(g,impacts[0],power*.43,3.41,id,null,false)
	if conduct: _arc(g,conduct,power,tint)
	if best>0:
		g.last_damage=best
		g.hit_crit=critical
		g.hit_fatal=fatal

func _contacts(g,from,end):
	var hits=[]
	for f in g.fighters:
		if not f.infected or f.respawn>0: continue
		var size=1.13 if f.alpha else 1.
		var face=f.position+(UP*1.65-f.basis.z*.24)*size
		var contact=Geometry3D.segment_intersects_sphere(from,end,face,.314*size)
		var head=not contact.is_empty()
		if not head: contact=g.torso_hit(from,end,f.position,size)
		if contact.is_empty(): continue
		hits.append({"target":f,"crit":head,"point":contact[0],"distance":from.distance_to(contact[0])})
	hits.sort_custom(func(a,b):return a.distance<b.distance)
	return hits

func _arc(g,initial,damage,tint):
	var point=initial.position+UP
	var nearest=null
	var distance=5.44
	for f in g.fighters:
		if f==initial or not f.infected or f.respawn>0. or f.protection>0.: continue
		var d=point.distance_to(f.position+UP)
		if d>=distance or not g.clear(point,f.position+UP): continue
		distance=d
		nearest=f
	if nearest==null: return
	var goal=nearest.position+UP
	var last=point
	for n in range(1,8):
		var offset=Vector3(rng.randf_range(-.144,.144),rng.randf_range(-.239,.239),rng.randf_range(-.144,.144))
		var tip=point.lerp(goal,n/7.)+(offset if n<7 else Vector3.ZERO)
		g.trail(last,tip,tint,.044)
		g.trail(last,tip,Color.WHITE,.024)
		last=tip
	g.strike(g.player,nearest,damage*1.82,false,"arc_hit")

func splash(g,center,damage,radius,id,skip,cold,source=null):
	if source==null: source=g.player
	if source.infected: return
	var color=Color("87f7ff") if cold else Color("ffb147")
	for j in 12:
		var from=Vector3(cos(j*TAU/12),.27,sin(j*TAU/12))
		var to=Vector3(cos((j+1)*TAU/12),.27,sin((j+1)*TAU/12))
		g.trail(center+from*.674,center+to*.674,color,.054)
	g.sparks(center,color)
	var mix=1. if source==g.player else clampf(1.-g.player.position.distance_to(center)/25.,0.,1.)
	if mix>.01: g.sfx.play("shatter" if cold else "impact_pop",.593*mix)
	for f in g.fighters:
		if not f.infected or f.respawn>0. or f.protection>0.: continue
		var point=f.position+UP
		var dist=point.distance_to(center)
		if dist>=radius or not g.clear(center,point): continue
		if cold: f.chill=maxf(f.chill,2.3)
		if f!=skip: g.strike(source,f,damage*(1.-dist/radius),false,id)

func _report(g,id,spec,surge,linked,hand):
	if id not in Kit.META:
		g.sfx.play("surge" if surge else id,.72)
		return
	var family=Kit.FAMILY[id]
	var kind=spec.effect
	var sound={"冲锋":"smg","机枪":"belt","狙击":"sniper","霰弹":"buck","步枪":"service","手枪":"sidearm","左轮":"cylinder","双持":"sidearm","弩箭":"string"}.get(family,"sidearm")
	if spec.pellets>2: sound="buck"
	if kind=="snow": sound="snowball"
	if kind=="stone": sound="elastic"
	if kind in ["nova","mortar"]: sound="cannon"
	if kind=="mortar": g.sfx.play("clink",.43,-.21,.76)
	if kind=="spin": sound="rotary"
	if kind=="quiet" or spec.tune=="quiet": sound="suppressed"
	if kind in ["pump","lever","bolt"]:
		rack_delay=.147 if kind!="bolt" else .173
		rack_kind="pump" if kind=="pump" else "action"
	if linked: g.sfx.play("jump_arc",.63)
	var dual=spec.sight=="dual"
	var pan=.274*hand if dual else .04
	var pitch=clampf(1.071-spec.kick*.126+float(id.hash()%17)*.006,.82,1.22)
	if hand!=0:
		g.sfx.play(sound,.685,pan,pitch*rng.randf_range(.967,1.039))
	else:
		g.sfx.play(sound,.63,-.33,pitch*.959)
		g.sfx.play(sound,.63,.33,pitch*1.061)
