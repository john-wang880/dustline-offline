# 在 Blender 中编辑关卡

## 风蚀星台和极光隔离站

[下载两张地图的 Blender 工程和示例画面](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/stage3d-scenes-v0.9.7)。打开 `.blend` 后按空格，星环与风机在各自的轴心上转动。工程已打包贴图。

这两张关卡用于 AS3 桌面版。项目根目录下执行以下命令，可同时得到可编辑的 Blender 场景、GLB 和碰撞文件。

```sh
blender -b --factory-startup --python-exit-code 1 -P tools/levels/make.py -- astrolabe aurora --out air/build/sites --blends air/build/sites
python3 air/tools/blender_stage.py air/build/sites air/build/preview astrolabe aurora
```

模型在 `astrolabe.py` 和 `aurora.py`，可用点位在 `air/tools/field_sites.py`。改完之后请按 [关卡生成说明](../../air/README.md#关卡生成) 重新烘焙，保持碰撞和模型一致。

## 白砾关城和雾岭矿场

[下载两份可编辑场景](https://raw.githubusercontent.com/john-wang880/dustline-offline/downloads/v2.6.1/Dustline-2.6.1-Blender.zip) 后解压。使用 Blender 4.3 打开 `Dustline-pass.blend` 或 `Dustline-quarry.blend`。工程已打包地图所需的 CC0 贴图。运行游戏只需要桌面版。

每个场景有四台相机。在大纲视图展开 **Viewpoints and lighting**，选择一台相机，再在 3D 视图按 **Ctrl + 小键盘 0** 设为活动相机。按 **F12** 可渲染单帧。源文件使用 Cycles，游戏内的天空、雾、粒子和动态照明由 Godot 渲染。关城的日光和矿场的工作灯分别保存在场景中。可在 **Practical lights** 集合切换灯具。

## 从源码重建

`make.py` 是入口。两张图在 `citadel.py` 和 `works.py` 中定义，共用 `props.py` 的场景部件和 `kiln.py` 的几何、材质及导出逻辑。以下命令在含有 `project.godot` 的目录执行。测试环境为 Blender 4.3.2、Godot 4.7.2 标准版。

```sh
blender -b --factory-startup --python-exit-code 1 --python tools/levels/make.py -- pass quarry --blends ../Dustline-scenes
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 --script res://tests/atlas.gd
godot --headless --path . --fixed-fps 60 --script res://tests/frontier.gd
```

只生成一张地图时，把 `pass quarry` 换成 `pass` 或 `quarry`。加 `--quick` 可跳过场景顶点遮蔽和灯光烘焙，适合调试尺寸。出成品时去掉该选项。脚本会覆盖对应的 GLB、碰撞数据和指定路径下的同名 .blend。手改的 .blend 请另存。

| 文件 | 用途 |
|---|---|
| `../Dustline-scenes/Dustline-*.blend` | 供编辑的部件、相机和灯光。相邻面共享顶点，颜色与 UV 存在面角上 |
| `arenas/pass.glb`、`arenas/quarry.glb` | 按区域合并的游戏模型，保留活动部件的独立轴心 |
| `arenas/*_shape.gd` | 可碰撞的实体、楼梯、梯子、灯光及脚步材质 |
| `passage.gd`、`quarry.gd` | 出生点、守点、补给位置、跨越连接、低通道和练习路线 |
| `frontier.gd`、`raised.gd` | 日夜切换、碰撞、通行路线与追击。井架和旗帜跟随对局时钟 |
| `arenas/patina.gdshader`、`arenas/wind.gdshader` | 表面着色、灯光权重和旗帜运动 |

## 改动跳点

生成器使用米为单位，Y 向上，向北是负 Z。游戏坐标 `(x,y,z)` 转为 Blender 的 `(x,-z,y)`。例如单个木箱的 `x,z` 是平面中心，`w,d` 是箱子的宽深，`h` 是高度。调用 `crate` 会同时创建模型和对应的实体，箱面上的铆钉、木条与标牌不参与碰撞。

修改布局时以生成脚本为准。直接拖动 .blend 中的箱子只会改变那份文件。若要在游戏里挪动箱子，应同步修改生成脚本和相应的练习落点，再重新生成 GLB 和碰撞数据。地面或屋顶高度改变后，检查 `GAPS`、`STATIONS`、`COURSES` 中的起跳线、转身位置和分段起点。保留 `DLxx` 材质编号、两层 UV、`Finish` 颜色以及 `Hoist_L`、`Hoist_R`、`Pennants` 等活动部件名称。

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/coach.gd -- gear
godot --headless --path . --fixed-fps 60 --script res://tests/rehearsal.gd -- gear
godot --headless --path . --fixed-fps 60 --script res://tests/outpost.gd
godot --headless --path . --fixed-fps 60 --script res://tests/pursuit_matrix.gd -- quarry mixed cargo
```

要更新主菜单照片，使用带图形显示的环境运行下列命令。先把测试照片输出到现有目录，确认视角后再写入工程。

```sh
mkdir -p ../views
godot --path . --resolution 1280x720 --script res://tools/levels/views.gd -- ../views
godot --path . --resolution 1280x720 --script res://tools/levels/views.gd
godot --headless --path . --import
```

### 更新跳箱图解

`routes.gd` 用游戏场景的正交相机绘制路线图。数字和高度来自路线数据，底部的守点和两个攻入方向来自 `STATIONS`。调整路线后还需检查材料名称、地图上的文字位置和对应的按键提示。单张图解的大小为 1920 × 1200。

```sh
mkdir -p ../routes
godot --path . --audio-driver Dummy --resolution 1920x1200 --script res://tools/levels/routes.gd -- ../routes
```

### 更新终局选点图

在 `passage.gd` 和 `quarry.gd` 中，`TEAMS` 每一行的首项是守卫位置，`FIRST` 是地面进攻起点。`LEAPS` 的 `start` 指定高台起点，`relocate` 可指定一名守卫和替换站位的编号。更改建筑轮廓或高度后，用下列命令测试两边的出生空间、着地、视线和重刀时机。

```sh
godot --headless --path . --fixed-fps 60 --script res://tests/high_start.gd
godot --headless --path . --fixed-fps 60 --script res://tests/air_guide.gd -- grid
godot --headless --path . --fixed-fps 60 --script res://tests/cut_meter.gd -- grid
godot --path . --audio-driver Dummy --resolution 2160x1440 --script res://tools/levels/tactics.gd -- ../tactics
```

最后一条命令需要图形环境。脚本按游戏坐标投影起点，用箭头标出高台来路，并检查文字范围、标记重叠和被地名挡住的箭头。核实四张图后再复制到 `docs/tactics`。

[玩法和测试说明](../../docs/field-notes.md) · [贴图来源](../../README.md#资源)
