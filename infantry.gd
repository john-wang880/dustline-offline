extends Node3D

# Animation layers share the local bind frames of the 55-joint Archive16 rig.
# A soldier has one skinned surface and rigid weapon parts pivoting around
# the hand. Swapping factions never changes the physical fighter capsule.
const Bank=preload("res://model_bank.gd")
const Kit=preload("res://loadouts.gd")
const Mounted=preload("res://mounted_motion.gd")
const Issue=preload("res://issued.gd")
const Roster=preload("res://armory/roster.gd")
const ShaderRig=preload("res://infantry.gdshader")
const ROTATE=Basis(Vector3.UP,PI)
const HIPS=1
const CHEST=3
const PATCHES=["F020","F021"]
const HEAD=6
const ARM=8
const WRIST=10
const HAND=26
const L_ARM=28
const L_WRIST=30
const L_HAND=46
const L_LEG=51
const R_LEG=47
const SHOTS=0.132
const HEROES=[35,36,39]
static var body={}
static var clips={}
static var cache={}
static var recent=[]
var _skeleton:Skeleton3D
var _renderer:MeshInstance3D
var _material:ShaderMaterial
var _order
var _satchel:MeshInstance3D
var _satchel_code=""
var _seat:Transform3D
var _carrier:Node3D
var _parts={}
var _flash:MeshInstance3D
var _hero=false
var _phase=0.
var _stride=0.
var _speed=0.
var _running=0.
var _settle=0.
var _air=0.
var _air_time=0.
var _last_time=-1.
var _direction=0.
var _tilt=0.
var _bend=0.
var _shot=0.
var _jab=0.
var _reload=0.
var _rest=[]
var _parents=[]
var _poses:Array[Transform3D]=[]
var _global:Array[Transform3D]=[]
var _frame={}
var _sole=[]
var _stock:Transform3D
var identity=""
var armament=""
var vault=-1.
var gather=0.
var landing=0.
var tucked=0.
var ground_speed=0.
var touchdown=INF

static func pick(variant:int,num:int,hero:bool)->String:
	var n=posmod(variant-1+(num-1)*11,36)
	if n>=34: n+=2
	return "P%03d"%(HEROES[posmod(variant+num,3)] if hero else 1+n)

static func _library():
	if not body.is_empty(): return
	var lib=Bank.fetch("P000")
	body=lib.info
	for name in body.clips:
		var loc=body.clips[name]
		var start=int(loc[0])
		var n=int(loc[1])
		var stride=int(loc[2])
		var raw=lib.raw.slice(start,start+n*stride*4).to_float32_array()
		var keys=[]
		for i in n:
			var off=i*stride
			var rot:Array[Quaternion]=[]
			for k in range(off+3,off+stride,4):
				rot.append(Quaternion(raw[k],raw[k+1],raw[k+2],raw[k+3]).normalized())
			keys.append({"hip":Vector3(raw[off],raw[off+1],raw[off+2]),"rot":rot})
		clips[name]=keys

static func _load_actor(code):
	if code in recent: recent.erase(code)
	recent.append(code)
	if code in cache: return cache[code]
	var pack=Bank.fetch(code)
	var meta=pack.info
	var mesh=Bank.unpack(pack.raw,0,int(meta.n),int(meta.ix),true,meta.lod)
	var skin=Skin.new()
	var rest:Array[Transform3D]=[]
	var world:Array[Transform3D]=[]
	var feet=[]
	for i in meta.rest.size():
		var d=meta.rest[i]
		var axis=Quaternion(d[3],d[4],d[5],d[6]).normalized()
		var tr=Transform3D(Basis(axis),Issue.vec(d))
		var parent=int(body.parents[i])
		rest.append(tr)
		world.append(world[parent]*tr if parent>=0 else tr)
		skin.add_bind(i,world[i].affine_inverse())
	for i in [R_LEG+2,L_LEG+2]:
		for x in [-.046,.046]:
			for z in [-.084,.184]:
				var p=Vector3(world[i].origin.x+x,.001,z+world[i].origin.z)
				var joint=i+(1 if z>0. else 0)
				feet.append([joint,world[joint].affine_inverse()*p])
	var actor={"mesh":mesh,"skin":skin,"rest":rest,"feet":feet}
	cache[code]=actor
	while recent.size()>21: cache.erase(recent.pop_front())
	return actor


# Different uniforms already carry water tanks, radios or body armour.
# Cache the deepest point in the central strip of the upper back once per skin.
static func _back_depth(actor):
	if not actor.has("back_depth"):
		var z=-.15
		for p in actor.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(p.x)<.1 and absf(p.y-1.27)<.166: z=minf(z,p.z)
		actor.back_depth=z
	return actor.back_depth

func setup(variant:int,round_no:int,weapon:String,hero:bool,override_code:String=""):
	_library()
	var code=override_code if override_code!="" else pick(variant,round_no,hero)
	var item="E007" if hero else weapon
	_phase=fposmod(variant*.438,1.)
	_speed=0.
	_running=0.
	_settle=0.
	touchdown=INF
	_direction=0.
	_tilt=0.
	_bend=0.
	_stride=_phase
	_last_time=-1.
	_order=null
	_air=0.
	_air_time=0.
	_shot=0.
	_jab=0.
	_reload=0.
	var patch=PATCHES[variant-1] if not hero and variant in [1,2] else ""
	if code==identity and item==armament and patch==_satchel_code: return
	if _skeleton:
		_skeleton.hide()
		_skeleton.queue_free()
	identity=code
	armament=item
	_hero=hero
	var actor=_load_actor(code)
	_skeleton=Skeleton3D.new()
	add_child(_skeleton)
	_skeleton.basis=ROTATE
	_parents=body.parents
	_rest=actor.rest
	_sole=actor.feet
	_poses.resize(_rest.size())
	_global.resize(_rest.size())
	for i in _rest.size():
		_skeleton.add_bone(body.names[i])
		if i>0: _skeleton.set_bone_parent(i,int(_parents[i]))
		_skeleton.set_bone_rest(i,_rest[i])
	_skeleton.reset_bone_poses()
	_material=ShaderMaterial.new()
	_material.shader=ShaderRig
	_material.set_shader_parameter("captain",float(hero))
	_renderer=Bank.instance(_skeleton,actor.mesh,_material,true)
	_renderer.skeleton=NodePath("..")
	_renderer.skin=actor.skin
	_renderer.custom_aabb=AABB(Vector3(-1.2,-.52,-1.1),Vector3(2.4,3.,2.6))
	_satchel_code=patch
	_satchel=null
	if patch!="":
		# Resolve the socket in the bind frame. The bag follows the sternum
		# through running and vaulting without adding a target or a collider.
		_satchel=Bank.instance(_skeleton,Bank.get_model(patch).parts.r_body,Bank.finish(0))
		_satchel.visibility_range_end=21.
		_satchel.visibility_range_end_margin=2.
		_seat=actor.skin.get_bind_pose(CHEST)*Transform3D(ROTATE.scaled(Vector3(.83,.83,.53)),Vector3(0,1.29,_back_depth(actor)-.012))
	_carrier=Node3D.new()
	_skeleton.add_child(_carrier)
	_frame=Issue.frame(item)
	var finish=Bank.finish(0,hero or Kit.is_gold(item),Kit.accent("claymore" if hero else item),hero or item in Kit.HERO)
	var seat=Issue.basis(_frame.frame)
	if hero: seat=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1.59),Vector3.ZERO)*seat
	_parts=Issue.mount_part(_carrier,item,item,"r",seat,finish,true)
	_stock=seat
	_flash=null
	if not hero:
		_flash=preload("res://field_fx.gd").flash(_carrier)
		_flash.position=Issue.vec(_frame.tip)+Vector3.RIGHT*.058
	animate(0.,0.,0.,0.,0.)

func set_protection(_time:float,_anchored:float=0.,_rush:float=0.):
	pass

func carry(order):
	_order=order

func motion(f):
	var dir=f.basis.inverse()*f.velocity
	if ground_speed>.36:
		_direction=lerp_angle(_direction,atan2(-dir.x,-dir.z),.247)
	if f.aim and f.foe and f.foe.respawn<=0. and f.foe.infected!=f.infected:
		var target=f.foe.upper(1.27)-f.upper(1.39)
		_tilt=clampf(asin(target.normalized().y),-.64,.59)
	else: _tilt=0.
	_shot=f.attack
	_jab=0.
	if f.squad.thrust>0.:
		var timing=f.squad.thrust_timing
		var elapsed=timing.y-f.squad.thrust
		var release=timing.x+(.043 if f.squad.struck else 0.)
		_jab=smoothstep(timing.x*.31,timing.x,elapsed)-smoothstep(release,timing.y-.052,elapsed)
		_jab-=sin(PI*smoothstep(0.,.113,elapsed))*.37
	if not _hero and f.reload_time>0.:
		_reload=clampf(1.-f.reload_time/Kit.GUNS[armament].reload,.001,1.)
	else: _reload=0.

func _sample(name:String,progress:float):
	var list=clips[name]
	var cursor=clampf(progress,0.,1.)*(list.size()-1)
	var a=floori(cursor)
	var b=mini(a+1,list.size()-1)
	return [list[a],list[b],cursor-a]

func _q(pair,i:int)->Quaternion:
	return pair[0].rot[i].slerp(pair[1].rot[i],pair[2])

func _offset(pair)->Vector3:
	return pair[0].hip.lerp(pair[1].hip,pair[2])

func _upper():
	if _hero:
		if _order and _order.action==_order.CUT:
			# Map the instant the reference blade crosses the chest to
			# the single physics contact, independent of the render rate.
			var x=_order.elapsed
			var pivot=_order.CUT_HIT
			var u=x/pivot*.46 if x<pivot else .46+.54*(x-pivot)/(_order.CUT_LENGTH-pivot)
			return _sample("sword_power",u)
		return _sample("sword_power",0.)
	if _reload>0.: return _sample("rifle_reload",_reload)
	if _shot>0.: return _sample("rifle_shoot",1.-_shot/SHOTS)
	return _sample("rifle_aim",1.)

func _apply(i:int,rot:Quaternion,offset:Vector3):
	_poses[i]=Transform3D(Basis(rot),offset)
	_global[i]=(_global[int(_parents[i])]*_poses[i]) if i else _poses[i]

# Solve the support arm at its authored joint lengths. A bent pole prevents
# snapping between opposite elbow solutions over a crouch or a reload.
func _solve(joint:int,grip:Vector3,bend:Vector3,blend:float):
	if blend<.001: return
	var upper=_global[joint]
	var elbow=_global[joint+1]
	var wrist=_global[joint+2]
	var aim=grip-wrist.basis*_rest[joint+18].origin
	var delta=wrist.origin.lerp(aim,blend)-upper.origin
	var length_a=_rest[joint+1].origin.length()
	var length_b=_rest[joint+2].origin.length()
	var distance=clampf(delta.length(),absf(length_a-length_b)+.005,length_a+length_b-.002)
	var ray=delta.normalized()
	var x=(length_a*length_a-length_b*length_b+distance*distance)/(2.*distance)
	var y=sqrt(maxf(0.,length_a*length_a-x*x))
	var plane=(elbow.origin-upper.origin).slide(ray).normalized()
	plane=(plane+bend.slide(ray)*.52).normalized()
	var mid=upper.origin+ray*x+plane*y
	var goal=upper.origin+ray*distance
	_rotate_arm(joint,upper,elbow.origin,mid)
	_rotate_arm(joint+1,elbow,wrist.origin,goal)
	# Preserve the original palm rotation, including the finger curl.
	var q=(_global[joint+1].basis.inverse()*wrist.basis).get_rotation_quaternion()
	_apply(joint+2,q,_rest[joint+2].origin)
	for i in range(joint+3,joint+19):
		_global[i]=_global[int(_parents[i])]*_poses[i]

func _rotate_arm(index:int,old:Transform3D,tip:Vector3,goal:Vector3):
	var parent=_global[int(_parents[index])]
	var origin=parent*_rest[index].origin
	var d=Quaternion((tip-old.origin).normalized(),(goal-origin).normalized())
	var q=(parent.basis.inverse()*Basis(d)*old.basis).get_rotation_quaternion()
	_apply(index,q,_rest[index].origin)


func sole_y():
	var y=INF
	for marker in _sole:
		y=minf(y,(_global[marker[0]]*marker[1]).y)
	return y

func _mount(upper):
	if _jab!=0. and not _hero:
		# Reach with the firing arm, then solve the support hand from
		# the updated weapon. Keep both wrists seated through the turn.
		var grip=_global[HAND].origin+Vector3(.042,.026,.112)*_jab
		_solve(ARM,grip,Vector3(-.67,-1.,-.09),1.)
	var hand=_global[WRIST]
	var position=hand*Issue.vec(body.handles.sword if _hero else body.handles.rifle)
	var carrier=Transform3D(hand.basis*Basis(_q(upper,55)),position)
	if _hero:
		# The blade in the rig has a longer hilt. Bring the second hand
		# to the pommel without sliding the point of attachment.
		_carrier.transform=carrier
		_solve(L_ARM,carrier*Vector3(-.121,0.,0.),Vector3(.61,-1.,-.18),1.)
	else:
		_carrier.transform=carrier
		var support=Issue.vec(_frame.support)
		support.y-=.037
		support.x=clampf(support.x,.14,.293)
		var seating=1.
		if _reload>0.:
			seating=1.-smoothstep(.0,.16,_reload)+smoothstep(.82,1.,_reload)
		_solve(L_ARM,carrier*support,Vector3(.66,-1.,-.09),seating)
		_flash.visible=_shot>.086 and _reload<=0.
		if _parts.has("mag"):
			var mag=_stock
			if _reload>0.:
				var u=smoothstep(.18,.39,_reload)*(1.-smoothstep(.59,.79,_reload))
				mag.origin+=Vector3(.036,-.21,.049)*u
			_parts.mag.transform=mag
		if _parts.has("bolt"):
			var bolt=_stock
			bolt.origin.x-=.041*sin(PI*clampf(_shot/SHOTS,0.,1.))
			_parts.bolt.transform=bolt

func animate(time:float,move:float,_attack:float,hit:float,_dead:float,is_airborne:bool=false,_impact:float=0.):
	var dt=clampf(time-_last_time,0.,.08334) if _last_time>=0. else 0.
	_last_time=time
	_material.set_shader_parameter("hit",hit)
	var motion=smoothstep(.05,.92,move)
	_speed=move_toward(_speed,motion,dt*9.)
	_bend=lerpf(_bend,_tilt,1.-exp(-dt*14.))
	_stride=fposmod(_stride+dt*clampf(ground_speed/2.71,.92,2.68),1.)
	var rising=is_airborne and landing<=0.
	_air_time=_air_time+dt if rising else 0.
	# Release the airborne pose before the jump clock resets. Scripted
	# vaults have their own release window below.
	var loading=smoothstep(0.,.155,touchdown) if rising else 0.
	_air=move_toward(_air,loading,dt*(8. if loading>=_air else 11.))
	_settle=move_toward(_settle,landing,dt*13.)
	var alpha=clampf(vault if vault>=0. else _air_time/.8,0.,1.)
	if vault>=0.: _air=smoothstep(.002,.17,alpha)*(1.-smoothstep(.81,1.,alpha))
	var upper=_upper()
	var idle=_sample("rifle_aim" if not _hero else "sword_aim",1.)
	# Keep the departure gait in flight. Ground speed reads zero until
	# touchdown, which would switch both legs to the walking clip at once.
	if not is_airborne:
		_running=move_toward(_running,smoothstep(1.94,2.82,ground_speed),dt*8.)
	var walk=_sample("run" if _running>=1. else "walk",_stride)
	var run=_sample("run",_stride) if _running>0. and _running<1. else null
	var jump=_sample("jump",.28+alpha*.442)
	var low=_sample("low",fposmod(time*.57+_phase,1.))
	var crouch=clampf(tucked/.34+_settle*.48+gather*.37,0.,1.)*(1.-_air)
	var root=_rest[HIPS].origin
	var step=_offset(walk).lerp(_offset(run),_running) if run else _offset(walk)
	var lower=_offset(idle).lerp(step,_speed).lerp(_offset(jump),_air).lerp(_offset(low),crouch)
	# The capsule supplies altitude. Use only the leg compression from
	# the jump clip, never its authored translation through world space.
	lower.z=lerpf(lower.z,-.070,_air)
	lower.z+=.0044*sin(time*3.21+_phase*TAU)
	lower.y=clampf(lower.y,-.056,.045)
	var pelvis=_q(upper,HIPS)
	var hips=_q(walk,HIPS).slerp(_q(run,HIPS),_running) if run else _q(walk,HIPS)
	var facing=_q(idle,HIPS).slerp(hips,_speed).slerp(_q(jump,HIPS),_air).slerp(_q(low,HIPS),crouch)
	var steer=wrapf(_direction,-PI*.5,PI*.5)*_speed
	var axis=Quaternion(Vector3(0,0,1),steer*.47)
	var compensation=pelvis.inverse()*axis*facing
	# Raised feet belong to the collision capsule. Flex the leading thigh
	# and trailing shin during flight, then unwind before planting.
	var compress=_air*sin(PI*alpha)*(.82+.58*tucked/.34)
	for i in _rest.size():
		var local:Vector3=_rest[i].origin
		var q:Quaternion
		if i>=R_LEG:
			var leg=_q(walk,i).slerp(_q(run,i),_running) if run else _q(walk,i)
			q=_q(idle,i).slerp(leg,_speed).slerp(_q(jump,i),_air).slerp(_q(low,i),crouch)
			if i==R_LEG or i==L_LEG: q=compensation*q
		else:
			q=_q(upper,i)
			if i==HIPS: local=root+lower
			elif i==2:
				var aim=Quaternion(Vector3.RIGHT,-_bend+hit*.11+landing*.18)
				if _jab!=0.:
					var stock=Kit.ALT.get(armament)=="butt"
					var pitch=.18 if stock else .085
					if _jab<0. and Mounted.raised(armament): pitch=1.02
					aim=aim*Quaternion(Vector3.UP,(.53 if stock else .08)*_jab)*Quaternion(Vector3.RIGHT,pitch*_jab)
				if _hero and _order and _order.action==_order.CUT:
					# Aim the longer blade at chest level on the physics tick
					# that deals damage. Rotate the shoulders, not the hilt.
					var age=_order.elapsed
					var drive=smoothstep(.23,.465,age)*(1.-smoothstep(.465,.81,age))
					aim=aim*Quaternion(Vector3.UP,-.133*drive)*Quaternion(Vector3.RIGHT,.188*drive)
				var pivot=_global[HIPS].basis.get_rotation_quaternion()
				q=pivot.inverse()*aim*pivot*q
			elif i==HEAD:
				q=q*Quaternion(Vector3.FORWARD,hit*.1)
		if compress>.0001 and i>=R_LEG:
			var bend=0.
			match i:
				47: bend=.13
				48: bend=.47
				49: bend=-.33
				51: bend=-.52
				52: bend=.89
				53: bend=-.35
			if bend!=0.:
				var relative=_global[int(_parents[i])].basis.inverse()*Vector3.RIGHT
				q=Quaternion(relative.normalized(),bend*compress)*q
		_apply(i,q,local)
	_mount(upper)
	if _satchel: _satchel.transform=_global[CHEST]*_seat
	for i in _rest.size():
		_skeleton.set_bone_pose_rotation(i,_poses[i].basis.get_rotation_quaternion())
	_skeleton.set_bone_pose_position(HIPS,_poses[HIPS].origin)
	# Keep the lower boot planted in contact, even as the two clips blend.
	var lift=sole_y()
	var y=lerpf(-lift,maxf(-lift,-tucked),_air)
	_skeleton.position.y=y
