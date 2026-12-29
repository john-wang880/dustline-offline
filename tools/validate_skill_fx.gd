extends SceneTree
# Portable smoke and measurement test. Requires skill_fx.gd, its packet,
# and the same model_bank.gd as the game. Extra arguments are optional.
const Fx = preload("res://skill_fx.gd")
const WINDOWS = {
	"whirl":[450,459,476,2], "howl":[502,517,533,3], "snare":[474,484,493,1],
	"block":[501,513,529,4], "gate_out":[443,466,486,3], "gate_in":[448,466,489,3],
	"ward":[498,507,529,3], "evolve":[498,514,537,3], "beam":[584,596,613,6]
}
var holder: Node3D
var checks = 0
var errors = 0
var samples = 0
var max_endpoint_error = 0.
var max_centre_error = 0.
var log_file: FileAccess
var id = ""
var cover = {}
var active_nodes = 0

func _initialize():
	call_deferred("_run")

func verify(ok: bool, reason: String):
	checks += 1
	if ok: return
	errors += 1
	if errors < 20: print("FAIL ",id," ",reason)

func _run():
	holder=Node3D.new()
	root.add_child(holder)
	holder.position=Vector3(1.3,-.2,1.85)
	holder.rotation=Vector3(.17,.65,-.03)
	if OS.get_cmdline_user_args().size():
		log_file=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
		if not log_file:
			printerr("Cannot write bounds CSV")
			quit(2)
			return
		log_file.store_line("key,frame,start,end,nodes,triangles,xmin,ymin,zmin,xmax,ymax,zmax")
	for key in WINDOWS:
		verify(Fx.preload_effect(key),"missing "+key)
	if errors:
		quit(1)
		return
	verify(Fx.Bank.directory("skill_fx").keys.size()==31,"unexpected packet entries")
	var locked = Fx.new()
	verify(not locked.setup("invalid"),"unknown effect")
	verify(Fx.spawn(holder,"none",Vector3.ZERO)==null,"invalid spawn")
	locked.free()
	for key in Fx.KEYS:
		id=key
		await _manual()
	for key in ["ward","block"]:
		id=key
		_hold()
	id="beam"
	_parallel()
	id="options"
	_options()
	id="spawn"
	var count=holder.get_child_count()
	var automatic=Fx.spawn(holder,"howl",Vector3.ZERO,Vector3.FORWARD,.002,{"radius":1.65})
	verify(automatic!=null and automatic.is_processing(),"inactive spawn")
	for i in 20:
		await process_frame
		if not is_instance_valid(automatic): break
	verify(not is_instance_valid(automatic) and holder.get_child_count()==count,"spawn leak")
	verify(Fx._meshes.size()==22 and Fx._takes.size()==9,"shared resources")
	verify(cover.size()==28,"unseen track")
	print("keys=",Fx._takes.size()," shared_meshes=",Fx._meshes.size()," tracks=",cover.size()," samples=",samples)
	print("max_muzzle_error_mm=",max_centre_error*1000.," max_tip_error_mm=",max_endpoint_error*1000.)
	print("checks=",checks," failures=",errors)
	if log_file: log_file.close()
	quit(0 if errors==0 else 1)

func _shown(node):
	var total=0
	for p in node._pieces:
		if p[0].visible: total+=1
	return total

func _manual():
	var entry=WINDOWS[id]
	var at=Vector3(-2.6,.5,3.0)
	var fx=Fx.new()
	var status=fx.setup(id,{"hold":false})
	verify(status,"setup")
	if not status:
		fx.free()
		return
	fx.place(at,Vector3.BACK)
	var peak=inverse_lerp(entry[0],entry[2],entry[1])
	fx.seek(peak)
	holder.add_child(fx)
	await process_frame
	await process_frame
	verify(fx.global_position.distance_to(at)<.0001,"pre-tree global placement")
	verify(not fx.is_processing() and absf(fx.phase-peak)<.00001,"manual advanced")
	verify(fx._meta.first==entry[0] and fx._meta.last==entry[2] and fx._meta.peak==entry[1],"clip")
	verify(fx._pieces.size()==entry[3],"layers")
	verify(absf(fx.frame-entry[1])<.00001,"inspection frame")
	var again=Fx.new()
	holder.add_child(again)
	verify(again.setup(id),"second setup")
	for i in fx._pieces.size():
		var node=fx._pieces[i][0]
		verify(node is MeshInstance3D and node.skin==null,"unexpected geometry")
		verify(node.mesh==again._pieces[i][0].mesh,"mesh not shared")
		verify(node.material_override==again._pieces[i][0].material_override,"material not shared")
		var arrays=node.mesh.surface_get_arrays(0)
		verify(arrays[Mesh.ARRAY_BONES]==null and arrays[Mesh.ARRAY_WEIGHTS]==null,"skinning found")
		verify(node.mesh.get_surface_count()==1,"extra surface")
	var opts={"tint":Color("8cfbdd"),"opacity":.7,"impact":false,"aid":false}
	verify(again.setup(id,opts),"reconfigure")
	verify(again._pieces[0][0].material_override!=fx._pieces[0][0].material_override,"custom tint leak")
	if id=="block": verify(again._pieces.size()==1,"impact opt-out")
	if id in ["gate_in","gate_out"]: verify(again._pieces.size()==2,"aid opt-out")
	again.free()
	var bounds=_bounds(fx)
	print(id," f",fx.frame," window=",entry[0],"-",entry[2]," size=",bounds.size," low=",bounds.position.y)
	if id=="block":
		verify(absf(bounds.position.y-.29)<.005,"shield clearance")
	if id=="ward":
		verify(absf(bounds.size.y-1.895)<.025,"ward height")
	var previous=-1.
	var steps=int((entry[2]-entry[0])*4)
	var visible_max=0
	for i in range(steps+1):
		fx.seek(float(i)/steps)
		samples+=1
		verify(fx.frame>=previous,"time reversed")
		previous=fx.frame
		if i in [0,steps]: verify(_shown(fx)==0,"visible endpoint")
		visible_max=maxi(visible_max,_shown(fx))
		for j in fx._pieces.size():
			var item=fx._pieces[j][0]
			if not item.visible: continue
			cover[id+"/"+str(j)]=true
			verify(item.global_transform.is_finite(),"nonfinite")
			verify(item.transform.basis.determinant()>0.,"degenerate")
	verify(visible_max>0,"empty effect")
	fx.seek(-1.)
	verify(fx.phase==0. and _shown(fx)==0,"negative input")
	fx.seek(2.)
	verify(fx.phase==1. and _shown(fx)==0,"large input")
	fx.place(at,Vector3(0.,.6,-1.))
	if id not in ["beam","snare"]:
		verify(absf(fx.global_transform.basis.y.y-1.)<.0001,"tilted ground")
	fx.free()

func _bounds(fx) -> AABB:
	var low=Vector3.INF
	var high=-Vector3.INF
	var triangles=0
	for p in fx._pieces:
		var model:MeshInstance3D=p[0]
		if not model.visible: continue
		var mesh=model.mesh
		var points:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		points=model.transform*points
		triangles+=mesh.surface_get_array_index_len(0)/3
		for pos in points:
			low=low.min(pos)
			high=high.max(pos)
	if log_file:
		log_file.store_line("%s,%.2f,%d,%d,%d,%d,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f"%[fx.key,fx.frame,fx._meta.first,fx._meta.last,_shown(fx),triangles,low.x,low.y,low.z,high.x,high.y,high.z])
	return AABB(low,high-low)

func _hold():
	var fx=Fx.new()
	holder.add_child(fx)
	verify(fx.setup(id),"hold setup")
	var last=-1.
	for j in range(101):
		fx.seek(j*.01)
		verify(fx.frame>=last,"hold reversed")
		last=fx.frame
		if j==14: verify(absf(fx.frame-fx._meta.hold[0])<.00001,"open timing")
		if j==84: verify(absf(fx.frame-fx._meta.hold[1])<.00001,"close timing")
		if j>=14 and j<=84: verify(fx._pieces[0][0].visible,"missing held body")
	verify(fx.setup(id,{"height":2.05,"radius":.85,"crouch":1.,"hold":false}),"size setup")
	fx.seek(inverse_lerp(fx._meta.first,fx._meta.last,fx._meta.peak))
	var bb=_bounds(fx)
	if id=="block":
		verify(absf(bb.position.y-.04*2.05/1.85)<.01,"crouch")
		verify(absf(bb.size.x-1.70)<.01,"shield target width")
	else:
		verify(absf(bb.size.y-1.895*2.05/1.85)<.03,"scaled ward")
	fx.free()

func _parallel():
	var fx=Fx.new()
	holder.add_child(fx)
	verify(fx.setup("beam",{"lengths":Vector2(8.5,12.),"spacing":.16}),"beam setup")
	fx.seek(inverse_lerp(fx._meta.first,fx._meta.last,596))
	var at=Vector3(-3.,4.,5.)
	var tips=[]
	for lane in 2:
		var points=fx._pieces[lane][0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var tip=points[0]
		for p in points:
			if p.y>tip.y: tip=p
		verify(absf(tip.y-fx._meta.length)<.00001,"core depth")
		tips.append(tip)
	for dir in [Vector3.FORWARD,Vector3(1.,.15,-.55).normalized(),Vector3.UP,Vector3.ZERO]:
		var forward=Vector3.FORWARD if dir==Vector3.ZERO else dir
		var left=Vector3.UP.cross(forward).normalized()
		if left.is_zero_approx():
			fx.place(at,dir)
			left=fx.global_basis.x.normalized()
			verify(absf(left.dot(forward))<.00001,"vertical frame")
		for lengths in [Vector2(8.5,12.),Vector2(0.,3.),Vector2(4.,0.),Vector2.ZERO,Vector2(1.2,45.)]:
			fx.place(at,dir)
			fx.set_lengths(lengths.x,lengths.y)
			for lane in 2:
				var part=fx._pieces[lane]
				var node=part[0]
				var distance=lengths[lane]
				verify(node.visible==(distance>0.),"zero length lane")
				if not node.visible: continue
				var start=at+left*(.08 if lane==0 else -.08)
				var expect=start+forward*distance
				var point=node.global_transform*Vector3(0.,fx._meta.length,0.)
				var tip=node.global_transform*tips[lane]
				verify(absf((tip-start).dot(forward)-distance)<.0002,"actual tip depth")
				var centre=start.distance_to(node.global_position)
				var error=expect.distance_to(point)
				max_centre_error=maxf(max_centre_error,centre)
				max_endpoint_error=maxf(max_endpoint_error,error)
				verify(centre<.00005 and error<.0002,"beam endpoints")
			if lengths==Vector2.ZERO: verify(_shown(fx)==0,"hidden beam")
	fx.free()

func _options():
	var fx=Fx.new()
	holder.add_child(fx)
	verify(fx.setup("snare",{"travel":0.,"radius":.81}),"fixed net")
	fx.place(Vector3(0.,1.3,-2.),Vector3(.15,.85,-.4))
	for j in range(1,20):
		fx.seek(j/20.)
		verify(fx._pieces[0][0].position.length()<.00001,"net moved off target")
	verify(fx.setup("howl",{"radius":8.,"opacity":.42}),"area wave")
	var radius=0.
	for frame in range(503,533):
		fx.seek(inverse_lerp(502,533,frame))
		for piece in fx._pieces:
			var item=piece[0]
			if not item.visible: continue
			var points=item.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for point in item.transform*points:
				radius=maxf(radius,Vector2(point.x,point.z).length())
	verify(absf(radius-8.)<.003,"wave radius")
	var tint=fx._pieces[0][0].material_override.get_shader_parameter("tint")
	verify(absf(tint.a-.42)<.001,"opacity")
	verify(fx.setup("block",{"hold":false}),"directional block")
	fx.seek(inverse_lerp(501,529,513))
	if fx.has_method("block_flash"):
		fx.call("block_flash",Vector2.ZERO,false)
		verify(_shown(fx)==1,"hidden impact")
		fx.seek(inverse_lerp(501,529,513))
		var hit=Vector2(.38,1.14)
		fx.call("block_flash",hit,true)
		verify(_shown(fx)==4,"visible impact")
		for part in fx._pieces:
			if part[1]=="face": continue
			var pt=part[0].position
			verify(Vector2(pt.x,pt.y).distance_to(hit)<.00001,"offset impact")
	fx.free()
