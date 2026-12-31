extends "res://tests/arsenal16.gd"

const Mother=preload("res://mother_tags.gd")
const UP=Vector3.UP
func _strike(id:String,side:float,height:float,leader=false,gap=1.74):
	primary.change(true,leader)
	ready_for(id)
	reset(primary,gap,75000.)
	primary.position.x+=side
	rear.position.x+=10.
	g.pitch=atan2(height*(1.13 if leader else 1.)-1.59,Vector2(side,gap).length())
	g.hit_crit=false
	tap(R)
	advance(44 if id.begins_with("C") else contact_ticks(id)+1)
	return [primary.hp<75000.,g.hit_crit]

func hit_zones():
	for id in ["C002","A080","B006"]:
		for leader in [false,true]:
			var tag="%s mother %d "%[id,int(leader)]
			check(_strike(id,.02,1.37,leader)==[true,true],tag+"low neck")
			check(_strike(id,.02,2.10,leader)==[true,true],tag+"upper head")
			check(_strike(id,.02,1.22,leader)==[true,false],tag+"torso")
			check(_strike(id,.69,1.61,leader)==[true,true],tag+"grazing head")
			check(_strike(id,.05,1.62,leader,6.)==[false,false],tag+"no reach increase")
	check(_strike("A080",.77,1.64)==[true,true],"stock extra tolerance")
	check(_strike("B006",1.12,1.64)==[true,true],"wide head contact")
	check(_strike("A080",1.12,1.64)==[false,false],"stock width unchanged")
	var bayonets=0
	for id in Kit.ENTRIES:
		if Kit.ALT.get(id)!="bayonet": continue
		bayonets+=1
		check(_strike(id,0.,1.61,false,4.13)==[true,true],id+" extended point")
		check(_strike(id,.99,1.22,false,3.94)==[true,false],id+" lateral chest")
		check(_strike(id,-1.12,1.61,true,3.89)==[true,true],id+" lateral mother")
		check(_strike(id,1.26,1.61,false,3.)==[true,true],id+" wider head graze")
		check(_strike(id,1.36,1.61,false,3.)==[false,false],id+" lateral miss")
		check(_strike(id,0.,1.26,false,2.9)==[true,true],id+" neck")
		check(_strike(id,0.,2.40,false,2.9)==[true,true],id+" high head")
		check(_strike(id,0.,2.50,false,2.9)!=[true,true],id+" above head")
		check(_strike(id,.01,1.60,false,4.23)==[false,false],id+" beyond tip")
	check(bayonets==15,"full bayonet selection")
	check(_strike("A080",.01,1.62,false,2.35)==[false,false],"stock reach unchanged")
	var wall=StaticBody3D.new()
	wall.collision_layer=1
	var box=CollisionShape3D.new()
	box.shape=BoxShape3D.new()
	box.shape.size=Vector3(4,5,.11)
	wall.add_child(box)
	g.add_child(wall)
	wall.position=home+Vector3.FORWARD+UP
	await physics_frame
	await physics_frame
	for id in ["C002","A080","B006"]: check(_strike(id,.2,1.65)==[false,false],"solid cover "+id)
	check(_strike("A127",.93,1.56,false,3.84)==[false,false],"long reach does not bypass cover")
	primary.change(true,true)
	reset(primary,3.2)
	g._camera(0.)
	check(Mother.projected(g,primary,g.hud.size,false)==null,"maternal tags obey real walls")
	wall.queue_free()
	await physics_frame
	await physics_frame

func roles():
	g.pitch=0.
	g.yaw=0.
	g._camera(0.)
	for ultimate in [false,true]:
		g.ultimate=ultimate
		g.finale=ultimate
		for leader in [false,true]:
			primary.change(true,leader,ultimate)
			primary.position=home+Vector3.FORWARD*4.4
			primary._recover(20.)
			var mark=Mother.projected(g,primary,g.hud.size,false)
			check((mark!=null)==leader,"only mother has an overhead tag "+str(leader))
			if leader: check(Mother.tag(primary)==("终极母体" if ultimate else "母体"),"correct mother label")
			else:
				primary.shield=110.
				primary.rush()
				check(not primary.anchored and primary.shield==0. and primary.guard_time==0. and primary.hp==3000.,"runner shield stays off")
			var before=primary.hp+primary.shield
			g.strike(g.player,primary,50.,false,"A002")
			check(is_equal_approx(primary.hp+primary.shield,before-50.),"immediately vulnerable")
	g.finale=false
	g.ultimate=true
	g.player.change(true)
	g._camera(0.)
	check(Mother.projected(g,primary,g.hud.size,false)!=null,"teammates see title too")
	g.player.change(false)
	g.player.protection=0.

func bodies():
	var p=g.player
	for id in ["A080","B006","C002","hero_cut"]:
		var source=id if id in ["C002","hero_cut"] else "mounted"
		primary.change(true,id=="C002")
		reset(primary,2.)
		primary.position.y+=1.6
		primary.draw_actor(g.clock)
		var start=primary.position
		if id=="hero_cut": rear.change(false,true,true)
		g.strike(rear if id=="hero_cut" else p,primary,1e6,false,source,Vector3.ZERO,id)
		check(primary.eliminated and primary.collision_layer==0 and primary._blade_impact>0.,"defeated without collider "+id)
		for i in 64:
			primary.tick(DT)
			primary.draw_actor(g.clock+i*DT)
		var mesh=primary.model
		var final_pose=mesh._skeleton.transform
		check(primary.visible and primary._resting and primary.position==start and absf(mesh.global_position.y)<.08,"settles visibly on floor "+id)
		check(Mother.projected(g,primary,g.hud.size,false)==null,"fallen bodies have no tag "+id)
		primary.tick(140.)
		primary.draw_actor(g.clock+140.)
		check(primary.visible and primary.hp==0. and primary.respawn>0. and mesh._skeleton.transform==final_pose,"static for remainder "+id)
		check(g.ballistics._contacts(g,home+UP,home+UP+Vector3.FORWARD*4.).is_empty(),"no corpse bullet hit "+id)
	# Resting on stairs after an airborne hit should follow the actual
	# slope. Do not leave an upright body hovering at the impact point.
	var slopes=0
	for ramp in g.map.body.get_children():
		if not ramp.has_meta("ramp"): continue
		var d=ramp.get_meta("ramp")
		var pos=ramp.global_transform*Vector3(0.,d.y*.5,0.)
		var ground=g.ray(pos+UP*.7,pos-UP*.7)
		if not ground or ground.normal.y>.99: continue
		primary.change(true)
		primary.position=ground.position+UP*1.5
		primary.rotation.y=.47+slopes*.54
		primary.draw_actor(g.clock)
		g.strike(p,primary,1e6,false,"C003")
		for i in 60:
			primary.tick(DT)
			primary.draw_actor(g.clock+i*DT)
		check(primary._resting and primary.model.global_position.distance_to(ground.position)<.025,"land on slope "+str(slopes))
		check(primary.model.global_basis.y.normalized().dot(ground.normal)>.99,"settle with slope "+str(slopes))
		slopes+=1
	check(slopes>=3,"several sloped surfaces")
	primary.change(true)
	reset(primary,2.,3000.)
	check(not primary._resting and primary.collision_layer==2 and primary.model.position.is_zero_approx(),"fresh body on new round")
	g.strike(p,primary,4500.,false,"A022")
	primary.tick(1.5)
	primary.draw_actor(g.clock+1.5)
	check(not primary.visible and not primary.eliminated,"gun victim fades")
	primary.tick(2.5)
	check(primary.visible and primary.respawn==0. and primary.hp==3000.,"gun victim respawns without stacking HP")
	p.change(true)
	g.strike(rear,p,1e6,false,"hero_cut")
	p.tick(8.)
	g._process(DT)
	check(p.model and p._resting and p.visible,"observer sees their own resting body")
	p.change(false)
	check(not p.model and not p.eliminated,"no local body leaking into first-person view")

func run():
	await physics_frame
	g.set_process(false)
	g.set_physics_process(false)
	g.change_map(true)
	g.ultimate=true
	g.start()
	await physics_frame
	g.phased=true
	g.countdown=0.
	g.motion=false
	seed(103)
	all=g.fighters.duplicate()
	primary=all[1]
	rear=all[2]
	rear.change(true)
	g.fighters=[g.player,primary,rear]
	await hit_zones()
	var readout=preload("res://equipment_hud.gd")
	for mode in [true,false]:
		primary.change(true)
		ready_for("A127")
		reset(primary,3.78,3000.)
		g.pitch=0.
		if mode:
			tap(R)
			advance(contact_ticks("A127")+1)
			check(primary.eliminated and g.feed[0].action=="斩杀" and readout.kill_label(g.feed[0])=="刺刀爆头","kill card and execution both present")
			g.equip(1)
			check(readout.kill_label(g.feed[0])=="刺刀爆头","stowed weapon does not rename card")
		else:
			rear.change(false)
			rear.gun="A127"
			g.strike(rear,primary,3018.,true,"mounted",Vector3.ZERO,"A127")
			check(readout.kill_label(g.reports[0])=="刺刀爆头","teammate bayonet headshot")
			primary.change(true)
			g.strike(rear,primary,9999.,true,"A127")
			check(readout.kill_label(g.reports[0])=="爆头","bullet from same gun is never a bayonet")
			rear.change(true)
	roles()
	bodies()
	g.fighters=all
	g.go_menu()
	print(checks," checks, ",failures," failures")
	quit(1 if failures else 0)
