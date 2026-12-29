# Standalone loadout and challenge example. Keep the dictionary API in sync with web/gold.js.
extends RefCounted

var book: Dictionary
var mode: String
var profile: String
var error := ""
var ids := []
var tier: Dictionary
var counted := []
var pieces := 0
var skill := ""
var level := 0
var effect := {}
var revives := 0
var magazines := 0
var hp := 0
var ally_hp := 0
var alive := true
var cooldown := 0.0
var active := 0.0
var pack := 0.0

static func _eligible(data: Dictionary, rules: Dictionary, id: String) -> bool:
    return data.items[id].gold or id in rules.added

static func _failure(reason: String) -> Dictionary:
    return {"ok": false, "reason": reason}

static func _remaining(t: float) -> float:
    return maxf(1.0, roundf(t * 1000.0)) / 1000.0 if t > 0 else 0.0

static func loadout(data: Dictionary, id: String, count: int = 4, preset: String = "strong") -> Array:
    if not data.items.has(id) or not data.profiles.has(preset):
        return []
    var result := [id]
    var left := clampi(count, 0, 4) - int(_eligible(data, data.profiles[preset], id))
    for extra in data.defaults:
        if left > 0 and extra[0] != id[0]:
            result.append(extra)
            left -= 1
    result.sort()
    return result

func _init(data: Dictionary, selected: Array, game: String = "match", options: Dictionary = {}) -> void:
    book = data
    mode = game
    profile = options.get("profile", "strong")
    var temp: Variant = options.get("temporary", [])
    if not book.profiles.has(profile):
        error = "profile"
    elif mode not in book.modes:
        error = "mode"
    elif selected.is_empty() or not selected.all(func(id): return book.items.has(id)):
        error = "loadout"
    else:
        var slots := {}
        for id in selected:
            slots[id[0]] = true
        if slots.size() != selected.size():
            error = "slot"
        elif not temp is Array or not temp.all(func(id): return id in selected):
            error = "temporary"
    if not error.is_empty():
        return
    ids = selected.duplicate()
    ids.sort()
    tier = book.profiles[profile]
    var levels_added := 0
    for id in ids:
        if _eligible(book, tier, id) and id not in temp:
            counted.append(id)
            if id[0] == "A":
                skill = book.items[id].skill
            elif id[0] in ["B", "C"]:
                levels_added += 1
    pieces = counted.size()
    if not skill.is_empty():
        level = 1 + int(pieces == 4) + levels_added
        effect = book.skills[skill].levels[level - 1]
    if mode == "challenge" and pieces >= 3:
        revives = int(book.challengeRevives)
    magazines = int(tier.magazines[pieces])
    hp = clampi(floori(options.get("hp", 60)), 1, int(book.maxHP))
    ally_hp = clampi(floori(options.get("allyHP", 50)), 1, int(book.maxHP))

func stock(id: String, current: bool = true) -> Dictionary:
    if not error.is_empty() or not book.items.has(id):
        return _failure(error if not error.is_empty() else "id")
    var item: Dictionary = book.items[id]
    var bonus := int(item.unit) * (magazines if current else int(book.allBags[pieces]))
    return {"extraReserve": 0 if item.pool else bonus, "extraPool": bonus if item.pool else 0,
        "noDrop": item.retained or (current and pieces >= 3 and id in counted)}

func snapshot() -> Dictionary:
    if not error.is_empty():
        return _failure(error)
    var fx := effect if active > 0 else {}
    return {"mode": mode, "profile": profile, "ids": ids.duplicate(), "counted": counted.duplicate(),
        "pieces": pieces, "level": level, "skill": skill,
        "label": book.skills[skill].label if not skill.is_empty() else "",
        "revives": revives, "canRevive": not alive and revives > 0,
        "magazines": magazines, "xpBonus": tier.xpBonus if pieces >= 2 else 0,
        "trail": pieces >= 2, "cooldown": _remaining(cooldown), "active": _remaining(active),
        "pack": _remaining(pack), "hp": hp, "allyHP": ally_hp, "alive": alive,
        "speed": fx.get("speed", 1), "damage": fx.get("damage", 1), "jump": fx.get("jump", 1)}

func activate(targets: float = 1.0) -> Dictionary:
    if not error.is_empty():
        return _failure(error)
    if mode != "challenge":
        return _failure("mode")
    if not alive:
        return _failure("dead")
    if skill.is_empty():
        return _failure("skill")
    if cooldown > 0:
        return _failure("cooldown")
    if not is_finite(targets) or targets < 0:
        return _failure("targets")
    cooldown = effect.cooldown
    active = effect.duration
    pack = effect.get("lifetime", 0)
    var hits := floori(minf(book.maxTargets, targets)) if skill == "quake" else 0
    return {"ok": true, "skill": skill, "targets": hits, "damage": hits * effect.get("hit", 0),
        "knockback": effect.knockback if hits else 0, "active": active, "cooldown": cooldown, "pack": pack}

func pickup(ally: bool = false) -> Dictionary:
    if not error.is_empty():
        return _failure(error)
    if pack <= 0:
        return _failure("pack")
    var healed := mini(int(book.maxHP) - (ally_hp if ally else hp), int(effect.heal))
    if healed <= 0:
        return _failure("full")
    if ally:
        ally_hp += healed
    else:
        hp += healed
    pack = 0.0
    return {"ok": true, "ally": ally, "healed": healed}

static func _tick(t: float, seconds: float) -> float:
    return 0.0 if t <= seconds + 1e-7 else t - seconds

func advance(seconds: float) -> Dictionary:
    if not error.is_empty():
        return _failure(error)
    if not is_finite(seconds) or seconds < 0:
        return _failure("time")
    cooldown = _tick(cooldown, seconds)
    active = _tick(active, seconds)
    pack = _tick(pack, seconds)
    return snapshot()

func death(id: String) -> Dictionary:
    if not error.is_empty():
        return _failure(error)
    if not alive:
        return _failure("dead")
    if id not in ids:
        return _failure("id")
    alive = false
    hp = 0
    active = 0.0
    pack = 0.0
    return {"ok": true, "id": id, "dropped": not stock(id).noDrop, "canRevive": revives > 0}

func respawn() -> Dictionary:
    if not error.is_empty():
        return _failure(error)
    if alive:
        return _failure("alive")
    if not revives:
        return _failure("revives")
    revives -= 1
    alive = true
    hp = int(book.maxHP)
    return {"ok": true, "hp": hp, "revives": revives}
