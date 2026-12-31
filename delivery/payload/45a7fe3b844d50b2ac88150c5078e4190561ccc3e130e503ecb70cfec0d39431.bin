## Archive 16. Deterministic numeric sandbox, one instance per loadout.
## Independent of physics, input, UI, and the skeleton controller.
## All times in seconds. Use down(), up(), tap() and advance().
extends RefCounted

signal event(data: Dictionary)

const Mutation = preload("mutation_state.gd")
const Gold = preload("gold_set.gd")
const HP := {"match":100,"bio":2000,"challenge":1300,"mech":1950,"head":100,"chicken":100}
const SKILLS := {"A097":"觉醒","A113":"龙威","A118":"狂热","A120":"能量风暴","A121":"暴怒","C035":"烈风"}
const EPS := 0.0000001
const LEFT := "left"
const RIGHT := "right"

var data: Dictionary
var w: Dictionary
var timing: Dictionary
var values: Dictionary
var options: Dictionary
var id: String
var mode: String
var bio := false
var challenge := false
var mech := false
var melee := false
var thrown := false
var independent_hands := false
var energy_seconds := 0.0
var serial := 0
var events: Array[Dictionary] = []
var markers: Array[Dictionary] = []
var trace: Array[Dictionary] = []
var clock := 0.0
var primary_ready := 0.0
var secondary_ready := 0.0
var ready_at := 0.0
var since_hit := -20.0
var held := false
var right_held := false
var aim_at := 0.0
var charge_start := -1.0
var burst := 0
var burst_mode := false
var zoom := 0
var ice := false
var spool := 0.0
var pair := 0
var combo := 0
var heat := 0.0
var kick := 0.0
var combined := false
var bonus_until := 0.0
var ally_until := 0.0
var armor := false
var wall := false
var behind := false
var moving := false
var part := 0
var distance := 0
var targets := 1
var auto_reload := true
var ideal := true
var is_boss := false
var _rng := 0
var energy := 0.0
var awake := 0
var rage := 0
var rage_mode := false
var vital := 65
var attack_at := -1.0
var last_strike := -10.0
var kills_base := 0
var stats := {"shots":0,"spent":0,"returned":0,"magSpent":0,"hits":0,"damage":0,
    "kills":0,"head":0,"blade":0,"instant":0,"reloads":0,"skills":0}
var basic_hp := 1
var mutant := ""
var facing := "front"
var late := false
var with_serum := true
var stationary := false
var crouched := false
var target_max := 1
var hp := 1
var disable_until := 0.0
var slow_until := 0.0
var target_id := 0
var effects := {}
var loading := {}
var pending := false
var max_ammo := 0
var ammo := 0
var reserve := 0
var extra := 0
var pieces := 1
var arms: Array[int] = []
var capacity: Array[int] = []
var total_start := 0
var enemy_start := 0.0
var enemy: Mutation
var gold: Gold
var classic := false

var buff: bool:
    get: return clock + EPS < bonus_until
var free_ammo: bool:
    get: return id == "A113" and buff
var speed: float:
    get:
        var pace := 1.5 if buff and id == "A113" and challenge else 1.4 if buff and id == "A118" else 1.0
        if gold and gold.active > 0:
            pace *= gold.effect.get("speed",1.0)
        return pace * data.mutation.estimates.howlSpeed if clock + EPS < slow_until else pace
var flight: Dictionary:
    get:
        var aid: bool = mech and (id == "A115" or options.get("road",false))
        return {"time":2 if aid else 1, "speed":1.3 if aid else 1.0}
var charge: float:
    get:
        if not timing.charge or charge_start < 0.0:
            return 0.0
        return clampf((clock-charge_start)/timing.charge,0,1)
var stage: int:
    get:
        if not w.potential:
            return 0
        var n: int = kills_base + stats.kills
        return 3 if n >= 2000 else 2 if n >= 600 else 1 if n >= 200 else 0
var visual: String:
    get:
        if awake > 0:
            return "H003"
        if w.potential:
            var joined := id == "C035" and combined
            var full := id == "A117" and charge >= 0.9999
            if stage:
                return "H%03d" % (int(w.potential)+stage-1+(3 if joined or full else 0))
            if joined:
                return "H001"
            if full:
                return "H002"
        return id
var score: Dictionary:
    get: return w.changed if w.get("changed") and (combined or charge >= 0.9999) else w.score
var aim: Dictionary:
    get:
        var focus := float(score.get("accuracy",65))/100.0
        var steady := float(score.get("stability",70))/100.0
        var sniper: bool = w.kind == "sniper"
        var scale := (0.22 if sniper else 0.55) if zoom > 0 else (4.9 if sniper else 1.0)
        var factor := (0.55 if id == "A019" else 0.72) if burst_mode else 1.0
        var base := (0.85+22*pow(1.0-focus,1.35))*scale*factor
        var scatter := clampf(base*(1.85 if moving else 1.0)*(1.0+0.25*distance)+heat*(1.0-steady)*3.2,1,65)
        return {"scatter":scatter, "drift":kick, "scope":zoom}
var rate: float:
    get:
        if burst_mode and burst == 0:
            return 1.0 / float(values.get("burstInterval",0.4))
        if combined:
            return timing.rate*score.speed/w.score.speed
        return timing.aimRate if zoom else timing.rate
var load_time: float:
    get: return values.get("burstReload",timing.reload) if burst_mode else timing.reload
var can_use: bool:
    get: return energy_seconds > 0
var disarmed: bool:
    get: return not thrown and not melee and clock + EPS < disable_until

static func supports(book: Dictionary, code: String, match_mode: String = "match") -> bool:
    return book.get("weapons",{}).has(code) and HP.has(match_mode)

static func energy_for(code: String, match_mode: String) -> float:
    if match_mode in ["bio","challenge"] and code == "A097":
        return 20.0
    if match_mode == "challenge" and code == "C035":
        return 13.0
    if match_mode in ["bio","challenge","mech"]:
        if code == "A118":
            return 20.0 if match_mode == "challenge" else 10.0
        if code == "A120":
            return 22.0
        if code == "A121":
            return INF
    if match_mode in ["bio","challenge","mech","chicken"] and code == "A113":
        return 25.0
    return 0.0

static func stock(item: Dictionary, match_mode: String, params: Dictionary = {}) -> Dictionary:
    var load_type: String = item.timing.load
    var mag := int(item.mag)
    var is_bio := match_mode == "bio"
    var is_challenge := match_mode == "challenge"
    var suit := clampi(int(params.get("set",1)),1,4)
    var thunder := clampi(int(params.get("thunder",0)),0,4) if item.kind == "machine" else 0
    var normal := int(bool(params.get("magazine",false)))
    var special_pack := int(is_bio and params.get("bioMag",false))
    var add := (normal+special_pack)*(100 if load_type == "pool" else mag)
    if item.id == "A060":
        add = normal*40 + special_pack*20
    var total := mag
    var res := int(item.reserve)
    if load_type == "pool":
        total += add + thunder*50
    elif load_type not in ["none","single"]:
        res += add + thunder*50
        if is_bio and item.id == "A069":
            res += mag
        if is_challenge and item.id == "A097":
            res += mag*2
        if item.moon and suit >= 2:
            res += mag
    var special := 0
    if item.secondary == "grenade":
        special = (4 if is_challenge or is_bio else 2) if item.id == "A093" else (5 if is_bio else 1)
    return {"total":total,"res":res,"set":suit,"special":special}

func _init(book: Dictionary, code: String, match_mode: String = "match", params: Dictionary = {}) -> void:
    if not supports(book,code,match_mode):
        push_error("Unknown Archive 16 weapon or mode " + code + " / " + match_mode)
        return
    data = book
    id = code
    mode = match_mode
    w = book.weapons[id]
    timing = w.timing
    values = w["values"]
    options = params.duplicate(true)
    bio = mode == "bio"
    challenge = mode == "challenge"
    mech = mode == "mech"
    melee = w.kind == "melee"
    thrown = w.kind == "thrown"
    independent_hands = w.leftRight
    energy_seconds = energy_for(id,mode)
    combined = params.get("combined",false) and id == "C035"
    auto_reload = params.get("autoReload",true)
    _rng = int(params.get("seed",0x3105+int(id.right(3))*449)) & 0xffffffff
    vital = int(params.get("health",65))
    kills_base = int(params.get("kills",0))
    basic_hp = maxi(1,int(params.get("hp",HP[mode])))
    classic = params.get("goldProfile") == "2016"
    if classic and id == "A127":
        # Keep the shared timing table intact for other loadouts.
        timing = timing.duplicate()
        timing.reload = 2.44
        timing.swap = 0.75
    var inv := stock(w,mode,params)
    max_ammo = inv.total
    reserve = inv.res
    _configure_gold(params)
    ammo = max_ammo
    extra = inv.special
    pieces = inv["set"]
    arms = [ceili(max_ammo*0.5),floori(max_ammo*0.5)]
    capacity = arms.duplicate()
    total_start = max_ammo + reserve
    target(params)
    if params.get("charged",false):
        prime()

func _configure_gold(params: Dictionary) -> void:
    if not data.get("gold") or (params.get("goldPieces") == null and params.get("goldIds") == null):
        return
    var profile := "2016" if classic else "strong"
    var ids: Variant = params.get("goldIds")
    if ids == null:
        ids = Gold.loadout(data.gold,id,floori(params.goldPieces),profile)
    if not ids is Array:
        return
    var temp: Variant = params.get("temporary")
    var candidate := Gold.new(data.gold,ids,mode,{"profile":profile,"hp":vital,
        "temporary":temp if temp != null else []})
    if not candidate.error.is_empty() or id not in candidate.ids:
        return
    gold = candidate
    var bonus := gold.stock(id)
    max_ammo += int(bonus.extraPool)
    reserve += int(bonus.extraReserve)

func inspect() -> Dictionary:
    var pct := roundi(stats.head*100.0/stats.kills) if stats.kills else 0
    var kept: bool = gold.stock(id).noDrop if gold else w.retained
    return {"kills":stats.kills,"headRate":pct,"damage":stats.damage,"blade":stats.blade,
        "instant":stats.instant,"kept":kept,"stage":stage,"name":w.name}

func clear_target() -> void:
    enemy_start = clock
    enemy = Mutation.new(data.mutation,mutant,{"late":late,"withSerum":with_serum,
        "stationary":stationary,"crouched":crouched}) if not mutant.is_empty() else null
    target_max = enemy.max_hp if enemy else basic_hp
    hp = target_max
    target_id += 1
    effects = {}

func sync_enemy() -> void:
    if enemy:
        enemy.advance(maxf(0.0, clock-enemy_start-enemy.time))
        hp = enemy.hp
        target_max = enemy.max_hp

func shield_type(power: float = 0.0) -> String:
    match id:
        "A056": return "bolt"
        "A078": return "flame"
        "A110" when power >= 0.9999: return "frost"
    return "sniper" if w.kind == "sniper" else "bullet"

func enemy_factor(alternate: bool = false, power: float = 0.0) -> float:
    if not enemy:
        return 1.0
    var kind := "bomb" if thrown else "knife" if melee or alternate else shield_type(power)
    return enemy.ratio(kind,"back" if behind else facing,part)

func activate_enemy() -> bool:
    if not enemy:
        return false
    sync_enemy()
    if not enemy.use({"distance":[1.5,6.0,14.0][distance],"wall":wall}):
        return _wait("正在传送" if enemy.transfer else "对手技能冷却中" if clock < enemy_start+enemy.ready else "对手能量不足")
    _record("enemy",enemy.actor.term+" · "+enemy.history[-1].text)
    var status := enemy.snapshot()
    if status.disarm > 0:
        disable_until = clock + status.disarm
        if disarmed:
            stop()
            zoom = 0
            charge_start = -1
            burst = 0
            _cancel("burst")
            _cancel("swing")
            pending = false
            cancel_load()
    if status.slow > 0:
        slow_until = clock + status.slow
    return true

func enemy_evolve() -> bool:
    if not enemy or not enemy.evolve():
        return false
    sync_enemy()
    _record("enemy","母体进化 · 终极母体")
    return true

func target(params: Dictionary = {}) -> bool:
    if bio and params.has("mutant") and params.mutant:
        if not Mutation.supports(data.get("mutation",{}),params.mutant):
            return false
    basic_hp = maxi(1,int(params.get("hp",basic_hp)))
    mutant = params.get("mutant",mutant) if bio else ""
    facing = params.get("facing",facing)
    late = params.get("late",late)
    with_serum = params.get("withSerum",with_serum)
    stationary = params.get("stationary",stationary)
    crouched = params.get("crouched",crouched)
    disable_until = 0
    slow_until = 0
    armor = params.get("armor",armor)
    wall = params.get("wall",wall)
    behind = params.get("behind",behind)
    moving = params.get("moving",moving)
    is_boss = params.get("boss",is_boss)
    part = clampi(int(params.get("part",part)),0,3)
    distance = clampi(int(params.get("distance",distance)),0,2)
    targets = clampi(int(params.get("targets",targets)),1,7)
    ideal = params.get("ideal",ideal)
    clear_target()
    return true

# Keeping the event queue free of self-bound closures avoids reference cycles
# when a weapon with a pending throw or shell insertion is discarded.
func _schedule(delay: float, kind: String, args: Dictionary = {}) -> void:
    var at := clock+delay
    var index := events.size()
    while index > 0 and events[index-1].at > at:
        index -= 1
    events.insert(index,{"at":at, "kind":kind, "args":args})

func _cancel(kind: String) -> void:
    for i in range(events.size()-1,-1,-1):
        if events[i].kind == kind:
            events.remove_at(i)

func _dispatch(item: Dictionary) -> void:
    var args: Dictionary = item.args
    match item.kind:
        "load":
            _feed()
        "incoming":
            if args.has("strike"):
                if attack_at == args.strike:
                    vital = maxi(0,vital-12)
                    _record("warning","未反击，生命减少 12")
                    attack_at = -1.0
            else:
                _schedule(0.18,"incoming",{"strike":attack_at})
        "swing":
            _swing_contact(args)
        "throw":
            _explode()
        "second":
            impact(args.points,"第二响",{"count":args.count})
        "secondary":
            impact(610 if bio else 118,"榴弹爆炸",{"count":targets})
        "dot":
            if args.target == target_id:
                impact(values.dot,"撕裂",{"count":args.count})
        "burst":
            burst -= 1
            _fire(0,true,0.0)
            _auto_load()

func _rand() -> float:
    _rng = (1664525 * _rng + 1013904223) & 0xffffffff
    return _rng / 4294967296.0

static func _round(n: float) -> float:
    return floor(n*1000.0+0.5)/1000.0

func _record(kind: String, message: String, info: Dictionary = {}) -> Dictionary:
    serial += 1
    var item := {"n":serial,"time":_round(clock),"type":kind,"message":message}
    item.merge(info)
    trace.append(item)
    if trace.size() > 400:
        trace.pop_front()
    event.emit(item)
    return item

func _wait(note: String = "动作未结束") -> bool:
    _record("lock",note)
    return false

func effect(key: String, seconds: float) -> void:
    effects[key] = maxf(effects.get(key,0.0),clock+seconds)

func prime() -> bool:
    if not can_use:
        return _wait("当前模式没有可预充的技能")
    energy = 100
    if id == "A121":
        rage = int(values.maxRage)
    _record("setup","演示用预充完成")
    return true

func incoming(delay: float = 0.65) -> void:
    if not is_finite(delay) or delay < 0.0:
        return
    attack_at = clock+delay
    _cancel("incoming")
    _record("warning","来袭倒计时")
    _schedule(delay,"incoming")

func _gain(n: float) -> void:
    if not can_use or buff or awake:
        return
    if id == "A121":
        if rage == values.maxRage:
            return
        energy += n
        if energy >= 99.999:
            energy = maxf(0.0,energy-100)
            rage += 1
            if rage >= values.maxRage:
                energy = 0.0
            _record("ready","暴怒弹 %d／%d" % [rage,values.maxRage])
    else:
        var before := energy
        energy = minf(100.0,energy+n)
        if energy >= 99.999:
            energy = 100.0
            if before < 99.999:
                _record("ready",SKILLS[id]+"就绪")

func _earn(count: int) -> void:
    var add := mini(maxi(0,max_ammo-ammo),count)
    stats.returned += add
    ammo += add
    if add:
        _record("supply","当前弹匣 +%d" % add,{"amount":add})

func _kill(hit: Dictionary) -> void:
    stats.kills += 1
    if hit.get("head"):
        stats.head += 1
    if hit.get("blade"):
        stats.blade += 1
    if id == "A078":
        _earn(5 if bio else 1)
        if zoom and clock-aim_at < 0.32:
            stats.instant += 1
            _record("honour","瞬狙记录 +1")
    if id == "A120" and hit.get("head"):
        _earn(int(values.regen))
    if id == "C035":
        _gain(18)
    var ashes: bool = w.moon and pieces >= 3 and not is_boss
    var label := "击破 · 灰烬" if ashes else "击破 · 爆头" if hit.get("head") else "击破 · 近战" if hit.get("blade") else "目标击破"
    _record("kill",label,{"ashes":ashes})

func impact(amount: float, caption: String, info: Dictionary = {}) -> int:
    var points := maxi(0,roundi(amount))
    if enemy:
        sync_enemy()
        var kind := "knife" if info.get("blade") else "bomb" if thrown or caption.contains("爆炸") else "effect" if caption == "撕裂" else shield_type(info.get("power",0.0))
        var hit := enemy.hurt(points,{"type":kind,"part":part,"facing":"back" if behind else facing})
        if not hit.is_empty():
            points = hit.loss
            if hit.blocked:
                caption += " · 减伤"
            if hit.immune:
                caption += " · 免击退"
    var count := clampi(int(info.get("count",1)),1,targets)
    if points > 0:
        stats.hits += 1
        stats.damage += points*count
        hp = maxi(0,hp-points)
    var status: Dictionary = info.get("status",{}).duplicate()
    if enemy and enemy.shell:
        status.erase("击飞")
        status.erase("击退")
    for key in status:
        effect(key,status[key])
    var affected := "、".join(status.keys())
    var line := caption + ("  −%d" % points if points else "") + (" × %d" % count if count>1 else "")
    if not affected.is_empty():
        line += " · "+affected
    _record("impact",line,{"amount":points,"targets":count,"label":caption,"affected":affected})
    if not hp:
        _kill(info)
        clear_target()
    return points

func hit_value(alt: bool = false, power: float = 0.0) -> int:
    var key := "alt" if alt else "h"
    if bio:
        key = "altM" if alt else "m"
    elif armor:
        key = "altA" if alt else "a"
    if not alt and not bio and wall and not melee and not thrown:
        key = "wa" if armor else "wall"
    if melee and behind:
        key = "back" + ("Alt" if alt else "") + ("M" if bio else "")
    var d: Dictionary = w.dmg
    var index := 0 if thrown else part
    var value := float(d.get(key,d.h)[index])
    if wall and bio and not melee and not thrown and not alt:
        value *= d.wall[index]/maxf(1,d.h[index])
    if power > 0.0 and d.has("full"):
        var full: float = d["fullM" if bio else "full"][index]
        var src: float = d["m" if bio else "h"][index]
        var endpoint := full*value/maxf(src,1)
        if wall:
            endpoint = minf(full,endpoint*1.7)
        value = lerpf(value,endpoint,power)
    if challenge and w.modes.challenge:
        value *= 1.52
    if bio and w.modes.bio and not values.get("m") and not alt:
        value *= 1.33
    if id == "A124" and bio and pieces >= 4:
        value *= 1.72
    if mode == "head" and index == 1:
        value *= 1.18
    if not melee and not alt and not thrown:
        if gold and gold.active > 0:
            value *= gold.effect.get("damage",1.0)
        var k := 0.025 if w.kind == "sniper" else 0.26 if w.pellets>1 else 0.16 if w.kind=="smg" else 0.09
        value *= 1.0 - k*distance
    return roundi(value)

func _mark(projectiles: int, scale: float = 1.0) -> int:
    var hits := 0
    var aim_info := aim
    var spread := scale*(1.85 if projectiles>1 else 1.0)
    for i in projectiles:
        var a := TAU*_rand()
        var r: float = sqrt(_rand())*aim_info.scatter
        var x := r*cos(a)*spread+sin(heat*1.4)*kick*0.25
        var y := r*sin(a)*spread-kick
        var hit: bool = ideal or sqrt(x*x+y*y)<(8 if part == 1 else 16)
        markers.append({"x":x,"y":y,"hit":hit,"t":clock,"serial":stats.shots})
        if hit:
            hits += 1
    if markers.size()>88:
        markers = markers.slice(-88)
    return hits

func _spend(hand: int = 0) -> bool:
    if free_ammo:
        return true
    if not ammo or (independent_hands and not arms[hand]):
        return false
    ammo -= 1
    stats.spent += 1
    if independent_hands:
        arms[hand] -= 1
    return true

func reload(automatic: bool = false) -> bool:
    if id == "C035":
        if clock+EPS < ready_at:
            return _wait()
        combined = not combined
        ready_at = clock+0.28
        combo = 0
        _record("form","组合形态 · 范围提升" if combined else "拆分形态 · 攻速提升")
        return true
    if loading or clock+EPS < ready_at or pending or burst:
        return false
    if melee or thrown or timing.load == "pool":
        return false if automatic else _wait("连续弹池，无需换弹" if timing.load=="pool" else "无换弹动作")
    if ammo >= max_ammo:
        return false if automatic else _wait("弹匣已满")
    if not reserve:
        return false if automatic else _wait("备弹已用尽")
    charge_start = -1
    zoom = 0
    spool = 0
    rage_mode = false
    var by_one: bool = timing.load == "shell"
    var count := mini(max_ammo-ammo,reserve)
    var span := 0.38 + count*0.4 if by_one else load_time
    loading = {"at":clock,"until":clock+span,"byOne":by_one}
    _record("reload","换弹开始 · %.2f 秒" % span,{"span":span})
    _schedule(0.78 if by_one else span,"load")
    return true

func _feed() -> void:
    if loading.is_empty():
        return
    var n := mini(mini(max_ammo-ammo,reserve),1 if loading.byOne else max_ammo)
    if independent_hands:
        for j in n:
            var slot := 0 if capacity[0]-arms[0] >= capacity[1]-arms[1] else 1
            arms[slot] += 1
    reserve -= n
    ammo += n
    if loading.byOne and ammo < max_ammo and reserve > 0:
        _record("feed","装入 1 发")
        _schedule(0.4,"load")
    else:
        loading.clear()
        stats.reloads += 1
        _record("supply","换弹完成 · %d／%d" % [ammo,reserve])

func cancel_load() -> void:
    if not loading.is_empty():
        loading.clear()
        _cancel("load")
        _record("switch","已中断换弹")

func swap() -> void:
    cancel_load()
    held = false
    right_held = false
    spool = 0
    burst = 0
    zoom = 0
    charge_start = -1
    pending = false
    _cancel("burst")
    _cancel("swing")
    ready_at = clock+(values.get("burstSwap",timing.swap) if burst_mode else timing.swap)
    _record("switch","切回武器 · %.2f 秒" % (ready_at-clock))

func _swing(alt: bool = false) -> bool:
    var secondary: String = w.secondary
    if clock+EPS < ready_at or pending or clock+EPS < primary_ready:
        return false
    var parry := alt and secondary == "parry" and challenge and attack_at >= 0.0 and absf(clock-attack_at) <= 0.18+EPS
    var gale := alt and secondary == "gale" and challenge and energy >= 100.0
    var swirl := alt and secondary == "spinKick" and (challenge or mode == "head") and clock+EPS >= secondary_ready
    var saw := not alt and id == "C032"
    var reach := parry or gale or distance == 0 or (combined and distance == 1)
    var fast: bool = values.get("lightFirst",0.0) and combo == 1 and clock-last_strike < 1.42
    var wind: float = values.get("wind",0.51) if alt else (values.lightNext if fast else values.get("lightFirst",0.14))
    var lag := 0.01 if parry else 0.08 if gale else 0.1 if swirl else 0.05 if saw else wind
    combo = 0 if fast or alt else 1
    last_strike = clock
    pending = true
    var until: float = lag+(values.get("recover",0.41) if alt else values.lightEnd if fast else 0.0)
    var span := maxf(until,0.4 if alt else 1.0/rate)
    primary_ready = clock+(0.13 if saw else 1.4 if swirl else 0.68 if gale else 0.43 if parry else span)
    if parry:
        attack_at = -1.0
        _cancel("incoming")
        stats.skills += 1
    if gale:
        energy = 0.0
        stats.skills += 1
    if swirl:
        secondary_ready = clock+5.0
        stats.skills += 1
    var caption: String = ("重击" if melee else w.altName) if alt else "轻击"
    caption = "一闪" if parry else "烈风" if gale else "龙卷风" if swirl else "锯击" if saw else caption
    _record("swing",caption,{"alt":alt,"lag":lag})
    _schedule(lag,"swing",{"reach":reach,"alt":alt,"gale":gale,"parry":parry,"swirl":swirl,
        "saw":saw,"caption":caption,"lift":secondary=="lift" and alt})
    return true

func _swing_contact(args: Dictionary) -> void:
    pending = false
    stats.shots += 1
    if not args.reach:
        _record("miss","超出近战距离")
        return
    var value := hit_value(args.alt)
    var count := targets if args.swirl or args.gale else 1
    var status := {"击飞":1.2} if args.lift or args.gale else {"反击":1.2} if args.parry else {}
    var factor := 4.0 if args.parry else 2.8 if args.swirl else 2.1 if args.gale else 0.45 if args.saw else 1.0
    var caption: String = args.caption + (" · 背身" if behind and melee else "")
    impact(value*factor,caption,{"blade":true,"head":part==1,"status":status,"count":count})
    if not args.gale and id == "C035":
        _gain(8)

func _explode() -> void:
    var falloff: float = [1.0,0.7,0.31][distance]
    if id == "D002":
        var seconds := 0.25 if behind else 2.2*falloff
        impact(0,"闪光",{"status":{"致盲":seconds},"count":targets})
        return
    var stun := id == "D017" or (id == "D009" and not classic)
    var fx := {"冻结":2.0,"减速":3.5} if id=="D016" and challenge else {"眩晕":1.15} if stun else {}
    var points := hit_value()*falloff
    if id == "D011":
        impact(points*0.65,"第一响",{"count":targets})
        _schedule(0.42,"second",{"points":points*0.65,"count":targets})
    else:
        impact(points,"爆炸",{"count":targets,"status":fx})

func _throw() -> bool:
    if id == "D004" and not bio:
        return _wait("变异手雷仅限变异模式")
    if not _spend():
        return _wait("已投出，可重置后再试")
    stats.shots += 1
    _record("throw","已投出")
    _schedule(0.55,"throw")
    return true

func _auto_load() -> void:
    if not ammo and not free_ammo and reserve > 0 and auto_reload and not burst and not rage_mode and not thrown and not pending:
        reload(true)

func _fire(hand: int = 0, burst_shot: bool = false, power: float = -1.0) -> bool:
    if disarmed:
        return false
    if power < 0:
        power = charge
    var secondary := independent_hands and hand == 1
    var barrier := secondary_ready if secondary else primary_ready
    if loading or pending or clock+EPS < ready_at or (not burst_shot and clock+EPS < barrier):
        return false
    if melee:
        return _swing()
    if thrown:
        return false
    if w.secondary == "hold" and not right_held:
        return _wait("先按住右键，再按左键")
    if timing.spin and spool < 1.0-0.000001:
        return false
    var use_rage := rage_mode and rage > 0
    if not use_rage and not _spend(hand):
        if not burst_shot and not held and not right_held:
            _wait("该手已空，按 R 补弹" if independent_hands else "弹药不足")
        _auto_load()
        return false
    if w.paired:
        hand = pair
        pair = 1-pair
    if use_rage:
        rage -= 1
        if rage <= 0:
            rage_mode = false
    if not burst_shot:
        var span: float = values.get("burstInterval",0.29 if id=="A019" else 0.38) if burst_mode else 1.0/rate
        if secondary:
            secondary_ready = clock+span
        else:
            primary_ready = clock+span
    var awakening := awake > 0
    if awakening:
        awake -= 1
    var tag: String = "三连发" if burst_mode else "龙威" if free_ammo else w.ammoType
    if w.paired or independent_hands:
        tag = "右手" if hand else "左手"
    tag = "暴怒弹" if use_rage else "觉醒" if awakening else "冰霜箭" if ice else tag
    stats.shots += 1
    var count: int = int(values.rageCount if use_rage else w.pellets)
    var hits := _mark(count,1.0-0.63*power if power>0 else 1.0)
    var caption := tag + (" · %d/%d" % [hits,count] if count>1 else "")
    _record("fire",caption,{"hand":hand,"power":power,"hits":hits,
        "bulletCount":count,"visual":"H003" if awakening else visual})
    var heat_factor := 1.0-float(score.get("stability",65))/100.0
    heat = minf(9,heat+1)
    kick = minf(26,kick+1.8*heat_factor*(0.54 if zoom else 1.0))
    if id == "B038" and _rand() < 0.06:
        ready_at = clock+0.92
        _record("misfire","炸膛 · 暂时无法射击")
    elif not hits:
        _record("miss","散布超出目标")
    else:
        _projectile_hit(power,hits,count,tag,use_rage,awakening)
    if id == "A117" and zoom:
        charge_start = clock
    if not burst_shot and burst_mode:
        burst = mini(2,ammo)
        for i in range(1,burst+1):
            _schedule(i*(0.062 if id=="A019" else 0.081),"burst")
    _auto_load()
    return true

func _projectile_hit(power: float, hits: int, pellets: int, tag: String, use_rage: bool, awakening: bool) -> void:
    var points := float(hit_value(false,power))*hits/pellets
    var count := targets if w.explosive else 1
    var caption := tag
    var status := {}
    if use_rage:
        var initial: float = values.rageHit
        var intervals := int(values.dotTotal/values.dot)
        points = initial if mech else maxf(initial,points*0.7)
        count = targets
        status = {"撕裂":intervals}
        for i in range(1,intervals+1):
            _schedule(float(i),"dot",{"target":target_id,"count":count})
    elif awakening:
        points *= 1.85
        count = targets
        caption = "觉醒冲击"
    elif ice:
        var guaranteed := id == "A125" and power >= 0.9999
        var critical := guaranteed or _rand() < 0.12+0.58*power
        if critical:
            points *= 1.52
            count = targets
            caption = "冰霜暴击"
        status = {"减速":2.5}
        if critical and id == "A125":
            status["冻结"] = 1.8
    elif id == "B038" and _rand() < 0.24:
        caption = "爆炸弹"
        points *= 1.6
        count = targets
    elif id == "A117" or w.secondary == "tip":
        var bonus := 2 if id == "A117" and (challenge or bio) else 0
        count = mini(targets,1+floori(power*3.02)+bonus)
        if count > 1:
            caption = "贯穿"
    impact(points,caption,{"head":part==1,"count":count,"status":status,"power":power})
    since_hit = clock
    if id == "A121" and not use_rage:
        _gain(34)
    if id in ["A097","A113","A120"] and not awakening:
        _gain(13 if id == "A097" else 8)
    if id == "A117" and count > 1:
        _record("honour","一击命中 %d 个目标" % count)

func gold_skill() -> bool:
    if not gold or not id.begins_with("A") or id not in gold.counted or not gold.skill or not challenge:
        return _wait("需在挑战模式持有具备黄金技能的永久主武器")
    if loading or disarmed or clock+EPS < ready_at:
        return _wait()
    var fx := gold.activate(targets)
    if not fx.ok:
        return _wait("当前已倒下" if fx.reason == "dead" else "黄金技能冷却中")
    stats.skills += 1
    _record("skill","%s · %d 级" % [gold.snapshot().label,gold.level])
    if fx.damage and fx.targets:
        impact(float(fx.damage)/fx.targets,"撼地震击",{"count":fx.targets,"status":{"击退":0.5}})
    return true

func gold_pickup(ally: bool = false) -> bool:
    if not gold or not gold.alive:
        return false
    gold.hp = vital
    var result := gold.pickup(ally)
    if not result.ok:
        return _wait("生命已满" if result.reason == "full" else "附近没有医疗包")
    vital = gold.hp
    _record("heal",("队友" if ally else "自身")+"拾取医疗包 · +%d" % result.healed)
    return true

func gold_down() -> bool:
    if not gold:
        return false
    var result := gold.death(id)
    if not result.ok:
        return false
    stop()
    cancel_load()
    events.clear()
    burst = 0
    pending = false
    zoom = 0
    spool = 0
    charge_start = -1
    attack_at = -1
    bonus_until = 0
    ally_until = 0
    vital = 0
    _record("down","阵亡 · "+("武器掉落" if result.dropped else "保留武器"))
    return true

func gold_revive() -> bool:
    if not gold:
        return false
    var result := gold.respawn()
    if not result.ok:
        return _wait("没有可用的免费复活次数")
    vital = result.hp
    _record("revive","挑战复活 · 剩余 %d 次" % result.revives)
    return true

func skill() -> bool:
    if gold and gold.skill and challenge and id.begins_with("A") and not w.fSkill:
        return gold_skill()
    if not can_use or not w.fSkill:
        return _wait("该模式没有 F 技能")
    if loading or clock+EPS < ready_at:
        return _wait()
    if energy < 100 or awake or buff:
        return _wait("能量未满或技能仍在生效")
    energy = 0.0
    stats.skills += 1
    if id == "A113":
        var span: float = values.buff if challenge else 8.0
        bonus_until = clock+span
        ally_until = clock+values.team if challenge else 0.0
        _record("skill","龙威 · 免耗弹 %s 秒" % span)
    elif id == "A097":
        awake = 1 if bio else 6
        _record("skill","觉醒 · %d 次" % awake)
    elif id == "A120":
        _record("skill","能量风暴")
        impact(1100 if bio else 530,"直线贯穿",{"count":targets})
    return true

func _alt() -> bool:
    var kind: String = w.secondary
    if loading and id != "A035":
        return _wait("正在换弹")
    if clock+EPS < ready_at or burst:
        return _wait()
    match kind:
        "heavy","lift","spinKick","parry","gale","blade","bladeFX","viper","butt":
            return _swing(true)
        "none":
            return _wait("这件武器没有单独的右键功能")
        "dual":
            return _fire(1)
        "hold","spin":
            _record("hold",w.altName)
        "sight","zoom","scopeCharge":
            zoom = (zoom+1) % (3 if kind=="zoom" else 2)
            aim_at = clock
            if kind == "scopeCharge":
                charge_start = clock if zoom else -1.0
            var label := "开镜 · 开始蓄力" if kind=="scopeCharge" else "瞄准 %d 档" % zoom
            _record("form",label if zoom else "退出瞄准")
        "burst":
            burst_mode = not burst_mode
            _record("form","三连发" if burst_mode else w.primary)
        "tip":
            if not challenge:
                return _wait("只有挑战模式能切换箭头")
            ice = not ice
            _record("form","冰霜箭" if ice else "穿透箭")
        "grenade":
            if not extra:
                return _wait("榴弹已用尽")
            if clock+EPS < secondary_ready:
                return _wait("榴弹冷却")
            extra -= 1
            secondary_ready = clock+1.45
            stats.skills += 1
            _record("skill","榴弹余量 %d" % extra)
            _schedule(0.29,"secondary")
        "dash":
            if not can_use:
                return _wait("当前模式不能开启狂热")
            if energy < 100 or buff:
                return _wait("狂热尚未就绪")
            energy = 0.0
            bonus_until = clock+values.duration
            stats.skills += 1
            if challenge:
                vital = mini(100,vital+30)
            _record("skill","狂热 · 移速 +40%"+("，恢复生命" if challenge else ""))
        "rage":
            if not can_use:
                return _wait("此模式未启用暴怒弹")
            if rage == 0:
                return _wait("先攻击以储存暴怒弹")
            rage_mode = not rage_mode
            if rage_mode:
                stats.skills += 1
            _record("form","暴怒弹" if rage_mode else "常规霰弹")
        _:
            return false
    return true

func down(key: String = LEFT) -> bool:
    if gold and not gold.alive:
        return _wait("当前已倒下")
    if key == LEFT and id == "D004" and not bio:
        return _wait("变异手雷仅限变异模式")
    if disarmed and key in [LEFT,RIGHT,"r","f"]:
        return _wait("缠绕 · 主副武器暂时封锁")
    match key:
        RIGHT:
            if right_held:
                return false
            right_held = true
            return _alt()
        "r":
            return reload()
        "f":
            return skill()
        "v":
            _record("inspect","战绩 · 击破 %d，爆头 %d%%" % [stats.kills,inspect().headRate])
            return true
        "q":
            swap()
            return true
    if key != LEFT or held:
        return false
    if loading and loading.byOne and ammo > 0:
        cancel_load()
    if loading or clock+EPS < ready_at:
        return _wait()
    held = true
    if thrown:
        if not ammo:
            return _wait("已投出，可重置后再试")
        _record("hold","松开投掷")
        return true
    if timing.charge and id != "A117":
        if not ammo:
            return _wait("弹药不足")
        charge_start = clock
        _record("hold","开始蓄力")
        return true
    if timing.spin and spool < 0.9999:
        _record("hold","预热中")
        return true
    if not ammo and not melee and not free_ammo and not rage_mode:
        _auto_load()
        return true if loading else _wait("弹药不足")
    return _fire()

func up(key: String = LEFT) -> bool:
    if key == RIGHT:
        right_held = false
        return true
    if key != LEFT or not held:
        return false
    held = false
    if thrown and ammo:
        return _throw()
    if timing.charge and id != "A117" and charge_start >= 0.0:
        var fired := _fire(0,false,charge)
        charge_start = -1.0
        return fired
    return true

func tap(key: String = LEFT) -> bool:
    var success := down(key)
    up(key)
    return success

func stop() -> void:
    held = false
    right_held = false
    if id != "A117":
        charge_start = -1.0

func _tick(dt: float) -> void:
    var end := clock+dt
    if gold and (gold.cooldown > 0 or gold.active > 0 or gold.pack > 0):
        gold.advance(dt)
    if timing.spin:
        var warm := (held or right_held) and loading.is_empty()
        spool = clampf(spool+dt*(1.0 if warm else -2.6)/timing.spin,0,1)
    if can_use and is_finite(energy_seconds) and not buff and not awake:
        var bonus := id == "A118" and not challenge and clock-since_hit <= 1.25
        _gain(100.0*dt/(values.surge if bonus else energy_seconds))
    kick = maxf(0.0,kick-dt*(2.1 if moving else 3.15))
    heat = maxf(0.0,heat-dt*4.15)
    while not events.is_empty() and end+EPS >= events[0].at:
        var item: Dictionary = events.pop_front()
        clock = item.at
        _dispatch(item)
    clock = end
    sync_enemy()
    for key in effects.keys():
        if clock+EPS >= effects[key]:
            effects.erase(key)
    if held and (w.automatic or independent_hands) and not burst_mode and not loading and clock+EPS >= primary_ready:
        _fire()
    if independent_hands and right_held and not loading and clock+EPS >= secondary_ready:
        _fire(1)

func advance(delta: float) -> bool:
    if not is_finite(delta) or delta < 0 or delta > 600:
        return false
    var until := clock+delta
    while clock < until-0.000000001:
        var next := minf(until,clock+1.0/120.0)
        for t in [primary_ready,secondary_ready,ready_at,bonus_until,events[0].at if events else INF]:
            if t > clock+EPS and t < next:
                next = t
        _tick(next-clock)
    clock = until
    return true

func snapshot() -> Dictionary:
    var state := {
        "id":id, "mode":mode, "clock":_round(clock), "visual":visual,
        "ammo":ammo, "reserve":reserve, "max":max_ammo, "arms":arms.duplicate(), "extra":extra,
        "charge":_round(charge), "energy":_round(energy), "awake":awake, "rage":rage,
        "spool":_round(spool), "buff":_round(maxf(0.0,bonus_until-clock)),
        "status":effects.duplicate(), "stats":stats.duplicate(), "hp":hp, "zoom":zoom,
        "stage":stage, "ice":ice, "loading":_round(loading.until-clock) if loading else 0.0
    }
    if enemy:
        var opponent := enemy.snapshot()
        opponent["id"] = enemy.id
        state["enemy"] = opponent
    if gold:
        var loadout := gold.snapshot()
        loadout.hp = vital
        state["gold"] = loadout
    return state
