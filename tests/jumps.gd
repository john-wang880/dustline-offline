extends SceneTree
const BotArms=preload("res://bot_armory.gd")
const Kit=preload("res://loadouts.gd")
var series=preload("res://series.gd").new()
var duel=false

# godot --headless --path game --script tests/jumps.gd
# Use the practice map and the same character controller as a live match.
const Depot = preload("res://depot.gd")
const Fighter = preload("res://fighter.gd")
const RIFLE := 4.92
const KNIFE := 6.28
const FORWARD := Vector3.FORWARD
const RIGHT := Vector3.RIGHT

var map := Depot.new()
var player := Fighter.new()
var fighters := [player]
var sfx = self
var jumps := 0
var failures := 0
var checks := 0
var dt := 1.0 / Engine.physics_ticks_per_second

func _initialize():
	run.call_deferred()

func on_change():
	pass

func play(sound, _gain):
	if sound=="jump": jumps+=1

func check(ok:bool, detail:String):
	checks+=1
	if ok:
		print("OK ",detail)
	else:
		failures+=1
		printerr("FAIL ",detail," at ",player.position)

func settle(start:Vector3):
	player.position=start
	player.velocity=Vector3.ZERO
	player.change(false)
	for i in ceili(.2/dt):
		player.simulate(dt,Vector3.ZERO,RIFLE,false)
	jumps=0

func run_drill(route:int,speed:float,run_up:float):
	var drill=Depot.DRILLS[route]
	settle(drill.start)
	var heights:Array=drill.heights
	var stops: Array[Vector3]=[]
	var valid:=true
	for i in ceili(4./dt):
		var grounded=player.has_footing()
		var t=i*dt-run_up
		player.simulate(dt,FORWARD,speed,t>=0.,route==2 and t>=.10)
		if grounded or not player.has_footing(): continue
		valid=valid and absf(player.position.y-heights[stops.size()])<.025
		stops.append(player.position.snappedf(.01))
		if stops.size()==heights.size(): break
	for i in ceili(.3/dt):
		player.simulate(dt,Vector3.ZERO,speed,false)
	check(valid and stops.size()==heights.size() and jumps==heights.size()
			and player.has_footing() and absf(player.position.y-heights.back())<.025
			and is_zero_approx(player.tuck_ratio),
		"%s  %.2f m/s  %.2f s run-up  "%[drill.title,speed,run_up]+str(stops))

func high_box():
	settle(Depot.DRILLS[2].start)
	var peak:=0.
	for i in ceili(1.45/dt):
		player.simulate(dt,FORWARD,KNIFE,i==roundi(.39/dt))
		peak=maxf(peak,player.position.y)
	check(jumps==1 and peak>=1.47 and peak<=1.58 and player.position.y<.02
			and player.position.z>17.67,"normal jump blocked by high box, apex %.3f m"%peak)

func brake_on_ledge(speed:float):
	settle(Depot.DRILLS[1].start)
	var takeoff=roundi((.10 if speed==KNIFE else .26)/dt)
	for i in ceili(1.4/dt):
		player.simulate(dt,FORWARD,speed,i==takeoff)
		if i>takeoff and player.has_footing(): break
	var landed=player.position
	var impact=player.landing_impact
	for i in ceili(.42/dt):
		player.simulate(dt,Vector3.ZERO,speed,false)
	var distance=landed.distance_to(player.position)
	check(player.has_footing() and absf(player.position.y-1.2)<.02 and distance<.23
			and player.velocity.length()<.01 and impact>0 and is_zero_approx(player.landing_impact),
		"narrow ledge, %.2f m/s, %.3f m braking distance"%[speed,distance])

func dock_gap(speed:float,jump:bool):
	# The two loading platforms end at x = -5.0 and -2.8 respectively.
	settle(Vector3(-6.4,3.68,10.35))
	var launched:=false
	for i in ceili(1.25/dt):
		var trigger=jump and not launched and player.position.x>=-5.57
		player.simulate(dt,RIGHT,speed,trigger)
		launched=launched or trigger
		if launched and player.has_footing(): break
	if jump:
		check(launched and player.has_footing() and absf(player.position.y-3.65)<.02
				and player.position.x>=-2.8,"cross 2.2 m gap at %.2f m/s"%speed)
	else:
		check(player.position.y<1.0,"walking off dock cannot cross the gap")

func jump_timing():
	# Two pairs of taps bracket the late takeoff and early landing windows.
	for delay in [.05,.15]:
		settle(Vector3(-6.4,3.68,10.35))
		for i in ceili(.7/dt):
			player.simulate(dt,RIGHT,RIFLE,false)
			if not player.has_footing(): break
		for i in roundi(delay/dt):
			player.simulate(dt,RIGHT,RIFLE,false)
		player.simulate(dt,RIGHT,RIFLE,true)
		check(jumps==(1 if delay<.1 else 0),"jump %.0f ms after stepping off dock"%(delay*1000.))
	for second_tap in [.67,.53]:
		settle(Depot.DRILLS[0].start)
		for i in ceili(1./dt):
			player.simulate(dt,Vector3.ZERO,RIFLE,i==0 or i==roundi(second_tap/dt))
		check(jumps==(2 if second_tap>.6 else 1),"second tap at %.0f ms of a flat jump"%(second_tap*1000.))

func ladder_exit():
	for ladder in map.ladders:
		settle(ladder.foot+ladder.normal*.44)
		for i in ceili((ladder.top/4.15+.39)/dt):
			player.simulate(dt,-ladder.normal,RIFLE,true)
		check(jumps==0 and not player.climbing and player.has_footing()
				and (player.position-ladder.foot).dot(ladder.normal)<0.
				and absf(player.position.y-ladder.top)<.03,
			"holding jump does not eject player from ladder at "+str(ladder.foot))

func run():
	root.add_child(map)
	root.add_child(player)
	player.init(self,0,"Tester",Depot.DRILLS[0].start,Vector3.ZERO)
	# move_and_slide reads the engine's physics delta, even in a headless test.
	await physics_frame
	await physics_frame
	for speed in [KNIFE,RIFLE]:
		for route in Depot.DRILLS.size():
			run_drill(route,speed,.45)
		brake_on_ledge(speed)
		dock_gap(speed,true)
	high_box()
	dock_gap(RIFLE,false)
	jump_timing()
	ladder_exit()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
