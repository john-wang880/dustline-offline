extends RefCounted

# Projectiles use game time, so pausing or opening the locker freezes the fuse.
const Kit=preload("res://loadouts.gd")
const UP=Vector3.UP
const FUSE=1.48
const RADIUS=7.6
var live=[]
var clouds=[]
var echoes=[]
var _haze:GradientTexture2D

func clear():
	for item in live: item.node.queue_free()
	live.clear()
	for field in clouds: field.holder.queue_free()
	clouds.clear()
	echoes.clear()

func launch(g,short_throw:bool):
	var sight=g.sight_pose()
	var forward=-sight.basis.z
	var center=sight*Vector3(.09,-.13,-.11)
	if g.ray(sight.origin,center): center=sight.origin
	var id=g.held_throw()
	var data=Kit.UTILITY[id]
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
	var v=forward*(7.8 if short_throw else 19.5)+UP*(1.48 if short_throw else 3.18)+g.player.velocity*.24
	live.append({"node":shell,"velocity":v,"time":data.fuse,"rest":false,"trace":0.,"id":id,"elastic":.79 if data.effect=="bounce" else .54})
	g.sfx.play("throw",.73)

func tick(g,dt:float):
	if not clouds.is_empty(): _areas(g,dt)
	for i in range(echoes.size()-1,-1,-1):
		var next=echoes[i]
		next.time-=dt
		if next.time<=0.:
			detonate(g,next.point,next.id,true)
			echoes.remove_at(i)
	for i in range(live.size()-1,-1,-1):
		var grenade=live[i]
		var obj=grenade.node
		grenade.time-=dt
		if grenade.time<=0.:
			detonate(g,obj.position,grenade.id)
			obj.queue_free()
			live.remove_at(i)
			continue
		if grenade.rest: continue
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
		obj.rotate_x(dt*11.)
		grenade.trace-=dt
		if grenade.trace<0:
			grenade.trace=.046
			g.trail(obj.position-step*2.,obj.position,Color("ffc678"),.021)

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

func detonate(g,center:Vector3,id="grenade",echo=false):
	var data=Kit.UTILITY[id]
	var kind=data.effect
	var paint=Color.hex((Kit.PAINT[id]<<8)+255)
	if kind=="echo" and not echo: echoes.append({"time":.46,"point":center,"id":id})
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
	var light=OmniLight3D.new()
	g.add_child(light)
	light.position=center+UP*.27
	light.omni_range=8.
	light.light_color=paint if kind in ["glue","heal","ice","flash","prism"] else Color("ffaf52")
	light.light_energy=4.
	g.FX.append({"node":light,"vel":Vector3.ZERO,"end":g.clock+.12})
	for i in 32:
		var u=Vector3(randf_range(-1.,1.),randf_range(.08,1.),randf_range(-1.,1.)).normalized()
		var mesh=SphereMesh.new()
		mesh.radius=randf_range(.14,.46) if i<14 else randf_range(.028,.068)
		mesh.height=mesh.radius*2.
		mesh.radial_segments=7
		mesh.rings=4
		var c=[0xfff6aeff,0xffb937ff,0xf36328ff,0x644e3fff][i%4] if i<14 else 0xffdf76ff
		if kind in ["glue","ice","heal","flash","prism"]: c=0xf3faffff if i%3==0 else ((Kit.PAINT[id]<<8)+255)
		var node=g._visual(mesh,center+u*.16,Color.hex(c))
		var vel=u*(randf_range(2.,6.) if i<14 else randf_range(9.,21.))
		g.FX.append({"node":node,"vel":vel,"end":g.clock+randf_range(.13,.33)})
	if g.player.infected: return
	var volley=g.Impact.Volley.new(g)
	for f in g.fighters:
		if f.respawn>0: continue
		var point=f.position+UP*.98
		var d=point.distance_to(center)
		if d>=data.radius or not g.clear(center,point): continue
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
		var falloff=1.-pow(d/data.radius,1.3)
		var old_life=f.hp
		g.strike(g.player,f,data.damage*falloff*volley.power,false,"grenade",center,id,volley)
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
