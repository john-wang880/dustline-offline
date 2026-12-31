extends RefCounted

# Teammates use the same catalogue, hit profiles, cyclic rates and magazines
# as the first person loadout. No hidden difficulty multiplier on damage or aim.
const Kit=preload("res://loadouts.gd")
const RACKS=[
	["A016","A067","A006","A011","A001","A090","A041","A015","A062","A016"],
	["A012","A033","A020","A017","A024","A046","A051","A043","A005","A027"],
	["A113","A120","A069","A071","A097","A093","A075","A078","A121","A084"]
]

static func issue(number:int,round_num:int,rank:int):
	var rack=RACKS[rank]
	return rack[posmod(number-1+(round_num-1)*3,rack.size())]

static func chance(id,dist:float,lateral:float):
	var kind=Kit.FAMILY[id]
	var base=.842-.0172*dist
	if kind=="狙击": base=.503+.006*dist
	if kind=="冲锋": base+=.04-.006*dist
	if kind=="霰弹": base+=.048-.012*dist
	return clampf(base-minf(.16,lateral*.022),.15,.85)

static func shot(g,a,b,dist:float):
	if a.snared>0. or b.hidden_from(a): return
	if a.infected or a.hero or a.respawn>0. or a.reload_time>0. or not b.infected or b.respawn>0.: return
	var id=a.gun
	var spec=Kit.GUNS[id]
	var kind=Kit.FAMILY[id]
	var start=a.upper(1.41)-a.basis.z*.52
	var target=b.upper(1.26)
	var direction=start.direction_to(target)
	var lateral=absf(b.velocity.dot(direction.cross(Vector3.UP)))
	a.squad.track(b)
	var rate=chance(id,dist,lateral)+.103*a.squad.focus
	if not g.duel:
		# Fire through the actual weapon's sights. Running, jumping and
		# sustained automatic fire make distant crossfire less reliable.
		rate-=minf(.122,Vector2(a.velocity.x,a.velocity.z).length()*.026)
		rate-=minf(.173,a.salvo*(.016 if kind=="机枪" else .031))
		rate-=clampf((dist-9.)*.008,0.,.156) if kind!="狙击" else .07
		if not a.has_footing(): rate-=.16
		if not b.has_footing(): rate-=.115
	var success=randf()<clampf(rate,.055,.90)
	var hits=1
	var head=false
	var pellet=spec.pellets>1
	if success:
		head=randf()<(.193 if kind=="狙击" else .094+.058*a.squad.focus)
		if head: target=b.upper(1.61)
		# A muzzle past the edge of a wall does not shoot through that wall.
		if not g.sightline(a.upper(1.44),target) or not g.clear(start,target): success=false
	if success:
		if pellet: hits=clampi(roundi(spec.pellets*randf_range(.7,1.)*clampf(1.-dist*.038,.28,1.)),1,spec.pellets)
		var mult=1.
		var base=Kit.ENTRIES[id].impact.get("base",[])
		if head: mult=float(base[1])/base[0] if base.size() and base[0]>0 else 2.
		var amount=spec.damage*(hits-1.+mult)*g.attack_multiplier()
		g.strike(a,b,amount,head,id)
	else:
		target+=Vector3(randf_range(-.9,.9),randf_range(-.73,.93),randf_range(-.5,.5))
		var wall=g.ray(start,target)
		if wall: target=wall.position
	a.concealed=false
	a.attack=.132
	a.ammo-=1
	a.salvo+=1
	var length=18 if kind=="机枪" else 10 if kind=="冲锋" else 8
	if dist<7.25: length+=5
	elif not g.duel and dist>12.: length=maxi(4,length-3)
	a.cooldown=spec.period
	if spec.period<.22 and a.salvo>=length:
		a.salvo=0
		a.cooldown+=randf_range(.093,.202) if g.duel or dist<6. else randf_range(.19,.33)
	if a.ammo<=0:
		a.salvo=0
		a.reload_time=spec.reload
		a.cooldown=maxf(a.cooldown,spec.reload)
	var tint=Kit.accent(id).lerp(Color("ffdfa1"),.59)
	g.trail(start,target,tint,.014 if kind!="狙击" else .029)
	var offset=g.cam.to_local(a.position)
	if g.bot_audio<=0. and offset.length()<24.:
		g.sfx.play("distant",.275*(1.-offset.length()/25.),clampf(offset.x/8.,-1,1),.72 if kind in ["狙击","霰弹"] else 1.17 if kind=="冲锋" else .95)
		g.bot_audio=.085
