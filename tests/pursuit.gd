extends "res://tests/astral.gd"

var a
var all
const SHOP=Vector3(24.03,5.5,4.963)
const NORTH=Vector3(22.51,4.454,-9.7)
const BELL=Vector3(15.1,4.85,6.44)
const ARCH=Vector3(11.1,3.65,-8.2)
const WIND=Vector3(-16.38,4.42,-20.057)
const OUTLOOK=Vector3(-6.,5.50,-20.284)

func encounter(start:Vector3,end:Vector3,expect_gap=false,alpha=true):
	var p=g.player
	p.change(false)
	p.position=end
	p.protection=0.
	a.change(true,alpha)
	a.position=start
	a.velocity=Vector3.ZERO
	seed(4418)
	var jumped=false
	var apex=0.
	var low=INF
	var walk=0.
	var t=0.
	for j in 1080:
		var before=a.position
		a.tick(DT)
		walk=maxf(walk,a.position.distance_to(before))
		if a.pursuit.airborne: jumped=true
		low=minf(low,a.position.y)
		apex=maxf(apex,a.position.y)
		t+=DT
		if p.infected: break
	check(p.infected,"caught %s from %s in %.2fs at %s"%[end,start,t,a.position])
	check(walk<.31,"continuous collision-driven motion (%.2f m max step)"%walk)
	if expect_gap: check(jumped and apex>maxf(start.y,end.y)+.75 and low>3.46,"crossed gap without dropping (%s to %s)"%[low,apex])

func run():
	g.set_process(false)
	g.set_physics_process(false)
	g.start()
	for i in 4: await physics_frame
	var nav=g.get_world_3d().navigation_map
	var deadline=Time.get_ticks_msec()+3000
	while Time.get_ticks_msec()<deadline and NavigationServer3D.map_get_closest_point_owner(nav,Map.START[0])!=g.map.region.get_rid():
		await physics_frame
		OS.delay_msec(1)
	all=g.fighters
	a=all[2]
	g.fighters=[g.player,a]
	for alpha in [true,false]:
		for pair in [[BELL,SHOP],[SHOP,NORTH],[NORTH,ARCH],[WIND,OUTLOOK]]:
			encounter(pair[0],pair[1],true,alpha)
			encounter(pair[1],pair[0],true,alpha)
	for pair in [[Map.START[5],Vector3(-19.267,0,-20.03)],[Map.RESERVES[4],Map.POSTS[1]],[Map.RESERVES[5],Map.POSTS[5]],[Map.RESERVES[2],NORTH],
			[Map.RESERVES[5],Vector3(24.,5.5,-4.78)],[Map.RESERVES[1],Vector3(15.,3.44,13.7)],
			[Map.START[2],Vector3(18.22,6.176,10.894)],[Map.RESERVES[1],Vector3(26.,6.857,.24)],[Map.RESERVES[3],Vector3(24.,0,1.45)]]:
		encounter(pair[0],pair[1])
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
