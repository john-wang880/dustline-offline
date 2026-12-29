# 增补展件生成与核验

以下命令从版本库根目录运行。生成阶段仅使用父目录的通用几何、UV 展开、影棚和色彩函数。造型、表面和动效在 `annex/design.py` 中，登记条目和来源在 `annex/register.py` 中。已发布的 Blender 及 GLB 文件均能脱离脚本和库使用。

## 重新生成

使用 Blender 4.3.x，启用内置的 glTF 2.0 导出器。发布用 PNG 通过支持 OpenImageDenoise 的 Cycles CPU 渲染。调试时可用 `--only E049` 单独指定编号，或用 `--mode still` 和 `--mode fx` 选一个版本。仅需小图时可增加 `--draft --out /临时目录 --width 480 --samples 3`。

```sh
blender -b --factory-startup -t 1 --python-exit-code 1 --python annex/build.py -- --width 960 --samples 5
```

此命令会更新单件原生工程、GLB 和两张同编号的透明 PNG。影棚的正交相机覆盖所有动画帧。带动效的图固定取第 17 帧。E049 的合成器使用颜色引导的双边滤波，减少透明区域的采样噪点。模型的透明表面仍可单独调整。

## 核验与归档

可用 `verify.py` 逐个重读原生工程、核对资产预览和 UV、检查网格边是否闭合，并将 GLB 动画各节点转换到同一坐标系逐帧比对。格式检查调用版本库现有的 `tests/khronos.cjs`，需要 Node.js 能加载 `gltf-validator`。图表使用 Pillow，以及系统中的 Noto Sans CJK SC 常规体和粗体。

```sh
blender -b --factory-startup -t 1 --python-exit-code 1 --python annex/verify.py -- --report annex/validation.json
node tests/khronos.cjs annex/glb annex/khronos-static.json
node tests/khronos.cjs annex/playback annex/khronos-motion.json
python3 annex/pack.py --refresh
```

仅检查现有文件时运行 `python3 annex/pack.py`。打包只依赖 Python 3 标准库。运行下列命令会核对两类报告、文件摘要、图像通道与尺寸，并在压缩后逐项读取复核。压缩包内用 `Archive16/annex/` 隔离新增文件。

```sh
python3 annex/pack.py --out Archive16-Annex.zip
```
