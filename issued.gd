extends RefCounted
# Hand-frame conversion for the player and third-person weapons. The poses
# animate grip nodes. Magazine, bolt, string and rotor move under the grip.
const Kit=preload("res://loadouts.gd")
const Motion=preload("res://weapon_motion.gd")
const Bank=preload("res://model_bank.gd")
const Marks=preload("res://action_marks.gd")
const Frames=preload("res://armory/grips.gd").PIECES
const Relic=preload("res://relics.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const O=Vector3.ZERO
const CUT=Basis(Vector3(0,1,0),Vector3(0,0,-1),Vector3(-1,0,0))
const HAND=Vector3(.381,-1.356,.712)
const JOINED=["H001","H007","H008","H009"]

static func vec(d,i=0):
	return Vector3(d[i],d[i+1],d[i+2])

static func basis(t):
	return Transform3D(Basis(vec(t),vec(t,3),vec(t,6)),vec(t,9))

static func frame(id,side="r"):
	return Frames[id].get(side,Frames[id].r)

static func _node(parent):
	var node=Node3D.new()
	parent.add_child(node)
	return node

static func mount_part(parent,id,key,side,placement:Transform3D,material,world=false):
	var parts={}
	var arms=Bank.get_model(key)
	for code in arms.parts:
		if not code.begins_with(side+"_"): continue
		var name=code.substr(2)
		var hand=Bank.instance(parent,arms.parts[code],material,world)
		hand.transform=placement
		parts[name]=hand
	return parts

static func _material(id):
	return Bank.finish(0,Kit.is_gold(id),Kit.accent(id),id in Kit.HERO)

static func mount(builder,rig,id,key):
	if id in Kit.EDGES: return _edge(builder,rig,id,key)
	if id in Kit.UTILITY: return _grenade(builder,rig,id,key)
	var data=_gun(builder,rig,id,key,"r")
	if Kit.GUNS[id].sight=="dual":
		data.pair=_gun(builder,rig,id,key,"l")
		builder._flashes[id]=data.flash
	elif id=="B036":
		data.fang=_blade(builder,rig,id,key,"l")
	return data

static func _grenade(m,rig,id,key):
	var shell=_node(rig)
	var weapon=frame(id)
	var matrix=Transform3D(Bank.AXIS.scaled(Vector3.ONE*10.7),O)*basis(weapon.frame)
	var parts=mount_part(shell,id,key,"r",matrix,_material(id))
	var kit={"shell":shell,"projectile":parts.body,"issued":true}
	Relic.new(m,kit)._throw_hand(rig)
	return kit

static func _blade(m,rig,id,key,side):
	var weapon=frame(Kit.model_id(id),side)
	var punch=weapon.kind=="fist"
	var joined=key in JOINED
	var length=clampf(weapon.tip[0],.16,1.6)
	var size=clampf(6.26/length,8.15,17.45)
	if id in ["C002","C003","C006","C023","C040"]: size=14.75
	if punch: size=11.6
	if joined: size=9.65
	if id=="B036": size=16.6
	if id=="hero_knife": size=11.4
	var xform=CUT
	if punch: xform=Bank.AXIS
	if id in ["C035","C032","C015","C038"]: xform=Basis(Y,.35)*xform
	var local=Transform3D(xform.scaled(Vector3.ONE*size),Vector3(0,-.903,0))
	if not joined: local*=basis(weapon.frame)
	m._fist(-.903,0.)
	var hand=m._commit(rig)
	var parts=mount_part(hand,id,key,side,local,_material(id))
	if not punch and id!="claymore" and not joined:
		for part in parts.values(): part.transform=Transform3D(Basis(Y,.46),O)*part.transform
	m._sleeve(O,Y*3.6)
	var arm=m._commit(rig)
	var tip=Vector3(0,clampf(length*size*.85-.90,2.32,7.31),.15)
	if joined: tip=Vector3(0,3.92,0)
	if punch: tip=Vector3(0,-.52,-1.15 if id!="hero_knife" else -4.4)
	return {"hand":hand,"arm":arm,"bevel":tip,"parts":parts,"issued":true,"joined":joined}

static func _edge(m,rig,id,key):
	var data=_blade(m,rig,id,key,"r")
	if Kit.is_gold(id):
		data.spark=preload("res://gilding.gd").gleam(data.hand,data.bevel,1.6)
		data.spark.visible=false
	if Kit.EDGES[id].style=="pair" and not data.joined:
		data.pair=_blade(m,rig,id,key,"l")
	elif id=="claymore" or data.joined:
		m._fist(-.903,0.)
		data.left=m._commit(rig)
		m._sleeve(O,Y*3.6)
		data.support=m._commit(rig)
	else:
		m._free_hand()
		data.left=m._commit(rig)
	return data

static func _gun(m,rig,id,key,side):
	var f=frame(Kit.model_id(id),side)
	var frame_node=_node(rig)
	var small=f.kind=="pistol"
	var pulling=f.kind=="pull"
	var dual=Kit.GUNS[id].sight=="dual"
	var size=17.6 if small else clampf(8.53/maxf(.33,f.tip[0]),9.02,14.4)
	if dual: size=14.52
	if pulling: size=9.3 if not small and id.begins_with("A") else 13.14
	if id=="mgl": size=10.7
	var offset=Vector3(0,-.928,-.185)
	if pulling: offset+=Vector3(0,.1,-2.52)
	var hand=Transform3D(Bank.AXIS.scaled(Vector3.ONE*size),offset)
	var parts=mount_part(frame_node,id,key,side,hand*basis(f.frame),_material(id))
	var rests={}
	var top=-INF
	for name in parts:
		var part=parts[name]
		var bb=part.transform*part.get_aabb()
		if name=="stock":
			# Fold the shoulder end below the camera when aiming. The grip
			# end remains fixed to the rear of the receiver at every FOV.
			var ratio=clampf((2.52-bb.position.z)/maxf(.1,bb.size.z),.14,1.)
			part.transform=Transform3D(Basis.from_scale(Vector3(1,1,ratio)),Z*bb.position.z*(1.-ratio))*part.transform
		rests[name]=part.transform
		top=maxf(top,bb.end.y)
	var tip=hand*vec(f.tip)-Z*.075
	var palm=hand*vec(f.support)
	var clip=hand*vec(f.mag)
	var data={"issued":true,"root":frame_node,"rest":rests,"parts":parts,"tip":tip,"height":clampf(top+.146,.84,2.66),
		"small":small,"pull":pulling,"handle":palm,"magazine":clip,"size":size,"rotation":0.,"speed":0.}
	m._fist(-.92,-.173)
	data.hand=m._commit(frame_node)
	if side=="l": data.hand.scale.x=-1.
	if not small and not dual and not pulling:
		m._grip()
		data.support=m._commit(frame_node)
		data.seat=palm-Vector3(0,-.034,-3.974)
		data.support.position=data.seat
	if pulling:
		m._fist(-.913,0.)
		data.bow=m._commit(frame_node)
		data.bow.position=offset+Y*.913
		data.bow.scale.x=-1.
		m._sleeve(O,Y*3.6)
		data.sleeve=m._commit(frame_node)
	m._flash(id,frame_node,tip)
	data.flash=m._flashes[id]
	if id in Marks.AUX_TIPS: data.secondary_tip=hand*Marks.AUX_TIPS[id]-Z*.075
	elif Kit.ALT.get(id)=="launcher": data.secondary_tip=tip+Vector3(0,-.868,1.48)
	return data

static func pose(m,data,id,time,dt,wide,ads,reload,recoil,sprint):
	var profile=Motion.ROWS.get(id,Motion.DEFAULT)
	var seats=Motion.seat_times(profile)
	var q=sin(reload*PI)
	var dual=data.has("pair")
	var shell=Kit.GUNS[id].get("shell",false)
	var arm=data
	for side in (2 if dual else 1):
		if side==1: arm=data.pair
		var s=1. if side==0 else -1.
		var t=reload
		if seats.y>0.:
			var split=(seats.x+seats.y)*.5
			t=clampf(reload/split,0.,1.) if side==0 else clampf((reload-split)/(1.-split),0.,1.)
			t=Motion.warp(t,seats.x/split if side==0 else (seats.y-split)/(1.-split),.807)
		else:
			t=Motion.warp(t,seats.x,.807)
		var lower=smoothstep(.125,.414,t)-smoothstep(.552,.825,t)
		var reach=smoothstep(0.,.174,t)-smoothstep(.75,.96,t)
		var cock=sin(PI*clampf((t-.787)*6.3,0.,1.))
		var back=recoil if not dual or m.hand_fired==0 or is_equal_approx(float(m.hand_fired),s) else 0.
		if dual:
			arm.root.position=Vector3(s*(2.42*wide-.63*ads),-.12+.51*q-.35*sprint,.43*back-.25*q)
			arm.root.rotation=Vector3(.122+.109*back+.15*q,.151*s,-.061*s-.62*s*q)
			arm.flash.visible=back>.74
			arm.flash.rotation.z=time*171.
			arm.flash.scale=Vector3.ONE*(back-.71)*3.9
		if arm.parts.has("mag"):
			var displacement=Vector3(-.27,-3.13,.54)*lower
			arm.parts.mag.transform=Transform3D(Basis(X,.14*lower),displacement)*arm.rest.mag
		if arm.parts.has("bolt"):
			arm.parts.bolt.transform=Transform3D(Basis.IDENTITY,Z*(back*.49+cock*.565))*arm.rest.bolt
		if arm.parts.has("rotor"):
			arm.speed=move_toward(arm.speed,38.*maxf(m.rotary,back),dt*97.)
			arm.rotation=fmod(arm.rotation+arm.speed*dt,TAU)
			var mat=Basis(Z,arm.rotation)
			arm.parts.rotor.transform=Transform3D(mat,arm.tip-mat*arm.tip)*arm.rest.rotor
		if arm.has("support"):
			var from=arm.seat
			var delta=arm.magazine-arm.handle
			if shell: delta+=Vector3(.12,-.32,.64)*sin(t*PI)
			arm.support.position=from+delta*reach+Vector3(-.27,-2.77,.54)*lower+Z*(.31*back)
		if arm.pull:
			var grip=arm.bow.position
			m._anchor(arm.sleeve,grip+Vector3(-.381,-1.356,.712),Vector3(-4.05,-3.34,.8))
			arm.hand.position=Vector3(-.4,.11,-1.21+m.charge*2.19)
			if arm.parts.has("arrow"):
				arm.parts.arrow.transform=Transform3D(Basis.IDENTITY,Z*(m.charge*.64))*arm.rest.arrow
				arm.parts.arrow.visible=back<.64
	if data.has("fang"):
		var u=1.-m.stab
		var drive=smoothstep(.1,.37,u)*(1.-smoothstep(.4,.86,u))
		var hand=data.fang.hand
		# The off-hand sits below the pistol's rotating frame. Compensate for
		# its lateral offset at contact so the curved tip crosses the sight.
		var thrust=Vector3(.392,.499,-2.923)+Vector3(3.49,-.54,.374)*(wide-1.)
		hand.position=Vector3(-4.65*wide,.03,-.32)+thrust*drive
		hand.basis=Basis.from_euler(Vector3(-.88-.54*drive,-.31,-.19-.51*drive)).scaled_local(Vector3(-1,1,1))
		m._anchor(data.fang.arm,hand.transform*HAND,Vector3(-6.74*wide,-3.71,1.35))
