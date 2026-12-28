extends SceneTree

const Edge=preload("res://blade_feedback.gd")
const Fighter=preload("res://fighter.gd")
const DT=1./60.
const REACH=2.78+.37 # Heavy thunder reach, measured from eye to torso.
var g
var target
var feet:Vector3
var checks=0
var failures=0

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

func tick():
	g.clock+=DT
	g._local(DT)

func reset_target(distance:float):
	g.select_weapon(2)
	g.player.position=feet
	g.player.velocity=Vector3.ZERO
	g.player.landing_impact=0.
	g.player.tuck_ratio=0.
	g.motion=true
	g.kick=0.
	g.yaw=0.
	g.pitch=-.1
	target.change(true)
	target.protection=0.
	target.position=feet+Vector3.FORWARD*distance
	target.velocity=Vector3.ZERO

# Leave one physics tick on the windup. The next input and movement must
# affect the hit even if the renderer has not updated the camera again.
func wind(distance:float,yaw:float=0.,pitch:float=-.1):
	reset_target(distance)
	g.yaw=yaw
	g.pitch=pitch
	g.swipe(true)
	for i in 17: tick()
	g._camera(DT)
	assert(g.windup>0. and target.hp==target.max_hp)

func landed() -> bool:
	return target.hp<=0. and g.edge.result==Edge.FINISH and g.edge.contact==g.clock

func missed() -> bool:
	return target.hp==target.max_hp and g.edge.result==Edge.MISS and g.windup<=0.

func check_cover():
	# A narrow post blocks the centre line but not a peek from the right.
	var post=StaticBody3D.new()
	var shape=CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=Vector3(.22,2.,.1)
	post.position=feet+Vector3(0,1.,-1.25)
	post.add_child(shape)
	g.add_child(post)
	await physics_frame
	wind(2.5)
	g.player.position.x+=.6
	tick()
	expect(landed(),"new position clears the post even before rendering")
	wind(2.5)
	g.player.position.x+=.6
	g._camera(0.)
	g.player.position=feet
	tick()
	expect(missed(),"cannot strike through the post after returning to cover")
	post.free()

func check_heights(boundary:float):
	# Isolate sight origins from movement. The camera has already rendered
	# a high view when the player tucks their legs on the contact tick.
	reset_target(boundary-.02)
	g.swipe(true)
	g.player.position.y+=Fighter.TUCK_HEIGHT
	g._camera(0.)
	g.player.tuck_ratio=1.
	g._contact()
	expect(landed(),"raised feet during an air tuck preserve normal eye height")
	reset_target(boundary-.02)
	g.swipe(true)
	g._camera(0.)
	g.player.position.y+=Fighter.TUCK_HEIGHT
	g._contact()
	expect(target.hp==target.max_hp,"an untucked jump increases eye to torso distance")
	for enabled in [true,false]:
		reset_target(boundary+.003)
		g.swipe(true)
		g.motion=enabled
		g.player.landing_impact=1.
		g._camera(0.)
		g._contact()
		expect(target.hp==target.max_hp,"landing cannot increase reach with camera effects "+str(enabled))
	# The two eye heights differ by about 7.5 mm of horizontal reach.
	g.player.change(true)
	g.player.position=feet
	var claw_boundary=sqrt(2.78*2.78-pow(1.64-1.20,2))
	for d in [-.003,.003]:
		target.change(false)
		target.hp=1000.
		target.protection=0.
		target.position=feet+Vector3.FORWARD*(claw_boundary+d)
		g.swipe(true)
		g._camera(0.)
		g._contact()
		expect((target.hp<1000.)==(d<0.),"mutant claw uses 1.64 m eye height at offset "+str(d))

func run():
	await physics_frame
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.bags=g.Kit.BASES.duplicate(true)
	g.bags[0][2]="thunder" # This test fixes the reference blade at 3.15 metres.
	g.equip(0)
	g.start(false,0,true)
	target=g.fighters[1]
	for i in 8: tick()
	feet=g.player.position
	var boundary=sqrt(REACH*REACH-pow(1.59-1.20,2))
	wind(2.6,PI*.5)
	g.yaw=0.
	tick()
	expect(landed(),"turn into target on final physics tick")
	wind(2.6)
	g.yaw=-PI*.5
	tick()
	expect(missed(),"turn away on final physics tick")
	wind(2.6,0.,1.)
	g.pitch=-.1
	tick()
	expect(landed(),"pitch down to target before contact")
	wind(2.6)
	g.pitch=1.
	tick()
	expect(missed(),"look above target before contact")
	wind(boundary-.05)
	tick()
	expect(landed(),"stationary five centimetres inside heavy reach")
	wind(boundary+.05)
	tick()
	expect(missed(),"stationary five centimetres beyond heavy reach")
	wind(boundary+.05)
	g.player.velocity=Vector3.FORWARD*6.28
	tick()
	expect(feet.z-g.player.position.z>.05 and landed(),"last forward step enters reach before damage")
	wind(boundary-.05)
	g.player.velocity=Vector3.BACK*6.28
	tick()
	expect(g.player.position.z-feet.z>.05 and missed(),"last backward step exits reach before damage")
	wind(2.5)
	g.select_weapon(0)
	tick()
	expect(missed() and g.weapon==0,"switching to rifle cancels the pending hit")
	await check_cover()
	check_heights(boundary)
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
