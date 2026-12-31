# 赤砂防线 · 星台与极光

这里保存两张新地图的可编辑 Blender 工程、两张 Cycles 参考图和一段 0.9.7 桌面版试玩回放。

- [下载 Windows 离线整包](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/windows-stage3d-v0.9.7)
- [对应的游戏源码](https://github.com/john-wang880/dustline-offline/tree/f403eae2e8694ae691df30cb84c862fa281fd058/air)
- [关卡构建脚本](https://github.com/john-wang880/dustline-offline/tree/flash-stage3d/tools/levels)

## 风蚀星台

![风蚀星台入口](astrolabe.png)

打开 `Dustline-astrolabe.blend`。星仪内环围绕立轴旋转，外圈和石座保持静止。三台相机分别取景南门、测绘台和星仪。

## 极光隔离站

![极光下的风机](aurora.png)

打开 `Dustline-aurora.blend`。北侧机房的八叶风机按对局中的转速运转。三台相机可以看停机坪、观测廊和气闸。

## 编辑和播放

使用 Blender 4.3.2 保存并重新打开验证。材质贴图与天空都已打包。按空格播放 30 帧每秒的时间线，按 F12 渲染单帧。需要换角度时，在 Viewpoints and lighting 集合选中相机，按 Ctrl 加小键盘 0。游戏里的飘雪、战斗角色、界面与碰撞逻辑由运行时处理。手改工程请另存，避免重新生成时覆盖。

这些参考图使用 Cycles。游戏画面请看 `Dustline-Stage3D-0.9.7-Showcase.mp4`。视频用独立桌面回放工具按固定时间步录制，包括关卡巡视、计时训练、人机交火、原地变身和固定靶重刀。音效按实际触发时刻混合，没有背景音乐。

贴图来自 [Poly Haven 的 CC0 材质库](https://polyhaven.com/license)，另有项目自行生成的天空、标识与几何部件。下载后可以用 `SHA256SUMS.txt` 逐一核对文件。
