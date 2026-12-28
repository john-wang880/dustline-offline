extends RefCounted

# The first pair can be drawn from any part of the formation. Favour two
# fronts and avoid turning the soldier on top of a human player when possible.
var previous=[]
var recent=[]

func choose(g):
	var selected=[]
	if g.initial_team==1 or (g.initial_team==2 and randf()<2./g.fighters.size()):
		selected.append(g.player)
	while selected.size()<2:
		var winner
		var best=-INF
		for f in g.fighters:
			if f==g.player or f in selected: continue
			var score=randf()*10.
			if f.id in previous: score-=2.4
			if not g.player in selected and f.position.distance_to(g.player.position)<3.8: score-=13.
			if not selected.is_empty():
				var separation=f.position.distance_to(selected[0].position)
				score+=minf(19.,separation)*.26
				if separation<7.: score-=16.
			if score>best:
				best=score
				winner=f
		if winner==null: break
		selected.append(winner)
	return selected

func begin(g):
	recent.clear()
	var chosen=choose(g)
	previous=[]
	for actor in chosen:
		previous.append(actor.id)
		actor.change(true,true)
	g.sfx.play("roar")
	g.tell("你是母体   按 F 加速追击" if g.player.alpha else "变异爆发   守住阵地",2.1)

func spawn(g,actor,points):
	var best=-INF
	var next=points.front()
	for pos in points:
		var nearest=INF
		var occupied=false
		var sight=0.
		for o in g.fighters:
			if o==actor or o.respawn>0.: continue
			var d=o.position.distance_to(pos)
			if d<1.76: occupied=true
			if o.infected: continue
			nearest=minf(nearest,d)
			if d>28.: continue
			var eyes=o.position+Vector3.UP*(1.45-o.tuck_ratio*.34)
			if g.clear(eyes,pos+Vector3.UP*1.24):
				sight+=1.37 if d<18. else 1.
		var score=minf(nearest,14.)-minf(3.,sight)*4.5+randf()*3.9
		if nearest<6.: score-=35.
		if pos in recent: score-=5.
		for area in g.ordnance.clouds:
			if area.kind!="smoke" and area.pos.distance_to(pos)<area.r+1.1:
				score-=32.
				break
		if occupied: score-=160.
		if score>best:
			best=score
			next=pos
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
