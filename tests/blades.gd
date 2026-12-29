extends "res://tests/impact.gd"

const Foley=preload("res://melee_audio.gd")
const Kit=preload("res://loadouts.gd")
const HZ=60.

func check_waveforms():
	for cue in Foley.EQUIP.values():
		var peak=sample_peak(cue)
		expect(peak>=0. and peak<Edge.READY and g.sfx._bank[cue] in g.sfx.loose,cue+" catch before weapon ready")
	for cue in Foley.LENGTH:
		var peak=sample_peak(cue)
		var wind=Foley.LENGTH[cue]
		expect(peak>wind*.56 and peak<wind-.008,cue+" last wind crest before damage")
		expect(rms(cue,wind,wind+.016)<.013,cue+" leaves a gap")
	var done=[]
	for cue in Foley.CONTACT.values():
		if cue in done: continue
		done.append(cue)
		expect(sample_peak(cue)<.024 and rms(cue,.0,.012)>.112,cue+" dry onset")
		expect(rms(cue,.1,.26)<.02 and rms(cue+"_finish",.102,.126)>.045,cue+" distinct award")
		expect(not g.sfx._bank[cue+"_finish"] in g.sfx.loose,cue+" kill rings through a weapon switch")
	for id in Kit.OPTIONS[2]:
		for cue in ["draw","swing","flick","bite","finish"]:
			var result=Foley.action(cue,id,true)
			if result.is_empty():continue
			expect(result[0] in g.sfx._bank,id+" generated sound "+cue)
			if cue=="swing":
				expect(is_equal_approx(Foley.LENGTH[result[0]]/result[3],Kit.EDGES[id].wind),id+" length agrees with animation")
			if cue=="finish":
				expect(result[3]==1.,id+" seal time invariant under swing rate")

func check_melee():
	# Use actual input taps and 60 Hz physics, including a change from a gun,
	# the buffered draw and the post-contact camera catch.
	for id in Kit.OPTIONS[2]:
		g.blade=id
		g.select_weapon(0)
		g.select_weapon(2)
		reset_target(1.72)
		target.hp=580.
		g.attack_percent=100
		var kills=g.knife_kills
		tap(MOUSE_BUTTON_RIGHT)
		for n in 7: tick(1./HZ)
		expect(g.heavy and g.windup>0. and g.weapon_id()==id,id+" buffered heavy tap")
		var delay=ceili(Kit.EDGES[id].wind*HZ-.00001)
		for n in delay-1: tick(1./HZ)
		expect(target.hp==580. and g.knife_kills==kills,id+" no early damage")
		tick(1./HZ)
		expect(g.knife_kills==kills+1 and target.respawn>0. and g.edge.result==Edge.FINISH,id+" lethal right click")
		expect(is_equal_approx(g.clock,g.edge.contact) and is_equal_approx(g.stamp_age(),-Edge.STAMP_DELAY),id+" stamp synced")
		if id in Kit.META and Kit.EDGES[id].style!="pair":
			var parts=g.arms.families[id]
			var tip=parts.hand.transform*parts.bevel
			expect(Vector2(tip.x,tip.y).length()<.05 and tip.z<-4.,id+" leading edge crosses sight")
			if id=="flail":
				expect(parts.hand.transform.is_equal_approx(parts.weight.transform),"chain taut at contact")
		for n in 5: tick(1./HZ)
		expect(g.stamp_age()<0.,id+" seal stays hidden for five ticks")
		tick(1./HZ)
		expect(g.stamp_age()==0.,id+" first stroke 100 ms after contact")
		if id=="flail":
			var part=g.arms.families[id]
			expect(not part.hand.transform.is_equal_approx(part.weight.transform),"chain follows the grip on recovery")
		for n in 5: tick(.08)
		expect(g.knife_kills==kills+1 and g.edge.pending==0,id+" single hit after a tap")

func run():
	await physics_frame
	await physics_frame
	g.set_physics_process(false)
	g.set_process(false)
	g.equip(0)
	g.start(false,0,true)
	target=g.fighters[1]
	check_waveforms()
	check_melee()
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
