extends RefCounted

# Projectiles use game time, so pausing or opening the locker freezes the fuse.
const UP=Vector3.UP
const FUSE=1.48
const RADIUS=7.6
var live=[]

func clear():
	for item in live: item.node.queue_free()
	live.clear()

func launch(g,short_throw:bool):
	var forward=-g.cam.global_basis.z
	var center=g.cam.position+g.cam.global_basis*Vector3(.09,-.13,-.11)
	var direction=g.ray(g.cam.position,center)
	if direction: center=g.cam.position
	var mesh=SphereMesh.new()
	mesh.radius=.102
	mesh.height=.222
	mesh.radial_segments=12
	mesh.rings=7
	var shell=g._visual(mesh,center,Color("39493c"))
	for i in 2:
		var part=CylinderMesh.new()
		part.top_radius=.105 if i==0 else .048
		part.bottom_radius=part.top_radius
		part.height=.036 if i==0 else .05
		var ring=g._visual(part,center+UP*(.012 if i==0 else .128),Color("ffc358") if i==0 else Color("181f23"))
		ring.reparent(shell)
	var v=forward*(7.8 if short_throw else 19.5)+UP*(1.48 if short_throw else 3.18)+g.player.velocity*.24
	live.append({"node":shell,"velocity":v,"time":FUSE,"rest":false,"trace":0.})
	g.sfx.play("throw",.73)

func tick(g,dt:float):
	for i in range(live.size()-1,-1,-1):
		var grenade=live[i]
		var obj=grenade.node
		grenade.time-=dt
		if grenade.time<=0.:
			detonate(g,obj.position)
			obj.queue_free()
			live.remove_at(i)
			continue
		if grenade.rest: continue
		grenade.velocity.y-=16.*dt
		var step=grenade.velocity*dt
		var hit=g.ray(obj.position,obj.position+step+step.normalized()*.09)
		if hit:
			obj.position=hit.position+hit.normal*.102
			grenade.velocity=grenade.velocity.bounce(hit.normal)*.54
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

func detonate(g,center:Vector3):
	var distance=g.cam.position.distance_to(center)
	g.sfx.play("blast",clampf(1.1-distance/38.,.15,1.))
	g.blast_kick=maxf(g.blast_kick,clampf(1.-distance/17.,0.,1.))
	var light=OmniLight3D.new()
	g.add_child(light)
	light.position=center+UP*.27
	light.omni_range=8.
	light.light_color=Color("ffaf52")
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
		var node=g._visual(mesh,center+u*.16,Color.hex(c))
		var vel=u*(randf_range(2.,6.) if i<14 else randf_range(9.,21.))
		g.FX.append({"node":node,"vel":vel,"end":g.clock+randf_range(.13,.33)})
	if g.player.infected: return
	for f in g.fighters:
		if not f.infected or f.respawn>0: continue
		var point=f.position+UP*.98
		var d=point.distance_to(center)
		if d>=RADIUS or not g.clear(center,point): continue
		var falloff=1.-pow(d/RADIUS,1.3)
		g.strike(g.player,f,1180.*falloff*g.attack_multiplier(),false,"grenade",center)
