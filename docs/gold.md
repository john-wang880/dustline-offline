# 黄金套装与挑战技能

以 **A127 黄金 AK47、B006 黄金沙漠之鹰、C003 黄金尼泊尔军刀、D009 黄金高爆** 为例。四件都为永久时，挑战模式可用 4 级战场急救和两次免费复活。强档为 AK47 加 152 发备弹，2016 档加 38 发。把 C003 改为限期后只计三件，急救降至 2 级。近战本身的一级和凑齐四件的一级同时失效。

[适用清单](../catalog/gold_sources.csv)逐款列出名称、出处日期、类别、当时用词与期限证据。30 款包括 20 款主武器和 10 款搭配装备。演示默认持有永久版。部分报道只证明该款出现过，未写明使用期限。「限时上架」描述销售时段。实际持有三天或七天的道具需要传入 `temporary`，例如[周年礼包的三天黄金手斧](https://news.4399.com/gonglue/ssjj/xinwen/449342.html)。

## 件数和年代

只数当前背包中符合条件的永久品，每个栏位一件，双持占一栏。同包黄金副武器和黄金近战各为黄金主武器的挑战技能升一级。主武器从 1 级起，四件齐再升一级。单独配黄金高爆只增加件数。

| 永久件数 | 2016 档新增作用 | 强档当前背包额外备匣 | 强档结算经验加成 |
| --- | --- | ---: | ---: |
| 0 或 1 | 一件黄金主武器可用对应挑战技能 | 0 | 0 |
| 2 | 幻影仅本人及队友可见 | 2 | +300% |
| 3 | 挑战免费复活两次，所有背包各武器加一个备匣，当前包黄金武器阵亡保留 | 3 | +300% |
| 4 | 黄金主武器挑战技能再升一级 | 4 | +300% |

- **2016 档**依据[8 月 15 日的规则和技能说明](https://news.4399.com/gonglue/ssjj/yxgl/wq/664081.html)、[8 月 27 日的实战评测](https://news.4399.com/gonglue/ssjj/yxgl/wq/668849.html)、[11 月 16 日的阵亡保留更新](https://news.4399.com/gonglue/ssjj/bbzq/698282.html)和[12 月 9 日的同包要求](https://news.4399.com/gonglue/ssjj/wenda/707397.html)。[7 月 25 日预告](https://news.4399.com/gonglue/ssjj/gonggao/654527.html)曾提到自动复活。演示将阵亡和使用免费次数分成两步。
- **强档**默认在同条件下取较高值，合并了不同时期的记录。按[2017 年 6 月 13 日改版报道](https://games.sina.com.cn/w/y/2017-06-13/fyfzhpq6855881.shtml)，当前背包备匣取最高档，三件时共加三个，其他背包仍保留早期的一个。经验只计一次。跨期组合是本项目的取值选择。
- A125 皓月神弓[2016 年已有独立保留效果](https://news.4399.com/gonglue/ssjj/bbzq/708824.html)，[2017 年 11 月 21 日公告](https://news.4399.com/gonglue/ssjj/bbzq/808141.html)才将它加入套装。强档让它计件，未给它推定黄金挑战技能。A124、B037、C036、D018 属暗月套装，单独计件。
- [后期变动表](../catalog/gold_later.csv)另列黄金 AK 快换、黄金高爆眩晕、黄金近战背刺等。独立模块只处理套装与四种挑战技。接入武器试算后，单件属性由武器脚本另行计算。后期外形和新武器不纳入此表的配装。

## 挑战技归属和演示参数

[失落之城实战](https://news.4399.com/gonglue/ssjj/yxgl/dt/682160.html)和[职业推荐](https://news.4399.com/gonglue/ssjj/yxgl/dt/682160_2.html)记录了四种效果。[关卡攻略](https://news.4399.com/gonglue/ssjj/yxgl/wf/691019.html)描述投放和拾取医疗包。[黄金弩箭](https://news.4399.com/gonglue/ssjj/xinwen/428297.html)按当年资料中的狙击枪归类。[黄金 SCAR](https://news.4399.com/gonglue/ssjj/yxgl/wq/662380.html)、[黄金双持 UZI](https://news.4399.com/gonglue/ssjj/yxgl/wq/672035.html)、[黄金终结者](https://news.4399.com/gonglue/ssjj/yxgl/wq/702164.html)另有单款急救记录。其余按类别推定。

**以下数值均为演示估值**。暂未查到当年按级列明的冷却、持续、伤害或倍率。各行按 1 至 4 级排列，冷却统一为 20、18、16、14 秒，从发动时起算。

| 技能 | 适用编号 | 本项目的试算值 |
| --- | --- | --- |
| 战场急救 `aid` | 步枪与冲锋枪 A055 A058 A082 A087 A094 A101 A104 A127 A128 A135 A138 | 本人移速 ×1.2，持续 4、5、6、7 秒。医疗包保留 8、9、10、11 秒，本人或队友一次回复 25、35、45、55 点 |
| 强力跳跃 `jump` | 狙击枪 A028 A030 A056 | 1 秒内跳跃倍率为 1.6、1.8、2、2.2 |
| 撼地震击 `quake` | 霰弹枪 A057 A134 | 即时打击最多 7 个目标，单体伤害 120、160、200、240，击退 2、3、4、5 个场景单位 |
| 狂怒咆哮 `roar` | 机枪 A029 A031 A103 A137 | 伤害倍率 1.25、1.35、1.45、1.55，移速 ×1.2，持续 4、5、6、7 秒 |

搭配位为 B006、B009、B015、B020、B025，C003、C009、C011、C018 及 D009。独立调用时默认生命上限 100，本人和队友初始分别为 60、50，方便直接看见治疗。与武器试算联动时沿用该角色的当前生命。满血拾取失败时保留医疗包。阵亡清除增益和医疗包，冷却继续。免费复活恢复满血。生命与持续状态的处理均为演示设定。

## 离线调用

脚本读取同一份 [gold.json](../catalog/gold.json)。示例中的 `book` 是该文件解码后的对象。每个实例代表一轮固定配装。JS 先载入 [gold.js](../web/gold.js)，Godot 预加载 [gold_set.gd](../integration/godot/logic/gold_set.gd)。

```js
const ids = ArchiveGold.loadout(book, 'A127', 4, 'strong')
const gold = new ArchiveGold.Bench(book, ids, 'challenge', {profile: 'strong'})
console.log(gold.stock('A127'), gold.activate(), gold.pickup(true))
console.log(gold.advance(7), gold.death('A127'), gold.respawn())
```

```gdscript
const Gold = preload("res://logic/gold_set.gd")

func demo(book: Dictionary) -> void:
    var ids := Gold.loadout(book, "A127", 4, "2016")
    var gold := Gold.new(book, ids, "challenge", {"profile": "2016", "temporary": ["C003"]})
    print(gold.snapshot())
    print(gold.stock("A127"))
    print(gold.activate())
    print(gold.pickup())
```

- `loadout(book, id, pieces, profile)` 保留指定编号，按主、副、近、投顺序补齐空栏。非黄金占一栏时最多配三件。要精确控制配装可直接传编号数组。
- `snapshot()` 返回配装、有效编号、等级、幻影、备匣、经验百分点和当前状态。只有 `challenge` 可发动技能与免费复活。传入 `hp` 和 `allyHP` 可指定开局生命。
- `stock(id, current=true)` 返回额外备弹 `extraReserve`、连续弹池增量 `extraPool` 和保留判定 `noDrop`。普通主副武器按前置弹量折算备匣，A095 按每匣 100 发计入弹池，近战与投掷不追加弹药。这些折算沿用本项目弹匣规则。跨包查询传 `false`。单件自带保留效果独立有效。
- `activate(targets=1)` 返回震击的实际目标数、总伤害 `damage` 和单体击退距离 `knockback`。持续效果查 `snapshot()` 的 `damage`、`speed` 和 `jump` 倍率。场景负责选择目标、实际扣血、移动和显示。
- `advance(seconds)` 推进虚拟时间并返回状态，`cooldown`、`active`、`pack` 都是剩余秒数。`pickup()` 本人拾取，`pickup(true)` 让队友拾取。`death(id)` 判断当前手持装备是否掉落，`respawn()` 仅在阵亡且有免费次数时扣一次。
- 无效动作和异常配装返回 `{ok:false, reason}`。同栏重复、未知编号或未装备的限期编号会使整套配装失效。

## 重建与比对

在仓库根目录运行。若改动基础弹量或清单，先运行 `python3 -B scripts/gold_set.py`。

```sh
python3 -B scripts/gold_set.py --check
workdir=$(mktemp -d)
touch "$workdir/project.godot"
node tests/gold.cjs "$workdir/cases.jsonl"
godot4 --headless --path "$workdir" --script "$PWD/tests/gold.gd" -- "$PWD/catalog/gold.json" "$workdir/cases.jsonl"
```

JS 检查全表配装、限期组合与技能边界，再由 Godot 逐字段回放同一批输入。只需检查 JS 时可直接运行 `node tests/gold.cjs`。
