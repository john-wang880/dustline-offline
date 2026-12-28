extends "res://tests/astral.gd"

func run():
	g.set_process(false)
	g.set_physics_process(false)
	var h=g.hud
	var good=true
	var near=0
	var drawn=0
	for city in [true,false]:
		g.change_map(not city,city)
		await physics_frame
		for i in 720:
			var facing=TAU*i/720.
			var scale=Vector2.ONE*h.RADAR_SCALE
			var offset=Vector2(cos(facing*3.)*20.24,sin(facing*2.)*15.22)
			var view=Transform2D(facing,Vector2.ZERO).scaled(scale)
			view.origin=-(view*offset)
			for box in g.map.footprints:
				var poly=h._radar_footprint(box,view,offset)
				if poly.is_empty(): continue
				var outer=0.
				for point in poly: outer=maxf(outer,point.length())
				if outer>h.RADAR_RADIUS-.2: near+=1
				if outer>h.RADAR_RADIUS+.01 or Geometry2D.triangulate_polygon(poly).is_empty():
					good=false
					printerr("bad radar segment ",box," ",offset," ",facing)
				drawn+=1
		check(good and near>100 and drawn>500,"renderable radar contours %s / near rim %s"%[drawn,near])
		near=0
		drawn=0
	var tangent=Rect2(Vector2(h.RADAR_RANGE,-.04),Vector2(.8,.08))
	var view=Transform2D.IDENTITY.scaled(Vector2.ONE*h.RADAR_SCALE)
	check(h._radar_footprint(tangent,view,Vector2.ZERO).is_empty(),"skip single-point tangency")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
