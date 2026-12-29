extends RefCounted
# A shared, clipped footprint with per-boot contact. Extra strips are used
# only when the walkable collision plane represents visible stair treads.
static var shade_mesh:ArrayMesh
static var bolt:QuadMesh
const UP=Vector3.UP
const XZ=Vector3(1.,0.,1.)

# Store each ankle's correction relative to the animated pose. Apply it
# once per simulation tick, even when the same pose renders many times.
class Patch:
	extends MeshInstance3D
	var shifts=[Vector3.ZERO,Vector3.ZERO]
	var turns=[Quaternion.IDENTITY,Quaternion.IDENTITY]
	var stamp=-1.
	var at=Vector3.INF
	var form=-1
	var elapsed=1.
	var descending_until=-1.

	func tick(f):
		var dt=f.game.clock-stamp
		elapsed=dt
		if f._form!=form or f.position.distance_squared_to(at)>.36 or dt<0.:
			elapsed=1.
			descending_until=-1.
			shifts.fill(Vector3.ZERO)
			turns.fill(Quaternion.IDENTITY)
		form=f._form
		at=f.position
		stamp=f.game.clock

static func shadow(parent):
	if not shade_mesh:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for j in range(-4,5):
			for p in [Vector2(-1.,0.),Vector2(-1.,1.),Vector2(1.,1.),Vector2(1.,1.),Vector2(1.,0.),Vector2(-1.,0.)]:
				st.add_vertex(Vector3(p.x,j,p.y))
		var material=ShaderMaterial.new()
		material.shader=Shader.new()
		material.shader.code="""
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 sole_a;
uniform vec4 sole_b;
uniform vec4 edges;
uniform vec4 stair;
uniform vec3 shade;
varying vec2 pos;

void vertex() {
	float row=VERTEX.y;
	float radius=shade.x;
	VERTEX.x *= radius;
	if (stair.w > 0.) {
		VERTEX.z = clamp(stair.x - (row+VERTEX.z)*stair.z,-radius,radius);
		VERTEX.y = stair.y+row*stair.w;
	} else {
		VERTEX.z = row==0. ? (VERTEX.z*2.-1.)*radius : 0.;
		VERTEX.y = 0.;
	}
	VERTEX.xz = clamp(VERTEX.xz,edges.xy,edges.zw);
	pos=VERTEX.xz;
}
float boot(vec2 p,vec4 shoe) {
	if(stair.w>0.){
		// A boot only touches its supporting tread.
		float tread=floor((stair.x-shoe.y*shade.x)/stair.z);
		if(tread!=floor((stair.x-pos.y)/stair.z)) return 0.;
	}
	float w=length(shoe.zw);
	vec2 axis=shoe.zw/max(w,.0001);
	vec2 d=p-shoe.xy;
	vec2 uv=vec2(dot(axis,d)*4.25,dot(vec2(-axis.y,axis.x),d)*7.65);
	float r=dot(uv,uv);
	return w*(.72*exp(-1.7*r)+.23*exp(-.42*r));
}
void fragment() {
	if(shade.z>0. && length(pos-(edges.xy+edges.zw)*.5)>shade.z) discard;
	vec2 p=pos/shade.x;
	float body=exp(-dot(p,p)*6.7);
	float toe=max(boot(p,sole_a),boot(p,sole_b));
	ALBEDO=vec3(.031,.022,.018);
	ALPHA=clamp((.225*body+toe)*shade.y,0.,.9);
}
"""
		st.set_material(material)
		shade_mesh=st.commit()
		shade_mesh.custom_aabb=AABB(Vector3(-1.6,-1.2,-1.6),Vector3(3.2,2.4,3.2))
	var node=Patch.new()
	node.mesh=shade_mesh
	node.material_override=shade_mesh.surface_get_material(0).duplicate()
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	node.hide()
	parent.add_child(node)
	return node

# Solve at the ankle using the two measured segment lengths. Preserve the
# original knee bend direction and the toe articulation.
static func _bend(sk:Skeleton3D,i:int,delta:Vector3,tilt:Basis,normal:Vector3,node:Patch,side:int):
	var a=sk.get_bone_global_pose(i-2)
	var b=sk.get_bone_global_pose(i-1)
	var c=sk.get_bone_global_pose(i)
	var upper=b.origin-a.origin
	var lower=c.origin-b.origin
	var reach=upper+lower+sk.global_basis.inverse()*delta
	var radius=upper.length()+lower.length()-.0002
	if reach.length()>radius and normal.y<.999:
		# If the heel would float downhill, find the nearest reachable
		# contact *on* the slope, preserving the two segment lengths.
		var up=(sk.global_basis.transposed()*normal).normalized()
		var axial=clampf(reach.dot(up),-radius,radius)
		reach=up*axial+reach.slide(up).limit_length(sqrt(maxf(0.,radius*radius-axial*axial)))
	reach=reach.limit_length(radius)
	var goal=sk.global_basis*(reach-upper-lower)
	var dt=node.elapsed
	if dt<.17:
		goal=node.shifts[side].move_toward(goal,(7.0 if goal.y>node.shifts[side].y else 5.35)*dt)
		tilt=Basis(node.turns[side].slerp(tilt.get_rotation_quaternion(),1.-exp(-25.*dt)))
		reach=(upper+lower+sk.global_basis.inverse()*goal).limit_length(radius)
	node.shifts[side]=sk.global_basis*(reach-upper-lower)
	node.turns[side]=tilt.get_rotation_quaternion()
	var axis=reach.normalized()
	var d=clampf(reach.length(),.085,radius)
	var x=(upper.length_squared()-lower.length_squared()+d*d)/(2.*d)
	var rest_axis=(upper+lower).normalized()
	var bend=Quaternion(rest_axis,axis)*upper.slide(rest_axis).normalized()
	if bend.is_zero_approx(): return Transform3D.IDENTITY
	var knee=axis*x+bend*sqrt(maxf(0.,upper.length_squared()-x*x))
	var thigh=Basis(Quaternion(upper.normalized(),knee.normalized()))*a.basis
	var shin=Basis(Quaternion(lower.normalized(),(axis*d-knee).normalized()))*b.basis
	var parent=sk.get_bone_global_pose(sk.get_bone_parent(i-2)).basis
	sk.set_bone_pose_rotation(i-2,(parent.transposed()*thigh).get_rotation_quaternion())
	sk.set_bone_pose_rotation(i-1,(thigh.transposed()*shin).get_rotation_quaternion())
	sk.set_bone_pose_rotation(i,(shin.transposed()*tilt*c.basis).get_rotation_quaternion())
	# Project the contact at the achieved ankle and smoothed rotation.
	var turn=sk.global_basis*tilt*sk.global_basis.inverse()
	var start=sk.global_transform*c.origin
	return Transform3D(turn,start+sk.global_basis*(axis*d-upper-lower)-turn*start)

# Cache a small support hull from the rig's own sole vertices. Both sizes
# use the same foot meshes and different skeleton scales.
static var _pads={}
static func _pad(m,i):
	if i not in _pads:
		var pts=PackedVector3Array()
		for x in [-.22,0.,.22]:
			for z in [-8.,-1.,-.18,0.,.18,.8,8.]:
				var axis=Vector3(x,1.,z)
				var best=Vector3.ZERO
				for p in m._sole[i]:
					if p.dot(axis)<best.dot(axis): best=p
				if not pts.has(best): pts.append(best)
		_pads[i]=pts
	return _pads[i]

static func _foot(f,node:Patch,side:int,steps:Vector4,edges:Vector4,round_radius:float,ref:float,w:float,ahead:Vector4):
	var m=f.model
	var sk:Skeleton3D=m._skeleton
	var heel:Vector3
	var toe:Vector3
	var i:int
	var low=INF
	var corners=PackedVector3Array()
	if f.infected:
		i=m.Joint.L_FOOT if side==0 else m.Joint.R_FOOT
		var ankle=sk.global_transform*sk.get_bone_global_pose(i)
		heel=ankle*Vector3(0.,-.098,.039)
		toe=ankle*Vector3(0.,-.098,-.182)
		corners=ankle*_pad(m,i)
		for p in corners:
			low=minf(low,p.y)
	else:
		i=m.R_LEG+2 if side==0 else m.L_LEG+2
		for j in 4:
			var mark=m._sole[side*4+j]
			var p=sk.global_transform*(m._global[mark[0]]*mark[1])
			low=minf(low,p.y)
			corners.append(p)
			if j%2: toe+=p*.5
			else: heel+=p*.5
	var middle=heel.lerp(toe,clampf(.5+(heel.y-toe.y)*1.5,.27,.73))
	middle.y=low
	var gap=low-ref
	var at=node.to_local(middle)
	var weight=1.-smoothstep(.028,.21,gap)
	var n=node.global_basis.y
	var plain=steps.w==0. and n.y>.9999 and round_radius==0.
	var movement=Transform3D.IDENTITY
	var returning=node.shifts[side].length_squared()>.00000001 or absf(node.turns[side].w)<.99999
	var room=minf(minf(at.x-edges.x,edges.z-at.x),minf(at.z-edges.y,edges.w-at.z))
	if (returning or not plain or room<.18 or gap<-.0015 or ahead!=Vector4.ZERO) and f.has_footing() and f.respawn<=0.:
		var tilt=Basis(Quaternion(UP,(sk.global_basis.transposed()*n).normalized()))
		var a=Vector3(edges.x,0.,edges.y)
		var b=Vector3(edges.z,0.,edges.w)
		var half=(b-a)*.5
		var mid=(a+b)*.5
		var reach=(half-Vector3(.116,0.,.15)).max(Vector3.ZERO)
		var target=mid+(at-mid).clamp(-reach,reach)
		if round_radius>0.:
			target=mid+((at-mid)*XZ).limit_length(maxf(0.,round_radius-.15))
		if steps.w>0.:
			var row=floorf((steps.x-at.z)/steps.z)
			if node.global_position.y+steps.y+row*steps.w<ref-.053: row+=1.
			row=clampf(row,roundf((steps.x-edges.w)/steps.z),roundf((steps.x-edges.y)/steps.z)-1.)
			target.y=steps.y+row*steps.w
			var span=.18 if f.infected else .156
			if f.infected and side==0: span=.222
			var along=-(toe-heel).normalized().dot(node.global_basis.z)
			var nose=lerpf(.10,span if along>0. else .134,absf(along))
			var depth=clampf(steps.z-nose-.006,.042,steps.z*.5)
			target.z=steps.x-row*steps.z-depth
			if m.ground_speed>.22:
				# Follow the uphill edge of the sole. Start lifting before
				# it reaches the next riser, with no sideways jump in a run.
				var lift=-INF
				var last=roundf((steps.x-edges.y)/steps.z)-1.
				for p in node.global_transform.affine_inverse()*corners:
					var u=(steps.x-p.z)/steps.z
					var level=minf(last,floorf(u)+smoothstep(.81,1.,fposmod(u,1.)))
					lift=maxf(lift,steps.y+steps.w*level-p.y)
				target.y=at.y+lift
				target.z=at.z
		var goal=node.to_global(target)-UP*.005
		if n.y<.999:
			goal=middle-n*(at.y+.005*n.y)
			var lip=node.to_global(Vector3(0.,0.,edges.w)).y-.005
			goal.y=maxf(goal.y,lip)
		if ahead!=Vector4.ZERO:
			var slope=Vector3(ahead.x,0.,ahead.z)
			goal.x=middle.x
			goal.z=middle.z
			var order=maxf((heel-node.global_position).dot(slope),(toe-node.global_position).dot(slope))
			goal.y=maxf(goal.y,ahead.y+order+ahead.w)
		var delta=goal-middle
		var ankle=sk.global_transform*sk.get_bone_global_pose(i)
		var rel=middle-ankle.origin
		var shift=sk.global_basis*(tilt*(sk.global_basis.inverse()*rel))-rel
		var blend=maxf(weight,smoothstep(-.08,.01,delta.y))
		delta.y=clampf(maxf(delta.y,(goal.y-ref)*weight),-.35,.62)
		delta=(delta*XZ).limit_length(.44)*blend+UP*delta.y-shift
		if returning or delta.length_squared()>.000002:
			movement=_bend(sk,i,delta,tilt,n,node,side)
	elif returning:
		movement=_bend(sk,i,Vector3.ZERO,Basis.IDENTITY,UP,node,side)
	if movement!=Transform3D.IDENTITY:
		at=node.to_local(movement*middle)
	var support=steps.y+steps.w*floorf((steps.x-at.z)/steps.z) if steps.w>0. else 0.
	weight*=1.-smoothstep(.045,.21,at.y-support)
	var axis=node.global_basis.transposed()*movement.basis*(toe-heel)
	var d=Vector2(axis.x,axis.z).normalized()*weight
	return Vector4(at.x/w,at.z/w,d.x,d.y)

static func receiver(f):
	var pos=f.model.global_position
	var hit=f.game.ray(pos+UP*.22,pos-UP*2.62)
	if f.has_footing() and (not hit or pos.y-hit.position.y>.25):
		# A capsule can rest on the lip with its axis outside the top.
		var inward=pos-(f.get_floor_normal()*XZ).normalized()*.245
		var edge=f.game.ray(inward+UP*.24,inward-UP*.24)
		if edge: return edge
	return hit

static func floor_spot(f,node,hit=null):
	if not f.visible: return
	node.tick(f)
	var pos=f.model.global_position
	if hit==null: hit=receiver(f)
	if not hit or hit.normal.y<.67 or not hit.collider is CollisionObject3D:
		node.form=-1
		node.hide()
		return
	var off=maxf(0.,pos.y-hit.position.y)
	var w=(1.19 if f.alpha else 1.)+.12*off
	var body=hit.collider
	var part=body.shape_owner_get_owner(body.shape_find_owner(hit.shape))
	if not part is CollisionShape3D:
		node.form=-1
		node.hide()
		return
	var stairs=part.has_meta("tread") and part.get_meta("footfall","step")!="plank"
	var n=UP if stairs else hit.normal
	var x=part.global_basis.x.slide(n).normalized()
	if x.is_zero_approx(): x=Vector3.BACK
	var basis=Basis(x,n,x.cross(n))
	node.global_transform=Transform3D(basis,hit.position+UP*.005)
	var span=Vector3.ONE*100.
	var circle=0.
	var steps=Vector4.ZERO
	if part.shape is BoxShape3D:
		span=part.shape.size*.5
		if stairs:
			# Match the visual treads in kiln.py and fort.gd. The ramp
			# collider runs under their noses with a 2 cm overlap.
			var length=-part.global_basis.z*part.shape.size.z
			var count=ceilf(length.y/(.184 if f.game.frontier else .19))
			span.z=(length*XZ).length()*.5
			var depth=span.z*2./count
			var rise=length.y/count
			var u=fposmod(.5*count-part.to_local(hit.position).z*part.global_basis.y.y/depth,1.)
			steps=Vector4(u*depth+.021,(1.-u)*rise,depth,rise)
	elif part.shape is CylinderShape3D:
		circle=part.shape.radius
		span=Vector3.ONE*circle
	var center=basis.transposed()*(part.global_position-hit.position)
	if stairs: center.z=-part.to_local(hit.position).z*part.global_basis.y.y
	var edges=Vector4(center.x-span.x,center.z-span.z,center.x+span.x,center.z+span.z)
	var mat=node.material_override
	var opacity=(1.-smoothstep(.04,2.58,off))*(.76 if f.game.quality else 1.)
	var weight=1.-smoothstep(.05,.62,off) if f.respawn<=0. else 0.
	if weight<=0.:
		node.shifts.fill(Vector3.ZERO)
		node.turns.fill(Quaternion.IDENTITY)
	mat.set_shader_parameter("edges",edges)
	mat.set_shader_parameter("stair",steps)
	mat.set_shader_parameter("shade",Vector3(w,opacity,circle))
	var ref=pos.y
	var ahead=Vector4.ZERO
	if hit.normal.y<.999 and hit.normal.dot(f.velocity*XZ)>.01:
		node.descending_until=f.game.clock+.22
	# Sample the leading shoe before it crosses onto a ramp, or the
	# trailing shoe when leaving the slope at its lower end.
	if hit.normal.y>.999 and f.has_footing() and f.model.ground_speed>.6:
		var direction=-1. if f.game.clock<node.descending_until else 1.
		var tip=pos+(f.velocity*XZ).normalized()*.62*direction
		var probe=f.game.ray(tip+UP*.69,tip-UP*.15)
		if probe and probe.collider is CollisionObject3D and probe.normal.y>.65 and probe.normal.y<.999 and probe.position.y>hit.position.y+.01:
			var grade=-probe.normal*XZ/probe.normal.y
			var t=probe.collider.shape_owner_get_owner(probe.collider.shape_find_owner(probe.shape))
			var extra=.138 if t is CollisionShape3D and t.has_meta("tread") and t.get_meta("footfall","step")!="plank" else 0.
			ahead=Vector4(grade.x,probe.position.y+grade.dot(node.global_position-tip),grade.z,extra)
	for side in 2:
		var shoe=_foot(f,node,side,steps,edges,circle,ref,w,ahead) if weight>0. else Vector4.ZERO
		shoe.z*=weight
		shoe.w*=weight
		mat.set_shader_parameter("sole_a" if side==0 else "sole_b",shoe)
	node.visible=true

static func flash(parent):
	if not bolt:
		bolt=QuadMesh.new()
		bolt.size=Vector2(.465,.465)
		var shader=Shader.new()
		shader.code="""
shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment(){
	vec2 st=(UV-.5)*2.;
	float r=length(st);
	float a=atan(st.y,st.x)+TIME*6.;
	float beam=pow(max(cos(6.*a),0.),14.);
	float fine=pow(max(cos(4.*a+.54),0.),34.);
	float heat=exp(-r*6.4)*1.8;
	float rays=(.79*beam+.53*fine)*pow(max(1.-r,0.),1.69);
	ALBEDO=mix(vec3(1.,.38,.09),vec3(1.,.94,.59),smoothstep(.48,1.,heat));
	ALPHA=clamp(rays+heat,0.,1.);
}
"""
		var material=ShaderMaterial.new()
		material.shader=shader
		bolt.material=material
	var node=MeshInstance3D.new()
	node.mesh=bolt
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.hide()
	return node
