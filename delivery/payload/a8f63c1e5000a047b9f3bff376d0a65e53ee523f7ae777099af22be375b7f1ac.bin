# This example is also a headless installation test. It requires no GLBs.
extends SceneTree

const ArchiveRules = preload("archive_rules.gd")
var checks := 0
var failed := 0

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok:
        failed += 1
        printerr(message)

func _initialize() -> void:
    var registry := ArchiveRules.new()
    if registry.configure() != OK:
        printerr("缺少本地参数文件 parameters.json")
        quit(1)
        return
    check(registry.weapon_ids().size()==240 and registry.mutation_ids().size()==8, "目录数量")
    check(not registry.weapon("A000") and not registry.mutation("V009"), "拒绝未知编号")
    check(not registry.weapon("A002","none") and not registry.weapon("A002","bio",{"mutant":"V009"}),"拒绝未知模式或目标")
    var rifle := registry.weapon("A002","match")
    check(rifle.tap() and rifle.ammo==29, "射击扣弹")
    rifle.advance(0.2)
    check(rifle.tap("r"), "开始换弹")
    rifle.advance(2.43)
    check(not rifle.loading.is_empty() and rifle.ammo==29, "换弹未满时长")
    rifle.advance(0.01)
    check(rifle.loading.is_empty() and rifle.ammo==30 and rifle.reserve==59, "弹药守恒")
    print("A002    弹匣 ",rifle.ammo,"    备弹 ",rifle.reserve,"    装填 ",rifle.load_time," 秒")
    var heavy := registry.weapon("A113","challenge",{"charged":true})
    check(heavy.tap("f") and heavy.buff, "龙威")
    heavy.down()
    heavy.advance(0.46)
    heavy.up()
    check(heavy.stats.shots>1 and heavy.ammo==heavy.max_ammo, "免耗弹")
    print("A113    龙威期间射击 ",heavy.stats.shots," 次    消耗 ",heavy.stats.spent," 发")
    var guard := registry.weapon("A002","bio",{"mutant":"V005"})
    check(guard.activate_enemy() and guard.enemy.shield,"正面盾")
    guard.tap()
    var front: int = guard.stats.damage
    guard.advance(0.2)
    guard.facing = "back"
    guard.tap()
    var back: int = guard.stats.damage-front
    check(front>0 and back>front,"盾的正反面")
    print("V005    正面伤害 ",front,"    背面伤害 ",back)
    var mother := registry.mutation("V007")
    check(not mother.evolve() and mother.final_stage(45) and mother.evolve(),"母体进化条件")
    check(mother.id=="V008" and mother.arm(2),"切换射线")
    var blocked := mother.strike({"distance":12,"hero":true,"wall":true})
    mother.advance(1.25)
    var open := mother.strike({"distance":12,"hero":true,"wall":false})
    check(not blocked.hit and open.hit and open.damage>0,"射线遮挡")
    print("V008    射线被挡 ",blocked.damage,"    射线命中英雄 ",open.damage)
    for k in registry.weapon_ids():
        var state := registry.weapon(k)
        check(state.id==k and state.hit_value()>=0,"武器 "+k)
    for k in registry.mutation_ids():
        var state := registry.mutation(k)
        check(state.id==k and state.hp>0,"变异体 "+k)
    print("LOGIC_OK ",checks," checks, ",failed," failures")
    quit(int(failed>0))
