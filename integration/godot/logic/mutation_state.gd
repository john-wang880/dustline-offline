## Standalone, deterministic simulation of the eight historical entries.
## All numbers come from the local catalogue. Time is in seconds.
## One instance per participant. No input, scene, networking or save state.
extends RefCounted

signal event(data: Dictionary)

const EPS := 0.0000001
var book: Dictionary
var actor: Dictionary
var rules: Dictionary
var estimates: Dictionary
var id: String
var time := 0.0
var history: Array[Dictionary] = []
var late := false
var max_hp := 1
var hp := 1
var energy := 100.0
var shield := false
var ready := 0.0
var active := 0.0
var intangible := 0.0
var rebirth := 0.0
var slow := 0.0
var bound := 0.0
var shell := false
var shell_break := 0.0
var safe_since := 0.0
# Equipment and the temporary cure from infecting a player are independent.
var with_serum := true
var crouched := false
var stationary := false
var can_revive := true
var serum := 0.0
var cure_at := 0.0
var protected_until := 0.0
var fade_until := 0.0
var haste_until := 0.0
var rest_at := 0.0
var ray_ammo := 0
var ray_at := 0.0
var human := false
var restocked := false
var weapon := "claw"
var points := 0
var swing_ready := 0.0
var ally: Dictionary
var position := 0.0
var transfer: Dictionary = {}

var health_limit: int:
    get:
        var base: int = actor.health if with_serum else actor.baseHealth
        return roundi(base * (estimates.lateHealth if late and id != "V008" else 1.0))
var alive: bool:
    get: return hp > 0 and not human
var active_now: bool:
    get: return _before(active)
var phase: bool:
    get: return _before(intangible)
var curing: bool:
    get: return _before(cure_at)
var can_rest: bool:
    get: return stationary and alive and hp < max_hp
var attack_factor: float:
    get: return estimates.lateAttack if late and id != "V008" else 1.0
var movement: float:
    get:
        if human:
            return estimates.humanSpeed if _before(haste_until) else 1.0
        if not alive or not transfer.is_empty() or curing:
            return 0.0
        var speed: float = estimates.lateWalk if late else 1.0
        if id == "V001":
            var p := clampf((1.0 - float(hp) / max_hp) / (1.0 - estimates.windLowFraction), 0, 1)
            speed *= lerpf(rules.windFull, rules.windLowActive, p) if active_now else lerpf(1.0, rules.windLow, p)
        if id == "V005" and shield:
            speed *= estimates.shieldSpeed
        if id == "V006" and phase:
            speed *= estimates.gateSpeed
        if id == "V007" and active_now:
            speed *= estimates.wardSpeed
        return _round(speed)
var visibility: float:
    get:
        var hidden := alive and ((id == "V004" and active_now) or _before(rebirth))
        return rules.ghostOpacity if hidden or _before(fade_until) else 1.0

static func supports(data: Dictionary, code: String) -> bool:
    return data.get("strains", {}).has(code) and data.has("estimates") and data.has("rules")

func _init(data: Dictionary, code: String, options: Dictionary = {}) -> void:
    if not supports(data,code):
        push_error("Unknown Archive 16 mutation code " + code)
        hp = 0
        return
    book = data
    rules = book.rules
    estimates = book.estimates
    actor = book.strains[code]
    id = code
    late = id == "V008" or options.get("late", false)
    with_serum = options.get("withSerum",true)
    crouched = options.get("crouched",false)
    stationary = options.get("stationary",false)
    rest_at = rules.restDelay
    if id == "V008":
        ray_ammo = int(estimates.beamCapacity)
    max_hp = health_limit
    hp = clampi(roundi(options.get("hp", max_hp)), 1, max_hp)
    ally = {"maxHP":4000, "hp":int(options.get("allyHP",2360)), "position":float(options.get("allyAt",12))}

static func _round(n: float) -> float:
    return floor(n * 1000.0 + 0.5) / 1000.0

func _before(end: float) -> bool:
    return time + EPS < end

func _remaining(end: float) -> float:
    return maxf(0.0, _round(end - time))

func _record(kind: String, text: String, info: Dictionary = {}) -> Dictionary:
    var item := {"kind":kind, "time":_round(time), "text":text}
    item.merge(info)
    history.push_back(item)
    if history.size() > 300:
        history.pop_front()
    event.emit(item)
    return item

func snapshot() -> Dictionary:
    return {
        "health":hp, "max":max_hp, "speed":movement, "jump":estimates.lateJump if late else 1.0,
        "vision":visibility, "light":roundi(actor.light*attack_factor),
        "heavy":roundi(actor.heavy*attack_factor), "energy":_round(energy),
        "cooldown":_remaining(ready), "status":_remaining(active),
        "phase":_remaining(intangible), "revive":_remaining(rebirth),
        "slow":_remaining(slow), "disarm":_remaining(bound),
        "targetSpeed":estimates.howlSpeed if _before(slow) else 1.0,
        "withSerum":with_serum, "crouched":crouched, "stationary":stationary,
        "canRevive":can_revive, "curing":_remaining(cure_at),
        "protection":_remaining(protected_until), "fade":_remaining(fade_until),
        "haste":_remaining(haste_until), "restIn":_remaining(rest_at) if can_rest else 0.0,
        "rayAmmo":ray_ammo, "rayIn":_remaining(ray_at),
        "serum":_remaining(serum), "immune":shell, "ward":shield, "collision":not phase,
        "allyHP":ally.hp, "weapon":weapon, "points":points, "late":late, "position":position,
        "human":human, "restocked":restocked
    }

func final_stage(seconds: float = 0.0) -> bool:
    if not is_finite(seconds) or seconds < 0 or seconds > rules.ultimateAt or late or not alive:
        return false
    var fraction := float(hp) / max_hp
    if curing or _before(serum):
        _record("expiry","进入终极时刻，解药失效")
    cure_at = 0
    serum = 0
    late = true
    max_hp = health_limit
    hp = maxi(1,roundi(max_hp*fraction))
    safe_since = time
    _record("late","进入终极时刻，末段倍率为试算值")
    return true

func evolve() -> bool:
    if not alive or id != "V007" or not late:
        return false
    actor = book.strains.V008
    id = actor.id
    max_hp = health_limit
    hp = max_hp
    weapon = "claw"
    active = 0
    ready = 0
    serum = 0
    swing_ready = 0
    shield = false
    ray_ammo = int(estimates.beamCapacity)
    ray_at = 0
    _record("evolve","进化为终极母体")
    return true

func arm(button: int) -> bool:
    if not alive or id != "V008" or button not in [2,3]:
        return false
    weapon = "beam" if button == 2 else "claw"
    _record("switch","切换死亡射线" if button == 2 else "切回近战")
    return true

func revive() -> bool:
    if alive or human or not can_revive:
        return false
    hp = max_hp
    active = 0
    intangible = 0
    ready = 0
    swing_ready = 0
    rebirth = time + rules.respawnHidden
    energy = 100
    safe_since = time
    shell = false
    rest_at = time + rules.restDelay
    if id == "V008":
        ray_ammo = int(estimates.beamCapacity)
        ray_at = 0
    _record("revive","重生隐身",{"seconds":rules.respawnHidden})
    return true

func infect() -> bool:
    if not alive:
        return false
    if not late and not curing and id not in ["V007","V008"]:
        serum = time + rules.serum
        _record("serum","解药可用时间刷新至 %s 秒" % rules.serum,{"seconds":rules.serum})
    return true

func recover() -> bool:
    if not alive or late or curing or not transfer.is_empty() or not _before(serum):
        return false
    serum = 0
    cure_at = time + rules.antidoteTime
    _record("cure","开始使用解药 · %s 秒" % rules.antidoteTime)
    return true

func _complete() -> void:
    human = true
    restocked = true
    shield = false
    shell = false
    shell_break = 0
    cure_at = 0
    serum = 0
    active = 0
    intangible = 0
    rebirth = 0
    transfer.clear()
    protected_until = time + estimates.humanGrace
    fade_until = time + estimates.humanFade
    haste_until = time + estimates.humanBoost
    _record("recover","变回人类，武器和弹药恢复到初始状态")

func rest(value: bool = true) -> bool:
    if not alive:
        return false
    if stationary != value:
        stationary = value
        rest_at = time + rules.restDelay
        _record("rest","停止移动，准备恢复" if stationary else "移动，中断恢复")
    return true

func heal(value: int) -> int:
    if not alive:
        return 0
    var old := hp
    hp = clampi(hp + maxi(0,value),0,max_hp)
    return hp-old

func use(options: Dictionary = {}) -> bool:
    if not alive or not transfer.is_empty() or curing or _before(ready):
        return false
    var key: String = actor.ability
    if key == "beam":
        return arm(3 if weapon == "beam" else 2)
    if key == "gate":
        var other = options.get("ally",ally)
        if not other is Dictionary or not options.get("aimed",true):
            return false
        for f in ["hp","maxHP","position"]:
            if typeof(other.get(f)) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(other[f]):
                return false
        if other.hp <= 0 or other.hp > other.maxHP:
            return false
        transfer = {"at":time+estimates.gateWindup,"to":other}
        ready = time + actor.cooldown
        _record("gate","已锁定队友，准备传送")
        return true
    if key == "block":
        if not shield and energy <= 0.00001:
            return false
        shield = not shield
        _record("block","正面盾展开" if shield else "正面盾收起")
        return true
    ready = time + float(actor.cooldown)
    if key == "howl":
        var hit: bool = options.get("distance",0) <= rules.howlRadius
        if hit:
            slow = time + actor.seconds
            points += int(rules.howlScore)
        _record(key,"范围内减速" if hit else "目标在咆哮范围外",{"hit":hit})
    elif key == "snare":
        var hit: bool = options.get("hit",true) and not options.get("wall",false)
        var hero: bool = options.get("hero",false)
        var damage: int = int(rules.snareHero) if hit and hero else 0
        if hit and not hero:
            bound = time + actor.seconds
            points += int(rules.snareScore)
        var status := "英雄 −%d" % damage if damage else "主副武器封锁"
        _record(key,status if hit else "缠绕弹未命中",{"hit":hit,"damage":damage})
    else:
        var length: float = actor.seconds if actor.seconds else estimates.wardSeconds
        active = time + length
        _record(key,actor.caption,{"seconds":length})
    return true

func strike(options: Dictionary = {}) -> Dictionary:
    if not alive or not transfer.is_empty() or curing or _before(swing_ready):
        return {}
    var ray := weapon == "beam"
    var strong: bool = options.get("heavy",false)
    if ray:
        if not ray_ammo:
            return {}
        ray_ammo -= 1
        if ray_at == 0:
            ray_at = time + estimates.beamRefill
    var reach: float = estimates.clawReach * (1.16 if id == "V006" and strong else 1.0)
    var hit: bool = not options.get("wall",false) and options.get("hit",true)
    hit = hit and (ray or options.get("distance",1.0) <= (reach if strong else reach*0.89))
    swing_ready = time + (estimates.beamWait if ray else estimates.heavyWait if strong else estimates.lightWait)
    var hero: bool = options.get("hero",false)
    var damage := 0
    if hit and hero:
        damage = int(estimates.beamHero) if ray else roundi((actor.heavy if strong else actor.light)*attack_factor)
    var infection := hit and not hero
    var kind := "beam" if ray else "heavy" if strong else "light"
    var label := "死亡射线" if ray else "重击" if strong else "轻击"
    var note := ("感染普通目标" if infection else "命中英雄") if hit else "未命中"
    var result := _record(kind,label + " · " + note,{"damage":damage,"hit":hit,"infection":infection})
    if infection:
        infect()
    return result

func ratio(kind: String = "bullet", facing: String = "front", part: int = 0) -> float:
    if id == "V007" and active_now:
        return rules.wardRatio
    if shield and facing == "front" and (part != 2 or crouched):
        match kind:
            "heroSword": return 0.0
            "heroBomb": return rules.shieldHeroBomb
            "knife": return estimates.shieldKnife
            "sniper": return rules.shieldSniper
            "flame": return rules.shieldFlame
            "bolt": return rules.shieldBoltHead if part == 1 else rules.shieldBoltBody
            "frost": return rules.shieldFrostHead if part == 1 else rules.shieldFrostChest
            "bullet": return rules.shieldRatio
    return 1.0

func hurt(n: float, options: Dictionary = {}) -> Dictionary:
    if not alive or not is_finite(n) or n < 0:
        return {}
    var kind: String = options.get("type","bullet")
    var scale := ratio(kind,options.get("facing","front"),int(options.get("part",0)))
    var blocked := scale < 1.0
    var loss := roundi(n*scale)
    var immune := shell
    if loss > 0:
        hp = maxi(0,hp-loss)
        safe_since = time
        rest_at = time + rules.restDelay
        if shell and shell_break == 0:
            shell_break = time + rules.shellLinger
    if hp == 0:
        can_revive = kind not in ["knife","heroSword"]
        cure_at = 0.0
        ray_at = 0.0
        transfer.clear()
        shell = false
        shell_break = 0
        shield = false
        serum = 0
        active = 0
        rebirth = 0
        intangible = 0
    var note := ("格挡 · " if blocked else "") + "−%d" % loss + (" · 免击退" if immune else "") + (" · 倒下" if not hp else "")
    return _record("hit",note,{"loss":loss,"blocked":blocked,"immune":immune,"scale":scale})

func advance(dt: float) -> bool:
    if not is_finite(dt) or dt < 0.0 or dt > 3600:
        return false
    var finish := time + dt
    while _before(finish):
        var t := time
        var next := finish
        if not transfer.is_empty():
            next = minf(next, transfer.at)
        if cure_at > 0:
            next = minf(next,cure_at)
        if ray_at > 0:
            next = minf(next,ray_at)
        if can_rest:
            next = minf(next,rest_at)
        if shield:
            next = minf(next, t + energy/estimates.shieldDrain)
        if shell_break > 0:
            next = minf(next,shell_break)
        if alive and late and not shell:
            next = minf(next,safe_since+rules.shellWait)
        time = maxf(t,next)
        if alive and id == "V005":
            var speed: float = -estimates.shieldDrain if shield else estimates.shieldRefill
            energy = clampf(energy+speed*(time-t),0,100)
            if energy < 0.000001 and shield:
                energy = 0
                shield = false
                _record("energy","能量耗尽，护盾收起")
        if cure_at > 0 and not _before(cure_at):
            _complete()
        if ray_at > 0 and not _before(ray_at):
            ray_ammo = mini(ray_ammo+1,int(estimates.beamCapacity))
            ray_at = time+estimates.beamRefill if ray_ammo < estimates.beamCapacity else 0.0
        if not transfer.is_empty() and not _before(transfer.at):
            var other: Dictionary = transfer.to
            transfer.clear()
            if other.hp > 0:
                position = other.position
                rest_at = time + rules.restDelay
                var personal := heal(int(rules.heal))
                var group := mini(int(rules.heal),int(other.maxHP-other.hp))
                other.hp += group
                intangible = time+estimates.gateDuration
                active = intangible
                _record("phase","传送完成",{"self":personal, "other":group})
            else:
                _record("cancel","队友已倒下，传送取消")
        if can_rest and not _before(rest_at):
            var gain := heal(maxi(1,roundi(max_hp*estimates.restFraction)))
            rest_at = time + 1
            _record("regen","静止恢复 +%d" % gain,{"gain":gain})
        if shell_break > 0 and not _before(shell_break):
            shell = false
            shell_break = 0
            _record("break","能量外壳消失")
        if alive and late and not shell and not _before(safe_since+rules.shellWait):
            shell = true
            _record("shell","能量外壳就绪，免击退")
    time = finish
    return true
