## Replace the flat practice target with a ray test. The base implementation
## still owns spread generation, ammo, timing, abilities, HP and damage.
extends "../logic/weapon_state.gd"

const Volume = preload("target_volume.gd")
var volume: Volume
var contact := {}
var volley: Array[Dictionary]=[]
var recent_impacts: Array[Dictionary]=[]
var fired_at := -10.0
var pellet_hits := 0
var landing := Vector3.ZERO
var release_at := -1.0
var flight_time := 0.0
var launched_quick:=false
var fast_throw:bool:
    get: return not classic and w.secondary=="quickThrow"
var throw_radius:float:
    get: return 4.0*(float(get("blast_scale")) if "blast_scale" in self else 1.0)
var awake_alt:bool:
    get: return id=="A097" and can_use and w.get("features",{}).get("chargePriority",false)
var gale_count:int:
    get:
        if id!="C035" or not challenge:return 0
        return int(get("gale_left")) if "gale_left" in self else int(energy>=100)
var blast_at := -2.0
var jump_axis := Vector3.RIGHT
var bounce_at := -1.0
var second_at := -1.0
var second_site := Vector3.ZERO
var blast_gap := -1.0
var blast_radius := 0.0
var mount_available: bool:
    get: return not classic and w.secondary=="spin" and w.get("features",{}).get("brace",false) and "braced" in self
var deployed: bool:
    get: return "braced" in self and bool(get("braced"))
var single_optic: bool:
    get: return id in ["A079","A111"] and w.secondary=="sight"
var equal_hip: bool:
    get: return not classic and challenge and w.get("features",{}).get("equalHip",false)
var pending_blast: bool:
    get: return release_at>=0.0 and clock+EPS<maxf(release_at+flight_time,second_at)
var bouncing: bool:
    get: return bounce_at>=0.0 and clock+EPS<second_at
var spawn_at := -1.0

func synchronize() -> void:
    volume.alive = clock+EPS>=spawn_at
    volume.refresh()
    if "metres" in self:
        set("metres",volume.range_m)
    facing = volume.direction
    behind = facing=="back"
    distance = 0 if volume.range_m<=2.25 else 1 if volume.range_m<=3.2 else 2
    if not melee:
        distance = 0 if volume.range_m<7.0 else 1 if volume.range_m<15.0 else 2

func _mark(count: int, scale: float = 1.0) -> int:
    super._mark(count,scale)
    var hits := 0
    var best := INF
    contact = {}
    volley.clear()
    fired_at=clock
    volume.alive = clock+EPS>=spawn_at
    while recent_impacts and clock-recent_impacts[0].at>0.48:
        recent_impacts.pop_front()
    for i in range(maxi(0,markers.size()-count),markers.size()):
        var sample: Dictionary = markers[i]
        var hit := volume.trace(volume.aim(sample.x,sample.y))
        volley.append(hit)
        sample.hit = hit.part>=0
        if count==1:
            recent_impacts.append({"at":clock,"point":hit.point,"part":hit.part})
            if recent_impacts.size()>18:
                recent_impacts.pop_front()
        # The base engine resolves a volley as a single weighted impact. Use
        # the closest pellet to the reticle among those that reached the rig.
        var error: float = sample.x*sample.x+sample.y*sample.y
        if sample.hit:
            hits+=1
            if error<best:
                best=error
                contact=hit
                part=hit.part
        elif contact.is_empty():
            contact=hit
    pellet_hits=hits
    return hits

func sight() -> Dictionary:
    var collision := volume.trace(volume.aim())
    var kind := "bomb" if thrown else "knife" if melee else shield_type(charge)
    collision["ratio"]=enemy.ratio(kind,facing,collision.part) if collision.part>=0 else 1.0
    return collision

func _swing_contact(args: Dictionary) -> void:
    # A charged gale travels down the lane. Its launch and loss of one
    # charge still come from the ordinary secondary attack in the rules.
    var gale:bool=args.get("gale",false)
    contact = volume.trace(volume.aim(),0.22 if gale else 0.105)
    var reach := 3.2 if combined else 2.25
    if args.alt:
        reach=float(w.get("features",{}).get("altReach",2.2 if id=="A064" else reach))
    if gale:
        reach=INF
    if volume.range_m<=reach and contact.part<0:
        pending=false
        stats.shots+=1
        _record("miss","烈风 · 未命中" if gale else "挥空")
        return
    args.reach = contact.part>=0 and volume.range_m<=reach
    if args.reach:
        part=contact.part
    super._swing_contact(args)

func _launch(seconds: float) -> void:
    contact=volume.trace(volume.aim())
    var origin := volume.camera.global_position
    landing = origin+volume.aim()*minf(21.0,contact.depth)
    # Keep the airborne phase short on long fuses. Drop to the ground at
    # the chosen depth. The actual blast remains on the engine's timer.
    if thrown and seconds>0.9:
        landing.y=Volume.FLOOR+0.075
    jump_axis=volume.camera.global_basis.x.slide(Vector3.UP).normalized()
    bounce_at=-1.0
    second_at=-1.0
    release_at=clock
    flight_time=seconds

func _throw() -> bool:
    var result := super._throw()
    if result:
        _launch(float(get("throw_delay")) if "throw_delay" in self else 0.55)
    return result

func _alt() -> bool:
    var result := super._alt()
    if result and w.secondary=="grenade":
        _launch(0.29)
    return result

func _detonate(radius: float=4.0) -> float:
    blast_at=clock
    contact={"point":landing,"part":-1}
    var gap := volume.gap(landing)
    blast_gap=gap
    blast_radius=radius
    if gap>radius:
        _record("miss","目标在范围外")
    return gap

func _blast_band(gap: float) -> int:
    return 0 if gap<=1.1 else 1 if gap<=2.5 else 2 if gap<=4.0 else 3

func _explode() -> void:
    var radius:=throw_radius
    var gap := _detonate(radius)
    if gap<=radius:
        var previous := distance
        distance = _blast_band(gap*4.0/radius)
        super._explode()
        distance = previous
    elif id=="D011" and has_method("_jump_blast"):
        # A first miss must not prevent the second blast.
        call("_jump_blast")
    if id=="D011":
        for item in events:
            if item.kind!="second":
                continue
            bounce_at=clock
            second_at=item.at
            # Read the engine's signed displacement once. Turning after
            # release cannot change its direction or its destination.
            var next:=landing+jump_axis*float(item.args.get("offset",0.0))
            var room:=Volume.OUTER.grow(-0.075)
            second_site=next.clamp(room.position,room.end)
            break

func _dispatch(item: Dictionary) -> void:
    if item.kind=="secondary":
        var radius: float=values.get("grenadeRadius",9.0 if id=="A083" else 4.0)
        if _detonate(radius)>radius:
            return
        if id=="A083":
            part=0
            contact.part=0
            if has_method("grenade_damage"):
                # Re-evaluate at impact. A moving rig may have left the
                # launch point, or come within reach of a shot at a wall.
                item.args.points=call("grenade_damage",clampf(blast_gap,0.0,radius),false)
                if item.args.points<=0.0:
                    _record("miss","目标在范围外")
                    return
    if item.kind=="second":
        if bounce_at>=0.0:
            landing=second_site
        blast_at=clock
        contact={"point":landing,"part":-1}
        blast_gap=volume.gap(landing)
        var band:=_blast_band(blast_gap)
        if item.args.has("band"):
            item.args.band=band
        elif band==3:
            _record("miss","第二响 · 目标在范围外")
            return
    super._dispatch(item)

func impact(amount: float, caption: String, info: Dictionary = {}) -> int:
    if caption=="直线贯穿":
        contact=volume.trace(volume.aim(),0.1)
        if contact.part<0:
            _record("miss","未命中")
            return 0
        part=contact.part
    if clock+EPS<spawn_at:
        return 0
    return super.impact(amount,caption,info)

func _kill(hit: Dictionary) -> void:
    spawn_at=clock+0.66
    volume.alive=false
    super._kill(hit)
