# 赤砂防线 · ActionScript 3 / Stage3D

[Windows x64 完整包](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/windows-stage3d-v0.10.1)　·　[操作说明](PLAY.txt)　·　[Godot 试玩 8.4.6（Windows）](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/windows-v3.0.10)

本地单人第一人称游戏。ActionScript 3 负责战斗、移动、碰撞和界面。桌面版 Ruffle 在本机运行 SWF 和 Stage3D，运行时从同级 data 目录读取装备与关卡。八张原创地图可切换，提供终极变异、经典变异、跳箱训练和近战对练。

## 0.10.1 变异体追击

- 高台附近短暂丢失视野时，变异体会接着往上爬，减少刚上梯子就掉头的情况。它们也会记住刚搜过的空守点，离开掩体后短时间内避开同一处。
- 困难档冲向一个目标时，远处出现另一个目标，不再轻易掉头。近距离碰到人类英雄，变异体会抓住出剑前的空当往前冲。玩英雄时留意第一只贴身的变异体，别等到它冲到脸上才起手。
- 八张图各有四个守点，在 776 组单只变异体搜寻固定枪声的测试中，35 秒内找到并感染目标的次数从 740 提升到 772。[场景、局限和复测方法](AI.md#追击与搜点)

## 0.10.0 守点路线与支援

- 终极变异或经典变异中按住 **M**，按 **1 到 4** 标记守点，松开 M 看雷达下方的方向、动作和距离。每张地图有四个守点。比如在风蚀星台按 **M＋1** 选南望台，沿南侧双箱上台。标记期间用的数字键不会切武器。
- 普通人类选好点后按 **M＋G**，小队同伴会自行前往。按住 M 能看到名字，再按 G 取消支援。支援中重新选点会通知队友改道，**M＋X** 同时清除路线和集合指令。队友遇敌优先交战。F2 设置的小队人数包含本人，单人时只显示自己的路线。选随机阵营需等到开局变身后才能召集。
- 爬梯时如果下一步落在屋顶下面，人机会重新选路。测试覆盖八张图、32 个守点和 776 组出生点与目的地组合。实战中敌人、兵种和交火会影响到达时间。
- 两个 Windows 启动器共用个人设置、装备和训练记录。第一次运行时会尝试从本机旧版游戏的存档目录中复制最近一份通过文件头和长度检查的存档。保留旧文件，已有共用存档时跳过复制。可随时解压到新文件夹。

## 0.9.9 人机交战与经典变异

- 困难档变异体在出爪前会估计对手能否跑出攻击距离。估计使用本机模拟训练的 17 个系数，随游戏离线运行。追击中的减速、爪击距离、前摇和伤害都沿用原值。[训练数据、验证和复现方法](AI.md)
- 人类小队分别看守入口。队友已经拔刀迎敌时，另一名枪手会尽量拉开距离掩护。小队可以提醒附近能看到自己的同伴，每个枪手仍需亲自发现目标、转身和瞄准。人少时优先选择隔街能互相照应的高台。
- 在经典变异大厅按 **F2** 再按 **Tab**。如果开局人数和感染加成无法让幸存者变身，大厅会提醒你。规则页按当前人数计算两种选择。12 人开局 6 只时，选 **余 1 人** 设为每次 +30%，选 **余 2 人** 设为 +38%。对局中可在这里查看离 250% 还差多少次感染。
- 默认每成功感染一名人类，所有人类的攻击力加 25 个百分点。开局变身、枪杀、刀杀均不加。终极变异仍在最后 45 秒开放英雄。
- [上版的武器演示与动作对照视频](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/stage3d-showcase-v0.9.8) 含换弹中使用近战、握点、轨迹和抛壳的慢放。

## 0.9.8 第一人称动作和抛壳

- 换弹中按住鼠标右键，手臂从当下姿势过渡到刺刀或枪托。松开后接着装弹。每次攻击各自经历出手、命中判定和收回，仍按装备原本的间隔重复。
- 刀、剑和近战副动作根据实际握点带动手肘。挥动轨迹跟随武器接触端，双持时分左右。刺刀前送，枪托侧砸，命中时的镜头反应也跟着动作变化。
- 手枪和冲锋枪、步枪、狙击枪、霰弹枪使用四种弹壳。射击后可看到弹壳旋转弹出、碰撞和落地。手动上膛有延迟，双枪按开火侧分别抛壳。可在 F2 关闭战斗特效。
- [两张新地图的 Blender 工程和 0.9.7 试玩](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/stage3d-scenes-v0.9.7) 包含打包的天空图和已设好转轴的星环、风机。

## 0.9.7 两张新图和跳箱计时

- 大厅按 **N**，方向键或数字选图，回车确认。对局中按 **F2** 切换并重开。前六张的编号不变。较小屏幕上窗口会给标题栏和任务栏留出位置。
- **7 风蚀星台**。88 × 72 米的砂岩观测场，南望台和西眺台从双箱上，孤塔只有北梯。沿东藏馆的高箱上屋顶，再从东侧借跑速跳到彩棚。
- **8 极光隔离站**。76 × 64 米，北廊守西梯，观测塔守南梯。站在停机坪能看到北侧风机，拿步枪走实验楼到洗消台需要靠近边沿再起跳。
- 大厅选跳箱训练。每张图有三条独立路线，**R** 重来，**N** 换线，**G** 切换提示与轨迹。金色是本次，蓝绿色是最佳。左上角看走位，右上角对比分段和高度。每条路线在本地保存最佳时间和分段，最多记录 20 秒的轨迹。控制台开启过的尝试不覆盖最佳成绩。
- 人机能走直线穿过平地，爬梯、转角和跳箱仍走各自的落脚点。标准、困难档对刚发现的可见目标有短暂偏好，近在爪下的目标仍可优先。普通变异体的潜行保留 1.4 秒隐身，受击减速和加速不会再叠加回人后的速度奖励。
- 解压整个压缩包到一个新目录。运行 `Dustline.exe`，显卡兼容问题可试 `Dustline-GL.exe`。两个启动器都使用本地 Ruffle，不需要浏览器。

## 0.9.6 近战与跟肩观战

- 被击倒后自动跟随队友。空格或左键选下一位，右键选上一位，`V` 在跟肩和主视角间切换。贴墙或有队友挡住时镜头会收回。底栏显示当前观战对象的血量、武器、弹匣和动作。复活、解药恢复或新回合会回到本人。
- 第三人称能看清拿的哪把枪。换弹时用刺刀、枪托或其余两种近战副动作，动作结束再接着装弹。普通步枪会先切短刀。命中火花、扣血和声音同一次触发。单独挥空只出现挥动轨迹。
- 观战对象和近处枪手使用各自武器的声音。远处交火会按左右和距离衰减。队友走过木箱、金属板或梯子时按地面材质播放脚步声。隐身、蹲走时不触发普通跑动脚步。换弹中断期间不会响起装匣和拉栓声。
- 经典变异攻击力达到 250% 时，受威胁的人类人机可以成为英雄。人机优先让一人出战，枪手继续掩护。你仍可自己按 `E` 变身。终极变异仍在最后 45 秒开放人类英雄。
- 困难档变异体面对举剑的英雄会尝试侧移，再接近出爪。它要先看到对手，遇到悬崖、墙面或受击减速会放弃横移。母体盾牌只减伤，不提高移动速度。

## 0.9.5 战报与追击

- 按住 `Tab`，按左右方向键在「全场排行」「回合表现」「变异记录」间切换。`PgUp`、`PgDn` 切换回合。变异记录按上下方向键翻页，按 `End` 回到最新。实战继续计时，结算时可以一直按住 `Tab`，读完再松开或按回车。
- 每次感染都记录双方、爪击或射线、攻击力与人数。开始注射时会列出解药的来源，恢复人形时再扣减人数。确认注射后被刀杀只在恢复时扣一次。开局、枪杀和刀杀均不会给人类加攻击力。人数过于悬殊时大厅出现橙色提醒，仍可自由选人数。
- 人类人机会先转身、跟枪，再扣扳机。枪口抬升、移动和突然变向都会影响准度。子弹有实际落点，会先命中前排变异体。穿透弹可继续飞行，遇到实墙停止。霰弹分弹丸判定。可在设置中关闭战斗特效。
- 变异体丢失视线后先追到最后看到的位置，再循枪声、脚步声搜寻。掩体后慢行能甩掉追兵。标准和困难难度会判断换弹空当、绕掩体、侧移躲枪。困难更早判断枪口朝向。准备阶段各自走到待命点，15 秒后在原位变身。
- 想打守点战可以先设 16 人、6 名初始变异体、小队 2 人。想减少变异体之间的配合，把「协作程度」设为「各自追击」。武器档位和追击难度分开设置。

## 0.9.4 近战与投掷

- 从大厅按 `B` 打开背包，按 `/` 输入 `C029`，回车选中钻石剑，再按 `B` 保存。按 `4` 选近战对练，回车开局，按两次 `G` 练习迎击。爪击沿用实战追击、出手与命中判定，练习被抓只记录失误。按 `H` 切换 360 或 3000 血，`T` 复位补弹。
- 四件武器可在重刀前 165 毫秒内迎击一次，打断爪击并将本刀伤害放大到 2.5 倍。持鬼绞按住左键预热，锯齿每秒接触八次，右键可制动重击。夺命双镰按 `R` 切换长镰，组合后攻击距离增加 0.72 米，动作时间增加 22%，伤害提高 48%。满能量时重刀产生旋风，受掩体阻挡。直接被刀刃斩杀的目标出局，远程旋风击倒的目标可以复活。
- 持枪换弹时可用刺刀、枪托、圣光骑士的能量刃或蝰蛇的蛇牙。刺刀与枪托支持长按反复出手，能量刃与蛇牙每次按键出手一次。双持轻刀按左右手分别播放一段挥击。快速命中同一目标时合并伤害数字，结算与音效仍以每次命中为准。
- 备选装备和英雄道具共 248 件，另有 27 种外观，共 37,949 帧。六件装备在同一回合内分别累计至三阶外观，末日审判可保持觉醒造型。背包按 `I` 预览动作，`R` 切换外观，滚轮切换动作，空格暂停，方向键逐帧，`S` 变速，近战按 `H` 定位命中帧。
- 投掷物按住左键远投或右键近抛，松手投出。手雷脱手后使用同一模型参与场景深度遮挡。弹道按墙、地、斜坡的法线反弹。闪光弹可转身避开，双响炮的第二炸有独立跳跃轨迹，冰霜手雷持续减速 2.18 秒。足球高爆可在背包按 `K` 调低威力。悟空高爆松开按键后 3.2 秒引爆。

## 武器与背包

- 暗月双鱼等三把分控双枪可交替点射、双键齐射。左右弹匣、枪口特效和后坐分别计时。暗月套装和黄金套装可叠加，切包和变异保留已经消耗的弹药。解药完成后重新部署，补满主副武器和下挂弹药。
- 寒霜和皓月神弓可以拉弓、换箭头、蓄力穿透或冰冻。弹弓、雪球、下挂榴弹计算飞行时间、重力和沿途阻挡。霰弹逐丸判定，最后按目标合并反馈。
- 末日审判、魔龙骑士、圣光骑士用 F 激活专属技能。暴怒者和风行者用右键。普通武器继续使用 5.5 秒免耗弹强化。
- LR4 魔瞳采用全景镜和测距显示。右键单击切换 4 倍、8 倍、收镜。带瞄具的普通步枪按住右键瞄准。铁管左轮、如意火铳、CZ75 迅猛龙和雪球炮分别处理卡壳、复位、首次空匣快换和自动装填。
- 基础动作共 33,696 帧，额外外观共 4,253 帧。打包时按字节去重，读取时按需解压，原始骨骼姿态逐帧比对。桌面版保持离线运行。

## 对局规则

- 准备结束与被感染时原地变身。保留当前视角、蹲姿、速度和本次收腿轨迹。枪杀复活和解药恢复人形仍会换位置。
- 人类全队从 100% 攻击力开始。每完成一次感染默认增加 25 个百分点，最高 250%。开局选人、任何击杀、助攻和补给均不增加攻击力。F2 的变异规则页可调增幅。
- 刀、刺刀和枪托斩杀使目标本回合出局，尸体留在场上。胜负已定时先结束最后一击、播放斩字与语音，再展开战绩。按住 Tab 可直接查看。
- 母体有独立头顶标识。普通变异体加速持续 3 秒，冷却 30 秒。人类小队默认含 2 人，可设 1～4 人。每张地图选一个高台站稳，条件允许时队友会来支援。
- 玩家抓伤人类后可主动注射。人机要亲自完成感染才会自动使用。已注射者被击杀仍会恢复人形。胜负判定等待最后一支已注射的解药结算。
- 计时器下显示解药回人和刀杀出局人数。变异方人数等于开局人数加有效感染次数，减去恢复人数与出局人数。使用枪械击杀后的复活倒计时计入原阵营。

### 终局射线与近战

- 终极母体进化后按 2 切换双束射线，按 3 切回爪击。射程 36 米，两束分别判定墙体和最近目标，命中同一人只计算一次伤害。20 格能量，停止发射后每秒恢复 1 格。
- 玩家按住左键可反复蓄力。人机出手前亮起 0.72 秒的蓄力光，瞄准点固定，可横移或找掩体。每次对同一英雄最多造成 500 伤害。防抓血清不抵挡射线。
- 标准与困难难度下，变异体会判断守卫是否在换弹、附近有几支枪在掩护，尝试从侧面截住跑动的目标。爪击在生效帧检查距离、视野和角度。人机切短刀要先拔刀，使用刺刀或枪托时只会暂停换弹。

### 本地控制台

F3 进入本地控制台。1 上帝模式，2 无限弹药，3 自由飞行，4 全开，0 全关。

也能输入 god on、ammo off、fly、all on 或 reset，按回车执行。

飞行中角色留在原地。单独开启飞行仍可能被攻击、感染或击杀。

WASD 移动镜头，空格上升，Ctrl 下降，滚轮调速，R 回身后，V 俯瞰。

开关只对你生效，退出程序后全部关闭。

上帝模式只保护玩家，照常进行开局预选。无限弹药不改射击间隔和伤害。控制台只接受固定名称的游戏开关和 help，不执行系统命令。

## 开局设置

大厅最下方可以调整开局变异体总人数，或按 F2 再按 Tab，拖动「开局变异体」。12 人局可选 1～11 名，16 人局可选 1～15 名。默认 6 名，含 1 名母体。开局预选阵营，准备 15 秒后一起变身。局中调整在下一回合生效。跳箱和近战训练保持原有编制。

- 右键长按会按武器自身的间隔重复刺刀或枪托。松开后继续之前的换弹。
- 背包按 G 补齐黄金套装，再按 G 撤回，按 B 确认。全背包共享单包最高件数的备弹。当前包两件开启幻影。
- 普通强化按 F 后 5.5 秒内不消耗子弹。有专属技能的武器使用原技能。
- 变异体出爪后有短暂收招时间。子弹在地面最多造成 80% 减速。母体护盾只减伤 50%，默认持续 3 秒，冷却 30 秒。

## 本地构建

从本目录执行。数据生成需要 Python 3、NumPy、Pillow 和项目工具使用的 zstd 库。编译器需支持 AS3、Stage3D、嵌入字体及 Flash Player 11.9 API。将 PLAYERGLOBAL 指向对应的 playerglobal.swc 文件。SDK 与桌面播放器自行安装，保留各自许可。

```sh
mkdir -p build/data build/sim
python3 tools/actors_check.py assets/actors.bin
python3 tests/level_checks.py
python3 tools/package_data.py build/data
python3 tools/arms.py build/data
python3 tools/fixtures.py build/data build/sim
mxmlc -target-player=11.9 -swf-version=22 -compiler.external-library-path="$PLAYERGLOBAL" -source-path+=src -default-frame-rate=60 -use-network=false -static-link-runtime-shared-libraries -output build/Dustline.swf src/Main.as
(cd build && ruffle --no-gui Dustline.swf)
```

Windows 启动器源码在 host 目录，供需要窗口和鼠标控制的本地构建使用。运行时启动器、Dustline.swf 和 data 目录并列，播放器路径为 runtime/ruffle.exe。启动器在游戏获得焦点时接管 F11，避免播放器同时切换全屏。离开游戏窗口后释放鼠标和 F11 快捷键。普通启动直接用桌面播放器即可。

用 LLVM MinGW 或兼容的 x86_64-w64-mingw32 工具链生成普通和 OpenGL 启动器。可选的第二个参数指向含 dustline.ico 的目录。准备官方 [Ruffle 0.8.0 Windows x64 桌面包](https://github.com/ruffle-rs/ruffle/releases/tag/v0.8.0)，将 RUFFLE_ZIP 指向原始压缩包。打包脚本核对压缩包并附上许可，仅使用独立播放器。

```sh
bash host/build-win64.sh build
python3 tests/strike_checks.py build/data
python3 tools/edge_marks.py build/data --check
python3 tests/form_checks.py build/data
python3 tests/shell_checks.py build/data
python3 tools/package_win.py out/Windows --build build --runtime "$RUFFLE_ZIP" --zip out/Dustline.zip
python3 tools/package_win.py out/Windows --check out/Dustline.zip
```

tools/strike.py 在构建时调整 16 件上举挥砍类武器的手腕和手肘位置。每个关键帧分别解算两段手臂，整只手与刀柄一起移动，不改变命中、伤害或下一击的时间。tests/strike_checks.py 按打包后的镜头视角检查刀刃投影、握柄比例和运动轨迹。

### 关卡生成

仓库已包含可用的二进制地图。要改建风蚀星台或极光隔离站，使用 Blender 4.3.2 和 Python 的 NumPy、SciPy、Pillow。地图模型和碰撞取自同一个场景，路标、出生点和训练点位在 `tools/field_sites.py`。重新生成天空、灯光和网格后，还要重新打包本地数据。下面的命令从 `air` 目录运行。

```sh
python3 tools/levels.py astrolabe aurora
python3 tools/package_data.py build/data
python3 tools/fixtures.py build/data build/sim
python3 tools/entrances.py build/data
```

想保留可编辑的模型，另用 `blender -b --factory-startup --python-exit-code 1 -P ../tools/levels/make.py -- astrolabe aurora --out build/sites --blends build/sites`。游戏里的程序天空、光晕、细分阴影和动画由地图烘焙器与 Stage3D 播放器负责。用 `python3 tools/blender_stage.py build/sites build/preview astrolabe aurora` 单独制作可播放的 Blender 场景，脚本将检查模型的初始角度、四秒后的朝向、相机与贴图。输出目录不应含有同名工程。

### 第三人称姿态

通过校验的 `assets/actors.bin` 可直接参与打包。重新采样需要 Python 3.11、NumPy、zstandard、meshoptimizer 0.2.30a0 和 Godot 4.7 命令行工具。首次执行前在仓库根目录运行 `godot --headless --import`，再进入 air 目录执行 `python3 tools/actors.py`。本地运行游戏不需要这些工具。

ACTA 文件内有 5 个身体、941 个姿态采样和 262 个装备表面。240 件常规装备各有右手模型，22 件含左手附件。每个守卫姿态保留两侧手腕矩阵、换弹位移和枪口亮度。举枪、枪托、拔刀、突刺、挥砍和双持动作从手腕位置插值，腿部相位独立。装备按需上传，远景使用简化表面。

## 验证

测试使用随游戏生成的碰撞和装备数据。保留 trace 输出，检查最后一行的 errors 字段。测试程序会在结束时请求退出。

```sh
for test in TransitionChecks RuleChecks InputChecks MovementChecks MountedChecks DefenseChecks PulseChecks HuntChecks ConsoleChecks ActionChecks BallisticChecks SkillChecks FeedChecks BladeChecks ViewerChecks PoseChecks HandlingChecks PayloadChecks SparChecks LogChecks CrossfireChecks SenseChecks BodyChecks GearChecks WristChecks HeroChecks SpectatorChecks SoundChecks CourseChecks PilotChecks RallyChecks CollisionChecks PostChecks MarchChecks GuideChecks DuelChecks AssaultChecks MatchChecks
do
  mxmlc -target-player=11.9 -swf-version=22 -compiler.external-library-path="$PLAYERGLOBAL" -source-path+=src -source-path+=build/sim -default-frame-rate=60 -use-network=false -static-link-runtime-shared-libraries -compiler.omit-trace-statements=false -output "build/$test.swf" "tests/$test.as"
  RUST_LOG=error,avm_trace=info ruffle --no-gui -v 0 "build/$test.swf"
done
```

PostChecks 检查战术地图按键、标记、增援和解除。MarchChecks 用实际移动控制走完所有出生点到各守点的路线，GuideChecks 在三种帧率下检查与训练道重叠的入点提示。用 StageReplay 的 `-Pclip=guide -Pmap=6 -Ppost=1` 查看路线。要单独验证启动器的存档复制，在 Windows 上用 MinGW-w64 构建测试程序后运行以下命令。Linux 可使用交叉编译器，在测试脚本末尾加 `--wine wine64`。

```sh
x86_64-w64-mingw32-gcc -municode -std=c11 -O2 -Wall -Wextra -static -s -o build/ProfileCheck.exe tests/ProfileCheck.c
python3 tools/test_saves.py build/ProfileCheck.exe
```

CourseChecks 在 30、60、120 帧下使用实际输入测试所有跳箱线路，检查分段时间、收腿、重试与辅助模式。PilotChecks 和 RallyChecks 从各处起点前往守点。CollisionChecks 检测地图边界和重叠。entrances.py 用放宽的极限跳距估算从其他掩体绕过指定入口的可能性。StageReplay 支持 `-Pclip=course -Pmap=7 -Proute=2` 和 `-Pclip=survey -Pmap=7 -Peye=-3,2,27,2,5,-10,62`。回放参数里的地图和路线编号从 0 开始。

SoundChecks 对照 181 件主副武器的声音和观战、飞行、遮挡、脚步、换弹的声源处理。GearChecks 逐件验证换弹中的近战副动作、拔刀、射程、遮挡和目标变身。WristChecks 检查手腕插值、武器姿态和轨迹清理。HeroChecks 覆盖人机英雄选择、玩家变身与近战接敌。SpectatorChecks 检查视角、切人、遮挡和复活。StageReplay 的 `-Pclip=mountside -Pprimary=A033` 使用单发余弹和低血量固定目标，`-Pclip=rack -Pframes=240` 按装备编号逐帧查看，`-Pclip=watch` 模拟本人出局后跟随人机。

LogChecks 逐条核对感染、注射、出局、攻击力与跨回合翻页。CrossfireChecks 检查射线、弹丸顺序、跟枪延迟和遮挡。SenseChecks 检查视野、位置记忆与掩体路线。BodyChecks 按不同帧率检查步幅、转向与动作切换。StageReplay 可使用 `-Pclip=score`、`-Pclip=crossfire` 和 `-Pclip=footwork`，后两项支持 `-Pclean=1`。这些是脚本控制的镜头。对局模拟可加 `--metrics` 查看近身率和减速等信息。

PoseChecks 对照刀尖、枪托位置和双手握点检查动作衔接。HandlingChecks 比较相同操作下开关特效的弹药、命中、伤害和随机数，复测抛壳、切枪和轨迹回收。StageReplay 支持 `-Pclip=contacts`、`-Pclip=exchange`、`-Pclip=cartridge -Pprimary=A033 -Prange=9`。修改武器模型后，用 `python3 tools/edge_marks.py build/data` 更新接触位置，再运行 `--check`。

BladeChecks 检查迎击、锯击、双镰和武器进阶。ViewerChecks 遍历所有外观和动作。PayloadChecks 检查 19 种投掷物的脱手帧、引信、反弹和遮挡。SparChecks 在八张地图轮流执行对练和真实迎击。StageReplay 支持 `-Pclip=spar -Pblade=C029`、`-Pclip=lob -Pthrowable=D011` 和 `-Pclip=scythe -Pblade=C035`。按键操作由脚本送入游戏，对练使用真实人机出爪。

ActionChecks 检查双枪和副动作。BallisticChecks 检查弹道、蓄力、遮挡、射程和重复命中。SkillChecks 检查专属技能和充能。FeedChecks 检查特殊副武器、瞄具和套装备弹。ConsoleChecks 检查本机保护、弹药消耗、指令和自由镜头。PulseChecks 检查双束命中、遮挡、侧移和画面边缘裁剪。HuntChecks 检查起手与命中分离、换弹近战与武器切换。RuleChecks 包含人数边界、护盾、解药、开局阵营和近身撤退。MountedChecks 包含蓄力、镜倍率、黄金备弹、换弹中近战和攻击时序。MatchChecks 默认每张地图跑两回合，使用脚本操作和正常的伤害判定。也可以用 tools/bench.py 汇总多次模拟。TransitionChecks 逐地图比较站立、蹲伏、跳跃、手动收腿和二次空格收腿时的变身轨迹，同时检查倒地、复活与最后一击。StageReplay 是独立的画面回归程序。用与 Main 相同的参数编译并放在 data 旁，传入 -Pclip=outbreak、-Pclip=knife 或 -Pclip=mount。按 F7 逐帧前进，或传入 -Pauto=1 自动播放。前者使用真实人机对局，两个武器用例固定靶位并停用人机移动，沿用原伤害、血量和出刀时序。
