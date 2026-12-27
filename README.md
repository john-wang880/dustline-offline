# 赤砂防线 · Dustline

一款使用 Godot 4 开发的单机第一人称变异生存游戏。你与 11 名电脑角色在「沙港货场」或「日灼要塞」作战，可以在人类和变异体两个阵营间转换。无需网络或账号。

**[下载 Windows 64 位版](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.6.0/Dustline-1.6-Windows-x64.zip) · [下载 Linux 64 位版](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.6.0/Dustline-1.6-Linux-x64.zip) · [版本说明与校验文件](https://github.com/john-wang880/dustline-offline/releases/tag/v1.6.0)**

[观看 1.5 与 1.6 有声对比](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.6.0/Dustline-1.6-Impact.mp4) · [三条跳箱路线演示](https://raw.githubusercontent.com/john-wang880/dustline-offline/95c0012c63478fa634b016619788ad6fcd2af296/v1.2.0/Dustline-1.2-Jumps.mp4) · [下载工程源码](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.6.0/Dustline-1.6-Source.zip)

![赤霆近战击杀](docs/finish.png)

## 开始游戏

下载对应平台的压缩包，完整解压。Windows 64 位双击 `Dustline.exe`。Linux x86-64 执行 `chmod +x Dustline.x86_64`，再运行 `./Dustline.x86_64`。运行包内含游戏引擎。建议使用支持 OpenGL 3.3 的显卡和键盘鼠标。

主菜单点「开局」可选人类、母体或随机，点「背包」可选武器。点击「开始战斗」或按回车进入对局。准备 7 秒后，两人变为母体。战斗持续 75 秒。到时仍有人类幸存，人类获胜。全部人类被感染，变异体获胜。

![游戏主菜单](docs/title.png)

## 1.6 刀击节奏与斩杀反馈

在「刀战特训」里先按 **1** 拿枪，等变异体靠近时按 **3**，紧接着点**右键**。想听清差别，可以先对空地挥一刀，再对准胸口。对比视频前 3.35 秒为 1.5 版，随后是同一场景的 1.6 版。6.70 秒起是新版半速回放，11.10 秒起可以[单独听四种近战音效](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.6.0/Dustline-1.6-Blades.wav)。

- **切刀**　切刀保持视野角度，手腕上抬翻刃，短促的擦响接着握柄扣紧声。切刀约 110 毫秒后就能攻击，切刀时或上一次攻击冷却的最后 120 毫秒内点按会保留一次输入。切枪取消未完成的挥刀时，破风声也会停止。已打中的金属余音可以自然结束。
- **挥刀**　重击先抬手再向左下劈，起手 200 毫秒后判定距离和方向。轻击改为向上挑，判定点为 75 毫秒。实际命中在达到判定点的首个物理帧处理，按该时刻的眼睛位置、朝向和遮挡判定。临击转身、前冲和退回掩体都生效。
- **命中**　刀尖掠过准心后向下压，近身时能看清变异体的反应。重击砍中立即响一记闷声，准星显示伤害。挥空只有风声，打在护盾上会听到硬碰声。斧头一次扫中多个目标时只播放一次最强的命中声。
- **斩杀**　触点闪出一团青绿光，约 160 毫秒后准星下方亮出红金「斩」印。金属尾响跟着字上的刀光展开。斩杀不会再弹出第二条遮住目标的文字，击杀名单保留在右上方。
- **镜头**　手腕前伸时视角沿视线轻推。命中后迅速回稳，避免大幅变焦和左右摇晃。镜头动效只影响画面，准星方向和攻击距离保持不变。可在「游戏设置」中关闭。

## 刀战特训与英雄武器

点「刀战特训」，用初始背包的赤霆迎战从拱门冲来的变异体。右键重击有约 0.2 秒前摇，在刀刃挥下时判定距离。近战击杀会触发「斩」字动画与音效。变异体被刀杀后 **4 秒复活**，特训中失守会自动复位，方便反复试出刀时机。

正式对战的两种模式也采用相同的复活规则。人类攻击力每局从 **100%** 起步，枪械或手雷击杀加 10 个百分点，近战击杀加 20 个百分点，上限 **250%**。

按 **B** 打开背包，用 **1 / 2 / 3** 选一套，点左边的武器栏，再点模型下方的武器名。按 B 或回车保存并装备，按 Esc 放弃更改。人类作战时打开背包会暂停对局，各把枪保留自己的剩余弹药。第三套默认是 M36、P-14 和战术短刀。

|装备|背包 01 默认武器|背包 02 默认武器|
|---|---|---|
|主武器|**烬翼** 突击步枪，每 5 发触发一次双倍伤害|**霜脊** 轻机枪，连射加速，命中减速 35%|
|副武器|**星陨** 重型手枪，强化击退，可贯穿两个目标|**青隼** 连射手枪，击杀后弹匣补充 5 发|
|近战|**赤霆** 战刃，重击距离 3.15 米，斩杀回复 25 生命|**裂冬** 破冰斧，重击横扫多个目标并减速 1.2 秒|

![英雄级武器与作战背包](docs/gear.png)

按 **4** 或 **G** 拿出破片手雷。左键远投，右键近投。手雷碰壁会反弹，投出 1.48 秒后爆炸，掩体能阻挡伤害。三个背包共用一枚，绿色补给箱可补充。投出后自动切回之前的武器。

「游戏设置」可关闭镜头动效。打开时，武器会随着转向摆动，瞄准时摆动减弱。

## 跳箱练习

**先试一把跳箱**　默认地图「沙港货场」的出生点正对一排货箱。主菜单点「跳箱练习」，按 W 先跑约半秒，再按住空格。上卸货台后松开移动和跳跃键，向左看，可以起跳跨过缺口去西侧仓库。点主菜单右下角「切换地图」可回到「日灼要塞」。

![沙港货场的货箱连跳](docs/training.png)

|路线|操作要点|登顶高度|
|---|---|---|
|货箱连跳|正对箱堆连续起跳，登上卸货台后守住通道，留意背面的梯子。|3.65 米|
|贴墙踏板|保持贴左墙，接近最后一级时松开空格，落地松开方向键。|4.80 米|
|高箱收腿|起跳后按住 Ctrl，双脚收起时越过箱沿。第二个高箱也要收腿。|4.85 米|

练习中没有对手和倒计时，屏幕会显示最近落脚的高度、移动速度和通过的台阶数。按 **T** 回到起点，按 **Y** 循环换路线，按 **1** 或 **3** 比较步枪与持刀的移动速度。练习路线和正式战斗共用碰撞体，变异体也会从低处跳上来。

空格可点按起跳或按住连跳。允许落地前 120 毫秒预按和离开边缘后约 85 毫秒补跳。平地实测人类普通跳的脚底最高约 1.55 米，空中收腿约 1.89 米。收腿缩短碰撞体，视线保持连续。以上数值是本作的调校参数。

![转运广场与廊桥](docs/depot.png)

## 变异对局

- **经典变异**　人类用枪械、近战武器和手雷防守。绿色补给箱能恢复生命并补充备用弹药和手雷。感染后继续以变异体身份作战，被击倒 4 秒后重生。
- **终极变异**　变异体 9 秒未受伤后开始恢复护盾。普通变异体感染他人后，可在 10 秒内按 E 注射血清恢复为人类，每局限成功一次。注射耗时 2 秒，倒下或进入终局会中断。
- **终局变身**　终极变异最后 30 秒血清失效。按 E 主动变成人类英雄或狂化母体。变身会回满生命，可以等到被围攻时再用。

![中路交火](docs/battle.png)

## 日灼要塞

拱门顶部、北木桥、南墙栈道和三架梯子组成了新的高处路线。电脑角色会分路追击，也能爬梯。场景加入旧灰泥、石材与木板纹理，重做了人类、变异体、第一人称手臂和武器。M36 木托步枪注重单发伤害和击退，K-07 瞄具步枪射速更快、后坐力更小。近战有轻重两种攻击，重击在挥下时造成伤害。

![拱门顶持刀防守](docs/knife.png)

## 键鼠操作

|按键|作用|按键|作用|
|---|---|---|---|
|W A S D|移动，面向梯子按 W 攀爬|鼠标|转动视角|
|Shift|冲刺|空格|跳跃，按住连跳|
|Ctrl|人类跳起后收腿|T / Y|练习中重置 / 换路线|
|左键|开火或轻击|右键|瞄准或近战重击|
|1 / 2 / 3|主武器、副武器、近战|R|换弹|
|4 / G|取出手雷，左键远投，右键近投|B|打开背包或确认装备|
|Q|切回上一把武器|滚轮|循环切换武器|
|F|人类治疗与射速强化、变异体疾袭|E|使用血清或终局变身|
|Tab|按住查看战绩|Esc|暂停与返回|
|F11|切换全屏|回车|开始、继续或再来一局|

圆形雷达随视角旋转，用黄色箭头标记玩家，青点和红点分别代表人类与变异体，绿色十字是可用补给。设置保存在本机用户目录。低配置电脑可在「游戏设置」中关闭动态阴影与抗锯齿。

![变异体登上东侧高台](docs/mutant.png)

## 从源码运行

使用 Godot **4.7.2** 标准版导入 `project.godot`，按 F5 运行。角色、武器、场景几何和音效由程序生成，纹理与字体随项目提供。无需第三方插件、网络资源或额外模型。新增汉字时需更新随包的字体子集。

使用命令行从项目根目录导入资源并运行测试。

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/aim.gd
godot --headless --path . --fixed-fps 60 --script res://tests/impact.gd
godot --headless --path . --fixed-fps 60 --script res://tests/combat.gd
godot --headless --path . --fixed-fps 60 --script res://tests/smoke.gd
godot --headless --path . --fixed-fps 60 --script res://tests/depot.gd
godot --headless --path . --fixed-fps 60 --script res://tests/jumps.gd
```

安装相同版本的官方导出模板后，可以在编辑器中选择 Windows Desktop 或 Linux，也可以指定输出路径。

```sh
mkdir -p ../build/Windows ../build/Linux
godot --headless --path . --export-release "Windows Desktop" ../build/Windows/Dustline.exe
godot --headless --path . --export-release Linux ../build/Linux/Dustline.x86_64
```

## 项目结构与验证

- `main.gd` 负责回合、瞄准射击、物品、变异和结算。
- `fighter.gd` 负责移动、寻路、目标选择和重生。
- `fort.gd` 构造要塞和通用场景几何，`depot.gd` 提供货场、跳跃路线和追击路径，`cargo.gd` 构造货箱。
- `characters.gd` 与 `arsenal.gd` 生成角色骨骼和第一人称武器。
- `loadouts.gd` 定义作战背包与武器参数，`locker.gd`、`showroom.gd` 和 `relics.gd` 提供装备选择和模型预览。
- `ordnance.gd` 模拟手雷投掷、反弹和爆炸，`slash.gd` 绘制斩杀动画。
- `blade_feedback.gd` 处理近战输入、命中停顿和镜头。`tests/impact.gd` 包含 49 项检查，覆盖时机、方向、护盾、复活保护、取消攻击、多目标横扫及生成音效的峰值时间。
- `tests/aim.gd` 包含 17 项检查，覆盖转身、前冲、退回掩体、收腿、落地和变异体近战视高。
- `tests/combat.gd` 包含 48 项检查，覆盖武器特性、近战、复活、攻击力、切包、镜头与手雷。
- `hud.gd` 与 `sfx.gd` 负责中文菜单、战斗信息和程序化音效。
- `tests/smoke.gd` 包含 59 项自动检查，涵盖两种模式、原地图路线、武器、技能和结算。
- `tests/depot.gd` 的 37 项检查覆盖视角、出生、导航、追击、练习按键和切图。`tests/jumps.gd` 的 23 项检查覆盖两档速度、收腿、高台、梯子和跳跃时机。

在 Linux 上验证场景渲染和逻辑，在 Wine 10 中验证 Windows 版启动和基本操作。Windows 版未签名，尚未在原生 Windows 电脑上测试。项目当前仅支持一名本地玩家与电脑角色对战。

## 资源

本项目使用原创布局、模型、视觉设计和程序音效。截图取自游戏，部分交战画面使用固定测试站位。演示视频由脚本控制角色在游戏中录制。引擎许可见 [Godot License](GODOT-LICENSE.txt) 和 [第三方声明](GODOT-COPYRIGHT.txt)。`display.ttf` 是 [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 的 900 字重子集，字体许可见 [SIL OFL 1.1](OFL.txt)。


地图使用 [Poly Haven 的 CC0 纹理](https://polyhaven.com/license)，具体包括 [石板路](https://polyhaven.com/a/seaworn_stone_tiles)、[旧灰泥墙](https://polyhaven.com/a/plaster_stone_wall_01)、[砂岩砖](https://polyhaven.com/a/sandstone_blocks_05)、[风化木板](https://polyhaven.com/a/weathered_brown_planks)、[旧木板](https://polyhaven.com/a/wood_planks_dirt) 和 [混凝土墙](https://polyhaven.com/a/concrete_wall_007)。

沙港货场新增 [不规则石地](https://polyhaven.com/a/stone_tiles_02)、[岩壁](https://polyhaven.com/a/cliff_side)、[金属板](https://polyhaven.com/a/metal_plate_02)、[旧波纹板](https://polyhaven.com/a/worn_corrugated_iron)、[浅色石砖](https://polyhaven.com/a/white_sandstone_blocks_02)、[灰泥](https://polyhaven.com/a/plastered_wall_05)、[台面石板](https://polyhaven.com/a/sandstone_blocks_08)，同样采用 CC0 许可。
