# 路线、变异规则与测试

## 白砾关城与雾岭矿场

白砾关城用石桥把屋顶串起来，桥下中庭适合横移，箱顶有高差。雾岭矿场以轨道和井架辨别朝向。在断桥东端防守时，正面看得到过桥的人，身后车库也有进攻路线。两处低洞都要按住 Ctrl 再进，松开键后会在头顶有空间时自动起身。进洞的追兵也必须蹲下。每张图有四组不同的开局布阵，另有四个可手选的终局站位。

参考资料用于分析移动、视线、攻防和氛围。两张地图的尺寸、结构、美术和路线由本项目独立制作，使用 [Blender 生成脚本](../tools/levels/README.md) 配合 Godot 的角色控制器。

|资料|观察重点|
|---|---|
|[沙漠守点](https://news.4399.com/gonglue/ssjj/yxgl/wf/498231.html)、[近身走位](https://news.4399.com/gonglue/ssjj/yxgl/dt/613421.html)|高低箱连续起跳、桥洞遮挡与临近出手时的横向移动|
|[实战片段一](https://v.4399pk.com/ssjj/video_286173.htm)、[实战片段二](https://v.4399pk.com/ssjj/video_303192.htm)、[实战片段三](https://v.4399pk.com/ssjj/video_312533.htm)|早期电脑版中的浅色墙体、石铺面、木箱和军用箱的视觉区分|
|[2015 年异变禁区介绍](https://news.4399.com/gonglue/ssjj/xinwen/499552.html)、[守点心得](https://news.4399.com/gonglue/ssjj/yxgl/wf/510275.html)、[2016 年地图解析](https://news.4399.com/gonglue/ssjj/yxgl/dt/671780.html)|山谷工厂环境、木板高台的视野和断桥两端进攻。这里依据图文与公开预览，未核实完整实况影片|

## 星井古城

![星井是区分东西方向的地标](fountain.jpg)

从南市集出发，面向星井时右侧是钟楼和铜匠铺，左侧是西风台和染坊。想上高台防守，可以从织坊一路连跳上去。想抓守在北侧星廊的人，可以从染坊绕西端，也可以走铜匠铺上方的折线路线。进攻时听木板和梯子的声音，防守时用双层地图看另一条路。

从织坊也可以向东跳上铜索吊台。它位于星井上方，木板两头没有护栏。金色压条是起跳的参考线。跳上钟楼挑板后，往左跳北箱，往前跑能到铜匠铺。若在地面被追，沿井沿可以从吊台下方穿过。

星廊北边还有一条回廊。红棚比星廊高 1.682 米，超过普通起跳约 1.55 米的抬脚高度。空中收腿能再抬高约 0.34 米。第二跳落上日晷台，沿圆盘向西经月台跳到观星台。守卫可以反向撤回，变异体也能从东侧梯子上楼。钟面指针每分钟转一圈，准备阶段显示变异倒计时，开战后显示回合剩余时间，练习时跟随场内时钟。

一对一飞扑练习复用正式对局的跳跃、伤害、格挡和复活。母体需要可见目标和足够的助跑空间。进入冲刺前用烟挡住视线可以迫使它重新选路。冲刺后按已经选好的方向移动，不会在半空转向追着玩家。练习的金色区用 60 Hz 步长预测飞行位置，再按当前武器的前摇、攻击距离、夹角和刺击宽度推算出手时间。实际结算仍然检查实体遮挡和受到的攻击。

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
godot --headless --path . --fixed-fps 60 --script res://tests/rehearsal.gd -- gear
for scene in pass quarry; do
  godot --headless --path . --fixed-fps 60 --script res://tests/pursuit_matrix.gd -- "$scene" mixed
  godot --headless --path . --fixed-fps 60 --script res://tests/pursuit_matrix.gd -- "$scene" mixed cargo
  godot --headless --path . --fixed-fps 60 --script res://tests/pursuit_matrix.gd -- "$scene" mixed crawl
done
for scene in pass quarry city night depot fort; do
  godot --headless --path . --fixed-fps 60 --script res://tests/rounds.gd -- "$scene"
done
```

- `tests/atlas.gd` 检查五张地图的切换、日夜偏好、原有计时记录、材质、旗帜和井架转轴。它也在切图的同一帧开启完整回合，检查 11 名电脑角色在新导航区域就绪前没有沿用旧路，就绪后能立即开始寻路。
- `tests/frontier.gd` 逐个检查出生、补给和练习位置。玩家从左、中、右爬上 19 架梯子，变异体从两侧蹲行进入低洞追击。另测了三种形态从洞口跟进、追着移动的守卫出洞并恢复站姿。车库另有九组下梯测试，检查冲过梯脚后是否能在落地两帧内退出原路线。
- `tests/rehearsal.gd` 逐个从 39 个分段起点演示、落地、返回并恢复武器。加 `-- gear` 时每段测试 38 件近战装备。
- `tests/jump_trace.gd` 检查落空诊断、斜向偏移、分段重练和整段纪录保护。`tests/escape.gd` 检查守卫在受威胁时选路、助跑、撤离和被阻断的处理。
- `tests/coach.gd` 运行二十四条路线，检查落点、暂停、取消、返回起点和个人纪录隔离。跳箱测试还涵盖收腿、提前起跳和边缘补跳。
- 给 `tests/coach.gd` 传入 `-- gear`，让 38 件近战装备依次走完二十四条路线，复核不同持械速度下的起跳。
- `tests/route_map.gd` 核对跳点坐标、按键、计时和对练成绩。看图只暂停练习，正式对局继续计时。
- `tests/outpost.gd` 在二十三个固定终点逐一测试两条来路。普通变异体和疾袭母体要靠移动、跳跃或爬梯接近守方。另有 46 组赤霆右键迎击，检查破防、斩印、暂停和四秒复活。
- `tests/late_jump.gd` 让角色实际跑出织坊边沿，再分别于不同帧按空格。吊台飞渡和城顶环线都只认可角色真正起跳后的落点。另在两张地图的连续高箱检查抬脚高度及收腿提示。
- `tests/skyline.gd` 用移动和起跳输入连续跑两圈。在后方追击和前方截路场景检验受击、死亡、重试与复活间距，分别保存计时。
- `tests/radar.gd` 在两张地图以半度为步长旋转视角，检查裁剪后的小地图轮廓是否能绘制。
- `tests/formation.gd` 测试古城的六组队友开局分配和七秒内登台。`tests/veil.gd` 检查烟雾内外的视线、射击、追踪和近身判定。
- `tests/pursuit_matrix.gd` 在古城选择 41 个防守位置。两个电脑角色各自从 20 处出发，逐一追击一名不还手、只有一点生命的静止人类，限定 18 秒首次命中。这 1,640 次检查衡量通路是否可达。
- 对两张新图使用 `mixed` 时，每处都由普通变异体、母体和终极母体从各出发点独立发起追击。`cargo` 检查箱顶或平台上实际放得下玩家的位置。关城是 23 个出发点、50 个指定位置和 32 个额外表面样本，矿场分别为 24、45 和 40，共 11,778 次。部分表面和练习落点相近。`mixed crawl` 另在每张图的矮洞里放置九个蹲姿目标，增加 1,269 次测试。目标固定不动且不还手，限时 18 秒。
- `tests/rounds.gd` 在六种场景各模拟十场 12 人对局，检查角色数量、越界、复活、终局与胜负。玩家原地不动，进入终局时触发变身。统计结果不能预测真人对战的胜率。
- `tests/final_start.gd` 轮换五张地图的终局站位，核对双阵营的朝向、碰撞体、脚下支撑、双方间距，以及回合最后一帧的计时和判胜。
- `tests/positions.gd` 逐个比较选点图标记和 12 名角色的出生位置，覆盖同一帧切图开战、键盘换阵营、固定选点和恢复轮换。
- `tests/skystrike.gd` 从星廊用母体冲跳到高出 1.85 米的观星台。移除其他角色的攻击和推力，分别改变起跳时机、方向和松开前进键的时刻，并检查过晚起跳、未狂化或未开疾袭时相同输入会落在街道。
- `tests/hero_tactics.gd` 检查电脑英雄切刀、瞄准、预警、横移闪避、墙体与烟雾遮挡、弹道、命中归属和换阵营后的取消。 `tests/hero_rig.gd` 检查第三人称巨剑和榴弹炮的握点、挥击轨迹与换装。
- `tests/sundial.gd` 在白昼和月夜用移动、跳跃和空中收腿输入跑完正反两条路线，检查落脚材质、街道净空、起跳高度和宫墙上的钟。
- `tests/intercept.gd` 检查双方攻防、烟雾、减速、打断、死亡、换刀、暂停和复活。攻方用实际按键和鼠标右键完成两条飞扑。
- `tests/cut_meter.gd` 组合两个守点和 38 把刀，每次重新开练，分别在预测区的第一帧、中间和最后一帧短按右键，共 228 次。固定站位和初始朝向，检查是否在对方落地前完成截击，并核对出手时刻。这个测试不能推算移动中的命中率。
