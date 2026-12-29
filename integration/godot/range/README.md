# 16 号训练场

独立的第一人称练习场。走动和瞄准会改变射线落点。拿着武器试射，观察枪口、手指、弹匣、对手受击动作和实际扣弹。角色和武器沿用本项目自行制作的模型与动作，房间、瞄准镜、标线、命中效果由 Godot 绘制。无需联网，无音频。

## 进入

1. 完整解压 Range 训练包或带持械模型和变异体的 Live 包，用 Godot 4.7.2 导入 `Archive16/integration/godot/project.godot`。直接使用仓库时从 `integration/godot/project.godot` 导入。
2. **Range 包**按 **F5** 直接进入训练。**Live 包和仓库**在「文件系统」中双击 `range/range.tscn`，按 **F6** 运行当前场景。
3. 起始位置距铁甲体 4.5 米，手持 A002。单击画面会接管鼠标并立即执行这次操作。移动鼠标瞄准，按 **Esc** 释放指针。按 **Tab** 打开训练配置，试算时间随即暂停。再次按 **Tab** 或 **Esc** 收起，恢复先前的鼠标状态。点「进入训练」直接接管鼠标。

保留 `range`、`trial`、`logic`、`archive_actor.gd`、`armory.json` 在工程内的相对位置，也保留工程上两层的 `playback` 和 `repertory`。场景复用 `trial/Trial.otf` 及其授权。菜单自动列出索引中具备持械动作的武器和变异体，完整包有 240 款武器和 8 个变异条目，精选包以当前菜单为准。不会另外加载 `foreglb`。仅含静态模型、仅含变异体或仅含脚本的包缺少场景所需资源。

## 操作

| 按键 | 效果 |
|---|---|
| 鼠标左键、右键 | 当前武器的主要和次要动作。蓄力、投掷需松开。部分武器的右键用于开镜、预热、切换形态或另一只手。 |
| R、Q | 装填、切回武器。Q 可中断换弹。C035 按 R 合并或拆分，投掷物引爆后可按 R 或 Q 再领一枚。 |
| WASD、Ctrl、Shift、C、空格 | 移动、奔跑、慢行、蹲下、跳跃。移动会影响散布。 |
| Z | 视线回到当前目标的胸部。不会消除散布，也不会追踪目标。 |
| 1 至 4 | 切到主武器、副武器、近战、投掷栏最近选过的武器。 |
| 滚轮、[ 和 ] | 依编号切换上一件或下一件。 |
| G、T、Shift + T | 指令对手使用技能、攻击或重击。铁甲体按 G 收放盾，终极母体按 G 切换射线和近战。 |
| E | 选择 V007 母体后，进入终极时刻并进化。 |
| P、F | 为本模式支持的武器技能预充、施放。有些主动能力使用右键。 |
| Tab、H、Home | 打开或关闭配置，折叠或显示界面，从头开始本轮。 |

切换武器、目标、血清或终极状态时开始新一轮。切换站位会保留弹量和伤害。选到近战武器时自动靠近，换回远程武器时从近战位退回 4.5 米。按 H 折叠后保留瞄准、装填和命中提示。

移动时按住 Ctrl 奔跑，慢行、蹲下、开镜、攻击和装填会限制奔跑。步幅、左右重心与落地缓冲仅改变手臂和武器的前景姿势。世界镜头使用实际眼高和朝向，准星始终在画面中心。切入瞄准、切换倍率和退镜时平滑改变视场，按 R 换弹也会退镜。

## 武器规则

按 **Tab** 打开右侧的「武器规则」。默认使用增强档、变异武器和变异靶。切到 2016 档可以试用有记录的旧版参数。两档共用同一套动作，只有规则表区分了版本的项目才有差别。

「挑战武器 / 变异训练靶」是跨模式练习。武器使用挑战模式的弹量、装填、精度、技能和伤害规则，对手保留所选变异体的血量和技能。界面左上角保留此标记。D002、D004 不可在此选项下使用。选择快速练习会回到变异武器。黄金配装、药包和复活在同包的 `trial/trial.tscn` 中试用。

- **A031** 在增强档无须预热，左键直接连射，右键架枪。架枪后可以转向瞄准，不能走位、跳跃或切换站位。右键收起、换弹或切枪后解除限制。
- **A049** 轻点左键就会开始预热，松开后保持，换弹或切枪后重置。
- **A079、A111** 右键启用一倍镜，保持原视场。**A028、A030、A056** 在增强档的挑战武器练习中使用相同的腰射和开镜基础精度。
- **A086** 左右键分别开火。按住一侧时按 R 可给另一侧换弹。任一侧打空后自动装填，另一侧仍能射击。分手装填的剩余时间显示在准星下方。按 Q 可中断。
- **A083** 下挂榴弹按爆心到当前姿势最近表面的间隔衰减，采用胸部伤害，9 米处归零。**A051** 的挑战榴弹数和其他弹量均读当前档位。

准星中央的点标记基础射线。连发产生偏移时，琥珀色小箭头表示当前散布中心。青绿和橙红光点分别表示近期命中与落空，瞄准点不随箭头自动移动。

## 快速练习

按 **Tab**，点右侧的示例，再点左下「进入训练」。每次选择示例都会切换到固定铁甲靶、指定武器与建议距离，左上角保留操作提示。按 Home 重开本轮会保留提示。切换武器或目标会结束示例。菜单里的「终极」给当前目标应用终极时刻的规则，母体进化需要单独按 E。

- **防护与部位**　默认目标按 G 展开护盾，瞄准胸部和腿部各开一枪。在配置中启用「蹲下护腿」后再试。绕到背面按 Z，可以比较正面与背面防护。
- **霰弹散布**　选 A057，左键打出一组弹丸。青绿色点表示命中，橙红色点表示落空。右上角保留最近一次霰弹的命中粒数。按住左键可以连续射击。
- **持续火力**　选 A031，试试走动时连射，再右键架枪，比较散布。切到 2016 档后先按住右键，等准星圆环充满再按住左键射击。按 R 换弹时试试 Q，切回动作结束后可继续用原弹匣射击。
- **开镜与移动靶**　在配置中选择 10 米、A117，先用右键开镜，待准星周围的蓄力环充满后左键开火。开启「移动靶」练习跟随瞄准。用 H 比较简洁视图。
- **副攻击**　选 A113，靠近后按右键测试刺刀。按 P 预充，再按 F 发动技能，注意右下角的免耗弹时间。
- **近战**　按 3 切入近战位。左键轻击，右键重击。后退几步再挥击，可以看到距离判定。快速转身会挥空。
- **投掷**　按 4，瞄准对手按住左键，松开投出。试着投向侧墙，比较落点不同造成的效果。D002 仅触发闪光状态。全包可选 D011 观察第一响后弹体横跳，或选 D019 看落地倒计时，最后一响结束后按 R 再领一枚。
- **对手技能**　按 Tab 选母体，收起配置后按 E、G、T，观察进化、切换、射线和弹量恢复。进化后，选单与后续的靶均使用 V008。可选另外七个条目逐个验证 G 和 T。

全包内还可以搜索 A019 切三连发，选 A041 逐发装填并用左键提前开火，选 A086 同时按住左右键，或选 B034 先按右键待击。A083 的右键发射有飞行时间的榴弹，A093 的右键立即打出一组霰弹。B019 每发有间隔，B028 用完一组后自动补入。C032 持续锯击时显示剩余能量。

## 运行方式和边界

- 这是可复用的单人训练示例。只在一条训练道放置一个对手。T 指令播放对手动作并试算命中英雄的伤害，玩家不会掉血或被感染。场景没有自动寻路、组队、联机或局内经济。
- `range.gd` 复用模型读取器、规则表、持械动作驱动和主观镜头。双手与武器在独立透明视口绘制，走动和开镜由世界相机处理。移动靶沿训练标线横向往返。静止目标并不自动回血。
- `hand_driver.gd` 在持械驱动基础上叠加单手装填动作。它从同一 GLB 取整段换弹动画，将该侧肩部变换到当前胸部坐标系，独立调整整条手臂、弹匣、武器和发光件。另一侧继续播放瞄准或射击。
- `target_volume.gd` 从当前骨架计算 19 个胶囊体，求射线与其表面的第一个交点。头、上身、腹部和四肢尺寸按八个模型的多角度轮廓分别估算。手臂并入上身，近战允许小幅偏差。护盾按来向、姿态和受击部位计算。衣摆、突出装甲与特效没有逐三角形碰撞。击破后保留约 0.66 秒倒地动作，再生成新的训练目标。
- `target_fx.gd` 和 `contact.gdshader` 在命中处短暂增亮。减伤时出现蓝色六边形，隐身时暂停体表增亮。V006 使用原动作里的两个标记点做传送示范，传送期间可穿过玩家，判定位置和阴影随骨盆移动。V008 的两道射线保留原始发射点和脉冲，方向和长度朝观察者调整。
- `range_shot.gd` 继承本包的武器规则。用引擎给出的弹着偏移生成三维射线，只有击中包围体的弹丸参与伤害。单次霰弹按命中比例结算，以命中准星最近的一粒决定部位。规则支持 `metres` 时传入实际水平距离，距离档仍以 7 米和 15 米为分界。近战通常要求中心间距不超过 2.25 米，A064 刺刀为 2.2 米，双镰合并后放宽到 3.2 米。
- 手雷和下挂榴弹按松手或发射时的准星确定落点，演示弧线与限时引爆。手雷按落点到目标包围体的间隔分三档衰减，超过 4 米无效。A083 下挂榴弹采用 9 米半径和胸部结算，A051 暂估 4 米。前景播放拉环与手部动作，离手后由 `impacts.gd` 在世界中绘制弹体与接触效果。未模拟一般性反弹、箱体穿透或真实爆炸物理。
- D011 的第一响即使落空，也会排入第二响。弹体沿松手时左右方向随机跳出 0.9 至 3.6 米，在墙边截停。0.42 秒后按新落点到目标当时位置的间隔结算。跳距、间隔及二次伤害比例均为演示估计。D019 自松手计时 3.2 秒，弹体在准星选定距离处落地等待，光环随引爆时间临近加快闪动。
- 场地尺寸、运动、命中包围体、射线角度、距离档、视场和视觉效果均为演示设定。历史参数及估算范围随同包规则表。推荐使用支持 OpenGL 兼容渲染的显卡。软件渲染可能很慢，可在配置中打开「轻量画质」降低三维渲染分辨率，或缩小窗口。模型动作按原素材的 24 帧采样，显示帧率取决于设备。

## 轻量画质

默认保留原模型与渲染分辨率。按 Tab 启用「轻量画质」后，世界和持械前景分别按原宽高的 56% 和 50% 渲染，文字和菜单保持原分辨率。`compact_skin.gd` 在内存中为当前可见的双臂和对手生成简化网格，合并使用同一材质的表面。原骨架仍在播放，碰撞、计时和弹量不变。保留武器、独立特效和隐身透明度控制。退出轻量档即可切回原网格。

首次打开或更换模型时，生成网格需要额外时间。近看可能看到表面棱角或细节减少。若网格格式不适用或引擎不提供简化结果，会保留原模型。在纯软件渲染环境，即使启用轻量画质仍有可能出现低帧率。

## 接入与更新

入口是 `range/range.tscn`。用同一版本的 `archive_actor.gd`、`logic/`、`trial/`、`range/` 和 `armory.json`，同时更新索引引用的 `playback/` 与 `repertory/`。模型读取器会按索引检查内容散列。请保留原始目录层次和大小写。若模型目录单独存放，运行时传入 `-- --root=/绝对路径/Archive16`，该路径下应能直接找到两个模型目录。默认使用工程上两层的目录。

只调参数时，武器弹量、时序、伤害与目标防护从当前规则和表格读取。更换持械或变异体 GLB 时，同步刷新索引的动作区间、散列、镜头轨迹和材质信息。第一人称取第 4 个相机预设，保留 `P###` 持械角色的 04 和 05 两组手臂网格。近战和子弹判定依赖 `target_volume.gd` 列出的骨骼名称。更改分组、骨名、动作键或帧区间后，重新检查手部取景、弹道、命中位置和动作驱动。菜单只显示当前索引带动作的装备，缺少装备的练习按钮自动禁用。

开发版本新增中文界面文字后，在仓库根目录运行 `python3 scripts/screen_font.py --trial` 更新 `trial/Trial.otf`。终端使用者可直接使用包内字体。保持 1280 × 800 的逻辑画布和等比缩放，实际窗口可缩放。

## 开发自测

以下命令从包含 `tests/` 的仓库根目录执行。需要 Godot 4.7.2。若本机可执行文件名为 `godot`，将命令里的 `godot4` 对应替换。只想练习时直接按上文的 F6 即可。

```sh
godot4 --headless --path integration/godot --script "$PWD/tests/range_smoke.gd" -- --root="$PWD"
godot4 --headless --path integration/godot --script "$PWD/tests/range_modes.gd" -- --root="$PWD"
godot4 --headless --path integration/godot --script "$PWD/tests/range_link.gd" -- --root="$PWD"
godot4 --headless --path integration/godot --script "$PWD/tests/range_targets.gd" -- --root="$PWD"
godot4 --headless --path integration/godot --script "$PWD/tests/range_motion.gd" -- --root="$PWD"
godot4 --headless --path integration/godot --script "$PWD/tests/range_showcase.gd" -- --root="$PWD"
godot4 --headless --path integration/godot --script "$PWD/tests/range_catalog.gd" -- --root="$PWD" sample
godot4 --headless --path integration/godot --script "$PWD/tests/range_quality.gd" -- --root="$PWD"
godot4 --headless --path integration/godot --script "$PWD/tests/range_perf.gd" -- --root="$PWD"
```

| 脚本 | 覆盖范围和参数 |
|---|---|
| `range_smoke.gd` | 基础操作、输入焦点、折叠界面、换弹、开镜、近战、投掷、母体进化和移动。 |
| `range_modes.gd` | 快速练习、来向和防护、弹丸命中、装填中断、持续开火、双持左右枪口、榴弹半径、双响与延时投掷。小包缺少的武器自动跳过。末尾可加 `low`。 |
| `range_link.gd` | 通过真实按键和面板测试档位切换、挑战武器、一倍镜、架枪移动限制、预热、榴弹衰减、双手独立换弹与开火。末尾可加 `low`。 |
| `range_targets.gd` | 胶囊体的正交、斜向和端部交点，逐一检查变异靶各部位、侧后方、受击和技能。末尾可加 `low`。 |
| `range_motion.gd` | 向 Godot 输入队列发送键鼠事件，检查步幅、奔跑、跳落、开镜和中途退镜，验证前景变化不会使中心射线漂移。末尾可加 `low`。 |
| `range_showcase.gd` | 选取本地可用的 A002、A034、A069、A097、A113、A120，检查跑动、枪口光点投影与世界弹道、换弹和 V004 隐身。末尾可加 `low`。 |
| `range_catalog.gd` | 逐一加载目标和武器，检测骨架、前景、命中、扣弹与动作。去掉末尾的 `sample` 检查全部。加上该词会从本地清单选最多 20 款武器，仍覆盖所有目标。 |
| `range_quality.gd` | 逐个检查目标在两种画质下的骨架、姿态、命中和材质，校验武器双臂可正常还原。默认最多 15 款武器。末尾加 `all` 检查所有可用持械模型。 |
| `range_perf.gd` | 无窗口时测 360 次更新的耗时，不含绘制。带窗口时先预热 12 帧，再分别统计两档画质的帧率和帧时间。参数 `--frames=60` 默认每档 60 帧，可设为 16 到 600。 |
| `range_framing.gd` | 需要带窗口渲染。对每款持械待机姿势取样，前景缩到 160 × 100 后检查中央 7 × 7 像素有无遮挡，以及画面有无有效手部或装备。仅检验取样帧。末尾加 `low` 检查轻量网格，加 `run` 检查奔跑姿势，可组合使用。 |

以下命令使用带窗口的兼容渲染。保存截图前先创建可写目录。交互测试、画质和取景测试接受 `--capture`，去掉后仍可执行检查。画质测试可保存两组目标对比图。取景测试还会输出 `framing.csv` 和每页最多 48 款的缩略图。测试另一份解压包时，将 `--path` 和 `--root` 一同指向该包，保留测试脚本的绝对路径。

```sh
mkdir -p "$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --script "$PWD/tests/range_smoke.gd" -- --root="$PWD" --capture="$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --script "$PWD/tests/range_modes.gd" -- --root="$PWD" --capture="$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --script "$PWD/tests/range_link.gd" -- --root="$PWD" --capture="$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --script "$PWD/tests/range_targets.gd" -- --root="$PWD" --capture="$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --script "$PWD/tests/range_motion.gd" -- --root="$PWD" --capture="$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --script "$PWD/tests/range_showcase.gd" -- --root="$PWD" --capture="$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --script "$PWD/tests/range_quality.gd" -- --root="$PWD" --capture="$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --script "$PWD/tests/range_framing.gd" -- --root="$PWD" --capture="$PWD/range-check"
godot4 --path integration/godot --rendering-method gl_compatibility --disable-vsync --script "$PWD/tests/range_perf.gd" -- --root="$PWD" --frames=120
```

## 复现演示短片

仓库中的 `tests/range_movie.gd` 通过训练场自身的移动、瞄准和按键接口执行下表动作。镜头切换时重新装备。每个镜头以 1/24 秒固定步长推进模拟，渲染后只读取本项目视口。切换模型时先预热三帧，预热期间既不推进时间也不写入视频。无需录屏或录音。

| 片内帧号，从 0 开始 | 武器与对手 | 主要输入 |
|---|---|---|
| 0–143 | A002 · V005 | 向前奔跑，点射胸部和头部，按 R 换弹。按 G 展盾，比较胸部和腿部。 |
| 144–239 | A009 · V003 | 在 18 米处右键切入两档瞄准，左键点射，退镜再射。 |
| 240–335 | A097 · V004 | 向左移动，观察近准星和偏离准星的霰弹。按 G 隐身。 |
| 336–419 | A093 · V001 | 右键打出下挂霰弹，按住左键连发，按 G 让对手暴走。 |
| 420–515 | A086 · V002 | 向右移动，按 G 触发咆哮，交替按左右键独立开火。 |
| 516–587 | D011 · V006 | 松手投出，等两响结束后按 R 补充。 |
| 588–695 | D019 · V005 | 投出后按 G 开盾，等待延时引爆。 |
| 696–863 | A120 · V007、V008 | G 开护盾，E 进化，G 切换射线，T 攻击。最后按 P、F 释放武器技能。 |

复现时使用含上表全部动作的 Range 包，原演示使用 Range-II-01。换包会随模型与规则调整画面和数值。需要支持 OpenGL 的显示环境和带 `libx264` 的 FFmpeg。可用独立虚拟显示器。以下命令在仓库根目录运行，将 `bundle` 指向解压后的 `Archive16` 目录。首条 Godot 命令只校验输入流程，无需显卡和编码器。

```sh
bundle=/absolute/path/to/Archive16
mkdir -p "$PWD/range-check"
godot4 --headless --path "$bundle/integration/godot" --script "$PWD/tests/range_movie.gd" -- --root="$bundle" --check
godot4 --path "$bundle/integration/godot" --rendering-method gl_compatibility --fixed-fps 24 --disable-vsync --audio-driver Dummy --script "$PWD/tests/range_movie.gd" -- --root="$bundle" --ffmpeg="$(command -v ffmpeg)" --mp4="$PWD/range-check/training.mp4"
```

输出为 1280 × 800、24 帧每秒的无声 H.264 视频和同名 CSV，共 36 秒、864 帧。CSV 逐帧记录按键、武器、目标、镜头内时间、距离、弹量、倍率、动作和伤害。每次运行使用新的输出文件名。末尾加 `--preview` 仅记录前 2 秒。编码器通过管道接收图像，无需将全部帧保存为图片。脚本不测量显卡的实时帧率。
