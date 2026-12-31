extends SceneTree
# Validate attachments and event frames against the binary pose packets.
# Offline runtime validation does not need the conversion sources.
const Pose = preload("res://field_hands.gd")
const Marks = preload("res://action_marks.gd")
const Bank = preload("res://model_bank.gd")
const Grips = preload("res://armory/grips.gd").PIECES
const EXPECT = {
	"C002":[36.5,57.], "C035":[37.5,124.5,47.,126.5], "C032":[80.,103.5],
	"B036":[60.], "A127":[65.], "A120":[65.]
}
var failures = 0
var checks = 0
var pulses = 0
var bright = 0
var shots = 0
var close = 0
var edges = 0
var toss = 0
var barrels = 0
var max_tip = 0.
var max_axis = 0.
var max_grip = 0.
var pose
var id = ""
var shown: Dictionary

func _initialize():
	call_deferred("_run")

func check(ok: bool, reason: String):
	checks += 1
	if ok: return
	failures += 1
	if failures < 40:
		print("FAIL ",id," f=",pose.frame," ",reason)

func _run():
	pose = Pose.new()
	root.add_child(pose)
	var items = Bank.directory("fp_motion").keys
	for code in items:
		id = code
		var ok = pose.show_asset(id) == OK
		check(ok,"could not show asset")
		if not ok: continue
		shown = {}
		for i in pose._graph.extras.size():
			var spec = pose._graph.extras[i]
			if int(spec[2]) == 1:
				shown[int(spec[1])] = pose._mounts[pose._graph.parts.size()+i][0]
		if shown:
			shots += 1
			barrels += shown.size()
			_check_idle()
			for key in ["shoot","pull","alt"]:
				if not pose.span(key).is_empty():
					_check_clip(key)
		else:
			check(Marks.shot(id).is_empty(), "unexpected shot")
			check(Marks.muzzle(pose) == Vector3.ZERO, "unexpected muzzle")
		if not pose.span("slash").is_empty():
			edges += 1
			_check_hit("slash", 1, 0)
			_check_hit("power", 1, 1)
			if pose._graph.parts.any(func(m): return m[0]=="l_body"):
				_check_hit("slash", -1, 2)
				_check_hit("power", -1, 3)
		if Marks.hit(id,"alt") >= 0.:
			close += 1
			_check_hit("alt", 1, 0)
		if not pose.span("throw").is_empty():
			toss += 1
			_check_throw()
		else:
			check(Marks.release(id)<0.,"unexpected release")
		check(Marks.hit(id,"link") < 0., "unexpected hit for a non-combat action")
	check(Marks.shot("none").is_empty(),"unknown weapon")
	check(Marks.hit("none","slash") < 0.,"unknown strike")
	check(Marks.release("none") < 0.,"unknown toss")
	check(items.size()==248 and shots==185 and edges==44 and toss==19 and close==21,"coverage")
	check(barrels==197 and bright==652 and pulses==644,"pulse count")
	print("items=",items.size()," guns=",shots," barrels=",barrels," peaks=",pulses," bright=",bright)
	print("blades=",edges," alt=",close," throws=",toss)
	print("drift_mm=",max_tip*1000.," grip_delta_mm=",max_grip*1000.," axis_error=",max_axis)
	print("checks=",checks," failures=",failures)
	quit(0 if failures==0 else 1)

func _visible() -> int:
	var count = 0
	for obj in shown.values():
		if obj.visible: count += 1
	return count

func _check_idle():
	pose.sample_take("aim",.38,.42,67.,.37)
	var hold = pose.frame
	var mounts = []
	for entry in pose._mounts:
		mounts.append(entry[0].visible)
	var world = pose._world.duplicate()
	check(_visible()==0, "idle flash")
	for side in [1,-1]:
		var event = Marks.shot(id,side)
		if side < 0 and shown.size() == 1:
			check(event.is_empty(), "single gun left channel")
			check(Marks.muzzle(pose,side)==Vector3.ZERO,"single gun left muzzle")
			continue
		check(not event.is_empty(),"missing lane")
		if event.is_empty(): continue
		check(event.fx in shown,"unknown FX")
		if id in Grips:
			var raw = Grips[id]["r" if side>0 else "l"].tip
			var expected = Vector3(raw[0],raw[1],raw[2])
			var delta = event.tip.distance_to(expected)
			max_grip = maxf(max_grip,delta)
			check(delta < .00025, "grip")
		Marks.flash(pose,side,.52)
		var fx = shown[event.fx]
		check(_visible()==1 and fx.visible,"wrong hand")
		check(absf(fx.transform.basis.x.length()-.52)<.0001, "scaled FX")
		var expected = pose.transform * (pose._world[event.weapon] * event.tip)
		check(Marks.muzzle(pose,side).distance_to(expected) < .00001, "parent space")
		check((pose.transform * fx.transform.origin).distance_to(expected) < .00001, "detached FX")
		Marks.hide_shots(pose)
		check(_visible()==0, "hide")
	Marks.flash(pose,0,.75)
	check(_visible()==shown.size(), "simultaneous")
	check(world==pose._world, "mutated pose")
	pose.sample_frame(hold,.42,67.,.37)
	for i in pose._mounts.size():
		check(mounts[i]==pose._mounts[i][0].visible,"mount visibility not restored")

func _check_clip(key: String):
	var bounds = pose.span(key)
	var list = {}
	for side in [1,-1]:
		var e = Marks.shot(id,side,key=="alt")
		if e.is_empty(): continue
		check(e.clip==key and e.start==bounds[0] and e.end==bounds[1], "clip mismatch")
		check(e.peak==e.peaks.front() and e.tail==e.peaks.back(), "first/last peak")
		list[e.fx] = {"side":side,"event":e,"observed":[]}
	for f in range(bounds[0],bounds[1]+1):
		pose.sample_frame(f,0.,67.,.37)
		for index in shown:
			var node = shown[index]
			if not node.visible: continue
			bright += 1
			check(index in list,"unrecognized bright frame")
			if index not in list: continue
			var info = list[index]
			var e = info.event
			var side = info.side
			var raw: Transform3D = node.transform
			var level = raw.basis.x.length()
			var delta = raw.origin.distance_to(pose._world[e.weapon] * e.tip)
			max_tip = maxf(max_tip,delta)
			check(delta < .00025, "tip against source")
			check(Marks.muzzle(pose,side,key=="alt").distance_to(pose.transform * raw.origin) < .00025, "muzzle against source")
			if absf(level-e.strength) > .001:
				check(key=="pull", "extra flash")
				continue
			info.observed.append(f)
			pulses += 1
			Marks.hide_shots(pose)
			check(_visible()==0, "source leaked")
			Marks.flash(pose,side,e.strength,key=="alt")
			check(_visible()==1 and node.visible,"replay failed")
			var axes = node.transform.basis
			for k in 3:
				var diff = axes[k].distance_to(raw.basis[k])
				max_axis = maxf(max_axis,diff)
				check(diff < .00035, "axis")
			pose.sample_frame(f,0.,67.,.37)
			check(node.visible and node.transform==raw,"sample did not reset")
	for record in list.values():
		check(record.observed==record.event.peaks, "pulse list mismatch")

func _check_hit(key: String, side: int, example: int):
	var phase = Marks.hit(id,key,side)
	check(phase>=.20 and phase<=.82,"strike bounds")
	check(pose.sample_take(key,phase,0.,67.,.37),"no strike")
	if id in EXPECT and example < EXPECT[id].size():
		check(absf(pose.frame-EXPECT[id][example]) < .0001,"reference marker")
	if key != "alt" or id=="B036":
		var active = false
		for item in pose._graph.extras:
			if int(item[2]) == 2 and pose._world[int(item[1])].basis.x.length()>.1:
				active = true
		check(active,"no active sweep")
	check(pose.transform.is_finite(), "strike matrix")

func _check_throw():
	pose.sample_take("aim",.5)
	var local = pose._world[10].affine_inverse() * pose._world[49].origin
	var phase = Marks.release(id)
	check(phase > .2 and phase < .8, "release phase")
	pose.sample_take("throw",phase,0.,67.,.37)
	var held = pose.frame
	check(absf(held-53.) < .0001,"release frame")
	check(local.distance_to(pose._world[10].affine_inverse()*pose._world[49].origin) < .002,"early detach")
	check(pose._mounts.any(func(m): return m[0].visible),"missing grenade")
	Marks.hide_throw(pose)
	check(pose._mounts.all(func(m): return not m[0].visible),"grenade leaked")
	pose.sample_frame(held+1.,0.,67.,.37)
	check(pose._mounts.any(func(m): return m[0].visible),"did not restore grenade")
	check(local.distance_to(pose._world[10].affine_inverse()*pose._world[49].origin) > .01,"late detach")
