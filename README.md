# 赤砂防线 · Dustline

一款使用 Godot 4 开发的单机第一人称变异生存游戏。你与 11 名电脑角色在「沙港货场」或「日灼要塞」作战，可以在人类和变异体两个阵营间转换。无需网络或账号。

**[下载 Windows 64 位版](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.2.0/Dustline-1.2-Windows-x64.zip?build=2) · [下载 Linux 64 位版](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.2.0/Dustline-1.2-Linux-x64.zip?build=2) · [版本说明与校验文件](https://github.com/john-wang880/dustline-offline/releases/tag/v1.2.0)**

![游戏主菜单](docs/title.png)

## 开始游戏

下载对应平台的压缩包，完整解压。Windows 64 位双击 `Dustline.exe`。Linux x86-64 执行 `chmod +x Dustline.x86_64`，再运行 `./Dustline.x86_64`。运行包内含游戏引擎。建议使用支持 OpenGL 3.3 的显卡和键盘鼠标。

主菜单点「开局」可选人类、母体或随机，点「主枪」可选木托步枪或瞄具步枪。点击「开始战斗」或按回车进入对局。准备 7 秒后，两人变为母体。战斗持续 75 秒。到时仍有人类幸存，人类获胜。全部人类被感染，变异体获胜。

**先试一把跳箱**　默认地图「沙港货场」的出生点正对一排货箱。主菜单点「跳箱练习」，按 W 先跑约半秒，再按住空格。上卸货台后松开移动和跳跃键，向左看，可以起跳跨过缺口去西侧仓库。点主菜单右下角「切换地图」可回到「日灼要塞」。

![沙港货场的货箱连跳](docs/training.png)

## 1.2 版的三条路线

[看三条路线的游戏内演示](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.2.0/Dustline-1.2-Jumps.mp4) · [下载工程源码](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.2.0/Dustline-1.2-Source.zip?build=2)

|路线|操作要点|登顶高度|
|---|---|---|
|货箱连跳|正对箱堆连续起跳，登上卸货台后守住通道，留意背面的梯子。|3.65 米|
|贴墙踏板|保持贴左墙，接近最后一级时松开空格，落地松开方向键。|4.80 米|
|高箱收腿|起跳后按住 Ctrl，双脚收起时越过箱沿。第二个高箱也要收腿。|4.85 米|

练习中没有对手和倒计时，屏幕会显示最近落脚的高度、移动速度和通过的台阶数。按 **T** 回到起点，按 **Y** 循环换路线，按 **1** 或 **3** 比较步枪与持刀的移动速度。练习路线和正式战斗共用碰撞体，变异体也会从低处跳上来。

空格可点按起跳或按住连跳。允许落地前 120 毫秒预按和离开边缘后约 85 毫秒补跳。平地实测人类普通跳的脚底最高约 1.55 米，空中收腿约 1.89 米。收腿缩短碰撞体，视线保持连续。以上数值是本作的调校参数。

![转运广场与廊桥](docs/depot.png)

## 变异对局

- **经典变异**　人类用枪械和战术刀防守。绿色补给箱能恢复生命并补充备用弹药。感染后继续以变异体身份作战，被击倒 4 秒后重生。
- **终极变异**　变异体 9 秒未受伤后开始恢复护盾。普通变异体感染他人后，可在 10 秒内按 E 注射血清恢复为人类，每局限成功一次。注射耗时 2 秒，倒下或进入终局会中断。
- **终局变身**　终极变异最后 30 秒血清失效。按 E 主动变成人类英雄或狂化母体。变身会回满生命，可以等到被围攻时再用。

![中路交火](docs/battle.png)

## 1.1 版更新

拱门顶部、北木桥、南墙栈道和三架梯子组成了新的高处路线。电脑角色会分路追击，也能爬梯。场景加入旧灰泥、石材与木板纹理，重做了人类、变异体、第一人称手臂和武器。M36 木托步枪注重单发伤害和击退，K-07 瞄具步枪射速更快、后坐力更小。近战有轻重两种攻击，重击在挥下时造成伤害。

![拱门顶持刀防守](docs/knife.png)

## 键鼠操作

|按键|作用|按键|作用|
|---|---|---|---|
|W A S D|移动，面向梯子按 W 攀爬|鼠标|转动视角|
|Shift|冲刺|空格|跳跃，按住连跳|
|Ctrl|人类跳起后收腿|T / Y|练习中重置 / 换路线|
|左键|开火或轻击|右键|瞄准或近战重击|
|1 / 2 / 3|步枪、手枪、战术刀|R|换弹|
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
- `hud.gd` 与 `sfx.gd` 负责中文菜单、战斗信息和程序化音效。
- `tests/smoke.gd` 包含 59 项自动检查，涵盖两种模式、原地图路线、武器、技能和结算。
- `tests/depot.gd` 的 37 项检查覆盖视角、出生、导航、追击、练习按键和切图。`tests/jumps.gd` 的 23 项检查覆盖两档速度、收腿、高台、梯子和跳跃时机。

在 Linux 上验证场景渲染和逻辑，在 Wine 10 中验证 Windows 版启动和基本操作。Windows 版未签名，尚未在原生 Windows 电脑上测试。项目当前仅支持一名本地玩家与电脑角色对战。

## 资源

本项目使用原创布局、模型、视觉设计和程序音效。截图取自游戏，其中交战画面使用固定测试站位。引擎许可见 [Godot License](GODOT-LICENSE.txt) 和 [第三方声明](GODOT-COPYRIGHT.txt)。`display.ttf` 是 [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 的 900 字重子集，字体许可见 [SIL OFL 1.1](OFL.txt)。


地图使用 [Poly Haven 的 CC0 纹理](https://polyhaven.com/license)，具体包括 [石板路](https://polyhaven.com/a/seaworn_stone_tiles)、[旧灰泥墙](https://polyhaven.com/a/plaster_stone_wall_01)、[砂岩砖](https://polyhaven.com/a/sandstone_blocks_05)、[风化木板](https://polyhaven.com/a/weathered_brown_planks)、[旧木板](https://polyhaven.com/a/wood_planks_dirt) 和 [混凝土墙](https://polyhaven.com/a/concrete_wall_007)。

沙港货场新增 [不规则石地](https://polyhaven.com/a/stone_tiles_02)、[岩壁](https://polyhaven.com/a/cliff_side)、[金属板](https://polyhaven.com/a/metal_plate_02)、[旧波纹板](https://polyhaven.com/a/worn_corrugated_iron)、[浅色石砖](https://polyhaven.com/a/white_sandstone_blocks_02)、[灰泥](https://polyhaven.com/a/plastered_wall_05)、[台面石板](https://polyhaven.com/a/sandstone_blocks_08)，同样采用 CC0 许可。
