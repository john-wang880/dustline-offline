# 赤砂防线 · AS3 / Stage3D 开发分支

[Windows 完整试玩版 8.4.4（Godot）](https://codeload.github.com/john-wang880/dustline-offline/zip/refs/heads/windows-v3.0.8)

本目录保存独立的 ActionScript 3 本地游戏原型。开发测试使用桌面版 Ruffle 运行 SWF，离线读取同级 data 目录。当前对局模拟仍偏向人类一方。

## 开局设置

大厅最下方可以调整开局变异体总人数，或按 F2 再按 Tab，拖动「开局变异体」。12 人局可选 1～11 名，16 人局可选 1～15 名。默认 6 名，含 1 名母体。开局预选阵营，准备 15 秒后一起变身。局中调整在下一回合生效。跳箱和近战训练保持原有编制。

- 右键长按会按武器自身的间隔重复刺刀或枪托。松开后继续之前的换弹。
- 背包按 G 补齐黄金套装，再按 G 撤回，按 B 确认。全背包共享单包最高件数的备弹。当前包两件开启幻影。
- 普通强化按 F 后 5.5 秒内不消耗子弹。有专属技能的武器使用原技能。
- 变异体出爪后有短暂收招时间。子弹在地面最多造成 80% 减速。母体护盾只减伤 50%，默认持续 3 秒，冷却 30 秒。

## 本地构建

从本目录执行。数据生成需要 Python 3、NumPy、Pillow 和项目工具使用的 zstd 库。编译器需支持 AS3、Stage3D、嵌入字体及 Flash Player 11.9 API。将 PLAYERGLOBAL 指向对应的 playerglobal.swc 文件。SDK 与桌面播放器自行安装，保留各自许可。

```sh
mkdir -p build/data build/sim
python3 tools/package_data.py build/data
python3 tools/arms.py build/data
python3 tools/fixtures.py build/data build/sim
mxmlc -target-player=11.9 -swf-version=22 -compiler.external-library-path="$PLAYERGLOBAL" -source-path+=src -default-frame-rate=60 -use-network=false -static-link-runtime-shared-libraries -output build/Dustline.swf src/Main.as
(cd build && ruffle --no-gui Dustline.swf)
```

Windows 启动器源码在 host 目录，供需要窗口和鼠标控制的本地构建使用。运行时启动器、Dustline.swf 和 data 目录并列，播放器路径为 runtime/ruffle.exe。启动器支持 F11，窗口失去焦点时释放鼠标。普通启动直接用桌面播放器即可。

## 验证

测试使用随游戏生成的碰撞和装备数据。保留 trace 输出，检查最后一行的 errors 字段。测试程序会在结束时请求退出。

```sh
for test in RuleChecks MountedChecks MatchChecks
do
  mxmlc -target-player=11.9 -swf-version=22 -compiler.external-library-path="$PLAYERGLOBAL" -source-path+=src -source-path+=build/sim -default-frame-rate=60 -use-network=false -static-link-runtime-shared-libraries -compiler.omit-trace-statements=false -output "build/$test.swf" "tests/$test.as"
  RUST_LOG=error,avm_trace=info ruffle --no-gui -v 0 "build/$test.swf"
done
```

RuleChecks 包含人数边界、护盾、解药、开局阵营和近身撤退。MountedChecks 包含蓄力、镜倍率、黄金备弹、换弹中近战和攻击时序。MatchChecks 默认每张地图跑两回合，使用脚本操作和正常的伤害判定。也可以用 tools/bench.py 汇总多次模拟。
