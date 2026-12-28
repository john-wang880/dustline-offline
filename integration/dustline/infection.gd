## The original collision capsule, hit processing, AI and signals stay on the
## Dustline CharacterBody3D. Only the visible child model is exchangeable.
extends Node

const Actor = preload("res://archive16/archive_actor.gd")
const STATURE := [1.593,1.856,1.812,1.655,1.954,1.757,2.042,2.419]
const CACHE_LIMIT := 12
const PROFILE := ["V001","V002","V003","V004","V005","V006"]

var shelf: Actor
var enabled := true
var active := {}
var idle: Array[Actor] = []
var blocked := {}
var only := ""
var _loaded_this_step := false

func mount(reader: Actor) -> void:
    shelf = reader

func _role(person) -> String:
    if not enabled or not person.infected or not person.model:
        return ""
    if person.alpha:
        return "V008" if person.ascended else "V007"
    if not only.is_empty():
        return only
    return PROFILE[posmod(int(person.id)-1,PROFILE.size())]

func _acquire(uid: String) -> Actor:
    if not shelf.catalog.items.has(uid) or blocked.has(uid):
        return null
    for index in idle.size():
        if idle[index].id==uid:
            return idle.pop_at(index)
    # Loading all eleven actors in the same frame would stall a new round.
    if _loaded_this_step:
        return null
    _loaded_this_step = true
    var model := Actor.new()
    model.catalog = shelf.catalog
    model.directory = shelf.directory
    var err := model.show_asset(uid)
    if err!=OK:
        blocked[uid]=err
        model.free()
        return null
    model.pause()
    model.rotation.y = PI
    model.scale = Vector3.ONE * (1.78 / STATURE[int(uid.right(1))-1])
    for part in model.model.find_children("*","GeometryInstance3D",true,false):
        if "FX" in part.name:
            part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(model)
    return model

func _drop(key: int) -> void:
    var item: Dictionary = active[key]
    active.erase(key)
    var person = item.body.get_ref()
    if person and is_instance_valid(person.model) and not person.is_queued_for_deletion():
        person.model.visible = item.previous
    var model: Actor = item.rig
    # Mesh instances live in the renderer, not in the actor being removed.
    if not is_instance_valid(model):
        return
    model.visible = false
    idle.append(model)
    while idle.size()>CACHE_LIMIT:
        idle.pop_front().queue_free()

func clear() -> void:
    for key in active.keys():
        _drop(key)

func _sample(actor: Actor, take: String, unit: float) -> int:
    var seg: Dictionary = actor.record.clips[take]
    return roundi(lerpf(seg.start,seg.end,clampf(unit,0,1)))

func _pose(g, person, state: Dictionary, now: float, dt: float) -> void:
    var model: Actor = state.rig
    var old = person.model
    model.visible = person.is_visible_in_tree() and state.previous
    old.visible = false
    if not model.visible:
        return
    model.global_transform = old.global_transform * state.adjustment
    var distance: float = model.global_position.distance_to(g.cam.global_position)
    var fast := float(person.attack)>0.0 or float(person.respawn)>0.0
    var fps := 24.0 if fast or distance<7.5 else 15.0 if distance<17 else 9.0
    var vel: Vector3 = person.velocity
    var pace := Vector2(vel.x,vel.z).length()
    state.travel += dt*pace
    if not person.has_footing():
        state.air += dt
    else:
        state.air = 0.0
    if float(person.ranged_delay) > float(state.last_range)+1.0:
        state.launch = now
    state.last_range = person.ranged_delay
    if not fast and now < state.next:
        return
    state.next = now+1.0/fps
    var take := "guard"
    var unit := fposmod(now*0.64+person.id*0.127,1.0)
    if person.respawn>0:
        take="down"
        unit = (g.respawn_delay-person.respawn)/0.66
    elif person.attack>0:
        take="light"
        var progress := clampf(1.0-float(person.attack)/float(person.CLAW_LENGTH),0,1)
        var contact := float(person.CLAW_HIT)/float(person.CLAW_LENGTH)
        unit=0.46*progress/contact if progress<=contact else 0.46+0.54*(progress-contact)/(1.0-contact)
    elif model.id=="V008" and now-state.launch<0.63:
        # Only align a ranged stance with the existing projectile. Do not add
        # an unearned beam hit, a fake shield or an invisibility advantage.
        take="switch"
        unit=0.95
    elif float(state.air)>0.05:
        take="jump"
        unit=clampf(0.21+state.air*0.96,0.21,0.89)
    elif person.hurt>0.0 and pace<1.2:
        take="hit"
        unit=1.0-clampf(float(person.hurt)/0.25,0,1)
    elif person.tuck_ratio>0.55:
        take="low"
    elif pace>0.24:
        take="run" if pace>3.0 else "walk"
        unit=fposmod(state.travel/(2.46 if take=="run" else 1.52),1.0)
    var frame := _sample(model,take,unit)
    if frame!=state.sampled:
        model.seek_frame(frame)
        state.sampled=frame
    state.take = take

func tick(g,dt: float) -> void:
    if not enabled or not g.ultimate or g.state=="menu":
        clear()
        return
    if g.state!="active" or g._viewing_route() or g.circuit.stopped:
        return
    _loaded_this_step = false
    var keep := {}
    for person in g.fighters:
        if not is_instance_valid(person) or person.is_queued_for_deletion() or not person.model:
            continue
        var uid := _role(person)
        var key: int = person.get_instance_id()
        if active.has(key) and (active[key].rig.id!=uid or active[key].body.get_ref()!=person):
            _drop(key)
        if uid.is_empty():
            continue
        if not active.has(key):
            var actor := _acquire(uid)
            if not actor:
                continue
            var ratio: float = 1.78/STATURE[int(uid.right(1))-1]
            var adjustment := Transform3D(Basis(Vector3.UP,PI).scaled(Vector3.ONE*ratio),Vector3.ZERO)
            active[key]={"rig":actor,"body":weakref(person),"previous":person.model.visible,
                "adjustment":adjustment,"travel":0.0,"air":0.0,"last_range":person.ranged_delay,
                "launch":-100.0,"sampled":-1,"take":"","next":-1.0}
        keep[key] = true
        _pose(g,person,active[key],g.clock,dt)
    for key in active.keys():
        if not keep.has(key):
            _drop(key)
