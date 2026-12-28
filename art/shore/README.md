# 赤砂防线 · 潮锋短刀

这把刀以护手中心为原点。刀背有四道立体锉纹，刃线、磨面、青色嵌条、青铜铆钉和深色握把使用不同表面材质。资源可与游戏的第一人称手部和背包预览共用。

## 使用现成模型

生成并复制 `shore.res` 到《赤砂防线》的游戏工程根目录。运行游戏无需安装 Blender。

## 在 Blender 里编辑

将本目录复制到独立的工作目录。用 Blender 打开 `shore.blend`，编辑后另存为 `edited.blend`。请保持护手位置和刀尖相对于握把的方向。材质使用原有的 Principled BSDF 和自定义属性 `dustline_surface`。将不想导出的部分设为不可渲染。

在这个目录内运行以下命令。Blender 和 Godot 的可执行文件需在命令搜索路径上，也可使用各自的绝对路径。

```
blender --background edited.blend --python-exit-code 1 --python export_edit.py
godot --headless --script bake.gd
```

第一步写出 `shore.json`，第二步更新 `shore.res`。游戏工程只需换入新的 `shore.res`。程序自动变换坐标轴、三角面绕序和法线，材质类别写入顶点颜色的透明度通道。游戏里有独立的材质和动态高光逻辑，和 Blender 默认显示效果会有差异。

## 从几何参数重建

下面的第一条命令会覆盖当前目录下的 `shore.blend` 和 `shore.json`。如有手动修改，请先另存编辑稿。

```
blender --background --factory-startup --python-exit-code 1 --python shore.py
godot --headless --script bake.gd
```

已在 Blender 4.3.2 和 Godot 4.7.2 下验证。原始模型共 4614 个三角面。游戏坐标下的刀尖为 (0, 3.628, 0.111)，准星接触点为 (0, 3.423, 0.029)。
