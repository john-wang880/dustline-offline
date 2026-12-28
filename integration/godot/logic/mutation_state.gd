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
var serum := 0.0
var human := false
var restocked := false
var weapon := "claw"
var points := 0
var swing_ready := 0.0
var ally: Dictionary
var position := 0.0
var transfer: Dictionary = {}

var health_limit: int:
    get: return roundi(actor.health * (estimates.lateHealth if late and id != "V008" else 1.0))
var alive: bool:
    get: return hp > 0 and not human
var active_now: bool:
    get: return _before(active)
var phase: bool:
    get: return _before(intangible)
var attack_factor: float:
    get: return estimates.lateAttack if late and id != "V008" else 1.0
var movement: float:
    get:
        if not alive or not transfer.is_empty():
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
    get: return rules.ghostOpacity if alive and ((id == "V004" and active_now) or _before(rebirth)) else 1.0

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
        "serum":_remaining(serum), "immune":shell, "ward":shield, "collision":not phase,
        "allyHP":ally.hp, "weapon":weapon, "points":points, "late":late, "position":position,
        "human":human, "restocked":restocked
    }

func final_stage(seconds: float = 0.0) -> bool:
    if not is_finite(seconds) or seconds < 0 or seconds > rules.ultimateAt or late or not alive:
        return false
    var fraction := float(hp) / max_hp
    late = true
    max_hp = health_limit
    hp = maxi(1,roundi(max_hp*fraction))
    safe_since = time
    _record("late","进入终极时刻")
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
    _record("evolve","进化为终极母体")
    return true

func arm(button: int) -> bool:
    if not alive or id != "V008" or button not in [2,3]:
        return false
    weapon = "beam" if button == 2 else "claw"
    _record("switch","切换死亡射线" if button == 2 else "切回近战")
    return true

func revive() -> bool:
    if alive or human:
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
    _record("revive","重生隐身",{"seconds":rules.respawnHidden})
    return true

func infect() -> bool:
    if not alive:
        return false
    if id not in ["V007","V008"]:
        serum = time + rules.serum
        _record("serum","血清可用时间刷新",{"seconds":rules.serum})
    return true

func recover() -> bool:
    if not alive or not _before(serum):
        return false
    human = true
    restocked = true
    shield = false
    shell = false
    serum = 0
    active = 0
    intangible = 0
    rebirth = 0
    transfer.clear()
    _record("recover","恢复人类状态和初始弹药")
    return true

func heal(value: int) -> int:
    if not alive:
        return 0
    var old := hp
    hp = clampi(hp + maxi(0,value),0,max_hp)
    return hp-old

func use(options: Dictionary = {}) -> bool:
    if not alive or not transfer.is_empty() or _before(ready):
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
    if not alive or not transfer.is_empty() or _before(swing_ready):
        return {}
    var ray := weapon == "beam"
    var strong: bool = options.get("heavy",false)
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

func ratio(kind: String = "bullet", facing: String = "front") -> float:
    if id == "V007" and active_now:
        return rules.wardRatio
    if shield and facing == "front":
        match kind:
            "heroSword": return 0.0
            "heroBomb": return rules.shieldHeroBomb
            "knife": return estimates.shieldKnife
            "bullet": return rules.shieldRatio
    return 1.0

func hurt(n: float, options: Dictionary = {}) -> Dictionary:
    if not alive or not is_finite(n) or n < 0:
        return {}
    var scale := ratio(options.get("type","bullet"),options.get("facing","front"))
    var blocked := scale < 1.0
    var loss := roundi(n*scale)
    var immune := shell
    if loss > 0:
        hp = maxi(0,hp-loss)
        safe_since = time
        if shell and shell_break == 0:
            shell_break = time + rules.shellLinger
    if hp == 0:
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
        if not transfer.is_empty() and not _before(transfer.at):
            var other: Dictionary = transfer.to
            transfer.clear()
            if other.hp > 0:
                position = other.position
                var personal := heal(int(rules.heal))
                var group := mini(int(rules.heal),int(other.maxHP-other.hp))
                other.hp += group
                intangible = time+estimates.gateDuration
                active = intangible
                _record("phase","传送完成",{"self":personal, "other":group})
            else:
                _record("cancel","队友已倒下，传送取消")
        if shell_break > 0 and not _before(shell_break):
            shell = false
            shell_break = 0
            _record("break","能量外壳消失")
        if alive and late and not shell and not _before(safe_since+rules.shellWait):
            shell = true
            _record("shell","能量外壳就绪，免击退")
    time = finish
    return true
