# 赤砂防线 · Dustline

一款使用 Godot 4 开发的单机第一人称变异生存游戏。你与 11 名电脑角色在原创地图「日灼要塞」作战，可以在人类和变异体两个阵营间转换。无需网络或账号。

**[下载 Windows 64 位版](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.0.0/Dustline-1.0-Windows-x64.zip) · [下载 Linux 64 位版](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v1.0.0/Dustline-1.0-Linux-x64.zip) · [版本说明与校验文件](https://github.com/john-wang880/dustline-offline/releases/tag/v1.0.0)**

![游戏主菜单](docs/title.png)

## 开始游戏

下载对应平台的压缩包，完整解压。Windows 64 位双击 `Dustline.exe`。Linux x86-64 执行 `chmod +x Dustline.x86_64`，再运行 `./Dustline.x86_64`。运行包内含游戏引擎。建议使用支持 OpenGL 3.3 的显卡和键盘鼠标。

选择模式，点击「开始战斗」或按回车。利用开局的 7 秒沿两侧坡道登上高台，也可以从中路拱门穿过，前往北集市寻找补给。两名电脑角色变成母体后，战斗持续 75 秒。倒计时结束时仍有人类幸存，人类获胜。全部人类被感染，变异体获胜。

- **经典变异**　人类可以使用步枪、手枪和战术刀，近距离触碰青色补给箱能恢复生命并补充备用弹药。变异体以利爪攻击人类，被击倒后 4 秒重生。
- **终极变异**　普通变异体感染一名人类后，有 6 秒可使用血清恢复成人类，每局一次。最后 30 秒，幸存人类成为英雄，变异体进化为母体，血清失效。

![中路交火](docs/battle.png)

## 键鼠操作

|按键|作用|按键|作用|
|---|---|---|---|
|W A S D|移动|鼠标|转动视角|
|Shift|冲刺|空格|跳跃|
|左键|开火或近战|右键|瞄准|
|1 / 2 / 3|步枪、手枪、战术刀|R|换弹|
|Q|主副武器切换|滚轮|循环切换武器|
|F|人类治疗与射速强化、变异体疾袭|E|使用血清|
|Tab|按住查看战绩|Esc|暂停与返回|
|F11|切换全屏|回车|开始、继续或再来一局|

小地图用黄色箭头标记玩家，青点和红点分别代表人类与变异体，绿色十字是可用补给。设置保存在本机用户目录。低配置电脑可在「游戏设置」中关闭动态阴影与抗锯齿。

![变异体登上东侧高台](docs/mutant.png)

## 从源码运行

使用 Godot **4.7.2** 标准版导入 `project.godot`，按 F5 运行。角色、武器、场景和音效由程序生成。无需第三方插件、网络资源或额外模型。新增汉字时需更新随包的字体子集。

使用命令行从项目根目录导入资源并运行测试。

```sh
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/smoke.gd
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
- `fort.gd` 构造地图、碰撞体和导航网格。
- `characters.gd` 与 `arsenal.gd` 生成角色骨骼和第一人称武器。
- `hud.gd` 与 `sfx.gd` 负责中文菜单、战斗信息和程序化音效。
- `tests/smoke.gd` 包含 28 项自动检查，涵盖两种模式、主要路线、武器、技能和结算。

在 Linux 上验证场景渲染和逻辑，在 Wine 10 中验证 Windows 版启动、进入战斗、切换武器和暂停。Windows 版未签名，尚未在原生 Windows 电脑上测试。项目当前仅支持一名本地玩家与电脑角色对战。

## 资源

本项目使用原创布局、模型、视觉设计和程序音效。截图取自游戏，其中交战画面使用固定测试站位。引擎许可见 [Godot License](GODOT-LICENSE.txt) 和 [第三方声明](GODOT-COPYRIGHT.txt)。`display.ttf` 是 [Noto Sans SC](https://github.com/google/fonts/tree/main/ofl/notosanssc) 的 900 字重子集，字体许可见 [SIL OFL 1.1](OFL.txt)。
