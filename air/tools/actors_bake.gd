extends SceneTree

# Offline bridge for actors.py. The old, original rigs are sampled here,
# never included in the AIR runtime. All output units are metres, +Y up, -Z forward.
const Creature := preload("res://characters.gd")
const Soldier := preload("res://infantry.gd")
const Tactics := preload("res://hero_tactics.gd")
const J := Creature.Joint
const IDLE=0
const WALK=1
const RUN=2
const AIR=3
const LAND=4
const STRIKE=5
const RELOAD=6
const DOWN=7
const LOW=8
const OFFHAND=9
const KNIFE=10
const L_ELBOW=Soldier.L_ARM+1
const R_KNEE=Soldier.R_LEG+1
const L_KNEE=Soldier.L_LEG+1

func _initialize():
	call_deferred("_bake")

func _bake():
	var output=OS.get_cmdline_user_args()[0]
	for key in ["mutant","alpha","P001","P002","P039"]:
		var infected=not key.begins_with("P")
		var hero=key=="P039"
		var rig:Variant=Creature.new() if infected else Soldier.new()
		root.add_child(rig)
		if infected:
			rig.setup(key)
		else:
			rig.setup(0,1,"A080" if key=="P002" else "A002",hero,key)
			if hero: rig.carry(Tactics.new())
		var stream=FileAccess.open(output.path_join(key+".rig"),FileAccess.WRITE)
		stream.store_buffer("RIG9".to_ascii_buffer())
		if infected: _mesh(stream,rig)
		var tracks={IDLE:9,WALK:18,RUN:20,AIR:15,LAND:9,STRIKE:28 if infected else (24 if hero else 10),DOWN:17,LOW:1}
		# Slots 6 and 9 are mutually exclusive between creature/human rigs.
		if infected:
			tracks[OFFHAND]=28
			tracks[RELOAD]=28 # heavy attack
		elif not hero:
			tracks[RELOAD]=26
			tracks[KNIFE]=22
			if key=="P002": tracks[OFFHAND]=19 # stock bash
		var equipment=0 if infected else rig._parts.size()+(0 if hero else 1)
		stream.store_32(rig._skeleton.get_bone_count()+equipment)
		stream.store_32(tracks.size())
		for track in tracks:
			var count=tracks[track]
			stream.store_32(track)
			stream.store_32(count)
			for i in count:
				var p=float(i)/maxi(count if track<=RUN else count-1,1)
				if infected: _mutant(rig,track,p)
				else: _human(rig,track,p,hero)
				_pose(stream,rig,infected)
		stream.close()
		rig.free()
		print("Animation bake: ",key)
	quit()

func _mesh(stream,rig):
	var a=rig._renderer.mesh.surface_get_arrays(0)
	stream.store_32(a[Mesh.ARRAY_VERTEX].size())
	stream.store_32(a[Mesh.ARRAY_INDEX].size())
	for column in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_BONES,Mesh.ARRAY_INDEX]:
		stream.store_buffer(a[column].to_byte_array())

func _matrix(data:PackedFloat32Array,t:Transform3D):
	var b=t.basis
	var o=t.origin
	data.append_array(PackedFloat32Array([b.x.x,b.y.x,b.z.x,o.x,b.x.y,b.y.y,b.z.y,o.y,b.x.z,b.y.z,b.z.z,o.z]))

func _pose(stream,rig,infected):
	var sk=rig._skeleton
	var data=PackedFloat32Array()
	for i in sk.get_bone_count():
		var bone=sk.transform*sk.get_bone_global_pose(i)
		if not infected: bone*=rig._renderer.skin.get_bind_pose(i)
		_matrix(data,bone)
	if not infected:
		for part in ["body","mag","stock"]:
			if part in rig._parts:
				_matrix(data,sk.transform*rig._carrier.transform*rig._parts[part].transform)
		if not rig._hero:
			var flare=rig._flash.transform
			var age=1.-rig._shot/rig.SHOTS
			var bright=1.-smoothstep(.13,.39,age)
			flare.origin=rig.Issue.vec(rig._frame.tip)
			flare.basis=Basis(Vector3.RIGHT,age*.73).scaled(Vector3.ONE*bright)
			_matrix(data,sk.transform*rig._carrier.transform*flare)
	stream.store_buffer(data.to_byte_array())

func _load(p):
	return smoothstep(.0,.28,p)*(1.-smoothstep(.28,1.,p))

func _human(m,track,p,hero):
	# Time is set explicitly to avoid integrating the rig's spring from
	# the last sample of an unrelated movement.
	var phase=TAU*p
	var clock=phase/3.21 if track<=RUN else 0.
	m._stride=p
	m._skeleton.basis=m.ROTATE
	m._skeleton.position=Vector3.ZERO
	m._last_time=clock
	m._speed=1. if track in [WALK,RUN] else 0.
	m._running=1. if track==RUN else 0.
	m._air=0.
	m.vault=p if track==AIR else -1.
	m.tucked=.325 if track==LOW else (.145*sin(PI*p) if track==AIR else 0.)
	m._settle=_load(p) if track==LAND else 0.
	m.landing=m._settle
	m._reload=p if track==RELOAD else 0.
	m._shot=m.SHOTS*(1.-p) if track==STRIKE and not hero else 0.
	m._bend=.014*sin(phase) if track==IDLE else 0.
	if track in [WALK,RUN]:
		m._bend=-.03-.047*m._running+.021*cos(phase*2.)
	elif track==STRIKE and not hero:
		# The stock loads into the shoulder before the muzzle returns.
		m._bend=.068*smoothstep(0.,.18,p)*(1.-smoothstep(.21,.92,p))
	if hero:
		m._order.action=Tactics.CUT if track==STRIKE else Tactics.IDLE
		m._order.elapsed=lerpf(0.,Tactics.CUT_HIT,p/.46) if p<=.46 else lerpf(Tactics.CUT_HIT,Tactics.CUT_LENGTH,(p-.46)/.54)
	m.animate(clock,m._speed,0.,0.,0.,track==AIR)
	if track==OFFHAND:
		_stock_bash(m,p)
	elif track==KNIFE:
		_machete(m,p)
	if track==DOWN:
		var pair=m._sample("down",p)
		var blend=smoothstep(0.,.32,p)
		var settle=smoothstep(.45,.95,p)
		for i in m._rest.size():
			var source=m._poses[i]
			var pos=source.origin
			if i==m.HIPS: pos=pos.lerp(m._rest[i].origin+m._offset(pair),blend)
			var q=source.basis.get_rotation_quaternion().slerp(m._q(pair,i),blend)
			var neutral=m._rest[i].basis.get_rotation_quaternion()
			# Transition from the kneel to a relaxed, asymmetric supine pose.
			# Work in the parent frame so the original limb lengths survive.
			var euler=Vector3.ZERO
			match i:
				m.ARM: euler=Vector3(.071,0,-.49)
				m.L_ARM: euler=Vector3(.196,0,.42)
				L_ELBOW: euler=Vector3(-.162,0,.21)
				m.HEAD: euler=Vector3(.047,.51,0.)
				m.R_LEG: euler=Vector3(-.231,0.,-.11)
				m.L_LEG: euler=Vector3(-.386,0.,.20)
				R_KNEE: euler=Vector3(.516,0.,0.)
				L_KNEE: euler=Vector3(.874,0.,0.)
			if not euler.is_zero_approx():
				var parent=m._global[m._parents[i]].basis.get_rotation_quaternion()
				neutral=parent.inverse()*Quaternion.from_euler(euler)*parent*neutral
			q=q.slerp(neutral,settle)
			pos=pos.lerp(m._rest[i].origin,settle)
			m._apply(i,q,pos)
			m._skeleton.set_bone_pose_rotation(i,q)
			m._skeleton.set_bone_pose_position(i,pos)
		var grip=m._global[m.WRIST]
		var grip_axis=grip.basis*Basis(m._q(m._upper(),55))
		var point=grip*m.Issue.vec(m.body.handles.sword if hero else m.body.handles.rifle)
		m._carrier.transform=Transform3D(grip_axis.slerp(Basis(Vector3.BACK,-1.96),settle),point-Vector3.BACK*.063*settle)
		m._skeleton.position.y=-m.sole_y()
		var drop=smoothstep(.374,.92,p)
		m._skeleton.basis=Basis(Vector3.UP,.17*drop)*Basis(Vector3.RIGHT,1.635*drop)*m.ROTATE
		m._skeleton.position.z=-.76*drop

func _stock_bash(m,p):
	# Present the buttplate, never the muzzle. Hands are solved in the same
	# frame as the rifle, including the angled stock and its support socket.
	var load=smoothstep(0.,.294,p)*(1.-smoothstep(.294,.618,p))
	var bash=smoothstep(.247,.618,p)*(1.-smoothstep(.642,.968,p))
	if load+bash<.0001: return
	var original=m._carrier.transform
	var wrist=m._global[m.WRIST]
	var local_grip=original.affine_inverse()*m._global[m.HAND].origin
	var socket=wrist.affine_inverse()*original
	var pull=Transform3D(Basis(Vector3.UP,-.81)*Basis(Vector3.BACK,.71)*Basis(Vector3.RIGHT,.44),Vector3(-.235,1.326,.293))
	var drive=Transform3D(Basis(Vector3.UP,.758)*Basis(Vector3.BACK,.093)*Basis(Vector3.RIGHT,.44),Vector3(.056,1.347,.543))
	var carrier=original.interpolate_with(pull,load).interpolate_with(drive,bash)
	_grip(m,carrier,socket,local_grip,null)

func _machete(m,p):
	var prep=smoothstep(0.,.203,p)*(1.-smoothstep(.203,.38,p))
	var hit=smoothstep(.203,.38,p)*(1.-smoothstep(.38,.584,p))
	var cut=smoothstep(.38,.584,p)*(1.-smoothstep(.584,.95,p))
	var turn=-.264*prep+.375*hit+.572*cut
	var socket=m._global[m.WRIST].affine_inverse()*m._carrier.transform
	var local_grip=m._carrier.transform.affine_inverse()*m._global[m.HAND].origin
	# Rotate the rib cage first. The off hand withdraws instead of trying
	# to find the rifle handguard while the right hand cuts across the body.
	for i in range(2,m.L_HAND+1):
		var q=m._poses[i].basis.get_rotation_quaternion()
		if i==2 or i==m.HEAD:
			var pivot=m._global[m._parents[i]].basis.get_rotation_quaternion()
			var axis=Quaternion(Vector3.UP,turn*(1. if i==2 else -.75))
			q=pivot.inverse()*axis*pivot*q
		m._apply(i,q,m._poses[i].origin)
		m._skeleton.set_bone_pose_rotation(i,q)
	var handle=Vector3(-.276,1.196,.355)
	handle+=(Vector3(-.46,1.578,.132)-handle)*prep
	handle+=(Vector3(-.082,1.341,.576)-Vector3(-.276,1.196,.355))*hit
	handle+=(Vector3(.144,1.074,.335)-Vector3(-.276,1.196,.355))*cut
	var yaw=-1.483-.84*prep+.025*hit+1.121*cut
	var pitch=.628+.48*prep-.605*hit-1.017*cut
	var roll=.122-.21*prep+.464*hit+.553*cut
	var blade=Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,roll)
	var guard=Vector3(.25,1.181,.275)+Vector3(.058,.162,.048)*prep+Vector3(.155,-.059,-.179)*(hit+cut)
	_grip(m,Transform3D(blade,handle),socket,local_grip,guard)

func _grip(m,carrier,socket,local_grip,guard):
	var grip=carrier*socket.affine_inverse()
	var base=m._global[m.WRIST-1]
	m._apply(m.WRIST,(base.basis.inverse()*grip.basis).get_rotation_quaternion(),m._rest[m.WRIST].origin)
	m._solve(m.ARM,carrier*local_grip,Vector3(-.82,-.31,-.12),1.)
	carrier=m._global[m.WRIST]*socket
	m._carrier.transform=carrier
	var support=m.Issue.vec(m._frame.support)
	support.y-=.037
	m._solve(m.L_ARM,carrier*support if guard==null else guard,Vector3(.61,-.86,-.25),1.)
	for i in [m.ARM,m.ARM+1,m.WRIST,m.L_ARM,m.L_ARM+1,m.L_WRIST]:
		m._skeleton.set_bone_pose_rotation(i,m._poses[i].basis.get_rotation_quaternion())

func _mutant(m,track,p):
	var gait=m.gait
	var t=TAU*p/3.2 if track<=RUN else 0.
	gait.sample_time=t
	gait.cycle=p
	gait.drive=1. if track in [WALK,RUN] else 0.
	gait.run=1. if track==RUN else 0.
	gait.air=1. if track==AIR else 0.
	gait.brace=smoothstep(.64,.975,p) if track==AIR else 0.
	gait.compress=_load(p) if track==LAND else 0.
	m.tucked=.233 if track==LOW else 0.
	m.landing=gait.compress
	m._side=1
	m.animate(t,gait.drive,0.,0.,0.,track==AIR)
	if track==DOWN:
		if p==0.: m.begin_blade_fall()
		m._blade_fall(p,.82)
		return
	var drive=gait.drive
	var rapid=gait.run
	var pump=-drive*cos(TAU*(p+.039))
	var transfer=drive*sin(TAU*(p-.052))
	var settle=gait.compress
	var lift=gait.air*(1.-gait.brace)
	# Keep the skull tracking the target while the ribcage rotates opposite
	# the leading knee. The lead arm opens, the trailing elbow draws back.
	var pitch=-.296-(.068+.116*rapid)*drive-.169*settle-.075*lift-.40*m.tucked+.013*sin(t*3.2)
	var yaw=.17*pump
	var roll=.057*transfer-.064*settle
	m._pose(J.CHEST,pitch,yaw,roll)
	m._pose(J.HEAD,-pitch-.137,-.78*yaw,-.75*roll)
	for side in [-1,1]:
		var arm=J.L_ARM if side<0 else J.R_ARM
		var swing=(.31+.28*rapid)*side*pump
		var guard=.305 if side>0 else .12
		var rain=.024*sin(t*3.2+side*.24)
		m._pose(arm,guard+swing+rain+(.48 if side<0 else .74)*lift+.185*settle,side*.119,side*(.279+.165*lift+.17*settle))
		m._pose(arm+1,.843+.157*drive+.2*swing+.045*transfer*side-.226*lift,side*.22,side*.055)
		m._pose(arm+2,-.18-.126*swing+.04*transfer,0.,side*.166)
	if track in [STRIKE,OFFHAND]: _claw(m,p,1 if track==STRIKE else -1)
	elif track==RELOAD: _maul(m,p)

func _claw(m,p,s):
	# The wrist reaches the centre at .36, then crosses under the sternum.
	# The elbow pole points outward so neither forearm cuts through the chest.
	var pull=smoothstep(0.,.17,p)*(1.-smoothstep(.17,.36,p))
	var strike=smoothstep(.17,.36,p)*(1.-smoothstep(.36,.58,p))
	var cross=smoothstep(.36,.58,p)*(1.-smoothstep(.58,.96,p))
	var weight=clampf(pull+strike+cross,0.,1.)
	if weight<.0001: return
	var pitch=-.296+.079*pull-.234*strike-.161*cross
	var yaw=s*(-.537*pull+.377*strike+.723*cross)
	var roll=s*(-.103*pull+.083*strike+.172*cross)
	m._pose(J.CHEST,pitch,yaw,roll)
	m._pose(J.HEAD,-pitch-.139,-yaw*.68,-roll*.72)
	m._pose(J.JAW,-.042-.36*strike-.12*cross)
	var arm=J.R_ARM if s>0 else J.L_ARM
	var other=J.L_ARM if s>0 else J.R_ARM
	var wrist=Vector3(s*.795,.769,-.136)*pull+Vector3(s*.073,.557,-1.015)*strike+Vector3(-s*.457,.202,-.771)*cross
	var curl=Vector3(s*.25,.04,-.8)*pull+Vector3(-s*.26,-.124,-1.)*strike+Vector3(-s*.694,-.554,.073)*cross
	_reach(m,arm,s,wrist/weight,curl,weight)
	m._blend_pose(other,Vector3(.71*pull-.36*strike-.23*cross,0.,-s*.68),weight)
	m._blend_pose(other+1,Vector3(.735+.28*pull,-s*.208,0.),weight)

func _maul(m,p):
	var gather=smoothstep(0.,.19,p)*(1.-smoothstep(.19,.36,p))
	var hit=smoothstep(.19,.36,p)*(1.-smoothstep(.36,.55,p))
	var rake=smoothstep(.36,.55,p)*(1.-smoothstep(.55,.96,p))
	var amount=clampf(gather+hit+rake,0.,1.)
	if amount<.0001: return
	var pitch=-.296+.226*gather-.315*hit-.241*rake
	m._pose(J.CHEST,pitch,-.098*gather+.105*hit,.066*rake)
	m._pose(J.HEAD,-pitch-.138,.067*gather-.065*hit,-.052*rake)
	m._pose(J.JAW,-.041-.391*hit-.147*rake)
	for s in [-1,1]:
		var up=Vector3(s*.49,.985,.011)
		var point=Vector3(s*.161,.524+s*.035,-1.047)
		var finish=Vector3(s*.355,.012,-.761)
		var wrist=(up*gather+point*hit+finish*rake)/amount
		var curl=Vector3(-s*.16,.052,-1.)*gather+Vector3(-s*.22,-.183,-1.)*hit+Vector3(-s*.14,-.813,-.26)*rake
		_reach(m,J.R_ARM if s>0 else J.L_ARM,s,wrist,curl,amount)

func _reach(m,arm,s,wrist,curl,weight):
	var sk=m._skeleton
	var body=sk.get_bone_global_pose(J.CHEST)
	var shoulder=body*sk.get_bone_rest(arm).origin
	var elbow=sk.get_bone_global_pose(arm+1).origin
	var from_hand=sk.get_bone_global_pose(arm+2)
	var ray=from_hand.origin.lerp(wrist,weight)-shoulder
	ray=ray.limit_length(.745)
	var axis=ray.normalized()
	var pole=(elbow-shoulder).slide(axis).normalized().lerp(Vector3(s*.82,-.76,.22).slide(axis).normalized(),weight).normalized()
	var h=(.373*.373-.374*.374+ray.length_squared())/(2.*ray.length())
	var mid=axis*h+pole*sqrt(maxf(0.,.373*.373-h*h))
	var upper=Quaternion((elbow-shoulder).normalized(),mid.normalized())*sk.get_bone_global_pose(arm).basis.get_rotation_quaternion()
	var fore=Quaternion((from_hand.origin-elbow).normalized(),(ray-mid).normalized())*sk.get_bone_global_pose(arm+1).basis.get_rotation_quaternion()
	var palm=from_hand.basis.get_rotation_quaternion().slerp(Quaternion(Vector3.DOWN,curl.normalized()),weight)
	var target=[body.basis.get_rotation_quaternion().inverse()*upper,upper.inverse()*fore,fore.inverse()*palm]
	for i in 3:
		sk.set_bone_pose_rotation(arm+i,target[i])
