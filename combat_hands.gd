extends Node3D

# The weapon layer follows the simulation. It never advances a gameplay
# timer, moves the eye, spends a round, chooses a target or deals damage.
const Pose=preload("res://field_hands.gd")
const Kit=preload("res://loadouts.gd")
const Arm=preload("res://arsenal.gd")
const Blade=preload("res://blade_feedback.gd")
const Marks=preload("res://action_marks.gd")
const Gold=preload("res://gilding.gd")
const DEPTH=.198
const Motion=preload("res://weapon_motion.gd")
var profile=Motion.DEFAULT
const CACHE=6
const UNCUT=["H001","H007","H008","H009"]
var pose
var current=""
var segment=""
var progress=0.
var entered=-100.
var age=0.
var _cache={}
var _recent=[]
var _reject={}
var _switch=""
var _at=-100.
var _seconds=0.
var _gesture=""
var _prime=0.
var _pin_at=0.
var _worn=false
var _right={}
var _left={}
var _alt={}
var _window=.136
var _dual=false
var staged=false
var draw_span:=0.
var _seated:=false

func reset():
	current=""
	segment=""
	_switch=""
	_gesture=""
	_prime=0.
	_pin_at=0.
	_worn=false
	staged=false
	entered=-100.
	hide()

# Read the pose packet only once for the active belt. This avoids rebuilding
# a skeleton or decoding meshes during quick switches between recent items.
func _load_pose(code):
	if code in _cache: return _cache[code]
	if code in _reject or not Pose.has(code): return null
	var p=Pose.new()
	p.name="Hands_"+code
	p.hide()
	add_child(p)
	if p.show_asset(code)!=OK:
		p.free()
		_reject[code]=true
		return null
	if Kit.is_gold(code):
		for i in p._graph.extras.size():
			if int(p._graph.extras[i][2])==1:
				Gold.gleam(p._mounts[p._graph.parts.size()+i][0],Vector3(.052,0.,0.),.425)
	_cache[code]=p
	return p

func _equip(code,clock):
	if not pose or pose.code!=code:
		var next=_load_pose(code)
		if not next: return false
		if pose: pose.hide()
		pose=next
		_recent.erase(code)
		_recent.append(code)
		while _recent.size()>CACHE:
			var old=_recent.pop_front()
			_cache[old].free()
			_cache.erase(old)
	pose.show()
	# A new round begins with its weapon already raised. A mid-round
	# change uses the same ready interval that gates fire in the game.
	entered=clock if _worn else clock-1.
	_worn=true
	current=code
	profile=Motion.ROWS.get(code,Motion.DEFAULT)
	draw_span=raise_time(code)
	_seated=entered<clock
	var spec=Kit.GUNS.get(code,{})
	_right=Marks.shot(code)
	# A three-frame rotary flash spans the rise and fall of one kick.
	if spec.get("effect","")=="spin" and _right and _right.peaks.size()>=3:
		_right.tail=_right.peaks[-3]
	_alt=Marks.shot(code,1,true)
	_dual=spec.get("sight","")=="dual"
	_left=Marks.shot(code,-1) if _dual else {}
	_window=clampf(profile[Motion.SETTLE],.078,.37)
	if spec.get("effect","") in ["bolt","lever","pump","heavy"] or code=="B019":
		_window=clampf(spec.period*.86,.27,.88)
	elif spec.get("effect","") in ["arrow","stone"]: _window=maxf(_window,.312)
	_pin_at=0.
	_prime=0.
	return true

func cue(code:String,key:String,clock:float,seconds:float):
	_switch=code
	_gesture=key
	_at=clock
	_seconds=seconds

func _valid_cue(code,clock):
	return _switch==code and clock>=_at and clock<_at+_seconds

func _take(key:String,u:float,ads:float,fov:float) -> bool:
	segment=key
	progress=clampf(u,0.,1.)
	return pose.sample_take(key,progress,ads,fov,DEPTH)

static func map_hit(t:float,contact:float,mark:float) -> float:
	t=clampf(t,0.,1.)
	if t<=contact: return mark*t/contact
	return mark+(1.-mark)*(t-contact)/(1.-contact)

# Let the weapon's mass determine how long the wrist settles. Gameplay
# remains interruptible as soon as the existing input gate opens.
static func raise_time(code:String) -> float:
	if code in Motion.ROWS: return Motion.ROWS[code][Motion.DRAW]
	return Blade.READY if code in Kit.EDGES else .165

static func draw_frame(u:float):
	# Travel rapidly out of the holster, then ease into the shoulder.
	return 1.-.873*pow(1.-clampf(u,0.,1.),1.49)

static func cut_curve(t:float,contact:float,mark:float,strong:bool) -> float:
	# Preserve both authored endpoints and the exact crossing. Pull the
	# wrist back first, accelerate through contact and brake on recovery.
	var u=clampf(t/contact,0.,1.)
	if t<=contact:
		var load=u*(1.-u)*(.51 if strong else .31)
		return mark*(u-load)
	u=clampf((t-contact)/(1.-contact),0.,1.)
	return mark+(1.-mark)*(u+u*(1.-u)*(.62 if strong else .33))

func _knife(g,phase):
	var cut="power" if g.heavy else "slash"
	var when=Arm.HEAVY_HIT if g.heavy else Arm.LIGHT_HIT
	var mark=Marks.hit(current,cut)
	if mark<0.: return false
	var timed=phase
	if phase<when:
		timed=when*Motion.warp(phase/when,profile[Motion.SEAT],.55)
	var at=cut_curve(timed,when,mark,g.heavy)
	if g.skills.saw.active: at=map_hit(phase,when,mark)
	var elapsed=g.melee_length-g.melee
	var previous=age-elapsed
	var blend=minf(.082,g.melee_length*when*.51)
	if previous>=0. and previous<draw_span and elapsed<blend and not g.skills.saw.active:
		var bounds=pose.span("draw")
		if bounds:
			pose.blend_frame=lerpf(bounds[0],bounds[1],draw_frame(previous/draw_span))
			pose.blend_weight=1.-smoothstep(0.,blend,elapsed)
	if not g.heavy and Kit.EDGES[g.blade].style=="pair" and Marks.hit(current,cut,-1)>mark:
		# Two contacts in one authored take. Follow the chest as it turns
		# towards the active hand. Ease into guard at the middle crossover.
		var second=Marks.hit(current,cut,-1)
		var left=g.arms._attacker==1
		var local=cut_curve(timed,when,.5,false)
		var middle=.5*(mark+second)
		var lead=lerpf(middle,second,local*2.) if left else mark*local*2.
		var trail=lerpf(second,1.,2.*local-1.) if left else lerpf(mark,middle,2.*local-1.)
		at=lead if local<.5 else trail
		var guard=1.-smoothstep(.0,.46,local) if left else smoothstep(.54,1.,local)
		if guard>pose.blend_weight:
			var rest=pose.span("aim")
			pose.blend_frame=.5*(rest[0]+rest[1])
			pose.blend_weight=guard
	var sampled=_take(cut,at,0.,g.cam.fov)
	pose.blend_weight=0.
	if sampled:
		pose.ease_sleeves(progress)
		if g.skills.saw.active: Marks.hide_sweeps(pose)
	return sampled

# The arm comes across the camera as the pin clears, then follows the
# grenade overhead. Drop the whole view layer during the follow-through
# while keeping the hand and pin rigidly attached until the launch tick.
func _throw_pose(u:float,fov:float):
	if not _take("throw",u,0.,fov): return false
	pose.ease_sleeves(progress)
	var overhead=smoothstep(.44,.590,u)*(1.-smoothstep(.713,.934,u))
	var side=lerpf(-.003,.010,smoothstep(.586,.692,u))
	var fov_scale=tan(deg_to_rad(fov)*.5)/tan(deg_to_rad(67.)*.5)
	pose.position+=Vector3(side*fov_scale,-.034*fov_scale,-.004)*overhead
	return true

func _toss(g,dt,phase):
	if g.pin_down:
		_prime=move_toward(_prime,.304,dt*2.56)
		_pin_at=_prime
		return _throw_pose(_prime,g.cam.fov)
	if g.melee<=0.: return false
	# The visible grenade must leave the palm on the actual physics tick.
	# The baked preview contains a second airborne prop. Once released,
	# only the world projectile is allowed to move through the scene.
	var mark=Marks.release(current)
	var apex=clampf((16./37.-_pin_at)/(mark-_pin_at),.35,.79)
	var u=lerpf(_pin_at,mark,Motion.warp(phase/.37,profile[Motion.SEAT],apex)) if phase<.37 else lerpf(mark,1.,(phase-.37)/.63)
	if not _throw_pose(u,g.cam.fov): return false
	if g.windup<=0.:
		Marks.hide_throw(pose)
	return true

func _reload_at(g,loading):
	var spec=Kit.GUNS.get(current,{})
	if spec.get("shell",false):
		return Motion.shell(profile,loading,spec.stock,g.shell_index,g.last_shell())
	return Motion.magazine(profile,loading)

func _mounted(g,loading):
	var t=g.aux.phase()
	var stock_only=current=="A077"
	var mark=Marks.hit(current,"alt")
	if not stock_only and mark<0.: return false
	# Use the exact interrupted frame, including the current loose shell.
	# Blend in bone space so both wrists stay with the same weapon.
	if g.reload_time>0.:
		var bounds=pose.span("reload")
		if bounds:
			pose.blend_frame=lerpf(bounds[0],bounds[1],_reload_at(g,loading))
			pose.blend_weight=g.aux.reload_weight()
	var sampled=_take("aim",.5,0.,g.cam.fov) if stock_only else _take("alt",map_hit(t,.5,mark),0.,g.cam.fov)
	pose.blend_weight=0.
	if not sampled: return false
	if stock_only:
		segment="alt"
		progress=t
	if g.aux.knife_finish(current):
		g.aux.Mounted.take(pose,current,Kit.ALT[current]=="butt",t,g.aux.hit_pause>0.)
	return true

func _sample(g,dt,phase,loading):
	var fov=g.cam.fov
	var aim=g.ads if pose.entry.ads else 0.
	if _switch!="":
		if not _valid_cue(current,g.clock) or g.reload_time>0. or g.melee>0. or g.aux.stab>0. or g.arms.shot_age<g.clock-_at+.001:
			_switch=""
	if g.weapon==2 and (g.melee>0. or g.skills.saw.active): return _knife(g,phase)
	if g.weapon==4 and (g.pin_down or g.melee>0.): return _toss(g,dt,phase)
	if g.aux.stab>0. and current==g.aux.last_id:
		return _mounted(g,loading)
	if g.reload_time>0.:
		var at=_reload_at(g,loading)
		if _take("reload",at,0.,fov): return true
		return _take("nock",at,0.,fov)
	if g.weapon<2 and _gun(g,aim,fov): return true
	if current==_switch:
		var u=(g.clock-_at)/_seconds
		if _gesture=="link": u=u*.51 if g.skills.joined else .51+.49*u
		if _take(_gesture,u,aim,fov): return true
	if g.ads>0. and g.ads<1. and pose.span("zoom"):
		if _take("zoom",g.ads,aim,fov): return true
	if not _seated and age<draw_span:
		return _take("draw",draw_frame(age/draw_span),aim,fov)
	var breathe=.5+.35*sin(g.clock*2.81) if g.motion else .5
	return _take("aim",breathe,aim,fov)

# A demonstration may have several shots in a single clip. Start on its
# final pulse and use only its single recoil and recovery. It takes at
# least one physics tick to reach the turn, even on rapid-fire weapons.
static func _frame(record,at,period):
	var u=clampf(at/period,0.,1.)
	var turn=clampf(.033/period,.09,.37)
	if u<turn: return record.tail+u/turn
	var recovery=(u-turn)/(1.-turn)
	return lerpf(record.tail+1.,record.end,recovery*(1.34-.34*recovery))

func _pair(g,aim,fov):
	if _left.is_empty(): return false
	var elapsed=Vector2.ONE*g.clock-g.arms.fired_at
	var active=(_alt if not _alt.is_empty() else _right)
	var held=pose.span("aim")
	var middle=.5*(held[0]+held[1])
	var right=_frame(active,elapsed.x,_window) if elapsed.x<_window else middle
	var left=_frame(_left,elapsed.y,_window) if elapsed.y<_window else middle
	pose.sample_pair(right,left,aim,fov,DEPTH)
	# Anchor each wrist separately. A shot on one trigger must not
	# rotate the other pistol, its muzzle or its support geometry.
	for side in 2:
		var punch=Motion.impulse(elapsed[side],profile[Motion.SETTLE])*(1.-aim*.61)
		if punch!=0.:
			pose.wrist_kick(side,punch*profile[Motion.DRIVE]*.001,punch*deg_to_rad(profile[Motion.LIFT]))
	segment="shoot"
	progress=clampf(g.arms.shot_age/_window,0.,1.)
	return true

func _gun(g,aim,fov):
	var aux=g.aux
	var shot=g.arms.shot_age
	if aux.cocked and shot>.185 and pose.span("zoom"):
		return _take("zoom",.89,aim,fov)
	if aux.trigger and current=="B028":
		# This pneumatic launcher has no bowstring. Hold on the pressure
		# stroke immediately before the snowball leaves the barrel.
		var stop=_right.peak-_right.start-1.
		return _take("shoot",aux.tension*stop/float(_right.end-_right.start),aim,fov)
	if aux.trigger and pose.span("pull"):
		return _take("pull",lerpf(0.,.606,aux.tension),aim,fov)
	if aux.report>0. and aux.last_id==current:
		if _alt:
			return _take("alt",(_frame(_alt,shot,.38)-_alt.start)/float(_alt.end-_alt.start),aim,fov)
		return _take("alt",1.-aux.report/.38,aim,fov)
	if shot<_window and _right:
		if _dual: return _pair(g,aim,fov)
		var mark=_frame(_right,shot,_window)
		return _take(_right.clip,(mark-_right.start)/float(_right.end-_right.start),aim,fov)
	if aux.warm and g.spin<.999 and pose.span("spin"):
		return _take("spin",g.spin,aim,fov)
	return false

func _flash(g):
	var shot=g.arms.shot_age
	var spec=Kit.GUNS[current]
	var duration=.042 if spec.effect!="quiet" else .026
	var scale=0.
	if shot<duration and spec.effect not in ["snow","stone","arrow"]:
		var power=.681 if Kit.is_gold(current) else .613
		if spec.effect=="quiet" or spec.tune=="quiet": power=.285
		scale=power*(1.-.29*g.ads)*(1.-smoothstep(.017,duration,shot))
	var hand=g.arms.hand_fired
	if _dual and maxf(g.clock-g.arms.fired_at.x,g.clock-g.arms.fired_at.y)<duration: hand=0
	Marks.flash(pose,hand,scale,segment=="alt")

func muzzle(id,side):
	if not visible or current!=id: return null
	var point=Marks.muzzle(pose,side,segment=="alt")
	return null if point.is_zero_approx() else global_transform*point

func _layer(g,move,sprint,phase):
	var follow=1.-g.ads
	var wobble=float(g.motion)*follow
	var notch=Arm.HEAVY_HIT if g.heavy else Arm.LIGHT_HIT
	if g.weapon==2 and g.melee>0.: wobble*=smoothstep(.04,.15,absf(phase-notch))
	var stride=wobble*move*float(g.player.has_footing())
	var tilt=g.arms.rotation
	var shift=g.arms.position
	shift+=Vector3(.0023*sin(g.bob),.0015*cos(g.bob*2.)-.0012,0.)*stride
	var running=sprint*follow if segment=="aim" else 0.
	tilt+=Vector3(-.086,.032,.061)*running
	shift+=Vector3(.004,-.006,.002)*running
	var scope=Kit.is_scope(current) and g.ads>.05
	if scope: shift.y-=.037*smoothstep(.42,.86,g.ads)
	if segment=="draw":
		var u=clampf(age/draw_span,0.,1.)
		var drop=1.-smoothstep(.0,.55,u)
		var seat=sin(PI*smoothstep(.37,1.,u))
		var weight=clampf(draw_span/.32,.68,1.31)
		shift+=Vector3(.007*drop,-.024*drop+.003*seat,.006*drop-.004*seat)*weight
		var roll=deg_to_rad(profile[Motion.ROLL])
		tilt+=Vector3(-.124*drop+.027*seat,.071*drop,roll*(drop-.28*seat))*weight
	elif segment in ["power","slash"] and not g.skills.saw.active:
		var wind=Motion.cut_load(phase/notch,profile)
		var follow_through=Motion.carry((phase-notch)*g.melee_length,minf(profile[Motion.SETTLE],g.melee_length*(1.-notch)))
		var point=Kit.gesture(current)=="knife"
		var weight=1. if g.heavy else .56
		var cross=0. if point else (-1. if current=="C016" else 1.)
		if Kit.EDGES[g.blade].style=="pair": cross*=(-.32 if not g.heavy and g.arms._attacker==1 else .32)
		var lift=deg_to_rad(profile[Motion.LIFT])
		var drive=profile[Motion.DRIVE]*.001
		shift+=Vector3(.007*cross,.002,drive)*wind*weight
		shift+=Vector3(-.008*cross,-.003,-drive*.74)*follow_through*weight
		tilt+=Vector3(.46,-.53*cross,-cross)*lift*wind*weight
		tilt+=Vector3(-.38,.47*cross,.89*cross)*lift*follow_through*weight
	elif segment=="throw":
		var wind=Motion.cut_load(phase/.37,profile)
		var stretch=Motion.carry((phase-.37)*g.melee_length,profile[Motion.SETTLE])
		var pressure=wind-stretch*.73
		tilt+=Vector3(.62,-.20,-.47)*deg_to_rad(profile[Motion.LIFT])*pressure
		shift.z+=profile[Motion.DRIVE]*.001*pressure
	elif segment in ["reload","nock"]:
		var t=1.-g.reload_time/g.reload_max
		var times=Motion.seat_times(profile)
		if Kit.GUNS.get(current,{}).get("shell",false):
			times.x=Motion.shell_seat(profile,g.shell_index==0,g.last_shell())
		var contact=Motion.impulse((t-times.x)*g.reload_max,.115)
		if times.y>0.: contact+=Motion.impulse((t-times.y)*g.reload_max,.115)
		shift.y+=.0025*contact
		tilt.z+=.021*contact
	if g.aux.settle>0.:
		var fixed=smoothstep(0.,1.,g.aux.settle)
		shift=shift.lerp(Vector3(-.011,.005,-.006),fixed*.9)
		tilt=tilt.lerp(Vector3(.024,.012,-.022),fixed*.8)
	if current=="B028" and g.aux.trigger:
		shift.z+=.006*g.aux.tension
		tilt.x+=.036*g.aux.tension
	if not _dual and g.weapon<2 and segment!="alt" and g.arms.shot_age<profile[Motion.SETTLE]:
		var kick=Motion.impulse(g.arms.shot_age,profile[Motion.SETTLE])*(1.-.79*g.ads)
		var lift=deg_to_rad(profile[Motion.LIFT])
		var drive=profile[Motion.DRIVE]*.001
		if current=="B036":
			# The Viper's support hand carries a separate knife.
			pose.wrist_kick(0,drive*kick,lift*kick)
		else:
			tilt+=Vector3(lift,.12*lift,.32*lift)*kick
			shift.z+=drive*kick
	# The stock A110 take brings the bow directly across the sightline.
	# Cant the entire view rig around the eye, keeping wrists, string
	# and arrow registered. Leave the world camera and projectile ray alone.
	if current=="A110":
		var pull=smoothstep(0.,1.,g.aux.tension)
		tilt+=Vector3(-.16,-.454+.103*pull,-.16)
	rotation=tilt
	position=shift

func _step(g,dt,move,loading,phase,sprint) -> bool:
	if not g.field_animation or g.player.infected or g.player.respawn>0.:
		reset()
		return false
	var id=g.weapon_id()
	var code=Kit.SHOWCASES.get(id,id)
	var form=g.arms.forms.get(id,code)
	if form in UNCUT:
		if _valid_cue(code,g.clock) and g.melee<=0.:
			form=code
		else:
			current=""
			return false
	if code!=current:
		if not _equip(code,g.clock):
			reset()
			return false
	if not pose.wear(form): return false
	age=maxf(0.,g.clock-entered)
	if Kit.is_scope(code) and g.ads>=.84:
		segment="scope"
		return true
	if not _sample(g,dt,phase,loading): return false
	# Never replay the tail of a draw when a tap interrupts it.
	if segment!="draw": _seated=true
	if g.weapon<2 and code in Kit.GUNS: _flash(g)
	_layer(g,move,sprint,phase)
	return true

func present(g,dt,move,loading,phase,sprint) -> bool:
	staged=_step(g,dt,move,loading,phase,sprint)
	visible=staged and segment!="scope"
	return staged
