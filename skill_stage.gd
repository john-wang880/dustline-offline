extends RefCounted

# Every track is silent and read-only with respect to gameplay. Advance in
# simulation time so a pause, slow hit or replay holds the same pose as the
# action that created it. The match owns every instance, including trails.
const Lights=preload("res://skill_fx.gd")
const UP=Vector3.UP
var tracks={}
var plate=null
var net=null

func clear():
	for node in tracks: node.queue_free()
	tracks.clear()
	plate=null
	net=null

func add(g,key:String,at:Vector3,seconds:float,axis:Vector3=Vector3.FORWARD,options:Dictionary={},actor=null):
	var node=Lights.new()
	if not node.setup(key,options):
		node.free()
		return null
	g.add_child(node)
	node.place(at,axis)
	tracks[node]={"start":g.clock,"life":seconds,"who":actor,"form":actor._form if actor else -1,"axis":axis}
	return node

func evolve(g,f):
	var height=2.28 if f.alpha else 1.98
	var shade=Color("ffc375") if f.infected else Color("ffedb8")
	add(g,"evolve",f.position,.83,Vector3.FORWARD,{"height":height,"tint":shade,"opacity":.94 if f==g.player else .78},f)

func rush(g,f):
	if f.alpha:
		var options={"height":2.3,"radius":1.01,"opacity":.73 if f!=g.player else .51}
		add(g,"ward",f.position,f.guard_time,Vector3.FORWARD,options,f)
	else:
		add(g,"whirl",f.position,.68,Vector3.FORWARD,{"height":2.13,"radius":.91},f)

func beam(g,point:Vector3,dir:Vector3,lengths:Vector2):
	if lengths==Vector2.ZERO: return
	var options={"spacing":.364,"lengths":lengths,"radius":.041,"tint":Color("d4e8ff")}
	add(g,"beam",point-UP*.083,.255,dir,options)

func arrive(g,origin:Vector3,target:Vector3,healed:bool):
	add(g,"gate_out",origin,.72,Vector3.FORWARD,{"radius":1.04,"aid":false})
	add(g,"gate_in",target,.85,Vector3.FORWARD,{"radius":1.04,"aid":healed})

func _drop(node):
	if node==plate: plate=null
	if node==net: net=null
	tracks.erase(node)
	node.queue_free()

func _plate(g,node,time):
	var aim=Basis.from_euler(Vector3(g.pitch,g.yaw,0.))
	node.global_transform=Transform3D(aim*Basis(UP,PI),g._eye()-aim.y*1.64)
	# The edge remains raised until the player stows it. Only play the
	# ripple after a hit that actually met the directional block test.
	var progress=minf(.14,time/.19*.14)
	if time>=.19: progress=.16+.65*fposmod((time-.19)*.71,1.)
	var hit=g.strain.reflect
	if hit>0.: progress=.18+.64*(1.-clampf(hit/.149,0.,1.))
	node.seek(progress)
	node.block_flash(g.strain.contact,hit>0.)

func tick(g):
	var s=g.strain
	var p=g.player
	if s.plate and not plate and p.respawn<=0.:
		plate=add(g,"block",p.position,INF,Vector3.FORWARD,{"distance":.89,"opacity":.78},p)
	var flying=is_instance_valid(s.bolt) and not s.bolt.is_queued_for_deletion()
	if flying and not net:
		net=add(g,"snare",s.bolt.position,s.REACH/s.SPEED+.05,s.direction,{"radius":.385,"travel":0.},p)
	for node in tracks.keys():
		var track=tracks[node]
		var age=g.clock-track.start
		var f=track.who
		if age>=track.life or (track.form>=0 and (not is_instance_valid(f) or f._form!=track.form or f.respawn>0.)):
			_drop(node)
			continue
		if node==plate:
			if s.plate: _plate(g,node,age)
			else: _drop(node)
			continue
		if node==net:
			if not flying:
				_drop(node)
				continue
			node.visible=s.bolt.visible
			node.place(s.bolt.position,s.direction)
			node.seek(minf(.52,age/.29))
			continue
		var u=age/track.life
		if f:
			if node.key=="ward":
				if f.guard_time<=0.:
					_drop(node)
					continue
				var fade=minf(.22,track.life*.17)
				u=.14+.7*clampf((age-fade)/(track.life-2.*fade),0.,1.)
				if age<fade: u=.14*age/fade
				elif f.guard_time<fade: u=1.-.16*f.guard_time/fade
			node.visible=not f.hidden_from(p)
			node.place(f.position,track.axis)
		node.seek(u)
