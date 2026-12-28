extends "res://tests/astral.gd"
const EAST=Vector3.RIGHT
const WEST=Vector3.LEFT

var p

func stand(pos):
	p.change(false)
	p.position=pos+UP*.026
	p.velocity=Vector3.ZERO
	for i in 14: p.simulate(DT,Vector3.ZERO,6.28,false)
	check(p.has_footing() and absf(p.position.y-pos.y)<.01,"standing at %s"%pos)

func low_pass():
	stand(Vector3(24.432,0,5.614))
	for i in 47: p.simulate(DT,N,6.28,false)
	check(p.position.z>3.54 and p.position.z<3.68,"standing hits the shutter %s"%p.position)
	for i in 16:
		p.simulate(DT,N,6.28,false,true)
		if p.position.z<=3.19: break
	check(absf(p.position.z-3.112)<.16 and p.tuck_ratio>.95 and g._eye().y<1.28,"crouch enters %s"%p.position)
	for i in 20: p.simulate(DT,Vector3.ZERO,6.28,false,false)
	check(p.has_footing() and p.tuck_ratio>.65 and p.position.y+p._collider.shape.height<=1.553,
		"early release preserves headroom %s, %s"%[p.position,p.tuck_ratio])
	for i in 42: p.simulate(DT,N,6.28,false)
	check(p.position.z<.22 and p.has_footing() and is_zero_approx(p.tuck_ratio),"walks out and stands %s"%p.position)
	for i in 86: p.simulate(DT,N,6.28,false)
	check(p.position.z< -6.8,"north exit %s"%p.position)
	stand(Vector3(24.43,0,-1.37))
	for i in 41: p.simulate(DT,WEST,6.28,false)
	check(p.position.x<21.1,"side exit %s"%p.position)
	stand(Vector3(24.43,0,-.05))
	for i in 110: p.simulate(DT,-N,6.28,false,true)
	check(p.position.z>4.1 and p.tuck_ratio>.99,"reverse crouch %s"%p.position)

func cross_gap(start:Vector3,dir:Vector3,dist:float,target:float,speed:float,jump:bool):
	stand(start)
	var fired=false
	var left=false
	for i in 105:
		var launch=jump and not fired and (p.position-start).dot(dir)>=dist
		fired=fired or launch
		p.simulate(DT,dir,speed,launch)
		if not p.has_footing(): left=true
		elif left: break
	for i in 20: p.simulate(DT,Vector3.ZERO,speed,false)
	var goal=p.has_footing() and absf(p.position.y-target)<.025 and p.velocity.length()<.04
	check(left and goal==jump,"%s to %.2f at %.2f, jump=%s, landing %s"%[start,target,speed,jump,p.position])

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.start(true)
	for j in 4: await physics_frame
	p=g.player
	low_pass()
	for pair in [[Vector3(17.47,4.85,6.53),EAST,1.54,5.50],[Vector3(24.452,5.5,-3.04),N,1.56,4.454],[Vector3(20.82,4.454,-9.47),WEST,1.61,3.65]]:
		for speed in [4.92,6.28]:
			for jump in [true,false]: cross_gap(pair[0],pair[1],pair[2],pair[3],speed,jump)
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
