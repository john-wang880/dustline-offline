# Godot 示例 ｜ Archive 16

用 Godot 4.7.2 打开 `integration/godot/project.godot`，按 **F5** 运行。请先完整解压并保留 `Archive16` 的目录结构。可以离线使用。这个工程读取磁盘上的 GLB，无需在编辑器里批量导入数百个模型。

如果下载的是 Range 系列，按 **F5** 进入[第一人称训练场](range/README.md)。左键进入训练，**Tab** 可选装备和目标，**Esc** 放开鼠标。另可打开 `studio.tscn` 按 **F6** 选模型，或打开 `trial/trial.tscn` 按 **F6** 单独看动作和规则。请保留下载包内的 `armory.json`，它带有当前文件的校验值和动作分段。

如果下载的是 Live 系列，F5 直接启动[武器联动试用](trial/README.md)，右上角可返回模型库。若从备份分支打开，F5 先进入模型库，上方有「联动试用」。标准模型包只带模型库，可另加 Bridge 包并在 trial/trial.tscn 按 F6。

|操作|结果|
|---|---|
|左上方选择分类|切换终极变异、人物、持械或独立道具。数字显示当前包实际收录数|
|搜索框内输入编号或名字后按回车|打开第一条匹配记录。搜索限于当前分类|
|按住左键拖动、右键平移、滚轮缩放、双击或按 Home|旋转、缩放或复位当前镜头|
|右上方切换镜头|00 跟随动作自动调整景别。人物持械的 02 是手部，04 是第一人称。变异体的 05 是面部，06 是完整技能|
|拖动时间条或使用左右方向键|暂停并按原时间线逐帧看动作。越过选段的首末帧自动改为整段|
|下方选择动作，按空格或点播放|回放、暂停或继续。支持循环与 0.25 至 2 倍速|
|按 F 或右下角按钮|播放技能、换弹、重击或奔跑。道具有配套人物时跳转到持械|

启动后若包中有 **V008**，会停在终极母体第 596 帧。选择 **V007** 看母体护盾，用 **V004** 的 05 号镜头看眼部。魅影在 461 帧身体的不透明度约为 8.75%，462 到 480 帧为 5%，481 帧开始恢复，491 帧回到 100%。代码为每个实例创建独立材质，眼部和独立的技能光效保留。

按编号 **A002** 搜索持械，选 04 号镜头。用动作菜单选择「换弹」可检查原始动画。右下角「换弹」按钮会按参数表把播放时间调整到 2.44 秒。时间轴始终显示原片帧号和时间，倍速调节同样作用于重定时片段。每个片段的范围含首尾帧。

## 在另一个 Godot 工程中加载

把 `archive_actor.gd` 和同包的 `armory.json` 复制到新工程的 `res://archive16/`，模型文件保留在项目外层。例子假设素材根目录与 Godot 项目目录并列，名字叫 `Archive16`。把示例挂到新场景的 Node3D 上，场景中准备灯光和名为 Camera3D 的相机。使用含 A002 的包。

```gdscript
extends Node3D

const ArchiveActor = preload("res://archive16/archive_actor.gd")
var unit := ArchiveActor.new()

func _ready() -> void:
    add_child(unit)
    var root_path := ProjectSettings.globalize_path("res://").path_join("../Archive16").simplify_path()
    var err := unit.configure(root_path)
    if err == OK:
        err = unit.show_asset("A002")
    if err != OK:
        push_error(error_string(err))
        return
    var size := get_viewport().get_visible_rect().size
    unit.configure_camera($Camera3D, 4, size.x / size.y)
    unit.play_reload()
```

- `configure(根目录, 可选索引文件)` 从索引读取文件名、骨架、动作、镜头和参考参数。`glb` 里是单件道具，`playback` 是持械，`repertory` 是人物和终极变异。
- `show_asset("A002", true)` 只载入静态道具。省略第二项会优先载入对应持械动画。默认校验文件 SHA-256，载入失败保留当前模型。若自行编辑了 GLB，请同步索引摘要并核对骨架、动作名与帧号。
- `play_take("beam", false)` 可在 V008 上单次播放射线。`play_take("Preview")` 播放全程。第三个可选参数是目标秒数。`pause()`、`seek_frame(596)`、`resume()` 可定位并继续。回调有 `loaded`、`segment_changed` 和 `finished`。
- `record.clips` 提供动作键、帧段与建议循环值。`weapon_data()`、`mutation_data()` 返回试算参数，缺失时返回空字典。请按当前编号选取。相机编号和帧号都从 1 开始。
- 用 `configure_follow(camera, aspect)` 更新自动取景，`update_light(light, 0.84)` 更新枪口与技能附近的 OmniLight3D。每次变更动画帧后调用。固定相机使用 `configure_camera`。
- **单独导入 GLB 时请关闭动画导入选项 Remove Immutable Tracks**，也可直接使用这个示例的加载器。Godot 4.7.2 默认会移除片段内保持不变的轨道，导致射击切到换弹时枪口火焰仍然显示。脚本使用 `generate_scene(state, 24, false, false)` 保留这些关键帧。
- 默认只在切换时加载一个 GLB。发布自己的应用时需把索引 JSON 纳入导出，保留可读的外部模型目录，再将实际路径传入 `configure`。打包环境下可从 `OS.get_executable_path().get_base_dir()` 定位外部资源。只分发自己用到的文件即可。

## 范围和版本

|包|内容|
|---|---|
|Starter|8 套终极变异、P001、12 套持械和对应的 12 件道具，共 33 个 GLB|
|Mutants|6 种普通变异体和 2 种母体，共 8 个 GLB|
|完整包|全部 334 件道具、248 套持械、39 套人物和 8 套终极变异，共 629 个 GLB|

独立美术与动作演示。名称用于历史资料对照。伤害、精准和时长等包含估算。角色原地表演，速度、碰撞、弹药扣减和实际命中需要接入自己的游戏逻辑。武器的单独光效请打开 Blender 的 action 工程。联动试算可使用本系列的 Live 工程或离线武器图鉴。这个示例没有改动原有游戏的场景或主分支。

界面字库 Studio.otf 是 Noto Sans CJK SC 的重命名子集，仅覆盖展示用字，授权见 [OFL.txt](OFL.txt)。
