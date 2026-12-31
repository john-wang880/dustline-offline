extends RefCounted

# A complete cycle is two footfalls. Measure travel in the rig's local metres
# so the longer-legged alpha takes fewer steps at the same world speed.
var cycle:=0.
var drive:=0.
var run:=0.
var direction:=Vector3.FORWARD
var turn:=0.
var climb:=0.
var air:=0.
var brace:=0.
var compress:=0.
var _lead:=1
var _previous:=Vector3.ZERO
var _yaw:=0.
var sample_time:=-INF
var footfall:=false

func _init(phase:float):
	cycle=fposmod(phase,1.)

func _length(speed:float) -> float:
	return clampf(.98+speed*.33,1.14,3.7)

func track(f,time:float,ground:Dictionary,scale:float):
	var dt:=time-sample_time
	if dt==0.: return
	var travel:Vector3=f.position-_previous
	var rotation_delta:=angle_difference(_yaw,f.rotation.y)
	_previous=f.position
	_yaw=f.rotation.y
	sample_time=time
	footfall=false
	# Never replay the displacement accumulated while hidden or respawning.
	if dt<0. or dt>.22 or travel.length()>maxf(.62,dt*16.):
		drive=0.
		run=0.
		turn=0.
		climb=0.
		air=0.
		compress=0.
		brace=0.
		return

	var flat:=Vector3(travel.x,0.,travel.z)
	var distance:=flat.length()/scale
	var grounded:bool=f.has_footing()
	var speed:=distance/dt if grounded else 0.
	var old_cycle:=cycle
	if f.climbing:
		cycle+=absf(travel.y)/(1.87*scale)
	elif grounded:
		cycle+=distance/_length(speed)
	footfall=floori(old_cycle*2.)!=floori(cycle*2.)
	cycle=fposmod(cycle,1.)

	# Shoulders bank into turns. Smooth the travel vector without inventing a
	# sideways step when reversing direction or pressing against cover.
	if speed>.04:
		var local:Vector3=f.basis.transposed()*flat.normalized()
		direction=direction.lerp(local,1.-exp(-dt*22.) if drive>.08 else 1.)
	turn=lerpf(turn,clampf(rotation_delta/dt*.18,-1.,1.),1.-exp(-dt*10.))
	run=lerpf(run,smoothstep(1.25,6.9,speed),1.-exp(-dt*13.))
	drive=move_toward(drive,smoothstep(.04,1.2,speed),dt*8.)
	climb=move_toward(climb,1. if f.climbing else 0.,dt*9.)
	var flying:bool=not grounded and not f.climbing and f.respawn<=0.
	if flying and air==0.: _lead=1 if cos(TAU*cycle)>0. else -1
	var touchdown:=INF
	if flying and ground and f.velocity.y<0.:
		var drop:=maxf(0.,f.position.y-ground.position.y)
		touchdown=(sqrt(f.velocity.y*f.velocity.y+2.*f.GRAVITY*drop)+f.velocity.y)/f.GRAVITY
	air=move_toward(air,1. if flying else 0.,dt*9.)
	brace=move_toward(brace,1.-smoothstep(.04,.21,touchdown),dt*11.)
	var load:=float(f.landing_impact) if grounded else 0.
	compress=move_toward(compress,load,dt*(12. if load>compress else 4.7))

func leg(sk:Skeleton3D,index:int,s:int,side:int,hip:float,reach:float,fall:float):
	var phase:=fposmod(cycle+(.5 if s<0 else 0.),1.)
	var stance:=lerpf(.53,.215,sqrt(run))
	var u:=clampf((phase-stance)/(1.-stance),0.,1.)
	var span:=lerpf(.303,.361,run)
	var along:=span*(1.-2.*minf(1.,phase/stance))
	if phase>stance: along=-span*cos(PI*u)-.058*sin(TAU*u)
	var swing:=sin(PI*u)
	var lift:=swing*(1.+.33*cos(PI*u))*lerpf(.096,.244,run)
	var pitch:=-swing*(.24+.36*run)*drive
	# Side steps open the stance without crossing the shins. The rest pose
	# takes over gradually on braking, independent of the last contact phase.
	var x:=s*.054+direction.x*along*drive-sk.position.x/sk.scale.x
	x=s*maxf(-.036,s*x)
	var z:=lerpf(.117*s*side,direction.z*along,drive)
	var up:=lift*drive
	if air>0.:
		var lead:=s==_lead
		x=lerpf(x,s*.081,air)
		z=lerpf(z,lerpf(-.337,-.218,brace) if lead else lerpf(.36,.14,brace),air)
		up=lerpf(up,lerpf(.30,.023,brace) if lead else lerpf(.215,.067,brace),air)
		pitch=lerpf(pitch,(-.105 if lead else -.58)*(1.-brace),air)
	if climb>0.:
		z=lerpf(z,-.241+.07*swing,climb)
		up=lerpf(up,.246-.198*cos(TAU*phase),climb)
		pitch=lerpf(pitch,-.12,climb)
	# Solve the two equal leg segments in the plane of each knee. The sole
	# stays level during support. Terrain offsets are applied by FieldFX.
	var ankle:=Vector3(x,.099+up-hip,z).limit_length(2.*reach-.001)
	var forward:=Vector3(s*.16+.22*direction.x*drive,0.,-1.)
	var bend:=forward.slide(ankle.normalized()).normalized()
	var knee:=ankle*.5+bend*sqrt(maxf(0.,reach*reach-.25*ankle.length_squared()))
	var thigh:=Quaternion(Vector3.DOWN,knee.normalized())
	var shin:=Quaternion(Vector3.DOWN,(ankle-knee).normalized())
	var foot:=Quaternion.from_euler(Vector3(pitch,-s*.098-direction.x*drive*.28,0.))
	sk.set_bone_pose_rotation(index,thigh.slerp(Quaternion.from_euler(Vector3(.16,0.,s*.17)),fall))
	sk.set_bone_pose_rotation(index+1,(thigh.inverse()*shin).slerp(Quaternion(Vector3.RIGHT,-.27),fall))
	sk.set_bone_pose_rotation(index+2,(shin.inverse()*foot).slerp(Quaternion(Vector3.UP,-s*.16),fall))
