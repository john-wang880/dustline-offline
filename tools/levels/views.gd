extends SceneTree

# Generate the in-game selector photographs directly from the play scenes.
# Run with a 16:9 viewport. No debug overlays or external imagery.
const VIEWS={
	"harbor":[[Vector3(-13.71,5.71,19.1),Vector3(7.3,4.77,-7.14),67.],
		[Vector3(-6.2,5.84,-3.68),Vector3(21.21,5.26,1.36),66.],
		[Vector3(18.41,6.57,17.371),Vector3(-4.92,4.64,-9.2),64.]],
	"pass":[[Vector3(.07,1.76,15.38),Vector3(1,2.2,-9.94),66.],
		[Vector3(8.41,5.8,12.14),Vector3(-4.,2.88,-9.),72.],
		[Vector3(-5.14,3.18,10.38),Vector3(.46,3.31,-7.),66.]],
	"quarry":[[Vector3(.81,2.06,21.03),Vector3(-1.7,4.484,-8.117),64.],
		[Vector3(1.4,2.473,5.3),Vector3(-3.236,7.,-14.64),71.],
		[Vector3(-8.04,5.89,12.83),Vector3(1.72,4.617,-8.24),69.]],
	"city":[[Vector3(.14,2.33,10.9),Vector3(.36,4.97,-7.78),66.],
		[Vector3(10.3,6.73,4.3),Vector3(-7.89,4.061,-7.94),66.],
		[Vector3(-5.71,5.65,5.5),Vector3(9.396,6.21,-9.74),70.]],
	"depot":[[Vector3(6.33,5.68,10.),Vector3(-8.33,4.19,-10.33),69.],
		[Vector3(5.6,3.73,17.8),Vector3(-6.,4.2,7.),67.],
		[Vector3(-13.16,5.991,9.16),Vector3(10.78,3.67,-8.91),71.]],
	"fort":[[Vector3(1.07,2.54,10.58),Vector3(1.,3.75,-4.),69.],
		[Vector3(-9.47,5.4,8.38),Vector3(3.7,3.72,-5.47),66.],
		[Vector3(12.7,6.46,6.89),Vector3(-6.9,3.62,-4.),65.]]}
const PICKS={"harbor":0,"pass":1,"quarry":0,"city":1,"depot":0,"fort":1}
func _initialize():
	call_deferred("run")

func run():
	var g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child(g)
	g.hud.visible=false
	g.set_process(false)
	g.set_physics_process(false)
	var args=OS.get_cmdline_user_args()
	var restrict_to=""
	if args.size()>=2 and args[0]=="only":
		restrict_to=args[1]
		if not restrict_to in VIEWS:
			printerr("Unknown map ",restrict_to)
			quit(1)
			return
		args=args.slice(2)
	var preview=args.size()>0
	for id in VIEWS:
		if restrict_to!="" and id!=restrict_to: continue
		g.select_arena(id)
		for m in g.gallery: m.visible=false
		g.arms.visible=false
		for i in 3:
			if not preview and i!=PICKS[id]: continue
			var v=VIEWS[id][i]
			g.cam.position=v[0]
			g.cam.look_at(v[1])
			g.cam.fov=v[2]
			for k in 4: await RenderingServer.frame_post_draw
			var picture=root.get_texture().get_image()
			picture.resize(960,540,Image.INTERPOLATE_LANCZOS)
			var path=args[0].path_join(id+str(i)+".jpg") if preview else "res://arenas/"+id+".jpg"
			var result=picture.save_jpg(path,.93)
			if result!=OK:
				printerr("Could not write ",path)
				quit(1)
				return
			print("Saved ",path)
	g.sfx.clear_match()
	quit()
