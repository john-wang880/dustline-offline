extends RefCounted

const Kit=preload("res://loadouts.gd")
const UP=Vector3.UP
var opening=preload("res://shot_series.gd").new()
var burst=0
var buffered=0.
var right_buffer=0.
var next_hand=1
var actions={}
var burns={}
var rack_delay=0.
var rack_kind=""
var reserve_time={}
# Per weapon, not per bag. An interrupted or cancelled reload is free.
var first_reload_used={}
var twins={}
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
	first_reload_used.clear()
	twins.clear()

func interrupt(g):
	g.impact_pulse=0.
	g.aux.interrupt()
	g.skills.interrupt(g)
	opening.clear()
	burst=0
	buffered=0.
	right_buffer=0.
	next_hand=1
	rack_delay=0.
	rack_kind=""
	timing_error=0.
	g.arms.shot_age=10.
	g.arms.hand_fired=1
	g.arms.fired_at=Vector2(-100.,-100.)

func split(g):
	return g.weapon<2 and Kit.GUNS[g.weapon_id()].effect=="split"

# Split-trigger weapons keep the inventory total for ammo persistence,
# plus each hand's rounds and next shot time, even when switching bags.
func hands(id,count):
	var pair=twins.get(id)
	if not pair or pair.rounds.x+pair.rounds.y!=count:
		pair={"rounds":Vector2i(ceili(count*.5),floori(count*.5)),"ready":Vector2(-1.,-1.)}
		twins[id]=pair
	return pair

func top_off(id,current,added):
	if Kit.GUNS[id].effect!="split": return
	var pair=hands(id,current)
	for i in added:
		if pair.rounds.x<=pair.rounds.y: pair.rounds.x+=1
		else: pair.rounds.y+=1

func pressed(g,button):
	if g.weapon>=2 or g.cure_time>0. or g.player.respawn>0.: return
	if button==MOUSE_BUTTON_LEFT:
		if g.weapon_id()=="B034" and not g.aux.cocked:
			g.skills.alert(g,"按住右键待击，再单击左键")
			return
		buffered=.18
	if button==MOUSE_BUTTON_RIGHT and split(g): right_buffer=.12

func wants_fire(g):
	if g.weapon>=2: return false
	var id=g.weapon_id()
	var spec=Kit.GUNS[id]
	if id=="B034" and not g.aux.cocked: return false
	if spec.get("charge",false): return false
	var press=spec.get("single",false) or g.aux.selected.get(id,false) and id in Kit.ENTRIES
	return burst>0 or (g.fire and not press) or buffered>0. or (split(g) and (g.zoom or right_buffer>0.))

func zoom_fov(id,second:float=0.):
	if id not in Kit.GUNS: return 46.
	match Kit.GUNS[id].sight:
		# Projection scale is proportional to 1/tan(FOV/2). Halving the
		# angle itself would not double apparent size at screen centre.
		"scope": return rad_to_deg(2.*atan(tan(deg_to_rad(67.)*.5)/(4.+4.*second)))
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

func feed(g):
	if g.weapon>=2: return false
	var slot=g.weapon
	var id=g.weapon_id()
	var mode=Kit.GUNS[id].get("feed","")
	if mode=="": return false
	if g.mag[slot]>0 or g.free_fire(): return mode=="stream"
	if g.reserve[slot]<=0: return true
	# The flintlock indexes and loads its next group during just one
	# recovery. A stowed weapon keeps the remaining time, not a new cycle.
	var wait=reserve_time.get(id,0.) if mode=="singleCycle" else 0.
	if wait>.000001:
		g.reload_max=Kit.GUNS[id].period
		g.reload_time=wait
	else:
		g.load_rounds(slot,false)
	return true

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
	if g.weapon<2 and g.mag[g.weapon]==0 and g.reload_time<=0.: feed(g)
	for id in reserve_time.keys():
		reserve_time[id]=g.after_tick(reserve_time[id],dt)
		if reserve_time[id]<=0.: reserve_time.erase(id)
	if burns.is_empty(): return
	for target in burns.keys():
		var burn=burns[target]
		if not is_instance_valid(target) or target.respawn>0. or not target.infected or target._form!=burn.form or g.player.infected:
			burns.erase(target)
			continue
		burn.next-=dt
		if burn.next>0.: continue
		burn.next+=burn.get("interval",.29)
		burn.count-=1
		g.sparks(target.position+UP*1.077,Color("ff8b27"))
		g.strike(g.player,target,burn.damage,false,"heat",Vector3.ZERO,burn.get("via",""))
		if burn.count<=0: burns.erase(target)

# Each trigger operation consumes rounds once. One damage event per target
# preserves shotgun hit markers, armour, kill rewards and knockback.
func shoot(g,charge:float=-1.):
	if g.player.hero or g.player.infected or g.weapon>1 or (g.mag[g.weapon]<=0 and not g.free_fire() and not g.skills.magazine_free(g.weapon_id())): return
	var id=g.weapon_id()
	var spec=Kit.GUNS[id]
	var kind=spec.effect
	var special=g.skills
	var boosted=g.free_fire()
	var spend=not g.console.ammo and not boosted and not special.magazine_free(id)
	if id=="B034" and not g.aux.cocked: return
	var clicked=buffered>0.
	var starts=burst<=0
	var rounds=1
	var double=spec.sight=="dual"
	var hand=next_hand if double else 1
	var twin=null
	if kind=="split":
		twin=hands(id,g.mag[g.weapon])
		var right=g.zoom or right_buffer>0.
		var left=g.fire or buffered>0. or not right
		if left and twin.rounds.x==0 and not boosted:
			if buffered>0.: special.alert(g,"左手弹匣已空   右键射击或按 R 换弹")
			buffered=0.
		if right and twin.rounds.y==0 and not boosted:
			if right_buffer>0.: special.alert(g,"右手弹匣已空   左键射击或按 R 换弹")
			right_buffer=0.
		left=left and (boosted or twin.rounds.x>0) and twin.ready.x<=g.clock+.00001
		right=right and (boosted or twin.rounds.y>0) and twin.ready.y<=g.clock+.00001
		if not left and not right: return
		hand=0 if left and right else -1 if left else 1
		rounds=2 if hand==0 else 1
		if left:
			if spend: twin.rounds.x-=1
			buffered=0.
		if right:
			if spend: twin.rounds.y-=1
			right_buffer=0.
	else:
		if double: next_hand=-next_hand
		buffered=0.
		right_buffer=0.
	g.player.concealed=false
	if spend: g.mag[g.weapon]-=rounds
	if id=="A097" and special.awoken:
		if g.announcement==special.ARMED: g.announce_time=0.
		special.awoken=false
		special.shot_fx="awakening"
		special.shape(g,id)
	elif id=="A121" and special.rage and special.ready(id):
		special.shot_fx="rage"
		special.energy[id]-=1.
		if not special.ready(id): special.rage=false
	if id=="A117":
		charge=special.focus
		special.focus=0.
		special.shape(g,id)
	g.arms.report(g.clock,hand)
	actions[id]=actions.get(id,0)+1
	if id=="ember": g.ember_shots+=1
	if spec.has("rotary") and not g.classic_rotary:
		g.spin=1.
	elif id=="frost" or (kind=="spin" and id not in Kit.ENTRIES):
		g.spin=minf(1.,g.spin+(.125 if id=="frost" else .067))
	var surge=id=="ember" and g.ember_shots%5==0
	var linked=kind=="arc" and actions[id]%4==0
	var ripple=kind=="ripple" and actions[id]%6==0
	var interval=spec.period
	if kind in ["pair","burst"] or g.aux.selected.get(id,false):
		if kind not in ["pair","burst"]: interval*=.632
		if burst<=0: burst=2 if kind=="pair" else 3
		burst=burst-1 if boosted else mini(burst-1,g.mag[g.weapon])
		if burst<=0: interval=.164 if kind=="pair" else .173
	else: burst=0
	if id=="B032" and g.aux.selected.get(id,false): interval=.36 if burst<=0 else .07
	var heat_factor=1.-.35*g.spin if id=="frost" or (kind=="spin" and id not in Kit.ENTRIES) else 1.
	interval*=heat_factor*(.78 if g.boost>0 or g.player.hero else 1.)
	g.shoot_time=maxf(.012,interval-minf(timing_error,.016667))
	if twin:
		# Bound the compensation to one frame to avoid a burst after
		# pausing. A ready offhand can fire on the very next input tick.
		for side in 2:
			if hand==0 or hand==(-1 if side==0 else 1):
				var previous=twin.ready[side]
				twin.ready[side]=(g.clock if g.clock-previous>.01667 else previous)+interval
		g.shoot_time=maxf(.0001,minf(twin.ready.x,twin.ready.y)-g.clock)
	reserve_time[id]=g.shoot_time
	timing_error=0.
	g.recoil=1.
	_report(g,id,spec,surge,linked,hand)
	if g.mag[g.weapon]==0 and spec.has("feed"): feed(g)
	var sight=g.sight_pose()
	var power=spec.damage*g.attack_multiplier()*(1.78 if g.player.hero else 1.)*(2. if surge else 1.)
	if id=="A124" and special.pieces(g)==4: power*=1.72
	if special.shot_fx=="rage": power*=.7*float(spec.pellets)/5.
	elif special.shot_fx=="awakening": power*=1.85
	if special.shot_fx!="":
		g.blast_kick=.62
		g.sfx.play("cannon",.624,.05,.87)
		special.last_fx=g.clock
	var jitter=(.001+g.kick*spec.jitter+g.sprint*.009)*(1.-.87*g.ads)
	if g.aux.selected.get(id,false): jitter*=.59
	if spec.sight=="scope": jitter+=.017*pow(1.-g.ads,2.)
	var grouping=1.
	if spec.has("cluster"):
		grouping=opening.sample(g,id,spec,sight,clicked,g.aux.selected.get(id,false),starts)
		jitter*=grouping
	if g.aux.braced:
		# Local balance values. The archive specifies higher accuracy and
		# stability in this stance without publishing an exact multiplier.
		jitter*=1.-.57*g.aux.settle
		grouping*=1.-.49*g.aux.settle
	var dir=Vector3(rng.randf_range(-jitter,jitter),rng.randf_range(-jitter,jitter),-1.)
	g.kick=minf(1.42,g.kick+spec.kick)
	g.kickback.fire(g,id,hand,1.39 if special.shot_fx!="" else 1.,grouping)
	if id=="B038" and rng.randf()<.06:
		g.shoot_time=.92
		reserve_time[id]=.92
		g.sfx.play("clink",.79,.15,.68)
		g.tell("铁管左轮   卡壳",.91)
		return
	if kind=="mortar":
		g.missiles.launch_human(g,id,sight.origin,(sight.basis*dir).normalized(),power,-1.,true)
		return
	if kind in ["stone","snow","arrow"]:
		g.missiles.launch_human(g,id,sight.origin,(sight.basis*dir).normalized(),power,charge)
		return
	if ripple:
		g.sfx.play("jump_arc",.44,.12,1.194)
		power*=1.45
	group(g,id,spec,power,dir,sight,rounds,hand,surge,linked,ripple,maxf(0.,charge))
	special.shot_fx=""

func group(g,id,spec,power,dir,sight,rounds=1,hand=1,surge=false,linked=false,ripple=false,charge=0.):
	var from=sight.origin
	var double=spec.sight=="dual"
	var kind=spec.effect
	var pellets=5 if g.skills.shot_fx=="rage" else spec.pellets*rounds
	var cap=1
	if kind=="heavy" or ripple: cap=3
	elif id=="comet" or kind=="pierce" or (kind=="bolt" and g.ads>.77): cap=2
	if id=="A117": cap=6 if charge>=1. else 3
	var enhanced=g.skills.shot_fx!=""
	if enhanced: cap=4 if g.skills.shot_fx=="awakening" else 2
	var tint=Color.hex((Kit.PAINT[id]<<8)+255) if id in Kit.HERO else Color("ffe599")
	if Kit.is_gold(id) or g.skills.dragon>0. and id=="A113": tint=Color("ffbb38")
	if enhanced: tint=Color("ff4e15") if id=="A121" else Color("cd79ff")
	if id=="A117" and charge>=1.: tint=Color("bf7eff")
	var victims={}
	var impacts=[]
	var angle=rng.randf_range(0.,TAU)
	var visible=g.ads<.8 or not Kit.is_scope(id)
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
			if id in Kit.ENTRIES and i>0: scale*=pow(clampf(spec.get("pierce",80.)*.01,.57,.96),i)
			var height=(hit.point.y-f.position.y)/(1.13 if f.alpha else 1.)
			var area=g.Impact.zone(height,crit)
			if spec.has("shell_bands"):
				# The underbarrel scattergun has its own grouped damage, not
				# the parent rifle's four anatomical multipliers.
				var band=0 if hit.distance<7. else (1 if hit.distance<18. else 2)
				item.amount+=power*float(spec.shell_bands[band])/pellets
			else:
				item.amount+=power*scale*g.Impact.multiplier(id,area,charge)
			item.crit=item.crit or crit
		if hits.is_empty() and wall and (n==0 or n==pellets-1):
			# Starting an occlusion ray exactly on the surface may put it
			# inside a thin wall. Keep the blast on the side it struck.
			impacts.append(end+wall.normal*.041)
			if Kit.is_gold(id): g.Gilding.accent(g,end+wall.normal*.056,false,.86)
			else: g.sparks(end,Color("ffd68e"))
		if visible and (n<3 or n==pellets-1):
			var side=(1 if n==0 else -1) if hand==0 else hand
			if id in Kit.ENTRIES:
				g.Tracer.emit(g,id,side,end,tint,enhanced or Kit.is_gold(id))
				continue
			var offset=Vector3((.226 if double else .123)*side,-.12,-.83)
			var start=from+sight.basis*offset
			if not g.clear(from,start): start=from
			g.trail(start,end,tint,.046 if enhanced else .024 if Kit.is_gold(id) else .034 if surge else .012)
			if enhanced or Kit.is_gold(id): g.trail(start,end,Color("fff8c8"),.011,.078)
	var volley=g.Impact.Volley.new(g)
	var conduct=null
	for f in victims:
		var hit=victims[f]
		if f.protection>0.:
			g.sparks(hit.point,Color("91ceff"))
			continue
		var detonate=id=="B038" and rng.randf()<.24
		if detonate: hit.amount*=1.6
		g.strike(g.player,f,hit.amount,hit.crit,id,Vector3.ZERO,"",volley)
		if detonate:
			splash(g,hit.point,hit.amount*.58,3.52,id,f,false,g.player,volley)
			g.sfx.play("blast",.58)
		var dead=f.respawn>0.
		if id=="frost" or spec.tune=="ice": f.chill=maxf(f.chill,.56 if id=="frost" else .352)
		if g.skills.shot_fx=="rage" and not dead:
			burns[f]={"form":f._form,"next":1.,"interval":1.,"count":4,"damage":100.,"via":"A121"}
		if spec.tune=="burn" and not dead:
			burns[f]={"form":f._form,"next":.29,"count":3,"damage":power*.082}
		g.sparks(hit.point,Color("91ceff") if f.shield>0 or id=="frost" else Color("ff5636"))
		if Kit.is_gold(id): g.Gilding.accent(g,hit.point,dead,1.42 if dead else 1.)
		elif surge or enhanced: g.sparks(hit.point,tint)
		if kind=="nova": splash(g,hit.point,power*.43,3.41,id,f,false,g.player,volley)
		if linked and conduct==null: conduct=f
	if kind=="nova" and victims.is_empty() and not impacts.is_empty(): splash(g,impacts[0],power*.43,3.41,id,null,false,g.player,volley)
	if conduct: _arc(g,conduct,power,tint,volley)
	volley.display(g)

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

func _arc(g,initial,damage,tint,volley):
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
	g.strike(g.player,nearest,damage*1.82,false,"arc_hit",Vector3.ZERO,"",volley)

func splash(g,center,damage,radius,id,skip,cold,source=null,volley=null,direct=null):
	if source==null: source=g.player
	if source.infected: return
	if volley==null: volley=g.Impact.Volley.new(g)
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
		# A direct launcher contact already passed the body and wall tests.
		# Keep head/feet contacts at one full torso hit, never plus a splash.
		var dist=0. if f==direct else point.distance_to(center)
		if f!=direct and (dist>=radius or not g.clear(center,point)): continue
		if cold: f.chill=maxf(f.chill,2.3)
		if f!=skip: g.strike(source,f,damage*(1.-dist/radius),false,id,center,"",volley)
	volley.display(g)

static func shot_sound(id,spec):
	var family=Kit.FAMILY[id]
	var kind=spec.effect
	var sound={"冲锋":"smg","机枪":"belt","狙击":"sniper","霰弹":"buck","步枪":"service","手枪":"sidearm","左轮":"cylinder","双持":"sidearm","弩箭":"string"}.get(family,"sidearm")
	if spec.pellets>2: sound="buck"
	if kind=="snow": sound="snowball"
	if kind=="stone": sound="elastic"
	if kind in ["nova","mortar"]: sound="cannon"
	if kind=="spin": sound="rotary"
	if kind=="quiet" or spec.tune=="quiet": sound="suppressed"
	if id=="B019": sound="buck"
	return sound

func _report(g,id,spec,surge,linked,hand):
	if id not in Kit.META:
		g.sfx.play("surge" if surge else id,.72)
		return
	var kind=spec.effect
	var sound=shot_sound(id,spec)
	if kind=="mortar": g.sfx.play("clink",.43,-.21,.76)
	if kind in ["pump","lever","bolt"]:
		rack_delay=.147 if kind!="bolt" else .173
		rack_kind="pump" if kind=="pump" else "action"
	if id=="B019":
		rack_delay=.414
		rack_kind="action"
	if linked: g.sfx.play("jump_arc",.63)
	var dual=spec.sight=="dual"
	var pan=.274*hand if dual else .04
	var pitch=clampf(1.071-spec.kick*.126+float(id.hash()%17)*.006,.82,1.22)
	if hand!=0:
		g.sfx.play(sound,.685,pan,pitch*rng.randf_range(.967,1.039))
	else:
		g.sfx.play(sound,.63,-.33,pitch*.959)
		g.sfx.play(sound,.63,.33,pitch*1.061)
