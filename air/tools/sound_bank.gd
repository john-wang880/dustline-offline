extends SceneTree
# Developer-side extraction of the project's offline one-shots. Only the bank
# synthesized by the project and its existing non-musical announcer are exported.
func _initialize():
	call_deferred("_export")

func _export():
	var dir = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dir)
	var s = preload("res://sfx.gd").new()
	root.add_child(s)
	var items = s._bank.duplicate()
	for key in items:
		var sound = items[key]
		if sound is AudioStreamWAV:
			assert(str(key).is_valid_filename())
			var error=sound.save_to_wav(dir.path_join(key+".wav"))
			if error: push_error("Could not export "+key)
	print("exported ",items.size()," original cues")
	s.queue_free()
	quit()
