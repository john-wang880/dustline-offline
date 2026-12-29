# Read JSON lines produced by tests/runtime_pairs.cjs. The paired paths
# evaluate two independent implementations with identical virtual inputs.
extends SceneTree
const Weapon = preload("../integration/godot/logic/weapon_state.gd")
const Mutation = preload("../integration/godot/logic/mutation_state.gd")
const NAMES := {"activateEnemy":"activate_enemy","enemyEvolve":"enemy_evolve","finalStage":"final_stage",
    "shieldType":"shield_type","enemyFactor":"enemy_factor",
    "goldSkill":"gold_skill","goldPickup":"gold_pickup","goldDown":"gold_down","goldRevive":"gold_revive"}
var data: Dictionary
var cases := 0
var samples := 0
var leaf_checks := 0
var failed := 0
var key := ""
var position := 0
var peak_delta := 0.0
var errors := 0
var seen := {}
var report := PackedStringArray(["编号,情景,目标,检查点,数值和状态比较,差异项"])

func _initialize() -> void:
    run.call_deferred()

func mismatch(where: String, reference: Variant, value: Variant) -> void:
    if failed < 18:
        printerr("DRIFT ",cases," ",key," at ",position," ",where.left(127),"  expected ",str(reference).left(98)," got ",str(value).left(98))
    failed += 1

func compare(expected: Variant, got: Variant, where: String) -> void:
    if expected is Dictionary and got is Dictionary:
        if expected.size() != got.size():
            mismatch(where+".size",expected.keys(),got.keys())
        for k in expected:
            if not got.has(k):
                mismatch(where+"/"+str(k),expected[k],null)
            else:
                compare(expected[k],got[k],where+"/"+str(k))
    elif expected is Array and got is Array:
        if expected.size()!=got.size():
            mismatch(where+".length",expected.size(),got.size())
        for i in mini(expected.size(),got.size()):
            compare(expected[i],got[i],where+"["+str(i)+"]")
    elif typeof(expected) in [TYPE_INT,TYPE_FLOAT] and typeof(got) in [TYPE_INT,TYPE_FLOAT]:
        leaf_checks += 1
        var diff := absf(float(expected)-float(got))
        peak_delta = maxf(peak_delta,diff)
        if not is_finite(diff) or diff > 0.00001:
            mismatch(where,expected,got)
    else:
        leaf_checks += 1
        if typeof(expected)!=typeof(got) or expected!=got:
            mismatch(where,expected,got)

func sample_state(unit: RefCounted) -> Dictionary:
    samples += 1
    if unit is Mutation:
        var m := unit as Mutation
        var res := m.snapshot()
        res["id"] = m.id
        res["log"] = []
        for ev in m.history:
            res.log.append([ev.time,ev.kind,ev.get("loss"),ev.get("damage"),ev.get("hit")])
        return res
    var b := unit as Weapon
    var out := b.snapshot()
    out["aim"] = b.aim
    out["speed"] = b.speed
    out["flight"] = b.flight
    out["inspect"] = b.inspect()
    out["estimate"] = [b.hit_value(false),b.hit_value(true),b.hit_value(false,0.63)]
    out["shield"] = [b.shield_type(),b.shield_type(1),b.enemy_factor(),b.enemy_factor(true),b.enemy_factor(false,1)]
    out["energyLock"] = b.disarmed
    out["progress"] = [b.heat,b.kick,b.rate,b.load_time,b.vital,b.ally_until,b.slow_until]
    out["ink"] = b.markers.slice(-3)
    out["events"] = []
    for ev in b.trace:
        out.events.append([ev.type,ev.time,ev.get("amount"),ev.get("bulletCount"),ev.get("hits")])
    if b.ammo+b.reserve+b.stats.spent!=b.total_start+b.stats.returned+b.stats.picked:
        mismatch("conservation",b.total_start+b.stats.returned+b.stats.picked,b.ammo+b.reserve+b.stats.spent)
    if b.independent_hands and b.arms[0]+b.arms[1]!=b.ammo:
        mismatch("capacity",b.ammo,b.arms)
    return out

func case_check(row: Dictionary) -> void:
    var before := failed
    var marks := samples
    var inspected := leaf_checks
    cases += 1
    key = row.code+"/"+row.mode+"/"+row.opts.get("mutant","")
    position = 0
    var unit: RefCounted
    if row.mode == "mutation":
        unit = Mutation.new(data.mutation,row.code,row.opts)
    else:
        unit = Weapon.new(data,row.code,row.mode,row.opts)
    compare(row.initial,sample_state(unit),"start")
    for op in row.ops:
        position += 1
        if op.has("state"):
            compare(op.state,sample_state(unit),"snapshot")
            continue
        var method: String = NAMES.get(op.fn,op.fn)
        if not unit.has_method(method):
            mismatch("missing method",op.fn,method)
            break
        var result = unit.callv(method,op.args)
        if op.ok != null:
            var ok: bool = not result.is_empty() if result is Dictionary else bool(result)
            compare(op.ok,ok,method)
    if failed != before:
        errors += 1
        seen[key] = failed-before
    report.append("%s,%s,%s,%d,%d,%d" % [row.code,row.mode,row.opts.get("mutant",""),samples-marks,leaf_checks-inspected,failed-before])

func run() -> void:
    var args := OS.get_cmdline_user_args()
    if args.size()<2 or not FileAccess.file_exists(args[0]) or not FileAccess.file_exists(args[1]):
        quit(2)
        return
    data = JSON.parse_string(FileAccess.get_file_as_string(args[0]))
    var file := FileAccess.open(args[1],FileAccess.READ)
    var input := 0
    while not file.eof_reached():
        var line := file.get_line()
        if line.is_empty():
            continue
        input += 1
        case_check(JSON.parse_string(line))
        if cases%300==0:
            print("PROGRESS ",cases," matched ",cases-errors," snapshots ",samples," comparisons ",leaf_checks)
    if seen:
        print("RECORDED ",str(seen.keys().slice(0,25)))
    print("PAIR_RESULT ",cases," cases  ",samples," samples  ",leaf_checks," comparisons  ",errors," failed cases  ",failed," deviations  peak ",peak_delta)
    if input!=cases or report.size()!=cases+1 or failed or cases<100:
        quit(1)
        return
    if args.size()>=3:
        var ledger := FileAccess.open(args[2],FileAccess.WRITE)
        ledger.store_string("\ufeff"+"\n".join(report)+"\n")
        ledger.close()
    quit(0)
