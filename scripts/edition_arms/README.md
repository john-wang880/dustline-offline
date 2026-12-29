# 第二版独立道具

沿用目录编号、动作名称和角色握持锚点，重新设计造型、表面和光效。史料名称只供查找。网格均为原创装饰道具，比例服务于展示与持械动作。

## 生成与复核

在项目根目录运行。已用 Blender 4.3.2 验证。复核脚本需要 Python 3 与 NumPy。

~~~sh
blender -b --factory-startup -t 1 --python-exit-code 1 --python scripts/edition_arms/forge.py -- \
  --ids A069,A113,A034,A120,A097 --out editions/02/arms --width 1800 --samples 18
python3 scripts/edition_arms/review.py --out editions/02/arms --ids A069,A113,A034,A120,A097
~~~

省略 `--ids` 会生成所有可用款。输出到单独目录，旧版文件仍供姿态比较。`--targets static,fx` 可只做展示版，亦可按单个目录选取。前景需要持械文件，生成器会补齐依赖。部分导出也会重写该编号的报告，建议使用独立的试片目录。整套复核需要同一轮完整输出。

| 选项 | 目录 | 用途 |
| --- | --- | --- |
| static | studio、glb、stills | 静态资产、交换模型、透明 PNG |
| fx | action、actionglb、effects | 单品动画和第 17 帧效果图 |
| held | equipped、playback | 全身持械工程与分段动作 |
| first | foreground、foreglb | 透明前景和 07、08 两台近景相机 |

`reports` 记录几何统计、片段、镜头误差与文件摘要。独立展示动画为每秒 24 帧、共 48 帧，1 和 48 为静态复位姿势。持械和前景按各自场次保留原动作节奏。GLB 发光网格与挂件都可单独开关，并沿用完整动画 `Preview`。

## 批次

- 第一组 A069、A113、A034、A120、A097。分别研究铜线转子、层鳞翼片、冰晶、金饰扇片与星盘。
- 第二组 A002、A012、A009、A093、C035。采用程序生成的木纹、织物、压纹橡胶和金属肌理。A093 下挂光效独立触发，C035 左右弧刃各自运动。
- 第三组 D001、D010、B003、B013、C032。两款投掷物的挂环、手枪装饰匣底和双握套筒可分离。C032 有 42 个独立齿片，复核会抽取轻击 46% 附近连续三帧，相对握持节点检查运动。
- 第四组 C002、B036、A117、A125、A086。分别制作内弧复合纹面、配刃、可转动的光阑、独立双弦和左右手分别触发的游鱼尾鳍。
- 第五组 C021、C025、D016、D002、A091。按重力和握持轨迹求解链条，另外制作八色分光叶、六棱冰花、单次星状散射和沙色双梁尾架。C021 逐节烘焙位置与方向，复核会检查全片每个连接点和动作接缝。
- 第六组 B010、A040、A061、A001、A051。三组双持采用左右独立的刻景滑片、张合晶羽和陶瓷护套。A061 沿用原模型的整件握持，不另加可拆弹匣。A001 提桥下方有活动滑钮，A051 保留原副动作的抛射轨迹和时长，散焰从下挂饰筒亮起。

带贴图的网格在 Blender 中按层名读取 `Grain`。GLB 使用 TEXCOORD_0 读取嵌入 PNG，TEXCOORD_1 保留 0–1 分片展开 `Panels`。PBR 色值与 COLOR_0 可供不采样贴图的查看器使用。复核逐面材质对照四种 GLB 的贴图摘要、成组 UV 与顶点色，并逐帧比较全身和前景节点。

## 在既有流程中使用

将项目的 `scripts` 加入 Blender Python 模块路径。`edition_arms.build_static(uid)` 与 `build_fx(uid)` 会重建当前场景。先保存当前工作。`edition_arms.export(uid, root, targets)` 对应命令行导出。也可在 `equip.create` 返回的新场景中调用一次 `dress(book, samples, groups[1], groups[2])`。A093 需要先用 `tyrant.package` 适配旧动作名，完整用法见 `output.py`。

A093、B013、C032、C002、B036、A086、A125、C021、C025、D002、D016、B010、A040、A061、A001、A051 的近景镜头单独校准。`foreglb` 的 `asset.extras.framing` 与报告 `foreglb.framing` 提供同一份取景值。读取这些值可覆盖旧取景表中的单个编号。其余型号继续沿用旧表。`hip`、`aim`、`load` 均依次存放 glTF 空间下的三轴位置、俯角与偏航弧度、垂直视角度数。两台相机实体含逐帧变换，换弹的视角变化另存于 `camera.extras.verticalFovDegrees`。打包 Godot 示例时用报告的 `held.segments` 更新片段，若存在新取景也一并替换条目的 `profile`。

新版采用当前核订的操作表。A002 与 A012 更新触发节奏，A093 副动作标作下挂霰弹。A001 换弹缩至 2 秒，共 49 帧。A113 切换与换弹改为 7 和 36 帧，C032 切换改为 56 帧。绝对帧驱动的呼吸会随变更平移。复核对变速段按片段进度对齐，对呼吸相位差和位移设置上界。除上述已知差异外，复核仍检查旧版每帧的骨骼、持握与挂点。

## 单独校准换弹镜头

先用 Python 跑对照。脚本优先读取 `editions/02/arms` 中已导出持械片段的新报告，缺项回读原版。可通过 `--edition` 指定其他生成目录。

~~~sh
python3 scripts/edition_arms/calibrate.py --out ../build/reload-survey
blender -b --factory-startup -t 1 --python-exit-code 1 --python scripts/edition_arms/calibrate.py -- \
  --ids A093 --out ../build/reload-proof --stage
~~~

脚本只调整 `load`，保留持握和瞄准取景。对两个视角各采样九个换弹时刻，按手分别检查弹匣与主体。双持道具没有弹匣节点时检查两件主体，单持无弹匣和不含换弹的场次略过。已有手调换弹参数优先。

`comparison.csv` 中 `before`、`after` 是采样点落在画幅内的比例，`worst` 两列取较低一侧，`body` 两列统计主体。它们不计遮挡，发布前要查看手套与衣袖是否挡住换弹处。`framing.json` 仅含本次发生变化的完整条目，按编号合入原取景表。

`--stage` 需要 Blender 并显式列出编号。使用单独空目录，输出发生变化的 `foreground`、`foreglb` 和 `reports`。新版报告保留另八项的路径与摘要。原版回读只生成前景报告。已经采用相同手调值的编号会跳过。工具不写入原始工程。
