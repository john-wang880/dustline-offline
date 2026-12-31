extends RefCounted

# Slot zero is the only mother. The other starters are regular mutants.
const STARTERS=6
var booked=[]
var previous=[]
var recent=[]

func choose(g):
	if g.initial_team==1 or (g.initial_team==2 and randf()<1./g.fighters.size()):
		return [g.player]
	var winner
	var best=-INF
	for f in g.fighters:
		if f==g.player: continue
		var score=randf()*10.
		if f.id in previous: score-=2.4
		if f.position.distance_to(g.player.position)<3.8: score-=13.
		if score>best:
			best=score
			winner=f
	return [winner] if winner!=null else [g.player]

# Reserve by roster ID before players move. Only reveal on expiry of the
# countdown. A prior round's actor must never be kept alive by this object.
func reserve(g):
	recent.clear()
	booked.clear()
	if g.practice or g.duel or g.final_start.active: return
	var mother=choose(g)[0]
	booked.append(mother.id)
	var candidates=[]
	for actor in g.fighters:
		if actor==mother or (actor==g.player and g.initial_team==0): continue
		candidates.append(actor.id)
	candidates.shuffle()
	# Leave at least one survivor in reduced test rosters.
	var extra=mini(STARTERS-1,mini(candidates.size(),maxi(0,g.fighters.size()-2)))
	booked.append_array(candidates.slice(0,extra))

func begin(g,skill_trial=false):
	if booked.is_empty(): return
	previous=booked.slice(0,1) if skill_trial else booked.duplicate()
	booked.clear()
	# Apply all roles before spacing out the five newcomers. A starting
	# conversion must never score a claw, grant serum or raise attack power.
	for actor in g.fighters:
		if actor.id in previous:
			actor.change(true,actor.id==previous[0])
	for actor in g.fighters:
		if not actor.id in previous: continue
		if actor!=g.player and not actor.alpha:
			for other in g.fighters:
				if not other.infected and actor.position.distance_squared_to(other.position)<3.8*3.8:
					actor.position=g.spawn_for(actor)
					break
		g.skill_stage.evolve(g,actor)
	g.sfx.play("roar")
	var line="变异爆发   1 名母体 + 5 名变异体"
	if g.player.alpha: line="你是母体   按 F 开盾减伤 50%"
	elif g.player.infected: line="你是变异体   按 F 发动技能"
	g.tell(line,2.1)

var region=RID()
var pads=[]

func ground_pads(g,base):
	# Add clear street positions. A pad needs a level footprint, a
	# navigable approach and free space for a standing player. Cache by
	# region RID so rebuilt arenas never inherit another map's positions.
	var map_rid=g.map.region.get_rid()
	if map_rid==region: return pads
	var nav=g.get_world_3d().navigation_map
	if NavigationServer3D.map_get_iteration_id(nav)==0: return []
	if NavigationServer3D.map_get_closest_point_owner(nav,base[0])!=map_rid: return []
	pads=[]
	var space=g.get_world_3d().direct_space_state
	var test=PhysicsShapeQueryParameters3D.new()
	test.shape=CylinderShape3D.new()
	test.shape.height=1.98
	test.shape.radius=.52
	test.collision_mask=1
	var up=Vector3.UP
	for iz in range(-6,7):
		for ix in range(-6,7):
			var sample=Vector3(ix*6.1,.1,iz*6.1)
			var near=NavigationServer3D.map_get_closest_point(nav,sample)
			if near.distance_squared_to(sample)>1.6: continue
			var floor_hit=g.ray(near+up*.65,near-up*.9)
			if not floor_hit or floor_hit.normal.y<.99: continue
			var pos=floor_hit.position
			var balanced=true
			for step in [Vector3.LEFT,Vector3.RIGHT,Vector3.FORWARD,Vector3.BACK]:
				var edge=pos+step*.52
				if g.clear(edge+up*.08,edge-up*.08):
					balanced=false
					break
			if not balanced: continue
			test.transform=Transform3D(Basis.IDENTITY,pos+up*1.02)
			if not space.intersect_shape(test,1).is_empty(): continue
			for other in base:
				if other.distance_squared_to(pos)<5.:
					balanced=false
					break
			if balanced: pads.append(pos)
	region=map_rid
	return pads

# Camera direction after a random return. Only inspect solid scenery.
# A thin gap can see a long way without admitting a player, so score
# clearance at walking height and across both shoulders as well.
const SECTORS=24
const STEP=TAU/SECTORS
static func departure(g,eye:Vector3)->float:
	var inward=atan2(eye.x,eye.z)
	var knee=eye-Vector3.UP*.96
	var paths=PackedFloat32Array()
	var views=PackedFloat32Array()
	for i in SECTORS:
		var d=Vector3.FORWARD.rotated(Vector3.UP,inward+STEP*i)
		var view=g.ray(eye,eye+d*16.)
		var foot=g.ray(knee,knee+d*7.)
		views.append(eye.distance_to(view.position) if view else 16.)
		paths.append(minf(views[i],knee.distance_to(foot.position) if foot else 7.))
	var best=-INF
	var result=inward
	for i in SECTORS:
		var turn=STEP*i
		var width=minf(paths[i-1],paths[(i+1)%SECTORS])
		var score=paths[i]+.47*views[i]+1.45*minf(3.8,width)+2.95*cos(turn)
		if views[i]<4. or paths[i]<2.35: score-=11.
		if score>best:
			best=score
			result=inward+turn
	return wrapf(result,-PI,PI)

func spawn(g,actor,points,as_human=false):
	# Draw within the safest band with extra weight for cover. Avoid the previous
	# two spawn pads when possible, including on resurrection by serum.
	var best=-1
	var choices=[]
	for pos in points:
		var nearest=INF
		var occupied=false
		var exposed=false
		for o in g.fighters:
			if o==actor or o.respawn>0.: continue
			var d=o.position.distance_to(pos)
			if d<1.76: occupied=true
			if o.infected!=as_human: continue
			nearest=minf(nearest,d)
			if d>28. or exposed: continue
			exposed=g.clear(o.position+Vector3.UP*(1.45-o.tuck_ratio*.34),pos+Vector3.UP*1.24)
		var hazard=false
		for area in g.ordnance.clouds:
			if area.kind!="smoke" and area.pos.distance_to(pos)<area.r+1.1:
				hazard=true
				break
		var band=(0 if occupied else 64)+(0 if hazard else 32)
		band+=16 if nearest>=6. else (8 if nearest>=3.85 else 0)
		if pos.distance_squared_to(actor.position)>9.: band+=4
		if points.size()>2 and not pos in recent: band+=2
		if not exposed and (points.size()<=3 or nearest<6.): band+=1
		if band>best:
			choices.clear()
			best=band
		if band==best and not pos in choices:
			choices.append(pos)
			if not exposed:
				choices.append(pos)
				choices.append(pos)
	var next=choices.pick_random()
	recent.push_front(next)
	if recent.size()>2: recent.pop_back()
	return next+Vector3.UP*.08

# Signal a nearby respawn at its new location. Occlusion suppresses the
# attack cue and the geometry is depth tested. No gameplay RNG is consumed.
func reform(g,actor):
	var cue=g.steps.placement(g,actor)
	if cue.x>.028 and g.player.respawn<=0.:
		var volume=.63*pow(cue.x,.56)
		if g.player.infected: volume*=.44
		if g.clock-g.slash_time<.32: volume*=.31
		g.sfx.play("reform",volume,cue.y,cue.z*(.91 if actor.alpha else 1.04))
	if g.player.position.distance_squared_to(actor.position)>24.*24.: return
	var shard=BoxMesh.new()
	shard.size=Vector3(.034,.162,.034)
	for i in 12:
		var v=Vector3.FORWARD.rotated(Vector3.UP,TAU*i/12.)
		var piece=g._visual(shard,actor.position+v*.63+Vector3.UP*.11,Color("8ddeff") if i%3 else Color("def6ff"))
		var vel=-v*.88+Vector3.UP*(4.17+.45*(i%4))
		g.FX.append({"node":piece,"vel":vel,"end":g.clock+.22+.042*(i%4)})
