extends "res://tests/inventory.gd"

func run():
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	var s=g.sfx
	var media=s.personal
	var dry=s._bank.bite
	var root_dir=OS.get_cache_dir().path_join("dustline-test-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec()))
	var dirs=["audio","audio/shared","audio/knife","stamp"]
	for path in dirs:
		DirAccess.make_dir_recursive_absolute(root_dir.path_join(path))
	var files=["stamp/00.png","stamp/01.png","audio/knife/hit.wav","audio/shared/guard.wav","audio/shared/stamp.wav","audio/shared/draw.wav"]
	var img=Image.create(52,29,false,Image.FORMAT_RGBA8)
	img.fill(Color.RED)
	img.save_png(root_dir.path_join(files[0]))
	img.fill(Color.GREEN)
	img.save_png(root_dir.path_join(files[1]))
	s._bank.hew_bite.save_to_wav(root_dir.path_join(files[2]))
	s._bank.guard.save_to_wav(root_dir.path_join(files[3]))
	s._bank.stamp_only.save_to_wav(root_dir.path_join(files[4]))
	s._bank.unsheathe.save_to_wav(root_dir.path_join(files[5]))
	media.apply(s._bank,s.loose,root_dir)
	expect(media.active() and media.problems.is_empty(),"local fixture loads")
	expect(media.frames.size()==2 and media.picture(.12,.76)!=media.picture(.70,.76),"stamp sequence")
	expect(media.picture(-.001,.76)==null and media.picture(.76,.76)==null,"outside award interval")
	expect(media.cue_for("knife","bite")!="" and media.cue_for("axe","bite")=="","override and fallback")
	expect(media.cue_for("knife","guard")==media.cue_for("axe","guard"),"shared audio")
	expect(s._bank[media.cue_for("knife","draw")] in s.loose,"draw cancellation enabled")
	var custom=media.cue_for("knife","finish")
	var combined=s._bank[custom]
	expect(combined.get_length()>.5 and combined.data.slice(0,1520)==s._bank.hew_bite.data.slice(0,1520),"same dry attack")
	expect(combined.data.slice(4410,6000)==s._bank.stamp_only.data.slice(0,1590),"stamp starts at 100 ms")
	media.enabled=false
	expect(media.cue_for("knife","finish")=="" and media.picture(.1,.76)==null,"disable without restart")
	media.enabled=true
	media.apply(s._bank,s.loose,root_dir.path_join("empty"))
	expect(not media.active() and not custom in s._bank and s._bank.bite==dry,"return to built-in assets")
	for file in files: DirAccess.remove_absolute(root_dir.path_join(file))
	dirs.reverse()
	for path in dirs: DirAccess.remove_absolute(root_dir.path_join(path))
	DirAccess.remove_absolute(root_dir)
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
