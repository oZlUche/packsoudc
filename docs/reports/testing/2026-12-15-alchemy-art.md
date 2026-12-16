# 药水、指环与奶酪同包试摆

2026-12-15，基于 370928c81。Windows Godot 4.7.2，Compatibility，1600×1000。仅独立美术样板，未改变正式道具、背包和稀有度逻辑。

## 复现

运行 tools/field_kit/alchemy.tscn。按 1 顺排，2 固定混排，3 暂停或继续动效，4 切换底排奶酪视角对照，空格切换 150 与 60 像素。对照模式仅替换底排显示。无需重切图，若替换母图，先运行 godot --headless -s tools/field_kit/bake_alchemy.gd 再导入。

```sh
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 res://tools/field_kit/alchemy.tscn -- --proof <output_directory>
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 30 res://tools/field_kit/alchemy.tscn -- --record <output_directory>
```

## 结果

- ALCHEMY_PROOF_OK=true。检查 18 件 1×1 道具的档位、格位归属和同包放置，六件高阶道具挂载动效。顺排 0.6 与 2.1 秒每格每隔 3 像素采样，前四档各格变化点均为零，神话药水、指环、奶酪分别有 195、954、218 个变化点。
- ALCHEMY_RECORD_OK=true。前 7 秒顺排，后 5 秒混排。对比第 18、78、138 帧中相应传说道具与第 45 帧，蓝通道差值超过 15 的采样点分别为 78、41、107。FFprobe 核对 360 帧、12 秒。截图与视频留在本地输出目录 G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0，按上述命令可重建截图和帧序列。
- 样板观察。神话指环断口较醒目。未发现正式游戏问题，未覆盖正式流程、输入自动化、其他渲染后端及低端设备性能。
- 工具问题。首次导入早于奶酪切图完成，导致缺图。等待切图结束后重新导入并复测通过。无预期负向用例。