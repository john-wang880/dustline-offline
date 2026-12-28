## Overlay a first-person GLB take in its own world. The host remains solely
## responsible for aim, rounds, hit tests, recoil, audio and the match clock.
extends Node

const Finish = preload("res://archive16/finish.gd")
const Foreground = preload("res://archive16/foreground.gd")
const Actor = preload("res://archive16/archive_actor.gd")
const Screen = preload("res://archive16/trial/presentation.gd")
const MAX_RESIDENT := 4
const APPEAR := 0.16

var finish := Finish.new()
var enabled := true
var shelf: Actor
var screen: Screen
var vessel: CanvasLayer
var actor: Actor
var mapping: Dictionary
var present := {}
var available := {"A":[],"B":[],"C":[],"D":[]}
var chosen := {}
var cache := {}
var recent: Array[String] = []
var current := ""
var current_host := ""
var bad := {}
var original_hidden := false
var shot := -1
var fire_start := -100.0
var draw_start := -100.0
var clip := ""
var pose := 0
var flashes: Array[int] = []
var _last_pose := -1
var _last_slot := -1
var _last_size := Vector2.ZERO
var _last_ads := -1.0
var _last_kick := -1.0
var _last_sway := Vector3.ZERO
var _last_turn := Vector3.ZERO
var foreground: Foreground
var framing := {}
var _aspect := 1.0

func mount(reader: Actor, bindings: Dictionary) -> void:
    shelf = reader
    mapping = bindings
    if FileAccess.file_exists("res://archive16/framing.json"):
        var profiles: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://archive16/framing.json"))
        if profiles is Dictionary:
            framing = profiles
    vessel = CanvasLayer.new()
    screen = Screen.new()
    for uid: String in shelf.catalog.items:
        var letter := uid.left(1)
        if (not available.has(letter) and uid not in ["E003","E007"]) or not FileAccess.file_exists(shelf.file_for(uid)):
            continue
        present[uid] = true
        if available.has(letter):
            available[letter].append(uid)
    for group in available:
        available[group].sort()
    vessel.layer = 0
    add_child(vessel)
    vessel.add_child(screen)
    screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    screen.mount(shelf)
    finish.load_tiles()
    finish.light(screen.scene)
    screen.view.msaa_3d = Viewport.MSAA_2X
    screen.view.transparent_bg = true
    screen.view.gui_disable_input = true
    screen.visible = false

func label_for(host: String) -> String:
    var uid := asset_for(host)
    if not enabled:
        return "使用原装备    /    逗号键恢复"
    if uid.is_empty():
        return "保留当前装备"
    return uid+"    "+str(shelf.catalog.items[uid].title)

func asset_for(host: String) -> String:
    if not mapping.has(host):
        return ""
    var uid: String = chosen.get(host,mapping[host].id)
    if uid.is_empty() or bad.has(uid) or not present.has(uid):
        return ""
    return uid

func cycle(host: String, step: int) -> String:
    if not mapping.has(host):
        return "请切回人类武器"
    if step == 0:
        chosen.erase(host)
    else:
        var list: Array = available[mapping[host].slot]
        if list.is_empty():
            return "当前包没有这一类模型"
        var n := list.find(asset_for(host))
        chosen[host] = list[posmod(n+step,list.size()) if n>=0 else (0 if step>0 else -1)]
    enabled = true
    return label_for(host)

func _obtain(uid: String) -> Actor:
    if cache.has(uid):
        recent.erase(uid)
        recent.append(uid)
        return cache[uid]
    var obj := Actor.new()
    obj.catalog = shelf.catalog
    obj.directory = shelf.directory
    var status := obj.show_asset(uid)
    if status!=OK:
        obj.free()
        bad[uid] = status
        return null
    obj.pause()
    obj.visible = false
    screen.scene.add_child(obj)
    var layer := Foreground.new()
    if not framing.get(uid) is Dictionary or not layer.attach(obj.model,framing.get(uid,{})):
        obj.free()
        bad[uid] = ERR_INVALID_DATA
        return null
    obj.set_meta("foreground",layer)
    obj.set_meta("finish",finish.dress(obj.model))
    while recent.size()>=MAX_RESIDENT:
        var old := recent.pop_front() as String
        var stale := cache[old] as Actor
        cache.erase(old)
        if stale==actor:
            actor = null
        stale.free()
    cache[uid] = obj
    recent.append(uid)
    return obj

func _load(uid: String, host: String, g) -> bool:
    if actor:
        actor.visible = false
    actor = _obtain(uid)
    current = uid if actor else ""
    if not actor:
        return false
    foreground = actor.get_meta("foreground")
    actor.visible = true
    screen.performer = actor
    screen.reset_camera()
    flashes.clear()
    if actor.record.clips.has("shoot"):
        var track := Marshalls.base64_to_raw(actor.record.follow)
        var span: Dictionary = actor.record.clips.shoot
        for f in range(int(span.start),int(span.end)+1):
            if track.decode_s16((f-1)*26+18)>100:
                flashes.append(f)
    current_host = host
    _last_slot = g.weapon
    shot = g.arms.shot_step
    draw_start = g.clock if g.state=="active" else -100.0
    fire_start = -100.0
    _last_pose = -1
    _last_ads = -1
    _last_size = Vector2.ZERO
    return true

func _at(key: String, value: float) -> void:
    var take: Dictionary = actor.record.clips.get(key,actor.record.clips.aim)
    clip = key if actor.record.clips.has(key) else "aim"
    pose = roundi(lerpf(take.start,take.end,clampf(value,0.0,1.0)))

func _bullet(g, age: float) -> void:
    var left: bool = g.arms.hand_fired < 0
    if actor.record.clips.has("pull"):
        _at("pull",lerpf(0.62,1.0,clampf(age/0.21,0,1)))
        return
    if flashes.is_empty():
        _at("shoot",age/0.19)
        return
    var index: int = 1 if left and flashes.size()>1 else 0
    clip = "shoot"
    # A single event corresponds to one pulse even if a source clip has a burst.
    if age<1.0/24:
        pose = flashes[index]
        return
    var limit := int(actor.record.clips.shoot.end)
    var stop := flashes[index+1]-1 if index+1<flashes.size() else limit
    var start := flashes[index]+1
    if start>stop:
        start = mini(flashes[-1]+1,limit)
        stop = limit
    pose = clampi(start+floori((age-1.0/24)*32),start,mini(stop,start+6))

func _tracked_pose(g) -> void:
    foreground.release_throw(g.state=="active" and g.weapon==4 and g.melee>0 and g.windup<=0.0)
    if g.state!="active":
        _at("aim",0.55+sin(g.t*1.3)*0.18)
        return
    var now: float = g.clock
    var time: float = now-draw_start
    var ratio := clampf(1.0-float(g.melee)/maxf(0.001,g.melee_length),0.0,1.0)
    if g.arms.shot_step!=shot:
        shot = g.arms.shot_step
        fire_start = now
    var age: float = now-fire_start
    if g.weapon==4 and g.melee>0:
        # The host releases a grenade at 37 percent of its motion.
        _at("throw",ratio*(0.599/0.37) if ratio<0.37 else 0.61+(ratio-0.37)*(0.39/0.63))
    elif g.weapon==2 and g.melee>0:
        var hit: float = g.Equipment.HEAVY_HIT if g.heavy else g.Equipment.LIGHT_HIT
        var phase := float(g.edge.pose(ratio,now,g.heavy,g.blade=="axe",g.melee_length))
        _at("power" if g.heavy else "slash",0.46*phase/hit if phase<hit else 0.46+0.54*(phase-hit)/(1.0-hit))
    elif g.weapon<=1 and g.aux.stab>0.0:
        _at("alt" if actor.record.clips.has("alt") else "shoot",1.0-g.aux.stab/g.aux.THRUST)
    elif g.weapon<=1 and g.reload_time>0.0 and age>=1.0/24:
        var part := 1.0-float(g.reload_time)/maxf(0.01,g.reload_max)
        var move := "reload" if actor.record.clips.has("reload") else "nock" if actor.record.clips.has("nock") else "draw"
        _at(move,part)
    elif g.weapon<=1 and age>=0.0 and age<0.20:
        if g.arms.attachment and actor.record.clips.has("alt"):
            _at("alt",0.36+age*2.5)
        else:
            _bullet(g,age)
    elif g.weapon<=1 and g.arms.charge>0.0 and actor.record.clips.has("pull"):
        _at("pull",0.59*g.arms.charge)
    elif time>=0 and time<APPEAR:
        _at("draw",time/APPEAR)
    elif g.weapon<=1 and g.ads>0.12 and actor.record.clips.has("zoom"):
        _at("zoom",0.53*g.ads)
    elif g.weapon<=1 and g.spin>0.1 and actor.record.clips.has("spin"):
        _at("spin",fposmod(now,0.62)/0.62)
    else:
        _at("aim",0.53+sin(now*1.87)*0.18)

func _render(g) -> void:
    var lens: float = g.ads if g.state=="active" and g.weapon<=1 else 0.0
    var kick: float = g.recoil if g.state=="active" and g.weapon<=1 else 0.0
    var size := screen.size
    if size.y<2.0:
        return
    var sway: Vector3 = g.arms.position
    var turn: Vector3 = g.arms.rotation
    if g.state=="active" and g.motion:
        var pace := clampf(Vector2(g.player.velocity.x,g.player.velocity.z).length()*0.19,0.0,1.0)
        sway+=Vector3(sin(g.bob)*0.009,cos(g.bob*2)*0.006-g.sprint*0.045,0.0)*pace*(1.0-lens)
        turn.x -= g.sprint*0.081
    if pose==_last_pose and g.weapon!=4 and absf(lens-_last_ads)<0.001 and absf(kick-_last_kick)<0.001 and size==_last_size and sway.distance_to(_last_sway)<0.001 and turn.distance_to(_last_turn)<0.001:
        return
    if pose!=_last_pose:
        actor.seek_frame(pose)
        _last_pose = pose
    if size != _last_size:
        _aspect = size.x/size.y
        _last_size = size
    _last_ads = lens
    _last_kick = kick
    _last_sway = sway
    _last_turn = turn
    var phase := 0.0
    if clip=="reload":
        var span: Dictionary = actor.record.clips.reload
        phase = float(pose-span.start)/maxf(1.0,span.end-span.start)
    foreground.project(screen.camera,_aspect,lens,sway,turn,kick,phase)
    actor.update_light(screen.pulse,0.83)
    screen.view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _vanilla(g, alive: bool) -> void:
    if original_hidden:
        g.arms.visible = alive
        original_hidden = false
    if actor:
        actor.visible = false
    screen.visible = false
    current = ""
    current_host = ""
    _last_slot = -1

func tick(g) -> void:
    var menu: bool = g.state=="menu"
    if not menu and g.state!="active":
        return
    var alive: bool = menu or (g.player!=null and g.player.respawn<=0)
    var host: String = g.primary if menu else g.weapon_id()
    var uid := asset_for(host) if enabled and alive else ""
    if uid.is_empty() or (not menu and (g._viewing_route() or g.circuit.stopped)):
        _vanilla(g,alive)
        return
    if current!=uid or current_host!=host or _last_slot!=g.weapon:
        if not _load(uid,host,g):
            _vanilla(g,alive)
            return
    _tracked_pose(g)
    g.arms.visible = false
    original_hidden = true
    screen.visible = menu or not (g.Kit.is_scope(host) and g.ads>0.92)
    if screen.visible:
        _render(g)
