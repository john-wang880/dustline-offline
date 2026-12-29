## Movement affects the foreground camera. The world ray continues to follow
## the player's eye position, yaw and pitch only. A zoom changes the vertical
## field of view but leaves the centre ray and angular spread intact.
extends RefCounted

const HIP := 56.0
const LENSES := [HIP,25.0,12.0]

var fov := HIP
var scope := 0.0
var zoom := 0
var start_fov := HIP
var start_scope := 0.0
var duration := 0.0
var elapsed := 0.0
var phase := 0.0
var stride := 0.0
var run := 0.0
var lateral := 0.0
var airborne := 0.0
var landing := 0.0
var impact := 0.0
var impact_time := 1.0
var running := false

func reset_gait() -> void:
    phase=0.0
    stride=0.0
    run=0.0
    lateral=0.0
    airborne=0.0
    landing=0.0
    impact=0.0
    impact_time=1.0
    running=false

func reset() -> void:
    reset_gait()
    fov=HIP
    scope=0.0
    zoom=0
    elapsed=0.0
    duration=0.0

func lens(level: int, dt: float=0.0, single: bool=false) -> void:
    var next := clampi(level,0,LENSES.size()-1)
    if zoom!=next:
        # A second right-click or a reload can reverse a transition.
        start_fov=fov
        start_scope=scope
        duration=0.12 if not next else 0.10 if zoom else 0.16
        elapsed=0.0
        zoom=next
    if elapsed<duration:
        elapsed=minf(duration,elapsed+dt)
        var t := smoothstep(0.0,duration,elapsed)
        fov=lerpf(start_fov,HIP if single else LENSES[zoom],t)
        scope=lerpf(start_scope,1.0 if zoom else 0.0,t)

func _settle(value: float, goal: float, weight: float) -> float:
    var v:=lerpf(value,goal,weight)
    return goal if absf(goal-v)<0.0005 else v

func walk(dt: float, displacement: Vector2, sprint: bool, in_air: bool, velocity: float, landed: float) -> void:
    var distance:=displacement.length()
    var speed:=distance/maxf(0.00001,dt)
    var walking:=distance>0.00001 and not in_air
    running=sprint and walking
    var pace:=minf(1.0,speed/3.95) if walking else 0.0
    var weight:=1.0-exp(-14.0*dt)
    stride=_settle(stride,pace,weight)
    run=_settle(run,1.0 if running else 0.0,1.0-exp(-10.0*dt))
    lateral=_settle(lateral,displacement.normalized().x*pace,weight)
    airborne=_settle(airborne,clampf(velocity/4.15,-1,1) if in_air else 0.0,weight)
    if walking:
        phase=fposmod(phase+distance*(2.01 if running else 2.40),TAU)
    if landed>0.0:
        impact=clampf(landed/4.15,0.0,1.0)
        impact_time=0.032
    elif impact_time<0.24:
        impact_time+=dt
    var t:=clampf(impact_time/0.24,0.0,1.0)
    landing=0.0 if t>=1.0 else impact*sin(PI*t)*(1.0-0.52*t)

func pose(neutral: Transform3D, strength: float=1.0) -> Transform3D:
    # The upward bound is the original rest pose. Lower the muzzle into a
    # run or landing so the centre remains clear of the weapon silhouette.
    var sway:=sin(phase)*stride
    var pitch:=0.005*(1-cos(2*phase))*stride+0.049*run+0.018*absf(airborne)+0.061*landing
    var yaw:=0.008*sway+0.012*lateral+0.010*run
    var roll:=0.009*sway+0.014*lateral+0.023*run
    var angles:=Vector3(pitch,yaw,roll)*strength
    if angles.is_zero_approx():
        return neutral
    return Transform3D(neutral.basis*Basis.from_euler(angles),neutral.origin)
