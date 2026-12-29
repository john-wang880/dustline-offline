# Godot 第一人称预览与透明图层

## 直接预览

使用 Godot 4.7.2，导入 `Archive16/FirstPerson/project.godot`，按 **F5**。启动后可看到 A002 的持握姿势。点击 **0 整段** 从第一帧播放。要看换弹过程，点击 **4 整匣换弹**，再拖动进度条到第 83 帧。按 **P** 即可单独保存这一帧的手臂与装备。

`FirstPerson` 和 `foreglb` 应放在同一级。若下载的是单独的接入包，请把已有的第一人称 `foreglb` 放在旁边。全身持械包的 `playback` 文件和这份清单不匹配。图层只加载当前选中的一件装备，切换前会核对文件的 SHA-256 摘要。

|操作|效果|
|---|---|
|Ctrl+F 或单击搜索框|按编号、名称或类别筛选。例如输入 `a002`、`AK-47` 或「南瓜」。回车选中，Esc 清空并退出输入框|
|↑ 或 ↓|在筛选结果内切换装备。也可单击列表中的项目|
|0 或 1 到 7|从头播放整段或对应片段。随时可以打断当前动作|
|空格、R、L|依次为播放或暂停、从头重播、切换循环。到末帧后再次播放会从本段开头开始|
|拖动时间轴、← 或 →|暂停并定位到整帧。刻线对应各段首帧。越过当前片段的边界后自动选中整段|
|V|切换 07 主观与 08 瞄准。有些近战和投掷装备的两个镜头相同|
|B|切换影棚、浅灰和透明度方格底图|
|H|隐藏面板，按原画幅看动作。按 H、Esc 或单击画面可返回|
|P 或「透明 PNG」|暂停并保存最近的整数帧。提示框可复制完整路径|

导出的 PNG 为 1280 × 720，使用直通 Alpha，可直接合成到其他画面。底图、控件和标记只在预览窗口显示。文件保存在 `user://frames/`，可从 Godot 编辑器的「项目」菜单打开用户数据目录。例如 `A002_07_0083.png` 表示编号 A002、镜头 07、第 83 帧。重复保存会追加 `_02`、`_03` 等序号。

## 在自己的 Godot 工程中使用

将 **整个** `FirstPerson/fp` 目录复制到项目根目录，保留 `manifest.json`、`finish.gd` 和 `finish` 贴图。另将 `foreglb` 目录放在项目根目录旁。文件也可以单独存放，在 `configure()` 中传入对应目录的绝对路径。预览工程的界面和字体无需一并接入。

下面的脚本可挂在一个空的 CanvasLayer 上。独立的透明视口不会接管主场景的相机或输入。若另有准星或菜单，请将它们放在更高的 CanvasLayer。

```gdscript
extends CanvasLayer

const Hands = preload("res://fp/hands.gd")
var arms := Hands.new()

func _ready() -> void:
    add_child(arms)
    arms.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var status := arms.configure()
    if status == OK:
        status = arms.show_asset("A002")
    if status != OK:
        push_error(error_string(status))
        return
    arms.play_take("reload")
```

- `show_asset("A002")` 会停在持握段的中间帧，并复位为镜头 07。切换失败时保留上一件。可从 `items` 读取索引，从 `entry.clips` 获取当前装备的分段名及范围。具体帧号也可查 `catalog/segments.csv`。
- `play_take("Preview")` 播放整段。分段可直接用英文键名，例如 `play_take("aim", true)` 循环持握，`play_take("reload", false, 1.8)` 把换弹时长设为 1.8 秒。再次调用会打断前一段。自然播完时收到 `completed(code, take)`，循环或中途打断时不触发。
- `pause()` 与 `resume()` 控制播放。要冻结指定姿态，先暂停，再调用 `seek_frame(83)`。整段从第 1 帧开始，每秒 24 帧。图层默认自行推进。若由主场景控制时间，请在每次播放或继续后调用 `set_process(false)`，再手动调用 `advance(delta)`。
- `set_sights(0.0)` 为 07，`set_sights(1.0)` 为 08，可用中间值平滑切换。`get_frame_texture()` 返回带透明通道的视口纹理。纹理已预乘 Alpha，手臂控件自带对应的混合模式。自行导出 PNG 时可参考 `preview.gd`，等到 `RenderingServer.frame_post_draw` 后再读取纹理并还原直通 Alpha。
- 投掷物交由主场景生成时，可调用 `released(true)` 隐藏手中的物件。再次装备前调用 `released(false)`。图层只呈现动作，声音、弹量、碰撞和伤害由主场景处理。
- 默认启用表面细节贴图。若希望只使用 GLB 自带材质，在 `add_child(arms)` 前设置 `arms.high_detail = false`。也可预先调整 `arms.supersample` 控制渲染分辨率。

通过命令行启动预览时，可在 Godot 参数后的 `--` 之后传入 `--assets=/完整路径/foreglb`。导出自己的应用时，可将 `foreglb` 放在可执行文件旁，用 `OS.get_executable_path().get_base_dir()` 传给 `configure()`。请将 `fp/manifest.json` 作为原始文件一并导出。

贴图目录 `fp/finish` 带有 `.gdignore`，编辑器会跳过它。发布时可把整个目录复制到可执行文件旁，并在添加图层前设置 `arms.finish.tile_root = OS.get_executable_path().get_base_dir().path_join("finish/")`。目录末尾需保留斜线。

预览工程使用按界面与目录文字裁剪的 Noto Sans CJK SC，许可见 `FirstPerson/OFL.txt`。
