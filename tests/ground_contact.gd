extends SceneTree
# Standalone contact check. Uses the same actor, collision code, stairs and
# game clock as a match. No UI, player changes, saved settings or audio.
const Actor=preload("res://fighter.gd")
const Fx=preload("res://field_fx.gd")
const Man=preload("res://infantry.gd")
const Claw=preload("res://characters.gd")
const UP=Vector3.UP
const DT=1./60.
const RUNS={
	"jog":[Vector3(0,.01,6.),3.3,180,false,-1,126],
	"jump":[Vector3(0,.01,5.),4.6,120,false,23,100],
	"stair":[Vector3(10,.01,4.),3.6,180,false,-1,155],
	"down":[Vector3(10,3.26,-4.),3.6,180,true,-1,155],
	"slope":[Vector3(-10,.17,3.),3.6,158,false,-1,123],
	"reverse":[Vector3(-10,2.73,-3.),3.6,158,true,-1,123],
	"crate":[Vector3(5.,.01,2.7),4.6,106,false,15,41],
	"balance":[Vector3(-3.96,1.48,.86),1.8,92,false,-1,49],
}

class Course:
	extends "res://fort.gd"
	func _ready():
		add_child(region)
		region.add_child(body)
		add_child(sun)
		collider(Vector3(0.,-.19,0.),Vector3(60.,.38,46.))
		collider(Vector3(5.,.71,0.),Vector3.ONE*1.42)
		collider(Vector3(-4.,.735,0.),Vector3(.46,1.47,2.))
		_ramp_body(10.,0.,3.8,6.,3.25,0.)
		collider(Vector3(10.,1.625,-5.),Vector3(3.8,3.25,4.))
		var a=Vector3(-10.,.16,2.)
		var b=Vector3(-10.,2.72,-2.)
		var slope=Basis.looking_at(b-a,Vector3.UP)
		collider((a+b)*.5-slope.y*.07,Vector3(1.78,.14,a.distance_to(b)),slope)
		collider(Vector3(-10.,1.36,-4.),Vector3(1.78,2.72,4.))
		collider(Vector3(-10.,.08,4.),Vector3(1.78,.16,4.))

class Match:
	extends Node3D
	var player
	var fighters=[]
	var clock=0.
	var quality=false
	var respawn_delay=3.
	var frontier=null
	var map=Course.new()
	var cam=Camera3D.new()
	func ray(a,b):
		return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

var g=Match.new()
var samples=0
var failures=0
var replay_error=0.
var worst_landing=0.
var worst_step=0.
var frames_with_bad_contact=0

func _initialize():
	call_deferred("_run")

func check(ok,msg):
	if ok: return
	failures+=1
	if failures<12: printerr("FAIL ",msg)

func create(code,path):
	var f=Actor.new()
	g.add_child(f)
	g.player=f
	g.fighters=[f]
	f.game=g
	f.id=2
	f.position=path[0]
	f.rotation.y=PI if path[3] else 0.
	f.floor_snap_length=.45
	f.floor_max_angle=deg_to_rad(48.)
	f.floor_constant_speed=true
	f.collision_layer=2
	f.collision_mask=1
	var shape=CollisionShape3D.new()
	shape.shape=CapsuleShape3D.new()
	shape.shape.radius=.345
	shape.shape.height=f.BODY_HEIGHT
	shape.position=UP*(f.BODY_HEIGHT*.5)
	f._collider=shape
	f.add_child(shape)
	f.silhouette=Fx.shadow(f)
	f.infected=code!="P002"
	f.alpha=code=="alpha"
	f.model=Claw.new() if f.infected else Man.new()
	f.add_child(f.model)
	if f.infected: f.model.setup(code,1)
	else: f.model.setup(1,1,"A001",false,code)
	for i in 12:
		g.clock+=DT
		f.simulate(DT,Vector3.FORWARD,0.,false)
		f.draw_actor(g.clock)
	return f

func floor_y(p,name):
	if name in ["stair","down"]:
		if p.z>=3.0225: return 0.
		return clampf(1.+floorf((3.-p.z+.0225)*3.),1.,18.)*3.25/18.
	if name in ["slope","reverse"]: return clampf(1.44-.64*p.z,.16,2.72)
	if name=="balance" and absf(p.x+4.)<=.23 and absf(p.z)<=1.: return 1.47
	if name=="crate" and absf(p.x-5.)<=.71 and absf(p.z)<=.71: return 1.42
	return 0.

func read_feet(f,name,measure=true):
	var sk=f.model._skeleton
	var anchors=PackedVector3Array()
	for joint in ([5,8] if f.infected else [49,53]):
		anchors.append(sk.global_transform*sk.get_bone_global_pose(joint).origin)
	if measure and f.has_footing():
		var level=INF
		if f.infected:
			for joint in [5,8]:
				var ankle=sk.global_transform*sk.get_bone_global_pose(joint)
				for p in ankle*f.model._sole[joint]:
					level=minf(level,p.y-floor_y(p,name))
		else:
			for mark in f.model._sole:
				var p=sk.global_transform*(sk.get_bone_global_pose(mark[0])*mark[1])
				level=minf(level,p.y-floor_y(p,name))
		if level<-.02: frames_with_bad_contact+=1
	return anchors

func run_case(code,name):
	var path=RUNS[name]
	var f=create(code,path)
	var last=[]
	var was_grounded=true
	var direction=Vector3.BACK if path[3] else Vector3.FORWARD
	for step in path[2]:
		g.clock+=DT
		f.simulate(DT,direction,path[1] if step<path[5] else 0.,step==path[4])
		var position=f.position
		var velocity=f.velocity
		f.draw_actor(g.clock)
		check(position==f.position and velocity==f.velocity,"collision state")
		var points=read_feet(f,name)
		for point in points: check(point.is_finite(),"invalid ankle")
		if last.size()==2:
			var move=maxf(points[0].distance_to(last[0]),points[1].distance_to(last[1]))
			if name in ["stair","down","slope","reverse"]: worst_step=maxf(worst_step,move)
			if code=="P002" and name=="crate" and not was_grounded and f.has_footing():
				worst_landing=maxf(worst_landing,move)
		if name=="jog" and step%3==0:
			g.quality=not g.quality
			g.cam.position=f.position+UP*1.64+Vector3.BACK*(.54 if g.quality else 36.)
			g.cam.look_at(f.position+UP*.55)
			f.draw_actor(g.clock)
			var other=read_feet(f,name,false)
			for i in 2: replay_error=maxf(replay_error,points[i].distance_to(other[i]))
		was_grounded=f.has_footing()
		last=points
		samples+=1
	f.free()

func _run():
	root.add_child(g)
	g.add_child(g.map)
	g.add_child(g.cam)
	await physics_frame
	await physics_frame
	for code in ["P002","mutant","alpha"]:
		for name in RUNS: run_case(code,name)
		await physics_frame
	print("samples=",samples," replay_mm=",replay_error*1000.," crate_landing_mm=",worst_landing*1000.)
	print("max_step_mm=",worst_step*1000.," below_20mm=",frames_with_bad_contact)
	check(samples==3522,"incomplete sequence")
	check(replay_error<.0005,"camera or quality changed pose")
	check(worst_landing>.001 and worst_landing<.31,"landing snap")
	check(worst_step<.33,"step or bridge snap")
	check(frames_with_bad_contact<110,"repeated floor penetration")
	print("failures=",failures)
	quit(1 if failures else 0)
