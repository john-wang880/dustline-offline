extends "res://tests/astral.gd"

# End-to-end matches using normal game inputs, fixed 60 Hz physics,
# real LOS, navigation and weapon tables. No teleport, HP edits or scripted
# kills. Defaults to one live round. Extra arguments follow "--":
# maps (comma separated), roster, tier (0..2), seed index, repetitions,
# mode (both/classic/ultimate), initial team (0..2), one-claw (0..1),
# series length (0/5/7/13), bag index (0..2), starting mutants (1..roster-1).
const FACE=Vector3(1,0,1)
var directions={}
var clicks={}
var last_focus=-1
var guided=0
var sightings=0
var aimed=0
var remedies=0
var hero_at=0
var leg=Vector3.ZERO
var stocked=0
var leg_at=0.
var path=PackedVector3Array()
var waypoint=0
var walked=0.

func tap(key):
	hold(key,true)
	hold(key,false)

func mouse(button,down):
	if clicks.get(button,false)==down: return
	clicks[button]=down
	var ev=InputEventMouseButton.new()
	ev.button_index=button
	ev.pressed=down
	g._input(ev)

func press(key,down):
	if directions.get(key,false)==down:return
	hold(key,down)
	directions[key]=down

func reset_input():
	mouse(MOUSE_BUTTON_LEFT,false)
	mouse(MOUSE_BUTTON_RIGHT,false)
	for key in directions.keys(): press(key,false)

func choose_goal(seek:Vector3):
	var p=g.player
	if g.clock>=leg_at or seek.distance_to(leg)>3.5 or path.is_empty():
		leg_at=g.clock+.73
		leg=seek
		path=NavigationServer3D.map_get_path(g.get_world_3d().navigation_map,p.position,leg,true)
		waypoint=1
	while waypoint<path.size() and ((path[waypoint]-p.position)*FACE).length()<.65:
		waypoint+=1
	return path[waypoint] if waypoint<path.size() else seek

func navigate(step):
	var p=g.player
	if p.respawn>0. or g.cure_time>0.:
		reset_input()
		return
	if g.can_evolve():
		tap(KEY_E)
		if p.hero: hero_at=int(g.clock)
	if p.infected and g.serum>0. and g.serum<14.5 and not g.finale:
		tap(KEY_E)
		remedies+=1
		reset_input()
		return
	var victim=null
	var distance=INF
	var seek=Vector3.ZERO
	var proximity=INF
	# Simulate a player returning to the nearest supply lane between bursts.
	var low=not p.infected and not p.hero and g.mag[0]+g.reserve[0]<32
	for f in g.fighters:
		if f.respawn>0. or f.infected==p.infected: continue
		var d=p.position.distance_to(f.position)
		if d<proximity:
			seek=f.position
			proximity=d
		if d>distance or f.protection>.12: continue
		if g.sightline(g._eye(),f.upper(1.32)):
			victim=f
			distance=d
	if low or not g.phased:
		var near=INF
		for b in g.supply:
			if b.delay>0.:continue
			var d=p.position.distance_to(b.pos)
			if d<near:
				near=d
				seek=b.pos
		if not g.phased and near<2.: seek=p.position
	if p.hero and g.blade!="claymore" and g.melee<=0.: tap(KEY_2)
	if p.special<=0. and ((victim and distance<14.) or p.hp<p.max_hp*.6): tap(KEY_F)
	if not p.infected and not p.hero and g.weapon==0 and g.mag[0]+g.reserve[0]==0: tap(KEY_2)
	elif not p.infected and not p.hero and g.weapon!=0 and g.mag[0]>0: tap(KEY_1)
	if g.weapon<2 and g.reload_time<=0. and g.mag[g.weapon]<g.stock[g.weapon]*(.53 if not victim else .01): tap(KEY_R)
	var id=victim.id if victim else -1
	if id!=last_focus: guided=0
	last_focus=id
	var tactic=victim!=null and (not low or distance<7.)
	var point=choose_goal(seek)
	var towards=point-p.position
	var desired=towards
	if tactic:
		guided+=1
		sightings+=1
		desired=victim.upper(1.41+.19*sin(g.clock*5.3))-g._eye()
		desired-=victim.velocity*.082
	var angle=atan2(-desired.x,-desired.z) if desired.length()>.25 else g.yaw
	var slope=atan2(desired.y,(desired*FACE).length()) if tactic else -.08
	angle+=.009*sin(g.clock*7.9)-g.kickback.offset.y*.52
	slope+=.007*sin(g.clock*5.1)-g.kickback.offset.x*.69
	var da=wrapf(angle-g.yaw,-PI,PI)
	g.yaw+=clampf(da*.78,-.37,.37)
	g.pitch+=clampf((slope-g.pitch)*.77,-.21,.21)
	var tracking=tactic and absf(da)<(.074 if g.weapon<2 else .58) and guided>1
	var close=p.infected or p.hero
	if tracking: aimed+=1
	var bash=tracking and close and distance<3.56
	mouse(MOUSE_BUTTON_RIGHT,bash)
	mouse(MOUSE_BUTTON_LEFT,tracking and not close and not low and (step%60<47 or distance<8.) and g.reload_time<=0.)
	var rush=distance>(2.5 if p.hero else 1.45) if close else distance>15.5
	var advance=(towards*FACE).length()>.57
	var sidestep=tactic and not close and distance<15. and distance>2.
	press(KEY_W,rush if tactic else advance)
	press(KEY_S,tactic and distance<(.99 if p.infected else 1.55 if p.hero else 9.))
	press(KEY_A,sidestep and step%234<105)
	press(KEY_D,sidestep and step%234>=126)
	if (advance and p.has_footing() and (p.velocity*FACE).length()<.92 and step%24==0): tap(KEY_SPACE)

var run_id=""
var first_fault=""
var recoveries=0
var slow_ticks=0
var forms=0
var revivals=0
var firings=0
var jumps=0
var previous_human=[]
var previous_dead=[]
var reached=0
var field_samples=0
var in_large_pack=0
var escort_samples=0
var escort_total=0
var assigned_max=0
var min_after_draw=0
var maximum_recoveries=0

func observe_defense():
	# Count actual visible defenders, not only reserved slots. A corridor
	# crossing can temporarily bring several small units within six metres.
	for post in g.fireteam.posts:
		assigned_max=maxi(assigned_max,post.members.size()+int(post.escort))
	for f in g.fighters:
		if f.infected or f.respawn>0. or f.eliminated or f.hero: continue
		var nearby=0
		for mate in g.fighters:
			if mate==f or mate.infected or mate.respawn>0. or mate.eliminated or mate.hero: continue
			if absf(f.position.y-mate.position.y)>1.72 or f.position.distance_squared_to(mate.position)>36.: continue
			if g.clear(f.upper(),mate.upper()): nearby+=1
		if f.id:
			field_samples+=1
			if nearby>=4: in_large_pack+=1
		else:
			escort_samples+=1
			escort_total+=nearby

func invalid(detail:String):
	if first_fault.is_empty():
		first_fault="%s t=%.5f %s"%[run_id,g.clock,detail]
		printerr("FAIL ",first_fault)

func inspect_tick(step:int,chosen:Array):
	if g.fighters.size()!=g.series.size or g.humans+g.mutants+g.out_count!=g.series.size:
		invalid("missing fighters")
	if not is_equal_approx(g.remain,maxf(0.,180.-(step+1)*DT)) or g.phased!=(step>=899):
		invalid("round time or outbreak boundary")
	if step==898 and (g.outbreak.booked!=chosen or g.mutants!=0):
		invalid("carrier assignments before 15 seconds")
	if step==899 and (g.outbreak.previous!=chosen or g.mutants!=chosen.size()):
		invalid("wrong carriers at 15 seconds")
	if g.finale!=(g.ultimate and step>=8099): invalid("final window")
	var p=g.player
	if p.hero and (p.infected or g.weapon!=2 or not g.blade in ["hero_knife","claymore"]): invalid("hero gun")
	if p.infected and not g.weapon in [3,5]: invalid("infected weapon "+str(g.weapon))
	if (g.finale and g.serum>0.) or (not g.ultimate and (g.serum>0. or g.cure_time>0.)): invalid("serum outside its window")
	if g.attack_percent<100 or g.attack_percent>250: invalid("power")
	if g.mag[0]<0 or g.mag[1]<0 or g.reserve[0]<0 or g.reserve[1]<0: invalid("ammunition underflow")
	if p.launched: jumps+=1
	if step%6!=0 and g.state!="end": return
	var people=0
	for f in g.fighters:
		if not f.infected: people+=1
		if f.respawn<=0. and f.hp<=0.: invalid("unrecoverable actor "+str(f.id))
		if not f.position.is_finite() or f.position.y< -3. or not f.velocity.is_finite(): invalid("outside map "+str(f.id))
		if f.hp>f.max_hp+.01 or not is_finite(f.hp): invalid("health limit "+str(f.id))
		if f.alpha and (f.antidote>0. or f.injection>0.): invalid("mother received serum")
		if f.infected and not f.alpha and (f.shield>0. or f.anchored or f.guard_time>0.): invalid("ordinary mutant shield")
		if f.infected and f.stagger>0.:
			slow_ticks+=1
			if f.mobility()<.19999 or f.mobility()>1.0001: invalid("mobility")
		if previous_dead[f.id] and f.respawn<=0.: revivals+=1
		if previous_human[f.id] and f.infected: forms+=1
		if not previous_human[f.id] and not f.infected:
			if f.conversions<=0: invalid("actor returned without using an antidote")
			recoveries+=1
		previous_human[f.id]=not f.infected
		previous_dead[f.id]=f.respawn>0.
	if people!=g.humans: invalid("HUD team count")
	if g.phased:
		var attacks=0
		var bots_used=0
		for f in g.fighters:
			attacks+=f.stats[1]
			if f.id:
				bots_used+=f.conversions
				if f.conversions>f.stats[1]: invalid("bot returned without a personal infection "+str(f.id))
		if g.attack_percent!=mini(250,100+attacks*g.rules.infection_bonus): invalid("meter must only track infections")
		if bots_used>attacks: invalid("AI used more doses than successful infections")
		if g.team_cures!=bots_used+p.conversions: invalid("HUD cure tally")
		if g.mutants!=chosen.size()+attacks-g.team_cures-g.out_count:
			invalid("mutant roster does not balance")
		# The number may shrink only by a deliberate player cure or a
		# permanent melee elimination, never a waiting gun respawn.
		var accounted=g.mutants+g.out_count+p.conversions
		if accounted<chosen.size(): invalid("lost an opening mutant without a player cure or melee kill")
		min_after_draw=mini(min_after_draw,accounted)
		maximum_recoveries=maxi(maximum_recoveries,bots_used)

func play_round():
	last_focus=-1
	field_samples=0
	in_large_pack=0
	escort_samples=0
	escort_total=0
	assigned_max=0
	min_after_draw=g.series.size
	maximum_recoveries=0
	guided=0
	hero_at=0
	remedies=0
	sightings=0
	aimed=0
	stocked=0
	walked=0.
	leg_at=0.
	path.clear()
	recoveries=0
	slow_ticks=0
	forms=0
	revivals=0
	jumps=0
	firings=0
	previous_human.resize(g.series.size)
	previous_human.fill(true)
	previous_dead.resize(g.series.size)
	previous_dead.fill(false)
	var chosen=g.outbreak.booked.duplicate()
	if chosen.size()!=g.rules.opening(g.series.size) or g.phased or g.mutants!=0:
		invalid("choose the requested number of starters at round start")
	if g.initial_team!=2 and (0 in chosen)!=(g.initial_team==1): invalid("starting side")
	var survived=0.
	var p=g.player
	var at_final=-1
	for step in 10801:
		if step%4==0: navigate(step)
		var at=p.position
		var count=g.mag[0]+g.reserve[0]
		g._physics_process(DT)
		inspect_tick(step,chosen)
		if step>=959 and step<8100 and step%90==59: observe_defense()
		if not first_fault.is_empty(): break
		if g.mag[0]+g.reserve[0]>count: stocked+=1
		if p.infected and survived==0.: survived=g.clock
		if step==8099: at_final=g.humans
		walked+=minf(.25,at.distance_to(p.position))
		if g.state=="end": break
		if step%320==0: await process_frame
	reset_input()
	if g.state!="end" or g.human_win!=(g.humans>0) or g.win!=(g.human_win!=p.infected): invalid("match result")
	if not g.series.closed or g.series.humans+g.series.infected!=g.series.number: invalid("score accumulation")
	if g.humans>0 and g.mutants>0 and g.remain!=0.: invalid("clock expired early")
	var total=0
	for f in g.fighters: total+=f.stats[0]
	for n in g.ballistics.actions.values(): firings+=n
	if first_fault.is_empty(): reached+=1
	print("MATCH ",JSON.stringify({"id":run_id,"roster":g.series.size,"starters":chosen.size(),"map":g.arena,"tier":g.series.arsenal,
		"ultimate":g.ultimate,"round":g.series.number,"won":g.win,"seconds":snappedf(g.clock,.01),
		"survived":int(survived),"at135":at_final,"humans":g.humans,"kills":total,"mine":p.stats[0],
		"infected":p.stats[1],"damage":p.stats[2],"hero":hero_at,"injects":remedies,"gains":stocked,
		"aimed":aimed/15.,"walk":int(walked),"shots":firings,"power":g.attack_percent,"jumps":jumps,
		"field":field_samples,"packed":in_large_pack,"escort":escort_total,"player_samples":escort_samples,
		"max_group":assigned_max,"bot_cures":maximum_recoveries,"minimum_accounted":min_after_draw,"cuts":g.out_count,"returns":recoveries,"mutations":forms,"revivals":revivals,"slowSamples":slow_ticks}))

func run():
	g.set_process(false)
	g.set_physics_process(false)
	var args=["harbor","16","1","0","1","ultimate","0","0","0","0","6"]
	var cli=OS.get_cmdline_user_args()
	for i in mini(args.size(),cli.size()): args[i]=cli[i]
	var maps=args[0].split(",")
	g.series.size=int(args[1])
	g.series.arsenal=int(args[2])
	g.initial_team=int(args[6])
	g.lethal_claws=int(args[7])==1
	var length=int(args[8])
	if length>0: g.series.length=length
	g.equip(int(args[9]))
	g.rules.starters=int(args[10])
	if g.rules.starters!=g.rules.opening(g.series.size):
		printerr("FAIL invalid initial count ",args[10])
		quit(2)
		return
	if not g.series.size in g.series.SIZES or not g.series.arsenal in [0,1,2] or not length in [0,5,7,13] or not args[5] in ["both","classic","ultimate"]:
		printerr("FAIL invalid match options ",args)
		quit(2)
		return
	for arena in maps:
		if not arena in g.MAPS:
			printerr("FAIL unknown arena ",arena)
			quit(2)
			return
		g.select_arena(arena)
		await _sync_navigation()
		for i in range(int(args[3]),int(args[3])+int(args[4])):
			g.ultimate=(args[5]=="ultimate" or (args[5]=="both" and i%2==0))
			g.outbreak.previous.clear()
			seed(870+i)
			g.ballistics.rng.seed=17788+i
			g.start()
			for game_number in maxi(1,length):
				await physics_frame
				run_id="%s/%s/%d/%d/%d/%d/%d/%d"%[arena,"ultimate" if g.ultimate else "classic",g.series.arsenal,g.series.size,i,game_number+1,g.initial_team,int(g.lethal_claws)]
				if g.series.number!=game_number+1: invalid("progression")
				await play_round()
				if not first_fault.is_empty():
					g.go_menu()
					quit(1)
					return
				if game_number+1<length:
					if game_number%2==0:
						for tick_index in 300: g._physics_process(DT)
					else: tap(KEY_ENTER)
				elif length>0 and g.series.has_next(): invalid("extra round")
			g.go_menu()
			await physics_frame
	check(first_fault.is_empty() and reached==maps.size()*int(args[4])*maxi(length,1),"completed %d matches"%reached)
	quit(1 if failures else 0)
