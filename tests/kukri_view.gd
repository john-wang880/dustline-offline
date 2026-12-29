extends SceneTree

# Compare the actual field layer against the untouched demonstration
# layer. No geometry, camera constants or reticle origin from screenshots.
const Hands=preload("res://combat_hands.gd")
const Marks=preload("res://action_marks.gd")
const Raw=preload("res://hand_pose.gd")
const Field=preload("res://field_hands.gd")
var raw=Raw.new()
var shown=Field.new()
var failures=0
var samples=0
var eye_error=0.
var hand_near=INF
var grip_error=0.
var reach_error=0.
var screen_shift=0.
var base=Vector3.ZERO
var tip=Vector3.ZERO
var triangles=PackedVector3Array()

func _initialize(): call_deferred("run")

func check(valid,message):
	if valid: return
	failures+=1
	if failures<=5: printerr("FAIL ",message)

func measure_blade():
	var part=shown._mounts[0]
	var arrays=part[0].mesh.surface_get_arrays(0)
	var vertices=arrays[Mesh.ARRAY_VERTEX]
	var indices=arrays[Mesh.ARRAY_INDEX]
	var n=0
	for i in range(0,indices.size(),3):
		var a=part[2]*vertices[indices[i]]
		var b=part[2]*vertices[indices[i+1]]
		var c=part[2]*vertices[indices[i+2]]
		if a.x+b.x+c.x<.118*3.: continue
		for v in [a,b,c]:
			if v.x>tip.x: tip=v
			if v.x<.124:
				base+=v
				n+=1
			triangles.append(v)
	check(n>0 and tip.x>.4,"blade endpoints")
	base/=maxi(n,1)

func pixel(v,fov):
	return Vector2(v.x,-v.y)*(-540./(tan(deg_to_rad(fov)*.5)*v.z))

func through_reticle(m,fov):
	for i in range(0,triangles.size(),3):
		var a=pixel(m*triangles[i],fov)
		var b=pixel(m*triangles[i+1],fov)
		var c=pixel(m*triangles[i+2],fov)
		if Geometry2D.point_is_inside_triangle(Vector2.ZERO,a,b,c): return true
	return false

func sample(key,u,fov,ads=0.):
	check(shown.sample_take(key,u,ads,fov,Hands.DEPTH),"field take")
	check(raw.sample_take(key,u,ads,fov,Hands.DEPTH),"source take")
	check(raw.frame==shown.frame and raw.lens==shown.lens,"timeline")
	check(raw._world==shown._world,"raw joint tracks")
	samples+=1
	var attack=key in ["power","slash"]
	if shown.code!="C002" or not attack or fov==0. or ads>0.:
		check(shown.transform==raw.transform,"unrelated pose")
		return
	if u==0. or u==1.:
		check(shown.transform==raw.transform,"transition at clip boundary")
	var k=tan(deg_to_rad(fov)*.5)/tan(deg_to_rad(shown.lens)*.5)
	var scale_inv=Transform3D(Basis.from_scale(Vector3(1./k,1./k,1.)/Hands.DEPTH),Vector3.ZERO)
	var before=scale_inv*raw.transform
	var after=scale_inv*shown.transform
	var delta=after*before.affine_inverse()
	check(delta.is_finite(),"nonfinite transform")
	var ortho=delta.basis.transposed()*delta.basis
	for j in 3: eye_error=maxf(eye_error,ortho[j].distance_to(Basis.IDENTITY[j]))
	var mount=shown._mounts[0]
	var socket=shown._world[mount[1]]
	var grip=socket.origin
	for j in range(10,26):
		var joint=shown._world[j].origin
		var a=before*joint
		var b=after*joint
		hand_near=minf(hand_near,-(shown.transform*joint).z)
		grip_error=maxf(grip_error,absf(a.distance_to(before*grip)-b.distance_to(after*grip)))
	if absf(u-Marks.hit("C002",key))>.00001: return
	check(mount[0].transform==raw._mounts[0][0].transform,"grip registration")
	var a=raw.transform*socket
	var b=shown.transform*socket
	var span=pixel(b*base,fov).distance_to(pixel(b*tip,fov))
	var old=pixel(a*base,fov).distance_to(pixel(a*tip,fov))
	screen_shift=maxf(screen_shift,pixel(a.origin,fov).distance_to(pixel(b.origin,fov)))
	var actual=(after*socket*base).distance_to(after*socket*tip)
	var authored=(before*socket*base).distance_to(before*socket*tip)
	reach_error=maxf(reach_error,absf(actual-authored))
	check(span>old*1.55,"blade silhouette at contact")
	check(through_reticle(b,fov),"reticle over blade")
	if fov==67.: print(key," source_px=",old," now_px=",span," contact_frame=",shown.frame)

func run():
	root.add_child(shown)
	root.add_child(raw)
	for id in ["C002","C003","C035"]:
		check(shown.show_asset(id)==OK and raw.show_asset(id)==OK,"load "+id)
		if id=="C002":
			check(shown.entry.get("edition",1)==2,"revised model required")
			measure_blade()
		for clip in shown.entry.clips:
			var key=clip.key
			for i in 3:
				sample(key,i*.5,0.)
				sample(key,i*.5,67.,.5)
				sample(key,i*.5,67.,1.)
			for fov in [60.,67.,74.]:
				for i in 101: sample(key,i*.01,fov)
		await process_frame
	print("samples=",samples," hand_near_mm=",1000.*hand_near," grip_shift_px=",screen_shift)
	print("rigidity_error=",eye_error," grip_error_m=",grip_error," reach_error_m=",reach_error)
	check(hand_near>.04,"right hand crossed near plane")
	check(screen_shift<.01,"contact grip moved")
	check(eye_error<.00001 and grip_error<.00001 and reach_error<.00001,"nonrigid correction")
	print("failures=",failures)
	quit(1 if failures else 0)
