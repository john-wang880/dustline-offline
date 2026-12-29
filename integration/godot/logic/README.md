# 武器与终极变异的 Godot 脚本

适用于 Godot 4.7.2。把 `logic` 目录复制到项目根目录后，在代码中载入 `archive_rules.gd`。可离线使用，纯数值部分不依赖模型、插件、输入映射或物理世界。

共 240 款常规武器、6 种试算模式和 8 种终极变异角色。包含历史资料中的记录和独立的估算规则。用于试算和接入测试。角色移动、射线检测、特效、敌我识别和实际扣血由使用方决定。示例靶标的生命降至零后立即换成新目标，便于连续试算。不要把靶标重复生成的行为接到真实角色上。

## 最小接入

```gdscript
extends Node

const Rules = preload("res://logic/archive_rules.gd")
var library := Rules.new()
var weapon: Rules.Weapon

func _ready() -> void:
    if library.configure() != OK:
        push_error("参数表载入失败")
        return
    weapon = library.weapon("A002", "bio", {"mutant":"V005","facing":"front"})
    if not weapon:
        return
    weapon.event.connect(_on_event)
    weapon.activate_enemy()
    weapon.tap("left")

func _process(delta: float) -> void:
    if weapon:
        weapon.advance(delta)

func _on_event(item: Dictionary) -> void:
    if item.type == "impact":
        print(item.label,"   ",item.amount," × ",item.targets)
```

- `library.configure()` 使用目录内的 `parameters.json`。请在导出设置的非资源文件过滤器中加入 `*.json`。也可传入已配置好的 `ArchiveActor.catalog`，此时可用编号取决于模型包范围。
- `weapon_ids()` 和 `mutation_ids()` 返回可用编号。未知编号、模式或变异目标会得到空实例。`library.weapon("A002","match")` 每次创建独立的弹匣和计时状态。
- 同一实例在每次游戏更新时调用一次 `advance(delta)`。单位为秒。按住调用一次 `down("left")`，松手时调用 `up("left")`。点按用 `tap("left")`。右键用 `right`，换弹用 `r`，切回用 `q`，技能用 `f`，战绩用 `v`。蓄力、双持与投掷需要区分按下和松开。失去焦点时可用 `stop()` 清除按键。
- `event` 的 `type` 区分 fire、swing、throw、impact、reload、feed、supply、skill、form、kill 和 lock 等事件。`fire` 携带 `hand`、`power`、`hits`、`bulletCount` 和 `visual`。`reload` 的 `span` 可传给动画控制器。`impact` 的 `amount` 已计入命中和防护，`targets` 为影响人数。
- `snapshot()` 获取弹匣、备弹、双手、冷却、目标、能量、装填剩余时间和累计统计。`aim` 提供当前散布和后坐，`markers` 提供最近的弹着点。`visual` 返回配套基础或形态编号。`hit_value(false,0.0)` 查看当前部位的单次理论伤害。第二项是 0 到 1 的蓄力比例。目标护盾另由 `enemy_factor()` 计算。
- `target({"part":1})` 更换试算目标，会重置其生命和状态。只改变命中部位或方向时可直接设置 `part` 和 `facing`，保留当前目标。真实操作中建议使用 `tap("r")` 等统一入口，以遵守缠绕造成的禁用时间。

## 参数与情景

|字段|可选值和用法|
|---|---|
|模式|match 竞技、bio 变异、challenge 挑战、mech 机甲、head 大头刀战、chicken 小鸡快跑|
|part|0 躯干、1 头部、2 腿部、3 腹部|
|distance|0 近、1 中、2 远。相对距离档位用于伤害与散布试算|
|metres|米数仅用于荣耀刺刀和部分 M4 头盔的距离门槛。未填时由 distance 档位取 1.5、20、40 米|
|bag|额外持有的武器编号数组。魔龙骑士和圣光骑士各为步枪加 5 发备弹，炎魔咆哮为狙击枪加 5 发。当前持有的武器自动计入一次|
|shotgunBonus|末日审判的背包霰弹加成未给出确切数量，默认 0，可传入演示值|
|targets、hp|范围影响 1 到 7 人，基础靶生命可调|
|armor、wall、behind、moving|护甲、隔墙、背身、移动|
|ideal、seed|默认理想命中。传 false 使散布参与判定，用整数 seed 复现同一序列|
|magazine、bioMag、thunder、set|弹匣加成、变异弹匣、雷霆件数 0 到 4、套装件数 1 到 4|
|autoReload、combined、kills|自动换弹、组合形态、已有击破数|
|mutant、facing、late|变异模式指定 V001 至 V008 目标，方向 front、side、back、above 或 below，是否进入终极时刻|
|charged|演示时预充技能能量。正常试算按命中和时间积累|

## 特殊武器

- FN2K暴君（A093）的主弹匣默认 36 / 72，传入 `{"goldProfile":"2016"}` 取同期 35 / 70。右键发射一发下挂霰弹，独立记录 5 颗弹丸的命中数。普通模式下挂 2 发，变异或挑战 4 发。
- 小鸡快跑中捡到一只鸡时调用 `weapon.pickup()` 或 `weapon.tap("p")`。普通主武器补回最多 5 发备弹，已到上限时返回 false。
- 鬼绞（C032）需要按住左键。预热 0.6 秒后连续结算。用 `saw_energy` 读取剩余能量，`saw_running` 读取锯击状态。松手后 5 秒能从 0 恢复到 1，重新启动至少需要 0.2。
- 如意火铳（B019）每发复位 2 秒。雪球炮（B028）蓄力后松开，自动补入下一组。迅猛龙（B022）首次空匣换弹用时暂按普通时长的 65% 估计，装填成功后消耗机会。
- 试算数值、触发限制和出处见规则包里的 `catalog/ammunition.csv`、`catalog/mechanical_sources.csv` 和 `catalog/accuracy.csv`。

## 变异角色

```gdscript
var mother = library.mutation("V007")
mother.final_stage(45)
mother.evolve()
mother.arm(2)
var result = mother.strike({"hero":true,"wall":false,"distance":12.0})
print(result)
```

- `use()` 施放当前技能。传送可传 `{"ally":{"hp":2300,"maxHP":4000,"position":12.0}}`，使用同一字典记录治疗。`strike` 可给出 `heavy`、`hero`、`hit`、`distance` 和 `wall`。终极母体用 `arm(2)` 切射线，`arm(3)` 切回近战。
- `hurt(100,{"type":"bullet","facing":"front"})` 评估减伤及免击退。`snapshot()` 的 immune 表示免击退，仍会受到伤害。重生、感染、使用解药分别用 `revive()`、`infect()`、`recover()`。2 秒使用完成后，背包可读取 `restocked`。开局的 `withSerum` 仅控制生命加成。
- 独立实例自行调用 `advance(delta)`。武器自带的 `enemy` 由武器统一推进，使用 `activate_enemy()` 和 `enemy_evolve()` 即可。

## 装备与目标选项

六种常规体默认带变异血清。构造时传 `{"withSerum":false}` 查看基础生命。用 `rest(true)` 开始等待静止恢复，移动时调用 `rest(false)`。铁甲体 `crouched` 默认关闭，正面站立露腿。终极母体使用 `snapshot().rayAmmo` 和 `rayIn` 查看射线剩余和补充倒计时。历史依据和推算范围见配套资料表。

```gdscript
var gun = library.weapon("A127", "challenge", {"goldPieces":4, "goldProfile":"strong"})
gun.gold_skill()
gun.gold_pickup(true)
print(gun.snapshot().gold)
gun.gold_down()
gun.gold_revive()
```

`goldProfile` 默认用 `strong`，也可传字符串 `"2016"`。只配当前黄金武器时取 `goldPieces=1`。逐槽指定可用 `goldIds` 数组，包含当前编号，同一栏位最多放一件。限期道具编号另列入 `temporary`，计算套装件数时将剔除。未传配装参数时沿用原有独立武器接口。战场急救的包需要拾取，传 `true` 交给队友。阵亡后需有免费次数才能复活。示例保留原弹量。

## 独立装填和条件判定

- A086 的 `hand_loading(0)`、`hand_loading(1)` 分别查询左、右手，两侧剩余时间在 `snapshot().handTime`。收到带 `hand` 和 `span` 的 reload 事件时，仅播放对应一侧。Q 中断未完成的装填。
- A083 调用 `grenade_damage(offset_m, is_friendly)` 取得指定爆心距离的伤害。实战程序可传入碰撞结果。示例里可在创建或更换目标时用 `grenadeOffset` 和 `friendly`。A051 另按挑战、变异和母体区分。
- A031 增强档架枪后 `braced` 为真，`speed` 归零。A049 点左键预热至切枪或装填。A023 右键启动电机。A078、A091 切出后按实测切枪周期和剩余切换时间检查开火。
- `aim` 含横向偏移 lateral、向上漂移 drift、散布半径 scatter 和镜档 scope。数值是模拟目标坐标，需按项目视场角自行换算。局部观察或文字形态只约束相应模式。
- `moonIds` 和 `temporary` 接收当前背包的暗月装备编号与限期装备编号。限期潜能武器不会解锁累计击杀外观。背包 `bag` 里的 MK 路霸会在机甲模式触发飞行加成。
- 挑战模式的 `snapshot().comboChain` 在最后一次击破后 3 秒清零。魔龙骑士的 V 查询始终可用，额外的 display 事件每 90 秒最多一次，只记录本机状态。

## 核验

独立规则包的根目录含 project.godot，进入该目录后执行 `godot --headless --path . --script res://logic/example.gd`。示例使用 AK47 验证换弹到点扣备弹、魔龙骑士验证免耗弹、铁甲体验证盾的正反面、终极母体验证掩体。

配套测试对 3,881 组输入的 15,617 个状态检查点进行数值和事件比较。基准来自同一项目的网页试算。相同输入得到一致结果，原作隐藏公式仍无法独立确认。请在规则包的 catalog 下查看 godot_logic.csv、gameplay.csv、functions.csv、damage.csv 和 mutants.csv。
