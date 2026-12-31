# Archive 16 交付文件恢复

这份 GitHub 备份保留了 120 项交付文件，总计 9,939,909,816 字节，包含 51 个 ZIP、图鉴、工作簿、清单、演示影片和原图。这里的数字包含历次交付的版本。需要最新成果时可直接用下表。

## 先选文件

|用途|文件和位置|
|---|---|
|最新版第一人称训练场| `Archive16-Range-II-03.zip`，60 件武器，其中 30 件为第二版，另有 8 种终极变异目标。解压后用 Godot 4.7.2 打开 `Archive16/integration/godot/project.godot`，按 F5 启动，Tab 选武器与目标 |
|仅需规则|[Archive16-Logic-IV.zip](../docs/Archive16-Logic.zip)，含 240 件武器、8 种目标的规则和示例 |
|直接编辑第二版武器|[30 件清单](../editions/02/arms/catalog/inventory.csv) · [静态](../editions/02/arms/studio) · [特效](../editions/02/arms/action) · [全身动作](../editions/02/arms/equipped) · [第一人称](../editions/02/arms/foreground) |
|终极变异第二版|[Blender 总工程](../editions/02/complete/Archive16-Ultimate-II.blend) · `Archive16-Mutants-II.zip` · `Archive16-Creatures-II.mp4` |
|初版 334 件道具| `Archive16-Blender.zip` · `Archive16-GLB-full.zip` · `Archive16-PNG.zip` · `Archive16-FX-PNG.zip` |
|初版人物与持械| `Archive16-People.zip` · `Archive16-Equipped.zip` · `Archive16-FirstPerson-Studio.zip` |
|五件附录增补|[附录](../annex/README.md) · `Archive16-Annex-II.zip` |
|查询和对照|[Excel](Archive16.xlsx) · [PDF](Archive16-Checklist.pdf) · [离线图鉴 III](../editions/02/docs/Archive16-Interactive-III.html) · [最新武器参数](../catalog/gameplay.csv) |

早期交付的图鉴、表格和 ZIP 按原交付时间保存。第二版覆盖同编号的装备。原有编号没有重新排序。根目录 `index.html` 对应仓库当前的基础模型和规则。武器与变异体造型为原创，部分技能参数采用演示估算。

## 如何从 GitHub 恢复

克隆这个分支即可直接打开原工程、影片分段、透明 PNG 和 GLB。若还要恢复所有交付件，建议至少留出 32 GB 可用空间。只恢复个别文件时，额外空间按目标文件的大小计算。用 Git 获取实际文件可以避免大仓库网页打包超时。

```sh
git -c core.autocrlf=false clone --depth 1 --single-branch --branch backup/armory-2016 https://github.com/john-wang880/dustline-offline.git Archive16
cd Archive16
python3 delivery/restore.py Archive16-Range-II-03.zip Archive16-Mutants-II.zip
```

成功后，文件位于与仓库并列的 `Archive16-restored`。使用标准 CPython 3.9 或更新版本和自带的 zlib，无需安装第三方库。Windows 可用 `py -3` 代替 `python3`。

```sh
# 列出全部交付文件和字节数
python3 delivery/restore.py

# 只恢复终极变异合辑
python3 delivery/restore.py Archive16-Creatures-II.mp4 --out ../Videos

# 原样恢复所有交付文件
python3 delivery/restore.py --all --out ../Archive16-restored

# 在内存中恢复并核对全部文件，不生成第二套交付件
python3 delivery/restore.py --verify
```

脚本会校验每个输出的 SHA-256，已有同名文件会先比对，内容不同则保留原件并报错。请使用同一提交下的脚本、目录和模型。修改工作文件前可以先完成恢复，或直接从本次备份提交重新检出一份。

## 存储和核验

- [交付清单](index.json) 记录交付文件名、字节数、SHA-256、目录路径及分卷顺序。[SHA256SUMS](SHA256SUMS) 可交给其他校验工具核对图片、视频和 ZIP。
- 直接保存的文件按路径读取。41 个 ZIP 与模型目录共享原始内容，`packages` 保存包头、压缩参数和原目录信息，`payload` 保存只出现在交付包里的文件。另有 10 个 ZIP 可以直接从清单对应位置取用。
- 5 部大于 100 MB 的整合视频在 `volumes` 中分成 35 卷，每卷不超过 46 MiB。脚本按原顺序合并，不会重新编码。每一卷和完整影片都单独校验。
- 研发机器在 Git 对象库中保存全部视频分卷，工作目录只保留整部原片。普通克隆会直接检出所有分卷，恢复过程无需联网。
- [武器文件摘要](../editions/02/arms/catalog/files.csv)覆盖 30 套工程的 300 个核心文件。[逐帧对照](../editions/02/arms/catalog/scene_compare.csv)和[前景验证](../editions/02/arms/catalog/foreground.csv)可逐件查阅。另存有[四套试制稿](../editions/02/drafts/README.md)。
- 规则参数和动画时长仍有待核对的项目，见[差异表](../editions/02/arms/audit/differences.csv)。玩家文章和后期改动资料见[时点对照](../editions/02/references/recent.csv)。
