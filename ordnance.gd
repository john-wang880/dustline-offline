extends RefCounted

# Projectiles use game time, so pausing or opening the locker freezes the fuse.
const Kit=preload("res://loadouts.gd")
const UP=Vector3.UP
const FUSE=1.48
const RADIUS=7.6
const FOLLOW=.118
var live=[]
var clouds=[]
var echoes=[]
var _haze:GradientTexture2D
var _release_at=-1.
var _release_side=Vector3.ZERO

func clear():
	for item in live: item.node.queue_free()
	live.clear()
	for field in clouds: field.holder.queue_free()
	clouds.clear()
	for item in echoes:
		if item.has("node"): item.node.queue_free()
	echoes.clear()
	_release_at=-1.

# The release is an input event. It may precede the physical throw by a
# draw animation plus a wind-up, and the player can turn in between.
func arm(g):
	_release_at=g.clock
	_release_side=Vector3.RIGHT.rotated(UP,g.yaw)

func _shell(g,id,center:Vector3):
	var shell=MeshInstance3D.new()
	var view
	if id=="grenade": view=g.arms._parts.shell
	else:
		g.arms.prepare(id)
		var item=g.arms.families[id]
		view=item.projectile if item.has("issued") else item.shell
	shell.mesh=view.mesh
	shell.material_override=view.material_override if id in Kit.ENTRIES else g.arms._opaque
	shell.scale=Vector3.ONE*(1.35 if id in Kit.ENTRIES else .169)
	shell.position=center
	g.add_child(shell)
	return shell

func launch(g,short_throw:bool,dt:float=0.):
	var sight=g.sight_pose()
	var forward=-sight.basis.z
	var center=sight*Vector3(.09,-.13,-.11)
	if g.ray(sight.origin,center): center=sight.origin
	var id=g.held_throw()
	var data=Kit.UTILITY[id]
	var path=Node3D.new()
	path.position=center
	g.add_child(path)
	var shell=_shell(g,id,center)
	shell.reparent(path)
	# Ease the shell down from the visible glove to the physical arc.
	# The throw origin, first collision and fuse all use the unshifted path.
	var shoulder=Vector3.ZERO
	if g.hands.visible and g.hands.current==id and g.hands.segment=="throw":
		shoulder=sight.basis*Vector3(.186,.245,-.103)
		if g.ray(sight.origin,center+shoulder): shoulder=Vector3.ZERO
	shell.position=shoulder
	var side=_release_side if _release_at>=0. else Vector3.RIGHT.rotated(UP,g.yaw)
	# tick() below already charges the current physics step to the timer.
	var elapsed=maxf(0.,g.clock-_release_at-dt) if _release_at>=0. and data.get("from_release",false) else 0.
	_release_at=-1.
	var v=forward*(7.8 if short_throw else 19.5)+UP*(1.48 if short_throw else 3.18)+g.player.velocity*.24
	var shot={"node":path,"shell":shell,"shoulder":shoulder,"elapsed":0.,
		"velocity":v,"time":data.fuse-elapsed,"rest":false,"trace":FOLLOW,"id":id,"side":side,"elastic":.79 if data.effect=="bounce" else .54}
	if data.has("alternate_damage"): shot.low=g.low_football
	if data.get("from_release",false):
		var band=TorusMesh.new()
		band.inner_radius=.133
		band.outer_radius=.156
		band.rings=20
		band.ring_segments=6
		var light=g._visual(band,center,Color("fff17c"))
		light.reparent(path)
		light.top_level=true
		shot.beacon=light
	live.append(shot)
	g.sfx.play("throw",.73)

func _beacon(shot):
	var light=shot.beacon
	light.position=shot.shell.global_position+UP*.032
	var time=maxf(0.,shot.time)
	# Integrate a decreasing interval without resetting the pulse at each stage.
	var pulse=pow(.5+.5*cos(TAU*6.*log(1.+time*1.6)),4)
	light.scale=Vector3.ONE*(1.02+.47*pulse)
	light.material_override.albedo_color=Color("ad250c").lerp(Color("fff078"),pulse)
	light.visible=pulse>.066 or time<=.16

func tick(g,dt:float):
	if not clouds.is_empty(): _areas(g,dt)
	for i in range(echoes.size()-1,-1,-1):
		var next=echoes[i]
		next.time-=dt
		if next.has("node"): _advance_hop(g,next)
		if next.time<=.000001:
			if next.has("node"): next.node.queue_free()
			detonate(g,next.point,next.id,true)
			echoes.remove_at(i)
	for i in range(live.size()-1,-1,-1):
		var grenade=live[i]
		var obj=grenade.node
		grenade.time-=dt
		if grenade.time<=.000001:
			detonate(g,obj.position,grenade.id,false,grenade.side,grenade.get("low",false))
			obj.queue_free()
			live.remove_at(i)
			continue
		if grenade.rest:
			if grenade.has("beacon"): _beacon(grenade)
			continue
		grenade.velocity.y-=16.*dt
		var step=grenade.velocity*dt
		var hit=g.ray(obj.position,obj.position+step+step.normalized()*.09)
		if hit:
			obj.position=hit.position+hit.normal*.102
			grenade.velocity=grenade.velocity.bounce(hit.normal)*grenade.elastic
			if hit.normal.y>.68 and grenade.velocity.length()<2.15:
				grenade.rest=true
			elif grenade.velocity.length()>1.:
				g.sfx.play("clink",.41)
		else:
			obj.position+=step
		grenade.elapsed+=dt
		if not grenade.shoulder.is_zero_approx():
			var offset=grenade.shoulder*(1.-smoothstep(0.,FOLLOW,grenade.elapsed))
			if hit or grenade.elapsed>=FOLLOW or g.ray(obj.position,obj.position+offset):
				grenade.shoulder=Vector3.ZERO
				offset=Vector3.ZERO
			grenade.shell.position=offset
		grenade.shell.rotate_x(dt*11.)
		if grenade.has("beacon"): _beacon(grenade)
		grenade.trace-=dt
		if hit: grenade.trace=.05
		if grenade.trace<0:
			grenade.trace=.046
			var streak=grenade.velocity*minf(.033,grenade.elapsed-FOLLOW)
			if streak.length()>.04:
				g.trail(obj.position-streak,obj.position,Color("ffc678"),.012)

# Front-facing flash. Peripheral exposure shrinks smoothly and turning
# away in time avoids it. Right under the victim, the flare has no bearing.
func exposure(g,victim,center:Vector3):
	var reach=center-victim.upper(1.45)
	if not g.sightline(victim.upper(1.45),center): return 0.
	var flat=reach*Vector3(1.,0.,1.)
	if flat.length_squared()<=.95*.95: return 2.4
	var look=-victim.basis.z
	var facing=look.dot(flat.normalized())
	if facing<=0.: return 0.
	return lerpf(.36,2.4,smoothstep(.0,.74,facing))

func _hop(g,center:Vector3,id,axis:Vector3):
	var data=Kit.UTILITY[id]
	var rng=g.ballistics.rng
	if axis.is_zero_approx(): axis=Vector3.RIGHT.rotated(UP,g.yaw)
	var offset=axis*rng.randf_range(data.hop[0],data.hop[1])*(-1. if rng.randi_range(0,1)==0 else 1.)
	var to=center+offset
	var wall=g.ray(center,to+offset.normalized()*.10)
	if wall:
		# Trim along the trajectory. A displaced point along a corner
		# normal may end up inside the adjacent face.
		to=center+offset.normalized()*maxf(0.,center.distance_to(wall.position)-.103)
	var floor_hit=g.ray(to,to-UP*1.72)
	to.y=floor_hit.position.y+.103 if floor_hit else to.y-1.62
	var shell=_shell(g,id,center)
	shell.scale*=.88
	echoes.append({"time":data.delay,"point":center,"id":id,"node":shell,"start":center,
		"target":to,"phase":0.,"stopped":false,"trail":center})
	var gap=center.distance_to(g.player.position)
	g.sfx.play("clink",.56*clampf(1.-gap/28.,.1,1.),0.,1.35)

# A low overhang, a parapet on the way down or a stair may intercept
# the jump. Sweep each section of the arc, even when QA skips frames.
func _advance_hop(g,b):
	if b.stopped: return
	var duration=Kit.UTILITY[b.id].delay
	var phase=clampf(1.-b.time/duration,0.,1.)
	while b.phase<phase:
		b.phase=minf(phase,b.phase+1./(60.*duration))
		var target=b.start.lerp(b.target,b.phase)+UP*(2.96*b.phase*(1.-b.phase))
		var axis=b.point.direction_to(target)
		if axis.is_zero_approx(): continue
		var wall=g.ray(b.point,target+axis*.096)
		if wall:
			b.point+=axis*maxf(0.,b.point.distance_to(wall.position)-.099)
			b.stopped=true
			break
		b.point=target
	b.node.position=b.point
	b.node.rotation.x=TAU*1.34*b.phase
	if b.trail.distance_squared_to(b.point)>.0064:
		g.trail(b.trail,b.point,Color("ffd475"),.037,.12)
		g.trail(b.trail,b.point,Color("fffbcf"),.014,.085)
		b.trail=b.point

func _weight(id,data,d,echo):
	if data.has("hop"):
		var band=1. if d<=1.1 else (.7 if d<=2.5 else .31)
		return band*(data.second if echo else 1.)
	# Both tests in the supplied notes are explosions at the feet.
	# A chest probe at 0.98 m must yield the full recorded close value.
	if id in ["D013","D015"]:
		d=maxf(0.,d-1.1)*data.radius/(data.radius-1.1)
	return 1.-pow(d/data.radius,1.3)

func detonate(g,center:Vector3,id="grenade",echo=false,side=Vector3.ZERO,low=null):
	var data=Kit.UTILITY[id]
	var kind=data.effect
	var paint=Color.hex((Kit.PAINT[id]<<8)+255)
	if kind=="echo" and not echo:
		if data.has("hop"): _hop(g,center,id,side)
		else: echoes.append({"time":.46,"point":center,"id":id})
	if kind in ["fire","glue","smoke"]: _field(g,center,kind,data.radius,paint)
	if kind=="smoke":
		g.sfx.play("smoke",.7)
		return
	if Kit.is_gold(id): g.Gilding.accent(g,center+UP*.39,true,2.7)
	var distance=g.cam.position.distance_to(center)
	g.sfx.play("blast",clampf(1.1-distance/38.,.15,1.)*(.51 if kind in ["heal","flash","ice"] else 1.))
	if kind=="ice": g.sfx.play("shatter",.78)
	if kind=="flash": g.sfx.play("flash",.57)
	if kind=="heal": g.sfx.play("heal",.56)
	g.blast_kick=maxf(g.blast_kick,clampf(1.-distance/17.,0.,1.))
	var electric=kind in ["glue","heal","ice","flash","prism"]
	var tint=paint if electric else Color("ffa437")
	g.Blast.burst(g,center,tint,kind=="echo" and not echo,electric,.91 if echo else 1.)
	if g.player.infected: return
	var volley=g.Impact.Volley.new(g)
	var use_alternate=g.low_football if low==null else low
	var damage=data.alternate_damage if data.has("alternate_damage") and use_alternate else data.damage
	for f in g.fighters:
		if f.respawn>0: continue
		var point=f.position+UP*.98
		var d=point.distance_to(center)
		if d>data.radius or (d>=data.radius and not data.has("hop")) or not g.clear(center,point): continue
		if not f.infected:
			if kind=="heal":
				f.hp=minf(f.max_hp,f.hp+45.)
				g.sparks(point,Color("97ffe0"))
			continue
		if f.protection>0: continue
		if kind=="flash":
			var duration=exposure(g,f,center)
			if duration<=0.: continue
			f.interrupt(duration)
			g.sparks(f.upper(1.57),Color.WHITE)
			continue
		if kind=="prism": f.interrupt(1.17)
		if kind=="daze" and id!="D017": f.interrupt(.83)
		if id=="D016": f.chill=maxf(f.chill,2.18)
		if kind=="ice": f.chill=maxf(f.chill,4.)
		var falloff=_weight(id,data,d,echo)
		var old_life=f.hp
		g.strike(g.player,f,damage*falloff*volley.power,false,"grenade",center,id,volley)
		if id=="D017" and old_life>f.hp: f.interrupt(.83)
	volley.display(g)

func _mist():
	if _haze: return _haze
	var gradient=Gradient.new()
	gradient.offsets=PackedFloat32Array([0.,.52,.82,1.])
	gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.77),Color(1,1,1,.17),Color(1,1,1,0.)])
	_haze=GradientTexture2D.new()
	_haze.width=96
	_haze.height=96
	_haze.fill=GradientTexture2D.FILL_RADIAL
	_haze.fill_from=Vector2(.5,.5)
	_haze.fill_to=Vector2(1.,.5)
	_haze.gradient=gradient
	return _haze

func _field(g,center,kind,radius,color):
	var holder=Node3D.new()
	var smoke=kind=="smoke"
	var fire=kind=="fire"
	var r=radius if smoke else radius*.69
	var below=g.ray(center+UP*.129,center-UP*2.8)
	if below and not smoke: center=below.position+UP*.063
	holder.position=center
	g.add_child(holder)
	var duration=6. if smoke else 4.
	var areas=[]
	var total=28 if smoke else 35
	var rng=RandomNumberGenerator.new()
	rng.seed=0x412
	for i in total:
		var angle=i*2.39996
		var distance=r*sqrt(float(i)/float(total))*(.74 if smoke else 1.)
		var unit=Vector3(cos(angle),0,sin(angle))
		var dest=center+unit*distance
		if not g.clear(center+UP*.161,dest+UP*.171): continue
		var base=dest-center
		if not smoke:
			var hit=g.ray(dest+UP*.62,dest-UP*1.71)
			if not hit: continue
			base=hit.position-center+UP*.079
		var fog=Sprite3D.new()
		fog.texture=_mist()
		fog.shaded=false
		fog.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		fog.pixel_size=.049 if smoke else (.0146 if fire else .0196)
		fog.modulate=Color(.53,.604,.619) if smoke else (Color("ff8627") if fire else color)
		fog.modulate*=rng.randf_range(.76,1.)
		if smoke: base.y+=.712+rng.randf_range(-.53,1.24)
		if not smoke and not fire: fog.billboard=BaseMaterial3D.BILLBOARD_DISABLED
		if not smoke and not fire: fog.rotation.x=-PI*.5
		fog.position=base
		holder.add_child(fog)
		areas.append({"node":fog,"base":base,"angle":angle})
	clouds.append({"holder":holder,"parts":areas,"life":duration,"duration":duration,"next":.43,"kind":kind,"r":r,"pos":center})

# A line just over the roof must not intersect smoke in the alley below.
# Test the dense interiors of the puffs placed by _field. Their bases are
# clipped against the walls when the grenade bursts. Ignore the animated
# fringe so a tiny change in puff opacity cannot make an AI flicker.
func screen_between(a:Vector3,b:Vector3):
	if clouds.is_empty() or a.distance_squared_to(b)<1.95*1.95: return null
	for field in clouds:
		if field.kind!="smoke": continue
		var center=field.pos+UP
		var closest=Geometry3D.get_closest_point_to_segment(center,a,b)
		if closest.distance_squared_to(center)>pow(field.r+.68,2.): continue
		if not field.has("parts"):
			# A logical cloud need not have a render representation.
			if ((closest-center)*Vector3(1.,1.94,1.)).length_squared()<field.r*field.r: return field
			continue
		for puff in field.parts:
			var at=field.pos+puff.base
			if Geometry3D.get_closest_point_to_segment(at,a,b).distance_squared_to(at)<1.56*1.56:
				return field
	return null

func obscured(a:Vector3,b:Vector3) -> bool:
	return screen_between(a,b)!=null

func _areas(g,dt):
	for n in range(clouds.size()-1,-1,-1):
		var field=clouds[n]
		field.life-=dt
		var age=field.duration-field.life
		if field.life<=0.:
			field.holder.queue_free()
			clouds.remove_at(n)
			continue
		var smoke=field.kind=="smoke"
		var fire=field.kind=="fire"
		var opacity=smoothstep(0.,.44,field.life)*smoothstep(0.,.24,age)
		for item in field.parts:
			var puff=item.node
			var cycle=age*(5.6 if fire else .87)+item.angle
			var scale=1.+sin(cycle)*.14
			var tint=puff.modulate
			if smoke:
				puff.position=item.base+Vector3(sin(cycle),sin(cycle*.81),cos(cycle))*.184
				tint.a=opacity*.664
				puff.scale=Vector3.ONE*scale
			elif fire:
				var phase=fposmod(age*1.667+item.angle,1.)
				puff.position=item.base+UP*(phase*.724)
				tint.a=opacity*(1.-phase)*.933
				puff.modulate=Color("fff09c").lerp(Color("ff5b18"),phase)
				tint.g=1.-phase*.646
				tint.b=.57-phase*.48
				puff.scale=Vector3(.746,1.334,.65)*scale
			else:
				tint.a=opacity*.812
				puff.scale=Vector3.ONE*scale
			puff.modulate=tint
		if smoke or g.player.infected: continue
		field.next-=dt
		if field.next>0.: continue
		field.next+=.433
		var volley=g.Impact.Volley.new(g)
		for f in g.fighters:
			if not f.infected or f.respawn>0. or f.protection>0.: continue
			var point=f.position+UP*.731
			if point.distance_to(field.pos)>field.r or not g.clear(field.pos,point): continue
			if fire: g.strike(g.player,f,66.*volley.power,false,"heat",field.pos,"",volley)
			else: f.chill=maxf(f.chill,.814)
		volley.display(g)
