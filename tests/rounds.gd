extends SceneTree

# Run actual physics ticks and navigation with a stationary human player.
# The first four seeds alternate modes. Six more target the final phase.
const SEEDS=[232,233,234,235,624,625,626,627,628,629]
var g
var round_index=0
var frames=0
var finale_count=0
var revivals=0
var waiting=[]
var seed_value=0

func _initialize():
	g=load("res://main.gd").new()
	g.prefs_path=""
	root.add_child.call_deferred(g)
	setup.call_deferred()

func setup():
	g.set_process(false)
	var flags=OS.get_cmdline_user_args()
	g.series.size=16 if "16" in flags else 12
	var city="night" in flags or "city" in flags
	var key="city" if city else "depot"
	for candidate in flags:
		if candidate in g.MAPS: key=candidate
	g.select_arena(key)
	if city and g.daylight==("night" in flags): g.cycle_light()
	g.initial_team=0
	g.bags=g.Kit.BASES.duplicate(true)
	g.equip(0)
	load_round()

func load_round():
	g.ultimate=round_index>=4 or round_index%2==1
	seed_value=SEEDS[round_index]
	seed(seed_value)
	g.ballistics.rng.seed=17788+seed_value
	g.start()
	frames=0
	waiting.clear()

func fail(what):
	printerr("FAIL ",seed_value," frame ",frames," ",what)
	quit(1)

func _physics_process(_dt):
	if g.player==null: return false
	frames+=1
	if frames>10810 or g.fighters.size()!=g.series.size or g.humans+g.mutants+g.out_count!=g.series.size:
		fail("incomplete round or wrong team size")
		return false
	if g.phased:
		for f in g.fighters:
			if f.hp<=0. and f.respawn<=0.:
				fail("inactive body with no respawn")
				return false
			if not f.position.is_finite() or f.position.y< -3.:
				fail("actor left the level")
				return false
			if f.respawn>0. and not f in waiting: waiting.append(f)
			elif f.respawn<=0 and f in waiting:
				revivals+=1
				waiting.erase(f)
		if g.finale and not g.player.ascended: g.use_action()
	if g.state=="end":
		if g.human_win!=(g.humans>0) or g.finale and not g.ultimate:
			fail("inconsistent result")
			return false
		if g.finale: finale_count+=1
		print("seed ",seed_value," ultimate ",g.ultimate," time ",snapped(g.clock,.01),
			" survivors ",g.humans," finale ",g.finale)
		round_index+=1
		if round_index==SEEDS.size():
			print("Finished ",round_index," rounds, ",finale_count," finales, ",revivals," respawns")
			print("Local pursuit samples ",g.pursuit_model.counts," weights ",g.pursuit_model.weights)
			if g.pursuit_model.counts[1]<=0:
				fail("no pursuit observations during play")
				return false
			quit()
		else: load_round()
	return false
