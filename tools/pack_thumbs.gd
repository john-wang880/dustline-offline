extends SceneTree

# Run with --script res://tools/pack_thumbs.gd -- /path/to/annex/renders
func _initialize():
	var src=OS.get_cmdline_user_args()[0]
	for key in ["F020","F021"]:
		var img=Image.load_from_file(src.path_join(key+".png"))
		if img==null or img.get_used_rect().size==Vector2i.ZERO:
			quit(1)
			return
		img=img.get_region(img.get_used_rect())
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
		var scale_factor=168./maxi(img.get_width(),img.get_height())
		img.resize(roundi(img.get_width()*scale_factor),roundi(img.get_height()*scale_factor),Image.INTERPOLATE_LANCZOS)
		var canvas=Image.create(168,168,false,Image.FORMAT_RGBA8)
		canvas.blit_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),(canvas.get_size()-img.get_size())/2)
		if canvas.save_png("res://locker_assets/"+key+".png")!=OK:
			quit(1)
			return
	quit()
