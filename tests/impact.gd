extends SceneTree

const Edge=preload("res://blade_feedback.gd")
const Arms=preload("res://arsenal.gd")
var g
var target
var failures=0
var checks=0

func expect(ok:bool,label:String):
	checks+=1
	if ok: print("OK ",label)
	else:
		failures+=1
		printerr("FAIL ",label)

func _initialize():
	g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child.call_deferred(g)
	run.call_deferred()

func tick(delta:float):
	g.clock+=delta
	g._local(delta)
	g._camera(delta)

func reset_target(dist:float):
	target.change(true)
	target.protection=0.
	target.position=g.player.position+Vector3.FORWARD*dist
	target.velocity=Vector3.ZERO
	g.yaw=0.
	g.pitch=-.08
	g._camera(0.)

func tap(button:int):
	var event=InputEventMouseButton.new()
	event.button_index=button
	event.pressed=true
	g._input(event)
	event.pressed=false
	g._input(event)

func sample_peak(id:String) -> float:
	# Locate the loudest 5 ms window in the actual generated PCM.
	var wav:AudioStreamWAV=g.sfx._bank[id]
	var pcm=wav.data
	var width=roundi(wav.mix_rate*.005)
	var peak=-1.
	var peak_time=0.
	for offset in range(0,pcm.size()/2-width,width):
		var power=0.
		for j in width:
			var sample=pcm.decode_s16((offset+j)*2)/32768.
			power+=sample*sample
		if power>peak:
			peak=power
			peak_time=float(offset)/wav.mix_rate
	print(id," crest at ",snappedf(peak_time,.001)," s, RMS ",snappedf(sqrt(peak/width),.001))
	return peak_time if peak>.04 else -1.

func rms(id:String, start:float, end:float) -> float:
	var wav:AudioStreamWAV=g.sfx._bank[id]
	var pcm=wav.data
	var power=0.
	var first=roundi(start*wav.mix_rate)
	var last=roundi(end*wav.mix_rate)
	for i in range(first,last):
		if i*2>=pcm.size(): break
		var sample=pcm.decode_s16(i*2)/32768.
		power+=sample*sample
	return sqrt(power/(last-first))

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.bags=g.Kit.BASES.duplicate(true)
	g.equip(0)
	g.start(false,0,true)
	target=g.fighters[1]
	reset_target(2.6)
	g.motion=true
	g.select_weapon(0)
	g.select_weapon(2)
	tap(MOUSE_BUTTON_RIGHT)
	tick(.066)
	expect(g.edge.pending==2 and g.melee==0. and not g.zoom,"quick tap survives the draw")
	expect(absf(g.cam.rotation.z)<.002 and is_equal_approx(g.cam.fov,67.),"draw keeps the field of view steady")
	expect(g.cam.position.distance_to(g._eye())>.002 and g.cam.position.distance_to(g._eye())<.008,"a sub-centimetre draw cue accompanies the wrist")
	tick(.045)
	expect(g.heavy and g.edge.pending==0 and is_equal_approx(g.windup,.3),"tap triggers one heavy cut when ready")
	for i in 17: tick(1./60.)
	expect(g.windup>0. and target.hp==690. and g.slash_time<0.,"no damage before frame eighteen")
	var look=-g.cam.basis.z
	tick(1./60.)
	expect(g.knife_kills==1 and g.slash_time==g.clock and g.edge.contact==g.clock,"kill and contact registered on the damage tick")
	expect(target.respawn==4. and target._blade_impact==1.,"heavy reaction and four seconds until respawn")
	expect(is_equal_approx(g.cam.fov,67.) and g.cam.rotation.z<-.002 and g.cam.rotation.z>-.006,"subtle camera cue lands on contact")
	expect(g.stamp_age()<0. and g.hit_time>0. and g.hit_fatal and g.toasts.is_empty(),"instant hit marker but no early award or duplicate toast")
	var pulse=g.FX.filter(func(fx):return fx.has("burst"))
	expect(pulse.size()==1 and pulse[0].node is Sprite3D,"one local flash on a lethal hit")
	expect(look.is_equal_approx(-g.cam.basis.z),"camera accents preserve aim")
	var point=g.edge.pose(Arms.HEAVY_HIT,g.clock,true)
	expect(is_equal_approx(point,Arms.HEAVY_HIT),"edge meets the target on the contact frame")
	g.sway=Vector2(.057,-.016)
	g.player.landing_impact=.84
	g._camera(0.)
	expect(g.arms.position.is_zero_approx() and g.arms.rotation.is_zero_approx(),"turn and landing sway release the hand at contact")
	g.motion=false
	tick(.033)
	expect(is_equal_approx(g.cam.fov,67.) and absf(g.cam.rotation.z)<.0001,"camera setting suppresses all knife motion")
	g._update_items(.033)
	expect(pulse[0].node.modulate.a<.8 and pulse[0].node.scale.x>1.,"impact bloom expands and fades")
	var caught=g.edge.pose(1.-g.melee/Arms.HEAVY_LENGTH,g.clock,true)
	expect(caught>Arms.HEAVY_HIT and is_equal_approx(caught,g.edge.pose(.45,g.clock+.015,true)),"blade catches beyond the sight without stopping time")
	g.motion=true
	var previous=Arms.HEAVY_HIT
	var monotonic=true
	var first_stamp=-1.
	for i in 29:
		tick(1./60.)
		g._update_items(1./60.)
		if first_stamp<0. and g.stamp_age()>=0.:
			first_stamp=g.clock-g.slash_time
			expect(g.FX.is_empty(),"contact effects clear before the emblem")
		var next=g.edge.pose(1.-g.melee/Arms.HEAVY_LENGTH,g.clock,true)
		monotonic=monotonic and next+.00001>=previous and next<=1.00001
		previous=next
	expect(first_stamp>=Edge.STAMP_DELAY and first_stamp<Edge.STAMP_DELAY+1./60.,"emblem appears one beat after the impact")
	expect(monotonic and previous>.98,"smooth recovery on the original timeline")
	tick(.31)
	expect(g.melee==0. and g.windup==0. and g.knife_kills==1,"a released tap cannot attack twice")
	reset_target(6.)
	g.swipe(true)
	tick(.31)
	expect(g.edge.result==Edge.MISS and g.edge.pose(.45,g.clock,true)==.45,"miss follows through without hit stop")
	tap(MOUSE_BUTTON_LEFT)
	expect(g.edge.pending==0,"early clicks during cooldown are ignored")
	tick(.4)
	tap(MOUSE_BUTTON_LEFT)
	expect(g.edge.pending==1,"light cut queued near the end of recovery")
	g.pause()
	g.resume()
	tick(.14)
	expect(g.edge.pending==0 and g.melee==0.,"pause clears a buffered cut")
	reset_target(1.8)
	target.shield=1400.
	g.swipe(false)
	tick(.074)
	expect(target.shield==1400.,"light blade cannot hit early")
	tick(.001)
	expect(g.edge.result==Edge.GUARD and target.shield<1400. and target.hp==690.,"shield blocks light cut at 75 ms")
	tick(.021)
	expect(g.edge.pose(.3,g.clock,false)>Arms.LIGHT_HIT and is_equal_approx(g.edge.pose(.3,g.clock,false),g.edge.pose(.28,g.clock-.007,false)),"brief catch beyond a guarded cut")
	tick(.35)
	target.shield=180.
	target.hp=910.
	g.swipe(false)
	tick(.085)
	expect(g.edge.result==Edge.GUARD and target.hp>0. and target.hp<910. and target.shield==0.,"breaking a standard shield still sounds like a shield")
	tick(.35)
	target.shield=0.
	target.hp=1900.
	g.swipe(true)
	tick(.3)
	expect(target.hp<1900. and target.hp>0. and g.edge.result==Edge.HIT and not g.hit_fatal,"nonlethal contact gives no finish")
	tick(.66)
	reset_target(1.8)
	target.protection=1.
	var effects=g.FX.size()
	g.swipe(true)
	tick(.3)
	expect(g.edge.result==Edge.MISS and g.FX.size()==effects,"spawn protection gives no false impact")
	tick(.66)
	reset_target(1.8)
	g.swipe(true)
	tick(.14)
	g.select_weapon(0)
	tick(.12)
	expect(target.hp==690. and g.windup==0. and g.edge.result==Edge.MISS,"switch cancels pre-impact swing")
	g.select_weapon(2)
	tap(MOUSE_BUTTON_RIGHT)
	g.select_weapon(1)
	tick(.24)
	expect(g.edge.pending==0 and g.weapon==1 and g.melee==0.,"switch clears the pending blade input")
	# A held right button uses the same windup on the standard knife.
	# Raising the blade for longer must not extend its repeat interval.
	g.blade="knife"
	g.select_weapon(2)
	reset_target(1.9)
	target.hp=2600.
	var held=InputEventMouseButton.new()
	held.button_index=MOUSE_BUTTON_RIGHT
	held.pressed=true
	g._input(held)
	tick(.12)
	expect(g.heavy and is_equal_approx(g.windup,.30),"standard knife accepts a held right button")
	tick(.29)
	expect(target.hp==2600. and g.windup>0.,"knife stays clear throughout the pull-back")
	tick(.01)
	expect(target.hp<2600. and g.edge.result==Edge.HIT,"knife hits on its own 300 ms clock")
	var health=target.hp
	tick(.50)
	expect(g.windup==0. and target.hp==health,"no second contact in recovery")
	tick(.02)
	expect(is_equal_approx(g.windup,.30) and g.heavy,"holding right repeats after the original cooldown")
	held.pressed=false
	g._input(held)
	g.start()
	g.blade="axe"
	g.select_weapon(2)
	target=g.fighters[1]
	reset_target(2.)
	var other=g.fighters[2]
	other.change(true)
	other.protection=0.
	other.hp=3200.
	other.position=target.position+Vector3.RIGHT*.84
	g.swipe(true)
	tick(.2)
	expect(g.knife_kills==1 and g.edge.result==Edge.FINISH and g.hit_fatal and other.chill>0.,"a sweep retains the strongest contact")
	expect(g.last_damage==690,"damage text matches the defeated target in a sweep")
	expect(g.attack_percent==120 and g.combo==1,"sweep credits only defeated targets")
	var draw=sample_peak("draw")
	var swing=sample_peak("swing")
	var light=sample_peak("flick")
	var axe=sample_peak("axewind")
	expect(axe>.14 and axe<.2,"axe wind still crests before its 200 ms hit")
	expect(rms("swing",.11,.134)<rms("swing",.02,.06)*.2,"a quiet beat separates the draw-back from the swing")
	expect(draw>.025 and draw<.11,"metallic draw crest before ready")
	expect(swing>.224 and swing<.29,"heavy air crest precedes impact")
	expect(light>.03 and light<.075,"light air crest precedes impact")
	for id in ["guard","bite","finish"]:
		var at=sample_peak(id)
		expect(at>=0. and at<.02,id+" accent starts on impact")
	expect(rms("swing",.293,.316)<rms("swing",.234,.272)*.4,"air leaves room for the strike")
	expect(rms("finish",Edge.STAMP_DELAY,Edge.STAMP_DELAY+.012)>.05,"audible steel onset on the first seal stroke")
	var accent=rms("finish",Edge.STAMP_DELAY+.05,Edge.STAMP_DELAY+.09)
	expect(rms("finish",.082,.098)<.01,"quiet gap between contact and the award")
	expect(rms("finish",.26,.38)>.025 and rms("finish",.58,.625)<.01,"brief audible ring fades away")
	expect(accent>4.*rms("finish",.082,.098),"metallic accent follows the dry impact")
	expect(accent>4.*rms("bite",Edge.STAMP_DELAY+.05,Edge.STAMP_DELAY+.09),"nonlethal contact has no reward accent")
	for fps in [30,60,144]:
		var cut=Edge.new()
		cut.land(0.,Edge.FINISH)
		var ok=true
		var previous_phase=0.
		var settled=true
		for frame in range(0,ceili(.51*fps)):
			var t=float(frame)/fps
			var phase=cut.pose(Arms.HEAVY_HIT+t/Arms.HEAVY_LENGTH,t,true)
			var move=cut.camera(t,phase,true,"thunder")
			if phase<previous_phase or phase>1. or absf(move.x)>.006 or absf(move.y)>.04: ok=false
			if t>=.15 and move.length()>.0001: settled=false
			previous_phase=phase
		expect(settled,"camera settles at %d fps"%fps)
		expect(ok,"monotone swing and bounded camera at %d fps"%fps)
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
