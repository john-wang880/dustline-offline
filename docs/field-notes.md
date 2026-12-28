# 星井古城的路线和变异战规则

![星井是区分东西方向的地标](fountain.jpg)

从南市集出发，面向星井时右侧是钟楼和铜匠铺，左侧是西风台和染坊。想上高台防守，可以从织坊一路连跳上去。想抓守在北侧星廊的人，可以从染坊绕西端，也可以走铜匠铺上方的折线路线。进攻时听木板和梯子的声音，防守时用双层地图看另一条路。

从织坊也可以向东跳上铜索吊台。它位于星井上方，木板两头没有护栏。金色压条是起跳的参考线。跳上钟楼挑板后，往左跳北箱，往前跑能到铜匠铺。若在地面被追，沿井沿可以从吊台下方穿过。

## 规则的取舍

赤砂防线使用原创场景和装备。设计时查阅了不同时期的公开玩法说明。不同版本的规则并不完全一致，下表列出在本作中的具体选择。

| 公开记录 | 在赤砂防线里的玩法 |
|---|---|
| [2013 年 11 月的变异体介绍](https://news.4399.com/gonglue/ssjj/xinwen/317219.html) | 人类追踪母体，母体追踪人类。普通变异体可通过感染积累进化条件。 |
| [2014 年 6 月的感染说明](https://news.4399.com/gonglue/ssjj/xinwen/398408.html) | 主菜单可选「一爪感染」或「常规」。前者适合练侧移，后者给近战留下更多容错。 |
| [2014 年 7 月的补给与刀杀规则](https://news.4399.com/gonglue/ssjj/xinwen/402053.html) | 金色武器箱提供临时枪械。持刀斩杀额外得 30 分。为了让追击持续，被斩的变异体也能在 4 秒后复活。 |
| [2015 年 3 月的终极变异说明](https://news.4399.com/gonglue/ssjj/xinwen/492350.html) | 终局时间为最后 45 秒，血清有 15 秒使用窗口。母体可用远程攻击。终局金甲需要连续 12 秒未受伤，受击后保持 2.5 秒。 |
| [2015 年 3 月的地图玩法介绍](https://news.4399.com/gonglue/ssjj/xinwen/497844.html) | 星井古城把高台、巷道、窄板和低门串在一起。每处主要守点都留有其他攻入方式。 |

![在主菜单选择常规或一爪感染](rule.jpg)

[2016 年 9 月片段](https://v.4399pk.com/ssjj/video_303192.htm)约 41.6 秒和[2017 年 5 月片段](https://v.4399pk.com/ssjj/video_320198.htm)约 57.5 秒可以观察持刀起手、接触和击杀提示的先后。仅凭画面不能确认玩家按了哪个鼠标键，也不能证明音轨是纯游戏原声。赤砂防线的音效独立合成，右键重击使用各自的前摇、范围和动作。想测试某一把刀，可以进刀战特训用 **Y** 和 **Shift + Y** 换刀，用 **Z** 切换迎击母体的练习。

## 复现测试

从项目目录运行。引擎版本为 Godot 4.7.2，物理步长为 1/60 秒。

```bash
set -e
godot --headless --path . --import
godot --headless --path . --script res://tools/write_catalog.gd -- check
for file in tests/*.gd; do
  case "$file" in
    tests/rounds.gd|tests/pursuit_matrix.gd) continue ;;
  esac
  godot --headless --path . --fixed-fps 60 --script "res://$file"
done
godot --headless --path . --fixed-fps 60 --script res://tests/coach.gd -- gear
godot --headless --path . --fixed-fps 60 --script res://tests/pursuit_matrix.gd
for scene in city night depot fort; do
  godot --headless --path . --fixed-fps 60 --script res://tests/rounds.gd -- "$scene"
done
```

- `tests/coach.gd` 运行十一条路线，检查落点、暂停、取消、返回起点和个人纪录隔离。跳箱测试还涵盖收腿、提前起跳和边缘补跳。
- 给 `tests/coach.gd` 传入 `-- gear`，让 38 件近战装备依次走完十一条路线，复核不同持械速度下的起跳。
- `tests/route_map.gd` 核对跳点坐标、按键、计时和对练成绩。看图只暂停练习，正式对局继续计时。
- `tests/outpost.gd` 在十个固定终点逐一测试两条来路。普通变异体和疾袭母体要靠移动、跳跃或爬梯接近守方。另有 20 组赤霆右键迎击，检查破防、斩印、暂停和四秒复活。
- `tests/late_jump.gd` 让角色实际跑出织坊边沿，再分别于不同帧按空格。吊台飞渡和城顶环线都只认可角色真正起跳后的落点。另在两张地图的连续高箱检查抬脚高度及收腿提示。
- `tests/skyline.gd` 用移动和起跳输入连续跑两圈。在后方追击和前方截路场景检验受击、死亡、重试与复活间距，分别保存计时。
- `tests/radar.gd` 在两张地图以半度为步长旋转视角，检查裁剪后的小地图轮廓是否能绘制。
- `tests/formation.gd` 测试古城的五组队友开局分配和七秒内登台。`tests/veil.gd` 检查烟雾内外的视线、射击、追踪和近身判定。
- `tests/pursuit_matrix.gd` 在古城选择 34 个防守位置。两个电脑角色各自从 20 处出发，逐一追击一名不还手、只有一点生命的静止人类，限定 18 秒首次命中。这 1,360 次检查衡量通路是否可达。
- `tests/rounds.gd` 在四种场景各模拟十场 12 人对局，检查角色数量、越界、复活、终局与胜负。玩家原地不动，进入终局时触发变身。统计结果不能预测真人对战的胜率。
- `tests/final_start.gd` 轮换三张地图的终局站位，核对双阵营的朝向、碰撞体、脚下支撑、双方间距，以及回合最后一帧的计时和判胜。
- `tests/positions.gd` 逐个比较选点图标记和 12 名角色的出生位置，覆盖同一帧切图开战、键盘换阵营、固定选点和恢复轮换。
- `tests/skystrike.gd` 从星廊用母体冲跳到高出 1.85 米的观星台。移除其他角色的攻击和推力，分别改变起跳时机、方向和松开前进键的时刻，并检查过晚起跳、未狂化或未开疾袭时相同输入会落在街道。
- `tests/hero_tactics.gd` 检查电脑英雄切刀、瞄准、预警、横移闪避、墙体与烟雾遮挡、弹道、命中归属和换阵营后的取消。 `tests/hero_rig.gd` 检查第三人称巨剑和榴弹炮的握点、挥击轨迹与换装。
