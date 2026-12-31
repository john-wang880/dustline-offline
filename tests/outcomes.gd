extends "res://tests/astral.gd"

# Drive the real timer and end-of-round transition. The local player's
# personal jingle can be different from the winning team announcement.
func _finish(human:bool,ultimate:bool,closing:bool):
	g.ultimate=ultimate
	g.initial_team=0
	g.series.length=5
	g.start()
	if closing:
		g.series.number=5
		g.series.humans=1 if human else 3
		g.series.infected=4-g.series.humans
	g.phased=true
	if human:
		g.player.change(true,true)
		g.remain=DT
	else:
		for f in g.fighters: f.change(true,f.id==1)
	g._physics_process(DT)
	var expected=not human if closing else human
	check(g.state=="end" and g.series.closed and g.human_win==human,"round transition")
	check(g.series.winning_side(g)==expected and g.series.has_next()!=closing,"series result precedence")
	check(g.sfx.pending_result==g.sfx.RESULT_CALLS[int(expected)],"speech follows the same winner as the board")
	var old=g.sfx.pending_result
	g.sfx._process(.29)
	check(g.sfx.pending_result==old,"allow the end chime to hit first")
	g.sfx._process(.21)
	check(not g.sfx.pending_result and g.sfx._caller.stream==old,"deliver one result")
	if not closing:
		g.sfx.outcome(expected)
		g.next_round()
		check(not g.sfx.pending_result and g.series.number==2,"no stale voice in next round")
	g.go_menu()

func run():
	g.set_process(false)
	g.set_physics_process(false)
	var audio=g.sfx
	audio.set_process(false)
	audio.calls_enabled=true
	for clip in audio.RESULT_CALLS:
		check(clip.get_length()>1.4 and clip.get_length()<2.1,"round announcement fits break")
	check(audio.RESULT_CALLS[0]!=audio.RESULT_CALLS[1],"distinct lines")
	for ultimate in [false,true]:
		for human in [false,true]:
			for closing in [false,true]: _finish(human,ultimate,closing)
	audio.announce(10,"斩杀")
	audio.outcome(false)
	audio.pause_match(true)
	audio._process(3.)
	check(audio.pending_call and audio.pending_result,"pause preserves both lines")
	audio.pause_match(false)
	audio._process(.55)
	check(not audio.pending_call and audio._caller.stream==audio.CALLS[10] and audio.pending_result,"final multi-kill speaks first")
	audio._process(.085)
	check(audio.pending_result!=null,"gap between lines")
	audio._process(.12)
	check(not audio.pending_result and audio._caller.stream==audio.RESULT_CALLS[0],"then the mutant win")
	audio.announce(2,"爆头")
	audio.outcome(true)
	audio.calls_enabled=false
	check(not audio.pending_call and not audio.pending_result,"muting clears both queues")
	audio.outcome(false)
	check(not audio.pending_result,"victory respects voice switch")
	audio.calls_enabled=true
	audio.outcome(true)
	audio.clear_match()
	check(not audio.pending_result,"menu clears speech")
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
