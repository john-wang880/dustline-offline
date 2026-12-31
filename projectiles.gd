extends RefCounted

# All motion and fuses use the simulation clock. A cast is a visible, dodgeable
# object: each step checks the first piece of cover and then only bodies in front.
const UP=Vector3.UP
const CHARGE=.46
const LOCKOUT=1.2
const CONTINUOUS=.08333333333
const RAY_DAMAGE=500.
const BEAM_RANGE=36.
const WINDUP=.72
const MORTAR_SPEED=34.
const MORTAR_GRAVITY=11.2
const AQUA=Color("49f5be")
const CORE=Color("dcfff8")
var active=[]
var casting={}
var cooldown=0.
var primed=false
var _orb:SphereMesh

func clear():
	for shot in active: shot.node.queue_free()
	for caster in casting: casting[caster].node.queue_free()
	casting.clear()
	active.clear()
	cooldown=0.
	primed=false

func _seed(g,point:Vector3):
	if not _orb:
		_orb=SphereMesh.new()
		_orb.radius=.1
		_orb.height=.2
		_orb.radial_segments=10
		_orb.rings=6
	var obj=g._visual(_orb,point,CORE)
	var mat=obj.material_override
	mat.emission_enabled=true
	mat.emission=AQUA
	mat.emission_energy_multiplier=1.7
	var crest=BoxMesh.new()
	crest.size=Vector3(.053,.052,.21)
	for i in 5:
		var phase=TAU*i/5.
		var piece=g._visual(crest,point+Vector3(cos(phase),sin(phase),0.)*.142,AQUA)
		piece.reparent(obj)
		piece.rotation=Vector3(.46,-.12,phase)
	return obj

func release(g):
	primed=false
	if not g.player.ascended or not g.player.alpha or g.player.respawn>0. or g.player.ray_cells<=0: return
	cooldown=CONTINUOUS if g.fire else LOCKOUT
	var direction=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(UP,g.yaw)
	var p=g._eye()
	_launch(g,g.player,p,direction,_seed(g,p))

func _launch(g,source,point:Vector3,direction:Vector3,obj):
	obj.queue_free()
	# A pair is one discharge. Each target can take one hit; each hand
	# still has its own cover test, so the other lane may hit someone else.
	if source.ray_cells<=0: return
	if source!=g.player or not g.console.ammo: source.ray_cells-=1
	source.cell_progress=0.
	var local=source==g.player
	var side=direction.cross(UP).normalized()
	if side.is_zero_approx(): side=Vector3.RIGHT
	var taken={}
	var lengths=Vector2.ZERO
	# The beams come from separate arms. Trace each from the eye to the
	# emitter as well: standing directly against a wall must block both.
	for arm in [-1.,1.]:
		var start=point+side*(.182*arm)-UP*.083
		if not g.clear(point,start): continue
		var end=start+direction*BEAM_RANGE
		var wall=g.ray(start,end)
		if wall: end=wall.position
		var victim=null
		for f in g.fighters:
			if f.infected or f.respawn>0.: continue
			var impact=g.torso_hit(start,end,f.position,1.,f.tuck_ratio*f.TUCK_HEIGHT)
			var head=Geometry3D.segment_intersects_sphere(start,end,f.upper(1.59),.31)
			if not head.is_empty() and (impact.is_empty() or start.distance_squared_to(head[0])<start.distance_squared_to(impact[0])): impact=head
			if impact.is_empty(): continue
			end=impact[0]
			victim=f
		if victim: taken[victim]=taken.get(victim,0)+1
		lengths[0 if arm<0. else 1]=start.distance_to(end)
		if victim or wall: g.sparks(end,AQUA)
	g.skill_stage.beam(g,point,direction,lengths)
	for victim in taken:
		var hit=(31.*taken[victim] if g.duel else RAY_DAMAGE) if victim.hero else 110.
		g.strike(source,victim,hit,false,"spore")
	var dist=point.distance_to(g.player.position)
	if dist<27.: g.sfx.play("pulse",.78 if local else .57*(1.-dist/27.))

# The AI commits to a point when the tell starts. Moving after the flash
# dodges the attack. Limit simultaneous casts so the player can read them.
func prepare(g,f):
	if not f.alpha or not f.ascended or f.respawn>0 or f.protection>0 or f.ray_cells<=0: return
	if f in casting or casting.size()>=2 or f.time_alive<2.+f.id*.16: return
	if f.ranged_delay>0. or f.foe==null or not f.aim or f.attack>0.: return
	var aim=f.foe.upper(1.17)
	var from=f.position+UP*1.45
	var d=from.distance_to(aim)
	if d<6. or d>18. or not g.sightline(from,aim): return
	f.ranged_delay=4.5+f.id*.19
	var obj=_seed(g,from)
	casting[f]={"node":obj,"until":g.clock+WINDUP,"aim":aim,"form":f._form}
	if f.foe==g.player: g.sfx.play("prime",.49)

func _casts(g):
	for f in casting.keys():
		var mark=casting[f]
		var obj=mark.node
		if f.respawn>0 or not f.infected or f._form!=mark.form or g.ordnance.obscured(f.position+UP,mark.aim):
			obj.queue_free()
			casting.erase(f)
			continue
		var point=f.position+UP*1.52
		var progress=1.-clampf((mark.until-g.clock)/WINDUP,0.,1.)
		obj.scale=Vector3.ONE*(.37+progress*.81)
		obj.position=point
		obj.rotation.z=progress*6.
		if g.clock<mark.until: continue
		casting.erase(f)
		var diff=mark.aim-point
		if diff.length_squared()<1.: obj.queue_free()
		else: _launch(g,f,point,diff.normalized(),obj)

func launch_human(g,id,point:Vector3,direction:Vector3,power:float,charge:float=-1.,launcher:bool=false,source=null):
	if source==null: source=g.player
	if source.infected or source.respawn>0.: return
	var effect=g.Kit.GUNS[id].effect
	var speed=71. if effect=="arrow" else (35. if effect=="stone" else 27.)
	var gravity=3.2 if effect=="arrow" else (13. if effect=="stone" else 6.5)
	if launcher:
		effect="explosive"
		speed=MORTAR_SPEED
		gravity=MORTAR_GRAVITY
	elif charge>=0.:
		speed*=lerpf(1.,1.947,charge)
		gravity*=lerpf(1.,.358,charge)
		if id not in g.Kit.ENTRIES: power*=lerpf(1.,1.716,charge)
	var obj
	if effect=="arrow":
		var shaft=BoxMesh.new()
		shaft.size=Vector3(.041,.036,.718)
		obj=g._visual(shaft,point,Color("9b6737"))
		var fin=BoxMesh.new()
		fin.size=Vector3(.09,.086,.165)
		var tail=g._visual(fin,point+Vector3.BACK*.24,Color("ffbe64"))
		tail.reparent(obj)
		obj.look_at(point+direction,Vector3.RIGHT if absf(direction.y)>.99 else UP)
	else:
		var ball=SphereMesh.new()
		ball.radius=.122 if effect=="snow" else (.096 if launcher else .066)
		ball.height=ball.radius*2.
		ball.radial_segments=10
		ball.rings=6
		obj=g._visual(ball,point,Color("ddfbff") if effect=="snow" else Color("ff9821"))
	obj.visible=false
	var barrel=1.012 if launcher and source!=g.player else 0.
	active.append({"node":obj,"velocity":direction*speed,"time":2.5,"source":source,"kind":id,"gravity":gravity,"damage":power,"effect":effect,"barrel":barrel,
		"charge":maxf(0.,charge),"ice":id in ["A110","A125"] and g.skills.ice,"hit":{},
		"through":2 if id in ["A110","A125"] and charge>=.94 and not g.skills.ice else 0})

func tick(g,dt:float):
	if not casting.is_empty(): _casts(g)
	for i in range(active.size()-1,-1,-1):
		var shot=active[i]
		var pos=shot.node.position
		var step=minf(dt,shot.time)
		var next=pos+shot.velocity*step-UP*(shot.gravity*.5*step*step)
		shot.velocity-=UP*shot.gravity*step
		shot.time-=dt
		var wall=g.ray(pos,next)
		if wall: next=wall.position
		if shot.source.infected:
			shot.node.queue_free()
			active.remove_at(i)
			continue
		var best=INF
		var victim=null
		var crit=false
		var hit_point=next
		for actor in g.fighters:
			if not actor.infected or actor.respawn>0 or actor==shot.source or actor in shot.hit: continue
			var scale=1.13 if actor.alpha else 1.
			var p=actor.upper(1.65*scale)-actor.basis.z*.19
			var contact=Geometry3D.segment_intersects_sphere(pos,next,p,.321*scale)
			var head=not contact.is_empty()
			if not head: contact=g.torso_hit(pos,next,actor.position,scale,actor.tuck_ratio*actor.TUCK_HEIGHT)
			if contact.is_empty(): continue
			var d=pos.distance_squared_to(contact[0])
			if d>=best: continue
			best=d
			victim=actor
			hit_point=contact[0]
			crit=head
		if victim or wall or shot.time<=0:
			var volley=g.Impact.Volley.new(g)
			var explosive=shot.effect=="explosive"
			if victim and not explosive:
				var area=g.Impact.zone((hit_point.y-victim.position.y)/(1.13 if victim.alpha else 1.),crit)
				var amount=shot.damage*g.Impact.multiplier(shot.kind,area,shot.charge)
				if shot.ice and shot.charge>=.98 and shot.kind=="A125": amount*=1.58
				g.strike(shot.source,victim,amount,crit,shot.kind,Vector3.ZERO,"",volley)
			if victim or wall:
				var cold=shot.effect=="snow" or shot.ice
				var center=hit_point+(wall.normal*.041 if wall and not victim else Vector3.ZERO)
				if explosive:
					var mod=g.Kit.GUNS[shot.kind].get("attachment",{})
					var direct=victim if mod.get("chest",false) else null
					g.ballistics.splash(g,center,shot.damage,mod.get("radius",5.75),shot.kind,null,false,shot.source,volley,direct)
					g.Blast.burst(g,center,Color("ffaf45"),false,false,.86)
					var distance=center.distance_to(g.player.position)
					g.sfx.play("blast",.71*clampf(1.-distance/36.,.13,1.))
					g.blast_kick=maxf(g.blast_kick,.71*clampf(1.-distance/17.,0.,1.))
				elif cold or shot.kind not in ["A110","A125"]:
					g.ballistics.splash(g,center,shot.damage*(.91 if cold else .59),4.21 if cold else 3.34,shot.kind,victim,cold,shot.source,volley)
					if cold and victim and victim.protection<=0.:
						victim.chill=maxf(victim.chill,2.4)
						if shot.ice and shot.charge>=.98: victim.interrupt(.66)
				if g.Kit.is_gold(shot.kind): g.Gilding.accent(g,center,victim!=null and victim.respawn>0.,1.56)
				else: g.sparks(hit_point,Color("86d7ff") if cold else Color("f5c871"))
			# Continue at the first contact. The next sweep checks the wall
			# again, so a thin partition behind a victim blocks the arrow.
			if victim and shot.through>0 and shot.time>0.:
				shot.hit[victim]=true
				shot.through-=1
				shot.damage*=.87
				shot.node.position=hit_point
				continue
			shot.node.queue_free()
			active.remove_at(i)
			continue
		shot.node.position=next
		# Trace the whole path for collision, but never draw the grenade
		# or its streak inside a third-person weapon.
		if shot.barrel>0.:
			var run=pos.distance_to(next)
			var hidden=minf(shot.barrel,run)
			shot.barrel-=hidden
			if hidden>=run: continue
			pos=pos.lerp(next,hidden/run)
		shot.node.visible=true
		if shot.effect=="arrow":
			shot.node.look_at(next+shot.velocity,Vector3.RIGHT if absf(shot.velocity.normalized().y)>.988 else UP)
		g.trail(pos,next,Color("c5f7ff") if shot.effect=="snow" else Color("ffcb74"),.07 if shot.effect=="explosive" else .027)
