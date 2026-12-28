# 素材取用说明

想要装备一把 AK47，可先在[对照表](../catalog/mapping.csv)查到 A002。打开对应的人物持械场景，就能看到持枪、开火、拆下弹匣和重新装填的动作。要给自己的角色装配同一款道具，取静态 GLB，在自己的角色骨架手部挂点对齐。

## 直接试用动作

- 在[十二款演示](Archive16-Demo.mp4)中先看整体效果，片内按编号分章。选择[八种技能](Archive16-Skills.mp4)可看终极变异动作。
- 在[赤砂防线 2.6.1](../integration/dustline/README.md)中，解压 [16 套装备入门包](Archive16-Dustline-Starter.zip)至游戏源码根目录并在 Godot 编辑器打开 `archive16/dustline.tscn` 按 F6。按 F2 试装，按英文逗号还原装备，按英文句号切回原变异体。游戏判定和原有主场景不变。
- 已持有全量持械与人物 GLB 时，可用[外部素材接入包](Archive16-Dustline-Link.zip)。按[对应表](../catalog/dustline.csv)选择武器，表内的「同类演示」只表示用法或装备栏相近。

## 选择文件

|需要|文件示例|内容|
|---|---|---|
|只有武器|[glb/A002.glb](../glb/A002.glb)|独立静态网格，保留部件与外观。无角色或换弹动作|
|调整摄影机和材质|[studio](../studio)|在[文件索引](../catalog/directory.csv)的「Blender单件路径」找到原件|
|武器光效|[action](../action)|按编号找场景，检查第 17 帧。与静态模型独立|
|人拿着武器|[equipped/A002.blend](../equipped/A002.blend) 或 [playback/A002.glb](../playback/A002.glb)|带人物、道具与动作。体型和握持点已经配对|
|独立人物|[cast/P001.blend](../cast/P001.blend) 或 [repertory/P001.glb](../repertory/P001.glb)|含常规行走、低姿、跳跃和受击等片段|
|八体同屏|[complete/Archive16-Ultimate.blend](../complete/Archive16-Ultimate.blend)|顶部选择 00，第 110 帧看戒备，第 461 帧看技能。单体的原始帧号保留在各自场景|
|终极变异|[cast/V007.blend](../cast/V007.blend) 或 [repertory/V007.glb](../repertory/V007.glb)|母体护盾在第 507 帧。终极母体为 V008，射线参考帧为 596|
|枪械数值|[simulation.json](../catalog/simulation.json) 和 [gameplay.csv](../catalog/gameplay.csv)|弹量、换弹、射击频率、护甲、部位伤害与技能条件|
|变异技能数值|[mutation.json](../catalog/mutation.json) 和 [mutants.csv](../catalog/mutants.csv)|普通体与两种母体的公开记录与试算估值|

## 第一人称手臂

[主观视角小包](Archive16-FirstPerson-Starter.zip)里每种装备有两个版本。需要原生材质和变焦时打开 `foreground` 中的 Blender 工程，做引擎的独立透明视口时可取 `foreglb` 中的 GLB。两版均配有 07 主观和 08 瞄准镜头。小包中 12 件合计 70 段动作，附原帧号与用法。更多细节见[镜头说明](../integration/firstperson/README.md)。

## 在 Blender 中操作

[素材取用面板](../integration/blender/README.md)可自动按编号追加关联的模型、武器和技能集合。按 N 选择 Archive 16，在搜索框内输入编号。追加到自己的场景后可直接移动整套装配。需要摄影棚或原帧率时点「作为新场景」。[换弹动作预览](Blender-Panel.png) · [铁甲盾预览](Blender-Armor.png)

- 建议 Blender 4.3 或更新的版本。直接打开 .blend，在顶部场景列表切换。按空格播放，数字区 0 进出相机，F12 渲染当前帧。
- 持械场景的 02 是近景，04 是主观镜头。变异体的 05 是面部，06 是完整技能。材质渐隐、发光和灯光需要渲染模式。
- 要把已有模型带入另一份工程，选「文件 → 追加」，进入 .blend 的 Collection 目录。角色与道具需要一起选中骨架、模型、外设和技能集合。整套装配也可直接追加 Scene。
- 用[分段表](../catalog/segments.csv)对照。帧从 1 开始，首帧和末帧都包含在范围内。动画为每秒 24 帧。

## 在 Godot 中操作

- 对应《赤砂防线》的测试版本为 Godot 4.7.2。把需要的 .glb 放入项目的美术目录，避免一次导入所有文件。建议给静态、人物、持械文件分别建目录，以免同编号互相覆盖。
- 单体用 AnimationPlayer 的 Preview 播放全程。需要循环的片段按分段表标记。轻重击、装填与技能按动作名触发。不要叠加播放完整动作和相同的子片段。
- 交换格式采用标准 glTF 坐标与材质。角色的移动是原地动画，位移速度、碰撞体和状态由游戏处理。V004 的淡出需读取附加透明度区间，详见[终极变异说明](mutation.md)。
- 在自己的例子里先检查镜头和手指，确认枪口与弹匣的父子关系后再接战斗逻辑。换弹动作用于演示，时长与操作伤害数据分开。

## 核对版本

按 [角色与持械文件摘要](../catalog/performances.csv) 核对 .blend 或 GLB 的 SHA-256。静态模型的摘要见 [glb.csv](../catalog/glb.csv)。建议将个人改动保存在副本里，后续按编号更新。

本分支提供独立制作的模型、动作与试算规则，未修改已有游戏的主线工程。公开游戏名称和文献用于查表，均有来源。旧资料缺失的数值是估计，未取得原游戏的私有数据或原版资源授权。
