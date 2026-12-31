# 赤砂防线 · Dustline

**3.0.0 试玩 2**　[下载 Windows 64 位游戏](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/windows-v3.0.0)　·　[操作说明](PLAY.txt)　·　[装备手册](docs/equipment.md)　·　[下载源码](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/main)

离线第一人称变异战。把 ZIP **完整解压**，双击 `Dustline.exe`，按 **Enter** 开战。无需登录或安装 Godot。程序未签名，需支持 OpenGL 3.3。按 **F11** 切换全屏。

![赤湾船坞实机，M200 影袭、M96 影刺、南瓜高爆与尼泊尔军刀](docs/trial2.jpg)

本次接入[素材分支的 30 件改版装备](https://github.com/john-wang880/dustline-offline/tree/ea1e18f37f3578e0f8ae925fa4d8fc518e8808ca/editions/02/arms)，同步手持模型、第一人称动作、特效与背包缩略图。另有雪人、猴年两种背包外观。

- **挑装备**　按 **B** 打开背包，按 **/** 搜编号，回车选中，按 **B** 装备。按 **I** 可以预览动作，按空格暂停，再用方向键逐帧看。
- **试狙击**　`A091` M200 影袭、`A117` M96 影刺。单击右键开镜，可移动和射击。M96 满蓄时可贯穿 6 个目标。
- **试架枪**　`A031` 黄金加特林增强档可直接射击，站稳后右键架枪，再按一次收起。在背包选中它，退出搜索框后按 **K** 可切换为需要预热的经典档。
- **试近战**　`C002` 尼泊尔军刀，按 **3** 切刀，点右键重击。`C032` 鬼绞，长按左键预热后持续锯击。
- **试投掷**　`D010` 南瓜高爆、`D016` 冰霜手雷。按 **4** 取出，左键远投，右键近抛。

[旧版 Linux 64 位 2.6.1](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.6.1/Dustline-2.6.1-Linux-x64.zip)　·　[历史版本与演示](https://github.com/john-wang880/dustline-offline/releases)

## 先选地图

主菜单按 **N** 再按数字选地图。**1** 白砾关城、**2** 雾岭矿场、**3** 星井古城、**4** 沙港货场、**5** 日灼要塞、**6** 赤湾船坞。新档默认赤湾船坞，16 人、7 回合、标准队友。可以改成 12 人，选择 5、7 或 13 回合，队友武器有基础、标准、精英三档。

| 1　白砾关城 | 2　雾岭矿场 |
|---|---|
| ![关城石桥、拱廊和中庭](arenas/pass.jpg) | ![矿场断桥、七号箱与井架](arenas/quarry.jpg) |
| 从西哨跃上石桥，沿桥面跳上木箱，再跳到东哨。桥下遇袭可以蹲行穿过矮洞。 | 沿铁轨左侧的七号箱连跳，落在断桥西端后右转。踩着黄黑线起跳，落到桥东的木板上。 |

## 跳完断桥，直接守点

[12 秒连续实机 · 从选路线到重刀迎击](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.6.1/Dustline-2.6.1-Relay.mp4)　选**雾岭矿场**，点「跳箱练习」，按住 **M** 再按 **4** 选断桥飞渡。松开 **M**，按 **J** 看四跳示范。画面显示 **4/4** 时按 **C**，直接到桥东守点。想提早练刀，可以在示范途中按 **C**。

**按住 M 再切换**，可以先看对手从哪里来。**V** 换方向，**Z** 换疾袭母体。等你松开 **M**，对方才开始进攻。再次按 **C**，会带着原来的武器槽回到起跳点。从 **K** 单跳练习进入守点时，回来还可以继续练这一跳。换了路线就从新起点开始，示范不改写最佳纪录。

## 守桥，或从对面扑上来

先试**关城 2 号位**。点「终极变异」，把「时段」切到「最后 45 秒」，按 **M**，再按 **2** 选双拱石桥。**Tab** 选人类，**J** 直接练飞扑截击。等白线进入金色区，瞄准母体，点**鼠标右键**。命中时能看见斩印，4 秒后对方复活。想换一把刀就按 **Y** 或 **Shift + Y**。

| 在选点图里选双拱石桥 | 母体还在空中，巨剑已经命中 |
|---|---|
| ![关城选点图，金箭头从矮洞顶指向石桥](docs/pass-briefing.jpg) | ![右键巨剑重击出现斩印](docs/pass-counter.jpg) |

**换边试跳**　对练中按 **C** 换成母体。按 **F**，再按住 **Shift + W**。看到「空格起跳」时按空格。看到松键提示时松开前进和疾跑，准星跟住守卫，按右键出重爪。从矮洞顶扑上石桥要升高 2.49 米，从车库扑向断桥要下降 0.46 米，松键时机也不同。提示按当前速度和落脚面估算，转向、被击退或继续加速都会改变落点。**J** 隐藏或显示提示，**T** 重试，**Z** 换下一处高台。

**进入对局**　回到选点图，按 **V** 把「地面进攻」切到「高台飞扑」，按 **Enter** 开战。人类进入终局按 **E** 变英雄，按 **2** 持剑。母体按 **E** 狂化，再按 **F** 疾袭。烟雾能遮住母体的视线。对方腾空后，还可以横移躲开。对练里的瞄准和松键提示会关闭。

| 雾岭矿场的母体跃过断桥 | 迎着下落的母体抬刀 |
|---|---|
| ![十二人终局中从车库飞来的母体](docs/quarry-pounce.jpg) | ![从桥头仰视，重刀命中](docs/quarry-strike.jpg) |

| 选点 | 白砾关城 · 母体 → 守卫 | 雾岭矿场 · 母体 → 守卫 |
|---|---|---|
| 1 | 检货廊 → 关栈屋顶 | 车库 → 断桥西端 |
| 2 | 矮洞顶 → 双拱石桥 | 排水房 → 井架 |
| 3 | 木棚 → 盐仓 | 吊盘 → 东机房 |
| 4 | 石桥 → 西哨 | 五号厂房 → 破碎站 |
| 战术图 | [高台飞扑](docs/tactics/pass-flight.jpg) · [地面进攻](docs/tactics/pass-street.jpg) | [高台飞扑](docs/tactics/quarry-flight.jpg) · [地面进攻](docs/tactics/quarry-street.jpg) |

解压后在 `Tactics` 文件夹也能找到这四张图。红色菱形与同号金圈对应一组选点。高台图标出两端的水平距离和高差。点位和来路按地图分别记住，退出程序后重置。**0** 恢复轮换。

[18 秒实机](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.6.1/Dustline-2.6.1-Flights.mp4)用脚本操作桌面游戏，保留游戏音效。前半段在关城互换攻守，后半段切到矿场，分两局演示巨剑截击和母体扑上断桥。另有 2.5 版录制的[跳箱和撤退路线](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.6.1/Dustline-2.6.1-Crossings.mp4)与[两处近身交手](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.6.1/Dustline-2.6.1-Blades.mp4)。

## 跳箱与守点

**练一条跳箱路线**　点「跳箱练习」，按住 **M**，再按 **1 至 6** 选路线。松开 **M** 后按 **J** 看示范。按 **W** 助跑，按住空格连跳。上高箱时，离地后再按住 **Ctrl** 收腿。失误后看落点提示，按 **K** 重练这一跳，在两张新图上再按 **J** 可以只看这一跳。按 **T** 从头计时。示范和分段练习都不改写最佳纪录。

点下表中的路线名可看俯视图。桌面版的 `Routes` 目录也有同样的 12 张图。数字按落地顺序排列，右侧的高度从街道地面算起。

| 按键 | 白砾关城 | 雾岭矿场 |
|---|---|---|
| M + 1 | [关栈木箱](docs/routes/pass-01.jpg)，三级连跳登屋顶 | [锯木厂箱阵](docs/routes/quarry-01.jpg)，登上锯木厂屋顶 |
| M + 2 | [西哨窄箱](docs/routes/pass-02.jpg)，贴中线走 | [排水房窄箱](docs/routes/quarry-02.jpg)，留意脚下余量 |
| M + 3 | [盐仓高箱](docs/routes/pass-03.jpg)，跳起后收腿 | [起重机高箱](docs/routes/quarry-03.jpg)，收腿登上东机房 |
| M + 4 | [盐仓折桥](docs/routes/pass-04.jpg)，从木棚转上东哨 | [断桥飞渡](docs/routes/quarry-04.jpg)，前进三跳再右转 |
| M + 5 | [西哨穿桥](docs/routes/pass-05.jpg)，借桥上木箱越过矮墙 | [吊盘接力](docs/routes/quarry-05.jpg)，从机房向西连跳 |
| M + 6 | [检货廊落跳](docs/routes/pass-06.jpg)，从高处落到窄箱上 | [井架高跳](docs/routes/quarry-06.jpg)，借箱顶登上厂房 |

| 西哨穿桥 · M + 5 | 断桥飞渡 · M + 4 |
|---|---|
| ![从西哨出发到东哨的四跳路线](docs/routes/pass-05.jpg) | ![七号箱和断桥的四次落点](docs/routes/quarry-04.jpg) |

**把跳箱变成守点对练**　选好路线后直接按 **C**，按 **V** 让敌人换一条路，按 **Z** 切到疾袭母体。用背包 01 的赤霆，按 **3** 持刀，准星跟住胸口。直线冲来的母体距你约 3.4 米时可以开始按右键重击。斩杀后对方仍会在 4 秒后复活。

| 在石桥西端用重刀截击 | 从七号箱转向断桥 |
|---|---|
| ![母体离开西哨后，右键重击命中](docs/pass-defend.jpg) | ![第三跳落地后右转，对正断桥东端](docs/quarry-jump.jpg) |

回主菜单选「终极变异」和「完整回合」，就能从准备阶段打到终局。

![旧版地图预览](docs/atlas.jpg)

[操作说明](PLAY.txt)　·　[武器伤害和重击前摇](docs/equipment.md)　·　[自定义图案和音效](docs/Custom.txt)　·　[在 Blender 中修改场景](tools/levels/README.md)

## 星井古城的飞扑截击

![在观星台瞄准飞扑的母体，准备右键截击](docs/intercept.jpg)

选「星井古城」和「终极变异」，点「时段」切到「最后 45 秒」。按 **M** 打开选点图，按 **2** 选观星台或 **6** 选日晷台。**J** 进入一对一练习，**Enter** 进入十二人对局。

|想练什么|怎么做|
|---|---|
|空中截杀|选人类开局，手里已经是赤曜巨剑。先站稳，把准星对准母体。白线进入金色区时点鼠标右键，留出挥刀的时间。斩杀后它会在 4 秒后复活。|
|换一把刀|按 **Y** 或 **Shift + Y** 依次换刀。金色区随刀的攻击距离、前摇和准星方向变化。长柄镰刀在日晷台可以先于起跳出手。|
|反过来飞扑|按 **C** 换成母体。观星台先轻按 **S** 后退一步并停稳，日晷台可直接起跑。按 **F**，再按住 **Shift + W**，看到提示时按空格。飞出一小段后松开这两个键，对准英雄胸口点右键。|
|脱离提示|按 **J** 关闭或打开教练提示。**T** 原地重开，保留这一组练习的计数。**Z** 交换两处高台，**C** 互换阵营，换点或换阵营后重新计分。|

金色区按当前站位、朝向和对手的飞行路线估算。收刀之前换武器、偏离目标、移动或打断对手都可能改变结果。十二人对局只在能看见对手且处于危险区域时显示飞扑预警。

## 四跳走完日晷回廊

选「星井古城」，进「跳箱练习」，按住 **M** 再按 **9**，松开 **M** 后按 **J** 看示范。沿星廊北沿起跳，离地后按住 **Ctrl** 收腿，上红棚再直跳日晷台。见到圆盘左转，跳到月台，沿铜边起跳到观星台。被围时也能沿原路撤回，或从日晷台东面的梯子下到街上。

![从日晷台向左转，前方是月台和观星台](docs/sundial.jpg)

## 直接进入最后 45 秒

选「终极变异」，点「时段」切到「最后 45 秒」。按 **M** 打开选点图，按 **Tab** 切人类、母体或随机阵营，按 **Enter** 开战。**1 至 6** 固定古城的一处站位，**0** 恢复轮换。也可以用鼠标操作。

|人类守长桥|母体攻观星台|
|---|---|
|![月夜长桥重击](docs/bridge-cut.jpg)|![从星廊冲跳到观星台，英雄准备横扫](docs/hall.jpg)|
|选 **5**。按 **E** 变身，**1** 用英雄利刃，**2** 拔出英雄剑，右键重击。注意桥的另一头。|选 **2**。按 **E** 狂化，**2** 切换双束射线，**3** 切回利爪。后退一步，停稳后按 **F**，按住 **Shift + W** 助跑，在边沿起跳。飞出一段就松开前进键，落地后用右键重爪。|

![终局选点图里标有双方站位和高度差](docs/briefing.jpg)

英雄使用近战武器守点。变异体可以从侧路绕到背后，看见准星旁的横扫预警时，及时横移躲开。

[2.3 版长桥和观星台实机](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.3.0/Dustline-2.3-Finale.mp4)用脚本操作两局，保留游戏原声。前一局在月夜长桥，约 8.5 秒巨剑扫中三只变异体，约 13.8 秒再斩一只。后一局在白昼观星台，母体冲跳上台，挨过横扫后用重爪反击。

每张地图可以单独固定站位。切换白昼和月夜会保留选择。选「完整回合」可以从准备阶段开始。每次重新启动游戏都从完整回合和轮换站位开始。

## 从屋顶跑一圈

选「星井古城」和「跳箱练习」，按住 **M** 再按 **8**，松开 **M**。按 **J** 看一圈示范，也可以直接按 **C** 开始追逐。

|从织坊跳到铜索吊台|按住 M 查看七个落点|
|---|---|
|![星井上空的木制吊台](docs/ferry.jpg)|![跑过长桥，回到织坊](docs/lap-route.jpg)|

- **抢先跑**　移动后开始计时。跳上前五个标记，进星廊后绕过两只木箱，最后两个标记直接跑过。回到织坊就能接下一圈。掉下去或被感染，按 **T** 重来。
- **迎击**　默认对手从身后的长桥追来。按 **V** 让它从铜匠铺截路，**Z** 切换普通变异体和疾袭母体。**3** 切刀，**右键** 重击。被斩的对手 4 秒后重新加入追逐，复活时与你相距至少 8 米。
- **计时**　单跑与追逐的成绩分开保存。追逐按来路、对手和感染规则区分纪录。示范不计成绩。在正式对局里也能走这条路线，途中跌回地面可以重新爬梯上楼。

[一爪感染环线追逐 · 26 秒](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.2.0/Dustline-2.2-Chase.mp4) 由脚本操作角色，一镜跑完一圈，保留游戏音效。第 5.3、13.1 和 20.8 秒分别能看到三次重击命中，随后出现斩印。整段没有配乐。

## 第一次进古城

1. **练高箱**　右下角选「星井古城」，进「跳箱练习」，按住 **M** 再按 **3** 选「钟楼高箱」。按 **J** 看示范，注意亮起来的按键。按 **W** 助跑，接近箱面时按住空格，离地再按 **Ctrl** 收腿。太早按会变成地面蹲行。普通跳能升高约 1.55 米，收腿能达到约 1.89 米。跳矮了看屏幕上方的提示。
2. **练守点**　直接按 **C** 到钟楼顶。先看变异体从高箱进攻，按 **V** 让它改走侧梯，按 **Z** 练习迎击疾袭母体。切到 **3** 持刀，瞄准胸口，用右键重击。背包 01 的赤霆可在直线来敌相距约 3.4 米时起手。对方仍在爬梯时要考虑高度差。
3. **打一局**　选「终极变异」和人类。想练躲爪，可以把「感染」调到「一爪感染」。普通人类一旦被有效爪击命中就变异。英雄和受保护的角色例外。进入对局后按住 **M**，滚动滚轮查看地面或屋顶，松开继续瞄准。看图期间回合继续。

[完整操作说明](PLAY.txt)　·　[武器伤害和重击前摇](docs/equipment.md)　·　[使用自己的刀战图案和音效](docs/Custom.txt)

## 跳箱与撤退路线

| 星井古城 | 练习重点 | 进入实战后 |
|---|---|---|
| 01 织坊货梯 | 连跳登上南侧织坊 | 沿木桥进星廊，注意侧梯 |
| 02 西风窄箱 | 落地松前进，留在窄箱上 | 从西风台转入染坊 |
| 03 钟楼高箱 | 连过两级 1.72 米高箱，登上 4.85 米高台 | 留一条通往东侧屋顶的退路 |
| 04 屋脊折跳 | 东跳到铜匠铺，折向北吊台，最后向西跳 | 进星廊后向下看，留意追兵的脚步 |
| 05 染坊斜跳 | 斜跳青毯，转向红毯，再跳罗盘砖 | 从西侧接近守在星廊的人类 |
| 06 风楼挑梁 | 从染坊进双拱，第二跳收腿，登上风轮台后右转过梁 | 登顶观星台，木梁和侧梯都能上来 |
| 07 吊台飞渡 | 从织坊跳上铜索吊台，再到钟楼挑板，最后斜跳北箱 | 北箱高 6.17 米，注意吊台和铜匠铺两条来路 |
| 08 城顶环线 | 五次跳跃接两段跑动，沿长桥回到织坊 | 中途可从星廊转向风楼，或从钟楼下到内廊 |
| 09 日晷回廊 | 第一跳收腿上红棚，第二跳登日晷台，左转经月台到观星台 | 从星廊飞扑可越过街道，侧梯和月台也都能上楼 |

![钟楼第二跳，演示下方显示实际按键](docs/coach.jpg)

每条练习用的都是对战场景里的平台。**J** 开始或退出示范，**T** 重来，**Y** 和 **Shift + Y** 向后或向前换路线。自己走出起点才开始计时，完成后保存在本机。示范使用角色的移动、起跳和碰撞逻辑，不会刷新你的成绩。沙港货场还有货箱连跳、贴墙踏板和高箱收腿。日灼要塞可直接对战。

### 在同一张图练守点

**按住 M，再按数字键。** 关城和矿场按 1 至 6 选守点。古城按 1 至 7 或 9 选固定守点，按 8 进环线。沙港可选 1 至 3。练习时打开地图会暂停，滚轮切换地面和高台。左边是路线和落点，右边是每个落点的高度和累计用时。按 **C** 在练跳和守点间切换，无需先跑完路线。

|练跳 · 风楼挑梁|守点 · 钟楼|
|---|---|
|![沿木梁跳上观星台](docs/route-wind.jpg)|![高箱和侧梯的进攻位置](docs/post-bell.jpg)|

[观看风楼四段跳和重刀守点](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.1.0/Dustline-2.1-Outposts.mp4)

看红色字母判断来路。每处守点有两条进攻路线，按 **V** 切换。守点期间按 **Y** 试下一把刀，按 **Shift + Y** 试上一把。按 **T** 重来保留试用刀、来路和战绩。被攻破后双方回到各自的出发点。想只练平地迎击，可以从主菜单进入「刀战特训」。

![月夜守住星廊西端，拦截从红毯跃来的母体](docs/post-night.jpg)

另有两段 2.0 版录制的演示可供参考。[高箱、屋脊与染坊](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.0.0/Dustline-2.0-Routes.mp4)　·　[反制、复活与英雄套装](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.0.0/Dustline-2.0-Combat.mp4)

### 看懂地图

战术地图上方为北。黄三角标出自己，空心符号代表另一层。地面有铜匠铺的低卷帘门和侧门，蹲行可以穿过卷帘。高处有梯子、跨巷木桥和屋顶跳点。人类可以追踪母体，母体可以追踪人类。其余敌人要在 18 米内且视线无遮挡才能看见。

|地面与内廊|高台与屋顶|
|---|---|
|![地面](docs/streets.jpg)|![屋顶](docs/decks.jpg)|

## 变异战

每回合 3 分钟。开局选出两名母体，15 秒后才变身。人类只要有一人坚持到倒计时结束就能获胜。变异体感染全部人类即可获胜。

- **守点**　子弹命中可使变异体减速。捡弹药包会一起补满当前弹匣和备弹。一般击杀增加 10 个攻击力百分点，持刀斩杀增加 20 个百分点。攻击力从 100% 起步，上限 250%。
- **变异体**　感染人类后回满生命。被击倒后等待 4 秒，在随机位置复活，获得 1.2 秒保护。被刀杀也能复活。母体按 **F** 加速并减伤，手持近战武器重击可破盾。
- **经典变异**　人类攻击力满 250% 后，按 **E** 变英雄。
- **终极变异**　进入最后 45 秒前，变异体感染人类后有 15 秒使用解药。按 **E** 注射，2 秒后在新位置恢复人形。阵亡或进入终局会打断注射。最后 45 秒，人类可以按 **E** 变英雄，母体可以按 **E** 变终极母体，再按 **2** 使用双束射线。
- **人类英雄**　只能使用刀剑。按 **1** 持利刃，**2** 持英雄剑，**V** 互换。普通人类的枪械、投掷物和临时武器箱在变身后不可用。

[装备手册](docs/equipment.md)列出 240 件可选装备，含 142 件主武器、39 件副武器、40 件近战和 19 件投掷物。

## 从源码运行

[下载源码压缩包](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/main)后解压。如果用 Git，只需取主分支即可避开历次安装包。

```sh
git clone --depth 1 --single-branch --branch main https://github.com/john-wang880/dustline-offline.git
cd dustline-offline
```

用 Godot **4.7.2** 标准版导入 `project.godot`，按 F5 运行。字体和场景纹理随包提供。新增中文界面文字时需要检查 `display.ttf` 是否包含对应字形。安装同版本的官方导出模板后可导出桌面版。

```sh
godot --headless --path . --import
godot --path .
mkdir -p ../build/Windows ../build/Linux
godot --headless --path . --export-release "Windows Desktop" ../build/Windows/Dustline.exe
godot --headless --path . --export-release Linux ../build/Linux/Dustline.x86_64
```

关城和矿场的点位分别在 `passage.gd` 和 `quarry.gd`，`frontier.gd` 将 Blender 场景与碰撞数据组合起来。[地图制作说明](tools/levels/README.md)包含重建步骤。另三张地图在 `astral.gd`、`depot.gd` 和 `fort.gd`。铜索吊台、环线和日晷回廊分别在 `sky_ferry.gd`、`skyline.gd` 和 `sundial.gd`。母体飞扑、攻防练习和重击时机分别在 `pounce.gd`、`intercept.gd` 和 `cut_meter.gd`。分层地图与守点练习见 `field_map.gd` 和 `outpost.gd`，跳箱计时及示范见 `traversal.gd` 和 `coach.gd`，电脑追击见 `pursuit.gd` 与 `fighter.gd`。回合逻辑在 `main.gd`，终局选点和攻防在 `briefing.gd`、`final_start.gd` 和 `hero_tactics.gd`，刀击反馈在 `blade_feedback.gd`、`melee_audio.gd` 和 `slash.gd`。

[玩法参考和测试范围](docs/field-notes.md)包含移动、追击、变异和整局测试的复现方式。已在 Linux 及 Wine 10 环境验证。Windows 程序未签名，尚未在原生 Windows 设备上测试。

## 资源

[关城与矿场的 Blender 场景](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.6.1/Dustline-2.6.1-Blender.zip)已打包贴图。工程包含[两张图的生成脚本和重建步骤](tools/levels/README.md)，也包含[潮锋短刀的 Blender 源文件](art/shore/README.md)。

本项目使用原创布局、模型、视觉设计和程序音效。截图取自游戏，部分交战画面使用固定测试站位。演示视频由脚本控制角色在游戏中录制。引擎许可见 [Godot License](GODOT-LICENSE.txt) 和 [第三方声明](GODOT-COPYRIGHT.txt)。`display.ttf` 是 [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 的 900 字重子集，字体许可见 [SIL OFL 1.1](OFL.txt)。


地图使用 [Poly Haven 的 CC0 纹理](https://polyhaven.com/license)，具体包括 [石板路](https://polyhaven.com/a/seaworn_stone_tiles)、[旧灰泥墙](https://polyhaven.com/a/plaster_stone_wall_01)、[砂岩砖](https://polyhaven.com/a/sandstone_blocks_05)、[风化木板](https://polyhaven.com/a/weathered_brown_planks)、[旧木板](https://polyhaven.com/a/wood_planks_dirt) 和 [混凝土墙](https://polyhaven.com/a/concrete_wall_007)。

沙港货场新增 [不规则石地](https://polyhaven.com/a/stone_tiles_02)、[岩壁](https://polyhaven.com/a/cliff_side)、[金属板](https://polyhaven.com/a/metal_plate_02)、[旧波纹板](https://polyhaven.com/a/worn_corrugated_iron)、[浅色石砖](https://polyhaven.com/a/white_sandstone_blocks_02)、[灰泥](https://polyhaven.com/a/plastered_wall_05)、[台面石板](https://polyhaven.com/a/sandstone_blocks_08)，同样采用 CC0 许可。
