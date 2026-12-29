extends "res://tests/astral.gd"

# Real ability paths, including trajectories that a still showcase cannot
# cover (the two ports can have different first hits).
var stage
var p
var target

func advance(seconds):
	g.clock+=seconds
	stage.tick(g)

func track(kind):
	for n in stage.tracks:
		if n.key==kind: return n
	return null

func reset(kind):
	stage.clear()
	g.strain.select(kind)
	p.change(true)
	p.protection=0.
	p.position=g.DUEL_POS[0]
	p.velocity=Vector3.ZERO
	target.change(false)
	target.position=g.DUEL_POS[1]
	target.protection=0.
	g.pitch=0.
	g.yaw=0.
	g.announce_time=0.

func ward():
	reset(0)
	p.change(true,true)
	p.protection=0.
	g.power()
	advance(.35)
	var shield=track("ward")
	check(shield!=null and shield.phase>.14 and shield.phase<.84,"ward holds open")
	var phase=shield.phase
	g.pause()
	g._physics_process(.6)
	g._process(.6)
	check(shield.phase==phase,"pausing freezes tracks")
	g.resume()
	p.position+=Vector3.LEFT*.7
	advance(DT)
	check(shield.global_position.distance_to(p.position)<.001,"ward follows owner")
	p.parry()
	advance(DT)
	check(not track("ward") and shield.is_queued_for_deletion(),"counter cuts off the shield immediately")
	p.change(true)
	g.power()
	advance(.2)
	check(track("whirl")!=null,"runner leaves two tails")
	p.evolve()
	advance(.27)
	check(track("evolve") and not track("whirl"),"new form removes the outgoing trail")
	p.respawn=3.
	advance(DT)
	check(stage.tracks.is_empty(),"defeat clears attached lights")

func shield():
	reset(g.strain.PLATE)
	g.power()
	advance(.34)
	var plate=track("block")
	check(plate!=null and plate==stage.plate,"raising plate creates one tracked surface")
	for sign_side in [-1.,1.]:
		target.position=p.position+Vector3(sign_side*2.,0.,-4.)
		g.strain.reflect=0.
		g.strike(target,p,40.,false,"A016")
		g.strain.reflect-=.073
		advance(.073)
		var flash=plate._pieces[1][0]
		var local=flash.global_position-g._eye()
		check(flash.visible and local.x*sign_side>.2 and local.z<0.,"spark on incoming side %d"%int(sign_side))
		g.strain.reflect=0.
		advance(.19)
		check(not flash.visible and plate._pieces[0][0].visible,"no false impacts between shots")
	target.position=p.position+Vector3.BACK*3.
	g.strike(target,p,40.,false,"A016")
	check(g.strain.reflect==0.,"no flash on unblocked rear hit")
	g.pitch=.87
	g.yaw=-.92
	advance(.04)
	var expected=Vector3.FORWARD.rotated(Vector3.RIGHT,g.pitch).rotated(UP,g.yaw)
	check(plate.global_basis.z.distance_to(expected)<.0001,"plate follows pitch and yaw")
	g.power()
	advance(DT)
	check(stage.plate==null and not track("block"),"stowing plate reclaims the light")

func utility():
	reset(g.strain.HOWL)
	g.power()
	advance(.24)
	check(track("howl")!=null,"radial pulse")
	advance(1.)
	check(stage.tracks.is_empty(),"detached ring has a finite lifetime")
	reset(g.strain.SNARE)
	g.pitch=-.04
	g.power()
	g.strain.tick(g,.12)
	advance(.12)
	check(stage.net and stage.net.visible and stage.net.position.distance_to(g.strain.bolt.position)<.001,"visible net follows the swept projectile")
	for j in 26:
		g.strain.tick(g,DT)
		advance(DT)
	check(stage.net==null and target.snared>0. and track("snare"),"impact replaces the travelling net")
	reset(g.strain.GATE)
	target.change(true)
	target.hp-=320.
	g.power()
	g.strain.tick(g,.43)
	advance(.28)
	check(track("gate_in") and track("gate_out"),"departure and arrival rings")
	check(track("gate_out").position.distance_to(g.DUEL_POS[0])<.01 and track("gate_in").position.distance_to(p.position)<.01,"rings respect both actual positions")
	check(track("gate_out")._pieces.size()==2 and track("gate_in")._pieces.size()==3,"healing marker only at the healed end")

func beam():
	reset(0)
	p.change(true,true,true)
	target.change(false,true,true)
	target.protection=0.
	g.finale=true
	var wall=StaticBody3D.new()
	wall.collision_layer=1
	var face=CollisionShape3D.new()
	face.shape=BoxShape3D.new()
	face.shape.size=Vector3(.14,3.,.12)
	wall.add_child(face)
	g.add_child(wall)
	wall.position=p.position+Vector3(-.182,1.4,-2.1)
	await physics_frame
	await physics_frame
	g.missiles.release(g)
	advance(.097)
	var ray=track("beam")
	check(ray and ray._lengths.x<2.1 and ray._lengths.y>8.,"left lane stops on cover, right lane reaches target")
	check(ray and ray._pieces[0][0].visible and ray._pieces[1][0].visible,"both open emitters lit")
	wall.position=p.position+Vector3(-.127,1.4,0.)
	await physics_frame
	await physics_frame
	stage.clear()
	g.missiles.cooldown=0.
	g.missiles.release(g)
	advance(.117)
	ray=track("beam")
	check(ray and ray._lengths.x==0. and ray._lengths.y>8.,"flush emitter has no through-wall segment")
	check(ray and not ray._pieces[0][0].visible and ray._pieces[1][0].visible,"occluded port stays dark")
	wall.queue_free()

func run():
	await physics_frame
	seed(5239)
	g.set_process(false)
	g.set_physics_process(false)
	g.select_arena("depot")
	g.ultimate=true
	g.start()
	await _sync_navigation()
	stage=g.skill_stage
	p=g.player
	target=g.fighters[1]
	for f in g.fighters.slice(2): f.position=Vector3(31.,0.,1.)
	g.phased=true
	g.countdown=0.
	g.clock=25.
	ward()
	shield()
	utility()
	await beam()
	g.go_menu()
	check(stage.tracks.is_empty() and stage.plate==null and stage.net==null,"match cleanup reclaims all tracks")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
