# Archive 16 ｜ 生死狙击初代武器与终极变异资料库

本分支保存截至 **2016 年 12 月 31 日**的初代页游资料对照、原创 Blender 模型和动作。按原游戏的名称检索，在独立场景里查看外观、光效、技能与操作。公开资料的名称与条件用于定位参考，模型、角色、材质、动作和渲染均独立制作。没有使用原作客户端资源。这个分支独立于《赤砂防线》主线。

[武器大图](docs/Archive16-Weapons.jpg)　[武器特效大图](docs/Archive16-EffectsWeapons.jpg)　[逐件对照表](catalog/mapping.csv)　[技能与操作](catalog/functions.csv)　[变异体技能视频](docs/Archive16-Skills.mp4)　[八体技能同屏](docs/Archive16-Synchronised.png)

## 本次备份入口

[交付包恢复说明](delivery/README.md) · [Excel 对照表](delivery/Archive16.xlsx) · [PDF 清单](delivery/Archive16-Checklist.pdf) · [公开资料核对记录](editions/02/references/recent.csv)

|内容|入口|
|---|---|
|30 套改版武器|[文件说明](editions/02/arms/README.md) · [外观](editions/02/arms/stills) · [特效](editions/02/arms/effects) · [全身](editions/02/arms/equipped) · [第一人称](editions/02/arms/foreground)|
|终极变异第二版|[八种角色总工程](editions/02/complete/Archive16-Ultimate-II.blend) · [高清合影](editions/02/docs/Archive16-Cast-II.png) · [技能合影](editions/02/docs/Archive16-Synchronised-II.png) · [逐个播放](editions/02/cinema)|
|原始分辨率图片|[334 张外观](editions/01/prints/stills) · [334 张特效](editions/01/prints/effects) · [39 张角色图](editions/01/prints/people) · [八种变异体](editions/02/docs/mutants) · [技能特写](editions/02/docs/powers)|
|新增挂件与场内道具|[附录及五件展品](annex/README.md) · [两视图总览](annex/Annex.jpg)|
|训练场|[按键说明](integration/godot/range/README.md) · [界面截图](editions/02/docs/range) · [交付包恢复](delivery/README.md)|
|进行中的工作|[四件试制稿](editions/02/drafts/README.md) · [两版动作与规则待核项](editions/02/arms/audit/differences.csv)|

30 件改版和 4 件试制稿沿用基础库中的编号。最新训练场包为 `Archive16-Range-II-03.zip`。基础库仍保留全套历史文件，切换版本时请同时替换同一编号的动作、模型和镜头记录。

### 在赤砂防线试用

使用 [2.6.1 源码工程](https://github.com/john-wang880/dustline-offline/tree/8f37b9ac0706efb7c94acac2a18f3d542f135831)和 Godot 4.7.2。把[试用包](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Dustline-Starter.zip)中的 `archive16` 目录放在 `project.godot` 旁，打开 `archive16/dustline.tscn` 按 **F6**，按 Enter 开局，按 **F2** 选择本栏外观。可先看[选择界面](docs/Dustline-picker.png)、[特效页](docs/Dustline-choice.png)、[开火](docs/Dustline-fire.png)、[换弹](docs/Dustline-insert.png)和[八体测试画面](docs/Dustline-lineup.png)。F5 仍启动原有游戏。

试用包含 16 套持械与 8 套终极变异造型。持有本备份工程全部模型时也可只取[接入包](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Dustline-Link.zip)，在场景的 Assets Path 选择包含 `playback` 和 `repertory` 的目录。选择其他外观会保留游戏原来的弹药、伤害和命中判定。对应关系及回退项见 [196 个装备位](catalog/dustline.csv)和[操作说明](integration/dustline/README.md)。

### 小包下载

[12 款持械操作合片](docs/Archive16-Demo.mp4)为 73 秒的分章视频。可直接查看 AK47 换弹、夺命双镰变形、南瓜高爆投掷及皓月神弓拉弓的手部动作。

**[第一人称入门包](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-FirstPerson-Starter.zip)** 含 12 份独立的 Blender 主观镜头工程和对应的 12 份轻量 GLB。解压后直接打开 `foreground/A002.blend`，按 F12 生成透明 PNG。切到 08 看瞄准。轻量版在 `foreglb`，保留 55 个关节和原来的动作，移除手臂以外的人物网格。见[使用说明](integration/firstperson/README.md)和[换弹透明图](docs/FirstPerson-Reload.png)。

**[Blender 原生入门包](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Blender-Starter.zip)** 含 45 个可编辑工程和一个本地取用面板。打开 `equipped/A002.blend` 看换弹，打开 `cast/V005.blend` 看技能。要追加到自己的工程，可从磁盘安装内层的 Archive16-Tools.zip，按 N 打开 Archive 16，指定解压后的根目录。详见[取用面板说明](integration/blender/README.md)、[持械预览](docs/Blender-Panel.png)、[铁甲体预览](docs/Blender-Armor.png)和[45 个工程的测试记录](catalog/blender_starter.csv)。

只用浏览器时，可以先下载下面任一份，完整解压后用近期版本的浏览器打开 HTML。内置模型与界面都能离线用。

|下载|能直接查看的内容|
|---|---|
|[终极变异查看器](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Mutants-Viewer.zip)|八种造型与完整骨骼动作。可切换相机、回放技能、导出 PNG 和每个角色的 GLB|
|[武器图鉴与试用](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Weapons-Viewer.zip)|334 件外观图与特效图、12 段示例视频、240 款试用和资料表。实时三维需另取 glb 文件夹|

**[Godot 试用包](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Godot-Starter.zip)** 可以先试持枪、换弹、投掷、近战和母体技能。收录 12 件道具及配套持械、独立人物 P001、8 套终极变异。解压后按下方方法打开。

**[Godot 终极变异小包](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Godot-Mutants.zip)** 含八套变异体和母体，完整解压后在 Godot 4.7.2 导入 `integration/godot/project.godot`，按 F5 运行。可在右上方选 00 跟随动作，也可选 05 看脸部，06 看技能。详见[接入说明](integration/godot/README.md)。

本分支可持续更新。要固定已检查的道具、角色和持械模型，可使用[首批完整模型快照 c5afd2f](https://github.com/john-wang880/dustline-offline/tree/c5afd2f54038514fc1bf769d67d0e7f5c58f3d67)。按编号查文件的方法见[素材取用说明](docs/start.md)。

![六种变异体与两种母体的独立造型](docs/Archive16-Mutants.jpg)

## 直接打开

1. **只看图**可先看[十六件代表武器](docs/Archive16-Highlights.jpg)、[十二种特效](docs/Archive16-Effects.jpg)或[无声演示短片](docs/Archive16-FX.mp4)。所有编号都能在[对应表](catalog/mapping.csv)中查到大图的行和列。
2. **浏览或试用**请先下载本分支，解压后用较新的浏览器打开 [index.html](index.html)。可搜中文名、别名和编号，选择任意两件同步旋转对照。若浏览器拦截本地模型，请在详情页选择同级 `glb` 文件夹。试用页可切到「变异」并选择铁甲体，分别测试开启正面盾后的正面和背面命中。
3. **编辑道具**使用 Blender 4.3 或更新版本打开 [complete/Archive16.blend](complete/Archive16.blend)。顶部场景列表中，00 展厅汇总全部模型，分类页可直接编辑。打开 [studio](studio) 下的单件工程，可切换五个角度，并按 F12 渲染透明背景。
4. **编辑特效**进入 [action](action) 的对应分类。每个工程 48 帧，按空格播放。第 17 帧为特效展示帧，01 集合是主体，02 集合是效果。可以分别调整材质、发光、位置和时间。
5. **查看动作**打开 [equipped](equipped) 或 [cast](cast) 下的单件文件。时间线标记对应[动作帧表](catalog/segments.csv)。人物持械场景中 01 号镜头看全身，02 看手部，04 看第一人称。终极变异场景请用 06 号镜头看完整技能。

### 逐帧预览动作

同一目录的 [stage.html](stage.html) 可回放持械、独立人物和终极变异。也可以从图鉴首页点「人物与动作」，或在武器详情点「持械动作」。用本地文件方式打开时，选择本版 `playback` 文件夹读取持械动作，选择 `repertory` 读取人物和终极变异。支持把单个对应 GLB 拖到画面。文件保留在本机。

- 按空格播放，方向键逐帧查看。原始动作帧从 1 开始。镜头 00 会自动取景，04 可在持械时检查第一人称，06 可在变异时看完整技能。
- 可直接在文件地址末尾添加 `#A002/reload/84/3` 查看 AK47 换弹近景。使用 `#V007/ward/507/6` 查看母体护盾。链接格式为编号、动作名、帧号和镜头号。
- 试用面板选择变异模式并切到某个目标，点「查看技能动作」可跳到对应人物。演示动作时长与技能持续时间分别保留。

## 武器对照

|栏位|数量|编号与内容|
|---|---:|---|
|主武器|142|A001–A142。69 款步枪、24 款狙击枪、19 款机枪、15 款冲锋枪、11 款霰弹枪和 4 款弓弩|
|副武器|39|B001–B039，双持按整套计|
|近战|40|C001–C040，含初始小刀和组合武器|
|投掷|19|D001–D019，含手雷、闪光、眩晕和冰霜效果|
|附录|94|48 件模式装备、19 件随身道具和 27 个展示形态。见[附录外观](docs/Archive16-Appendix.jpg)和[附录特效](docs/Archive16-EffectsAppendix.jpg)|

**常规武器共 240 款**。其中 [4399 四类对比表](https://news.4399.com/gonglue/ssjj/wuqi/)的 220 个编号逐条对应，公告及活动另补 20 款。[范围及异名](catalog/boundary.md)、[日期出处](catalog/period_sources.csv)和[核对记录](catalog/coverage.json)列出了统计口径。公告能证明某期已经出现该名称，未必能确定首发日。已下架的临时活动和内测条目仍有遗漏的可能。

![独立模型外观与材质](docs/Archive16-Highlights.jpg)

|游戏资料名称|编号|持械工程|可查看的动作或规则|
|---|---|---|---|
|AK47|A002|[Blender](equipped/A002.blend) · [视频](cinema/A002.mp4)|切出、握持、射击和整匣换弹|
|雷霆之怒|A069|[Blender](equipped/A069.blend)|180 / 230，变异模式增加备弹|
|魔龙骑士|A113|[Blender](equipped/A113.blend)|刺刀与龙威，在挑战和变异中测试持续时间|
|M96影刺|A117|[Blender](equipped/A117.blend)|开镜蓄力，另有满蓄及潜能形态|
|圣光骑士|A120|[Blender](equipped/A120.blend)|能量刃、能量风暴与爆头击杀补弹|
|蝰蛇|B036|[Blender](equipped/B036.blend)|主手开火，副手近战|
|夺命双镰|C035|[Blender](equipped/C035.blend) · [视频](cinema/C035.mp4)|双持、组合、拆分与烈风|
|南瓜高爆|D010|[Blender](equipped/D010.blend)|蓄势、松手和抛物线镜头|

完整资料按编号连接[游戏图鉴分值](catalog/panel.csv)、[弹量与伤害试算](catalog/gameplay.csv)、[各部位伤害依据](catalog/damage.csv)、[操作说明](docs/controls.md)和[同期评测](catalog/studies.csv)。同条件有多条可比记录时，优先选较高的伤害、弹量或较短的装填时间。缺少实测的部分根据类别与属性估算。独立设计的光效用于说明动作形态，无法代表原作的画面与隐藏数值。

## 人物和终极变异

**[八体同屏总工程](complete/Archive16-Ultimate.blend)** 只含 2016 年终极变异。00 场景的第 110 帧看体型，第 461 帧对照八种技能。切到 V001–V008 查看各自的原始时间线。直接编辑前请保存副本，场景共用网格和动作。

[人物索引](catalog/actors.csv)含 39 套独立人物造型以及 8 套终极变异造型。以游戏人物资料词检索，人物造型使用本项目代号。人类角色均有独立头盔和装备，不使用演员肖像。另提供 [248 套持械演示](catalog/equipped.csv)，涵盖 240 款常规武器和 8 件模式装备。

终极变异按 2016 年资料保留 **疾风体、咆哮体、缠绕体、魅影、铁甲体、妖姬、母体、终极母体**。点开[镜头与技能帧号](docs/mutation.md)或[生命与攻击对照](catalog/mutants.csv)查看每一项的依据和估计。技能特写只演示一次施放，持续时间另见参数表。

![终极变异技能示例](docs/Archive16-Skills.jpg)

## 在 Godot 中使用

**[带联动试用的入门包](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Live-Starter.zip)** 完整解压后，在 Godot 4.7.2 导入 `Archive16/integration/godot/project.godot` 并按 F5。按 G 让铁甲体开盾，在左侧画面内开火，切换来向看不同减伤。按 R 换弹，按 C 切到第一人称。这个包可试 18 款武器，分支里的完整工程可试全部 240 款。

按 **K** 打开[黄金配装](docs/Trial-Loadout.png)，切换永久和限期装备，观察备弹和套装效果。默认按增强档试算，也可切回 2016 档。按 **F** 试用挑战技能。变异目标可对照[站立与蹲防](docs/Trial-Lower.png)，也可切换血清、解药、静止恢复和射线。

已有普通 Godot 完整包或试用包可只下 **[联动增量包](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Bridge.zip)**。将 `logic` 和 `trial` 放到 `studio.gd` 同级后，选中 `trial/trial.tscn` 按 F6。参见[操作与接入](integration/godot/trial/README.md)、[动作联动核验](catalog/godot_motion.csv)和[母体射线画面](docs/Trial-Beam.png)。

![正面盾、枪口光与弹匣联动](docs/Trial-Shield.png)

需要数值和技能逻辑时，下载 **[Godot 规则脚本与参数表](https://raw.githubusercontent.com/john-wang880/dustline-offline/refs/heads/backup/armory-2016/docs/Archive16-Logic.zip)**，把 `logic` 复制到 Godot 项目中即可使用。支持弹药转移、蓄力、开镜、变换形态、爆头补弹、方向减伤、缠绕禁用、母体进化和射线判定。见[代码示例](integration/godot/logic/README.md)和[网页与 Godot 的 3,669 组输入对照](catalog/godot_logic.csv)。这份小包使用本项目的试算规则，实际命中检测需接入自己的场景。

用本分支的 [Godot 示例](integration/godot) 可直接检索模型、逐帧查看动作、切换镜头。示例每次只加载一个模型，能按参数表调整换弹动画时长。单独在编辑器中导入带动作 GLB 时，请关闭动画导入选项 Remove Immutable Tracks，避免片段切换后出现残留特效。

[终极母体射线](docs/Godot-Ultimate.png)　[第一人称](docs/Godot-First.png)　[换弹近景](docs/Godot-Reload.png)

## 文件位置

|用途|Blender 文件|引擎交换文件及索引|
|---|---|---|
|334 件道具|[合并版](complete) / [12 个分册](library) / [独立摄影棚](studio)|[静态 GLB](glb) / [目录](catalog/directory.csv)|
|武器光效|[可编辑关键帧](action)|[渲染图](effects) / [动作清单](catalog/action.csv)|
|人物及变异体|[角色原生工程](cast)|[骨骼动画 GLB](repertory) / [动作列表](catalog/segments.csv)|
|持械动作|[配套场景](equipped)|[带武器动画 GLB](playback) / [对应表](catalog/equipped.csv)|

导入 GLB 时保留命名动画。`Preview` 为整条动作，其他动画名用于单独调用。模型使用美术比例，手指与配件在快速动作中可能接触或短暂重叠，接入具体游戏时应按摄像机和碰撞体调整。程序材质、相机和灯光保留在 Blender 工程中。形态切换、透明度和持续状态的差异见[变异说明](docs/mutation.md)。

[骨架逐帧比对](catalog/scene_compare.csv)　[网格核验](catalog/components.csv)　[静态文件校验](catalog/glb.csv)　[外部资料核对](catalog/source_check.csv)　[收录方法](catalog/README.md)

单独拉取本分支可使用下列命令。下载包含二进制模型和视频，请预留磁盘空间。

```sh
git clone --single-branch --depth 1 --branch backup/armory-2016 https://github.com/john-wang880/dustline-offline.git Archive16
```
