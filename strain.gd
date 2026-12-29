extends RefCounted

# Ultimate, ordinary infected only. This is an ability selection, independent
# of the creature mesh. Mothers retain their own ward, rush and beam kit.
enum { WIND, HOWL, SNARE, FADE, PLATE, GATE }
const NAMES=["疾袭","咆哮","缠绕弹","隐身","铁甲盾","相位传送"]
const TAGS=["疾风","咆哮","缠绕","魅影","铁甲","相位"]
# Archive16, edition 02. All six ordinary strains share the optional
# 1,000-point health item. It is separate from the cure earned by infection.
const HP=[3000.,4000.,3000.,3500.,4500.,3500.]
const BONUS=1000.
const COOLDOWN=[12.,12.,12.,16.,0.,12.]
const COLOR=[Color("6ee9cd"),Color("ff935e"),Color("b5eb69"),Color("73d2ff"),Color("ffcf76"),Color("c8a0ff")]
const DURATION=6.
const REVEAL=2.7
const REACH=38.
const SPEED=24.
const GATE_CAST=.41
const PHASE=3.
const ARMOR_DRAIN=17.5
const ARMOR_FILL=10.
const ARMOR_MIN=15.
const UP=Vector3.UP
const FLAT=Vector3(1.,0.,1.)
var choice=0
var enhanced=true
var active=-1
var trial=false
var plate=false
var energy=100.
var cast=0.
var partner=null
var form=-1
var bolt:MeshInstance3D
var direction=Vector3.ZERO
var muzzle_offset=Vector3.ZERO
var remaining=0.
var pulse=0.
var reflect=0.
var contact=Vector2.ZERO
var last_color=Color.WHITE
var event_text=""
var event_timer=0.
var _hull:CylinderShape3D
var _sphere:SphereMesh

func select(index:int):
	choice=clampi(index,0,NAMES.size()-1)

static func maximum(kind:int,boosted:bool,late:bool=false) -> float:
	return (HP[kind]+(BONUS if boosted else 0.))*(1.22 if late else 1.)

func load_choice(cfg:ConfigFile):
	var saved=cfg.get_value("game","strain",0)
	choice=saved if saved is int and saved>=0 and saved<NAMES.size() else WIND
	# Preserve the selected strain's health when loading a pre-item profile.
	var bonus=cfg.get_value("game","strain_boost",choice==WIND)
	enhanced=bonus if bonus is bool else choice==WIND

func cancel(g):
	if is_instance_valid(bolt): bolt.queue_free()
	bolt=null
	partner=null
	form=-1
	cast=0.
	plate=false
	pulse=0.
	reflect=0.
	event_timer=0.
	if g.player:
		g.player.veiled=0.
		g.player.phase=0.
	g.arms.veil(false)

func reset(g):
	cancel(g)
	trial=false
	active=-1
	energy=100.

func faction(g):
	cancel(g)
	active=-1
	energy=100.
	var p=g.player
	if not g.ultimate or g.practice or g.duel or not p.infected or p.alpha: return
	active=choice
	p.max_hp=maximum(active,enhanced,p.ascended)
	p.hp=p.max_hp

# Use one standalone match with real cooldowns and earnable serum. Keep the
# room's full/last-45 option, faction and series rules intact on return.
func try_now(g):
	if not g.ultimate or (g.state!="menu" and not trial): return
	var was_short=g.final_start.selected
	var side=g.initial_team
	g.final_start.selected=false
	g.initial_team=0
	g.start()
	g.initial_team=side
	g.final_start.selected=was_short
	g.series.begin(false)
	trial=true
	g.clock=g.WARMUP
	g.countdown=0.
	g.remain=g.DURATION-g.WARMUP
	g.phased=true
	g.outbreak.begin(g)
	g.player.change(true)
	g.mutants=3
	g.humans=g.fighters.size()-g.mutants
	g.tell("技能试用   F "+NAMES[active]+"    Esc 返回大厅换技能",3.1)
	g._camera(0.)

func _note(color:Color,text:String,seconds:float=1.32):
	event_text=text
	event_timer=seconds
	last_color=color

func after_damage(g):
	if g.player.veiled<=0.: return
	g.player.veiled=0.
	g.arms.veil(false)
	_note(COLOR[FADE],"受到攻击   隐身解除")

func attack(g):
	if g.player.veiled>0.:
		g.player.veiled=0.
		g.arms.veil(false)
		_note(COLOR[FADE],"挥爪现身")
	if plate:
		plate=false
		_note(COLOR[PLATE],"挥爪收盾")

func pace(p):
	if p.phase>0.: return 1.35
	if cast>0.: return .43
	if plate: return .5
	if active==WIND and p.run_time<=0.:
		var weak=1.-clampf((p.hp/p.max_hp-.05)/.95,0.,1.)
		return 1.+.2079*weak
	return 1.

func activate(g):
	var p=g.player
	if active<=WIND: return false
	if cast>0.: return true
	if g.windup>0. or g.melee>0.:
		_note(COLOR[active],"收爪后按 F")
		return true
	if p.special>0.:
		_note(COLOR[active],"冷却剩余 %.1f 秒"%maxf(.1,p.special),.66)
		return true
	match active:
		HOWL: _howl(g)
		SNARE: _launch(g)
		FADE:
			p.veiled=DURATION
			g.arms.veil(true)
			g.sfx.play("vanish",.92)
			_note(COLOR[FADE],"隐身   挥爪或受伤时解除",1.72)
		PLATE:
			if not plate and energy<ARMOR_MIN:
				_note(COLOR[PLATE],"护盾至少需要 15 点能量",.86)
				return true
			plate=not plate
			g.sfx.play("plate",.8 if plate else .45,.04,1. if plate else 1.36)
			_note(COLOR[PLATE],"正面防御   再按 F 收盾" if plate else "铁甲盾收回",1.1)
			return true
		GATE:
			partner=acquire(g)
			if not partner:
				_note(COLOR[GATE],"将准星对准一名存活的变异队友")
				return true
			form=partner._form
			cast=GATE_CAST
			g.fire=false
			g.zoom=false
			g.edge.pending=0
			g.sfx.play("phase",.84)
			return true
	p.special=COOLDOWN[active]
	pulse=.49
	return true

func tick(g,dt:float):
	if active<=WIND or g.player.respawn>0.: return
	var p=g.player
	pulse=g.after_tick(pulse,dt)
	event_timer=g.after_tick(event_timer,dt)
	reflect=g.after_tick(reflect,dt)
	if active==GATE:
		if cast>0.:
			cast=g.after_tick(cast,dt)
			if not is_instance_valid(partner) or partner._form!=form or not partner.infected or partner.respawn>0. or p.stunned>0.:
				_cancel_link("锁定中断   未消耗技能")
			elif cast<=0.:
				_arrive(g)
	elif active==PLATE:
		if plate:
			energy=maxf(0.,energy-dt*ARMOR_DRAIN)
			if energy<=.000001:
				energy=0.
				plate=false
				g.sfx.play("plate",.49,.02,.63)
				_note(COLOR[PLATE],"能量耗尽   护盾关闭")
		else:
			energy=minf(100.,energy+dt*ARMOR_FILL)
			if absf(roundf(energy)-energy)<.00001: energy=roundf(energy)
	elif active==FADE and p.veiled>0.:
		p.veiled=g.after_tick(p.veiled,dt)
		if p.veiled<=0.:
			g.arms.veil(false)
			_note(COLOR[FADE],"隐身结束",.83)
	elif active==SNARE and is_instance_valid(bolt):
		_move_bolt(g,dt)

func _howl(g):
	var origin=g.player.upper(1.24)
	var affected=0
	for f in g.fighters:
		if f.infected or f.respawn>0. or f.protection>0.: continue
		var delta=f.position-g.player.position
		if delta.length_squared()>64. or not g.clear(origin,f.upper(1.24)): continue
		f.howled=DURATION
		affected+=1
		g.sparks(f.upper(1.21),COLOR[HOWL])
	g.player.support+=2*affected
	g.sfx.play("howl",.84)
	_note(COLOR[HOWL],"迟缓 × %d     +%d 分"%[affected,2*affected] if affected else "8 米内无命中")
	if g.skill_stage.add(g,"howl",g.player.position,.59,Vector3.FORWARD,{"radius":8.,"height":2.47}): return
	var base=g.player.position+UP*.15
	for layer in 2:
		var ring=TorusMesh.new()
		ring.inner_radius=.972
		ring.outer_radius=1.
		ring.rings=48
		ring.ring_segments=4
		var node=g._visual(ring,base+UP*.39*layer,COLOR[HOWL])
		node.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		g.FX.append({"node":node,"wave":true,"end":g.clock+.41+.09*layer})
		node.visible=layer==0

static func wave(fx,clock:float):
	var time=1.-(fx.end-clock)/.41
	if time<0.: return
	fx.node.visible=true
	var scale=1.+7.*(1.-pow(1.-time,1.65))
	fx.node.scale=Vector3(scale,2.,scale)
	fx.node.material_override.albedo_color.a=.75*(1.-time)

func _launch(g):
	var view=g.sight_pose()
	direction=-view.basis.z.normalized()
	muzzle_offset=view.basis*Vector3(.29,-.2,0.)
	remaining=REACH
	if not _sphere:
		_sphere=SphereMesh.new()
		_sphere.radius=.062
		_sphere.height=.124
		_sphere.radial_segments=12
		_sphere.rings=6
	bolt=g._visual(_sphere,view.origin+muzzle_offset,Color("f7ffc4"))
	bolt.visible=false
	bolt.material_override.emission_enabled=true
	bolt.material_override.emission=COLOR[SNARE]
	g.sfx.play("snare",.92)

func _move_bolt(g,dt:float):
	# Sweep a continuous segment. A fast shot must stop on the first
	# exposed body, not jump over a thin wall or depend on roster order.
	var visual_start=bolt.position
	var from=visual_start-muzzle_offset*clampf(1.-(REACH-remaining)/4.8,0.,1.)
	var step=minf(remaining,dt*SPEED)
	var end=from+direction*step
	var wall=g.ray(from,end)
	if wall: end=wall.position
	var point=end
	var nearest=from.distance_squared_to(end)
	var target=null
	for f in g.fighters:
		if f.infected or f.respawn>0.: continue
		var co=f.tuck_ratio*f.TUCK_HEIGHT
		var torso=g.torso_hit(from,end,f.position,1.,co)
		var head=Geometry3D.segment_intersects_sphere(from,end,f.upper(1.62),.335)
		for contact in [head,torso]:
			if contact.is_empty(): continue
			var d=from.distance_squared_to(contact[0])
			if d>=nearest: continue
			target=f
			point=contact[0]
			nearest=d
	# The trace is always on the reticle. Converge the visual from the
	# extended claw so the initial trail cannot obscure the centre pixel.
	remaining-=step
	var travelled=REACH-remaining
	var spot=point+muzzle_offset*clampf(1.-travelled/4.8,0.,1.)
	bolt.position=spot
	bolt.visible=travelled>=.7
	if travelled>.75:
		var right=direction.cross(UP).normalized()
		for hand in [-1.,1.]:
			var bend=right.rotated(direction,travelled*2.6)*hand*.082
			var a=visual_start+bend.rotated(direction,-step*2.6)
			var b=spot+bend
			g.trail(a,b,Color("98d53c") if hand>0. else Color("d6f997"),.014,.103)
	if not target and not wall and remaining>.00001: return
	g.sparks(point,COLOR[SNARE])
	bolt.queue_free()
	bolt=null
	if not target or target.protection>0.:
		_note(COLOR[SNARE],"缠绕弹未命中")
		return
	if target.hero:
		g.strike(g.player,target,1000.,false,"snare")
		_note(COLOR[SNARE],"缠绕弹   英雄受创")
	else:
		target.snared=DURATION
		target.salvo=0
		g.player.support+=3
		_note(COLOR[SNARE],"封枪 6 秒    +3 分")
	g.skill_stage.add(g,"snare",target.upper(1.09),.58,direction,{"radius":.815,"travel":0.})
	g.sfx.play("bind",.8)
	var center=target.upper(1.17)
	for j in 12:
		var a=TAU*j/12.
		var b=TAU*(j+1)/12.
		var start=center+Vector3(cos(a)*.52,.098*sin(a*3.),sin(a)*.52)
		var stop=center+Vector3(cos(b)*.52,.098*sin(b*3.),sin(b)*.52)
		g.trail(start,stop,COLOR[SNARE],.031,.29)

# Incoming directions are evaluated in the player's view. No protection
# through the back, against a blast at the feet, or from a rooftop above.
func ratio(g,attacker,source:String,head:bool,origin:Vector3):
	if not plate: return 1.
	var explosive=source in ["grenade","blast","launcher"]
	var from=origin if explosive else attacker.upper(1.4)
	var local=(Basis(UP,g.yaw)*Basis(Vector3.RIGHT,g.pitch)).inverse()*(from-g.player.upper(1.26))
	if local.z>=-.01 or absf(local.x)>-local.z*1.54 or absf(local.y)>-local.z*.78: return 1.
	if reflect<=0.: g.sfx.play("block",.59,clampf(local.x*.077,-.5,.5))
	# Project onto the carried plate. Its +X points toward screen left.
	var offset=Vector2(-local.x,local.y)*(.88/-local.z)
	contact=Vector2(clampf(offset.x,-.403,.403),clampf((1.49 if head else 1.26)+offset.y,.97,1.52))
	reflect=.149
	if explosive: return .5
	if source in ["hero_cut","hero_knife","mounted"] or source in g.Kit.EDGES: return .2
	if source in g.Kit.GUNS:
		if source=="A110": return .41527446 if head else .41741742
		if source=="A056": return .34482759 if head else .42388332
		if source=="A078": return .35007728
		if g.Kit.is_scope(source): return .354
	return .173729

func acquire(g):
	var best=null
	var score=INF
	var view=g.sight_pose()
	for f in g.fighters:
		if f==g.player or not f.infected or f.respawn>0. or f.hp<=0.: continue
		var delta=f.upper(1.24)-view.origin
		var length=delta.length()
		if length<=.82: continue
		var alignment=-view.basis.z.dot(delta)/length
		if alignment<.925: continue
		var cost=(1.-alignment)*180.+length*.031
		if cost>=score: continue
		score=cost
		best=f
	return best

func _cancel_link(reason:String):
	cast=0.
	partner=null
	form=-1
	_note(COLOR[GATE],reason)

func _arrive(g):
	var p=g.player
	var dest=landing(g,partner)
	if not dest.is_finite():
		_cancel_link("落点被挡   未消耗技能")
		return
	var before=p.position
	p.position=dest
	p.velocity=Vector3.ZERO
	p.push=Vector3.ZERO
	p.reset_motion()
	p.phase=PHASE
	p.special=COOLDOWN[GATE]
	var restored=0.
	for f in [p,partner]:
		var heal=minf(f.max_hp-f.hp,300.)
		f.hp+=heal
		restored+=heal
		g.sparks(f.upper(.95),COLOR[GATE])
	g.sparks(before+UP,COLOR[GATE])
	g.skill_stage.arrive(g,before,dest,restored>0.)
	g.lift=0.
	g.lean=0.
	g.sfx.play("arrival",.96)
	pulse=.49
	_cancel_link("相位加速    共恢复 %d 生命"%roundi(restored) if restored>0. else "相位加速   3 秒内穿过人群")

func landing(g,ally)->Vector3:
	# Test floor, headroom, solid sides, and other actors. The link may
	# cross the map but the final step cannot land inside an adjacent room.
	if not _hull:
		_hull=CylinderShape3D.new()
		_hull.radius=.35
		_hull.height=g.Fighter.BODY_HEIGHT+.025
	var query=PhysicsShapeQueryParameters3D.new()
	query.shape=_hull
	query.collision_mask=1
	var space=g.get_world_3d().direct_space_state
	var behind=(ally.basis.z*FLAT).normalized()
	for step in [0,1,-1,2,-2,3,-3,4]:
		var scout=ally.position+behind.rotated(UP,step*PI*.25)*1.15
		var floor_hit=g.ray(scout+UP*.69,scout-UP*.95)
		if not floor_hit or floor_hit.normal.y<.78: continue
		var pos=floor_hit.position+UP*.03
		if not g.clear(ally.upper(1.14),pos+UP*1.14): continue
		query.transform=Transform3D(Basis.IDENTITY,pos+UP*(_hull.height*.5))
		if not space.intersect_shape(query,1).is_empty(): continue
		var free=true
		for other in g.fighters:
			if other==g.player or other.respawn>0.: continue
			var delta=other.position-pos
			if absf(delta.y)<1.74 and (delta*FLAT).length_squared()<.77:
				free=false
				break
		if free: return pos
	return Vector3.INF
