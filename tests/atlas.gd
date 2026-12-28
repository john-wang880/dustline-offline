extends "res://tests/trials.gd"

# Selection, cancellation and light preferences must never destroy a
# practice time, use up an opening, or change a live match by accident.
func _picker():
	g.options.set_value("time_trials","city_1",[1.3,2.4,3.7])
	var first=g.map
	tap(KEY_N)
	check(g.panel=="atlas" and g.hud.atlas.current==2,"N highlights current field")
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	check(g.hud.atlas.current==0 and g.map==first,"preview wraps without spawning a second region")
	tap(KEY_ESCAPE)
	check(g.panel=="" and g.map==first,"escape cancels")
	g.hud.activate("map")
	tap(KEY_LEFT)
	tap(KEY_ENTER)
	check(g.arena=="quarry" and not g.daylight and g.map!=first and g.panel=="","left and enter select the mine")
	g.cycle_light()
	check(g.daylight and g.map.daylight,"turn on the sun")
	g.hud.activate("map")
	g.hud.activate("pick_pass")
	check(g.arena=="pass" and g.daylight and g.panel=="","click a scene")
	g.cycle_light()
	var pass_map=g.map
	tap(KEY_N)
	g.hud.activate("select_map")
	check(g.map==pass_map and g.panel=="","select current field without reload")
	tap(KEY_N)
	tap(KEY_2)
	check(g.arena=="quarry" and g.daylight,"remember mine light")
	tap(KEY_N)
	tap(KEY_1)
	check(g.arena=="pass" and not g.daylight,"remember gate light")
	tap(KEY_N)
	tap(KEY_N)
	check(g.panel=="" and g.arena=="pass","N cancels")
	for i in g.MAPS.size():
		tap(KEY_N)
		tap(KEY_1+i)
		var key=g.MAPS[i]
		check(g.arena==key and g.map_title==g.hud.atlas.INDEX[key][0],"shortcut "+key)
		check(g.options.get_value("game","arena","")==key,"persist "+key)
		check(g.hud.chart.layers[0].size()>0 and g.hud.chart.layers[1].size()>0,"both layers "+key)
		var photo=load("res://arenas/"+key+".jpg")
		check(photo and photo.get_size()==Vector2(960,540),"load 16:9 selector view "+key)
		await _sync_navigation()
		g.start()
		tap(KEY_N)
		check(g.state=="active" and g.panel=="" and g.arena==key,"no shortcut in combat")
		g.go_menu()
	g.select_arena("city")
	g.start(true)
	check(g.trial.record==[1.3,2.4,3.7],"old practice time retained")
	g.go_menu()
	for key in g.FIELDS:
		g.select_arena(key)
		g.start(true)
		check(g.trial.record.is_empty() and g.trial.key==key+"_1","distinct practice record "+key)
		g.go_menu()

# A player can pick a map and start a full round on the same frame.
# Keep the player's clock live. No guard should plan on the retired map.
func _instant_round():
	g.select_arena("city")
	await _sync_navigation()
	for key in g.MAPS:
		g.select_arena(key)
		g.start()
		step()
		var old_paths=0
		for f in g.fighters:
			if not f.path.is_empty():old_paths+=1
		check(old_paths==0 and g.clock==DT,"same-frame start %s, %d stale paths"%[key,old_paths])
		await _sync_navigation()
		step()
		var paths=0
		for f in g.fighters:
			if not f.path.is_empty(): paths+=1
		check(paths>0 and g.clock==2.*DT,"first planning tick on new region "+key)
		g.go_menu()

func _art():
	for key in g.FIELDS:
		g.select_arena(key)
		var site=g.map
		var model=load("res://arenas/"+key+".glb").instantiate()
		site._dress(model)
		var surfaces=0
		var vertices=0
		var data=true
		for child in model.get_children():
			if not child is MeshInstance3D: continue
			var mesh=child.mesh
			for i in mesh.get_surface_count():
				surfaces+=1
				vertices+=mesh.surface_get_array_len(i)
				var format=mesh.surface_get_format(i)
				for bit in [Mesh.ARRAY_FORMAT_VERTEX,Mesh.ARRAY_FORMAT_TEX_UV,Mesh.ARRAY_FORMAT_TEX_UV2,Mesh.ARRAY_FORMAT_COLOR]:
					data=data and (format&bit)!=0
				data=data and child.get_surface_override_material(i)!=null
		check(surfaces>=30 and vertices>40000,"%s %d textured batches %d vertices"%[key,surfaces,vertices])
		check(data,key+" colour, UV and lamp data")
		check(site.material_cache.size()>=8,"indexed materials "+key)
		if key=="quarry":
			check(site.wheels.size()==2,"two hoist pivots")
			site.animate(2.)
			var sum=0.
			for w in site.wheels:
				sum+=w.rotation.z
				check(absf(w.rotation.z)>1. and absf(w.position.y-16.438)<.005,"spinning on the correct axle "+w.name)
			check(absf(sum)<.001,"counter-rotating hoist")
		else:
			site.animate(1.44)
			check(site.cloth!=null and is_equal_approx(site.cloth.get_shader_parameter("breeze"),1.44),"time-driven cloth")
		for day in [true,false]:
			site.illuminate(day)
			check(site.material_cache[0].get_shader_parameter("lit")==site._power(),"lamp state "+key)
		model.free()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	await _sync_navigation()
	await _picker()
	await _instant_round()
	_art()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
