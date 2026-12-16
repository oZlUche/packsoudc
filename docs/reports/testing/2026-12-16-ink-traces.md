# 釉彩砚干墨痕与四件金银器局部修订

2026-12-16，`codex/item-art-refresh`。以[上一轮金银器验收](2026-12-16-precious-metals.md)的 `568d442d5` 为基线。母图局部修订来自[云端绘画 PR #1668](https://github.com/oZlUche/packsoudc/pull/1668) 的 `2fcb95e05`。详见[改稿记录](../../../tools/field_kit/masters/precious_metals/retouch.md)。

## 对照目标

同一套 24 件物品放满 9×5 格，使用 InventoryView 和普通亚麻底板，左上角为 (0,0)。道具数据、摆放方向、包底、格宽、金属处理和阴影设置均沿用基线。

| 道具 | 起点和占格 | 验收重点 |
|---|---|---|
| 釉彩砚 glazed_inkstone | (6,2) 1×1 | 保留墨条、金点、角花和青釉轮廓。砚堂以干涸研墨痕迹表现曾经使用过，去除水位线和液面高光 |
| 银条 silver_bar | (3,0) 2×1 | 月桂压印在两格宽度下保持清楚 |
| 金锭 gold_ingot | (5,1) 3×1 | 简化月桂，保留原有红蜡和反光带 |
| 银酒杯 silver_goblet | (8,0) 1×2 | 增粗细柄，保留杯足及杯身 |
| 金项圈 gold_torque | (2,3) 2×1 | 放大两端红宝石，检查金边与红色的分隔 |

## 复现步骤

使用 Godot 4.7.2 Compatibility。在基线和当前版本各自的工作副本中从仓库根目录执行以下命令，分别创建独立的输出目录并替换 `out`。基线可以直接用同一场景上轮留存的三张无损截图。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --metals --write
godot --headless --import
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/valuables_six.tscn -- --metals --proof out
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd
```

用格宽 p 对比三张 `mixed-<p>.png` 中左上角为 (606 − 4.5p, 508 − 2.5p)、宽高为 9p 和 5p 的区域，按格子统计逐像素差异。放大图来自场景右侧，原尺寸小图来自背包第三行第七列。

## 结果与范围

- 云端初次修订 `a32258921` 在砚堂留下三道细痕。实机缩小后容易看成划痕，故在同一绘画分支另做一次局部改稿。对照页从左到右为上轮墨池、A 细墨痕和 B 干墨渍。B 为当前成品，A 仅存作对照。
- 银条的月桂每枝从 9 片叶简化为 8 片，金锭每枝从 8 片减至 7 片。按每格 160 像素的成品 PNG 统计，银杯第 218 至 254 行（从 0 开始）透明度通道不低于 128 的平均宽度从 14.92 增至 16.76 像素，含两端过渡。红宝石母图中心截面合计从 116 增至 140 像素。银条、金锭、项圈和砚台在 160 像素档的轮廓掩码保持不变。
- 实机核验。相对上轮，三档格宽均仅有 8 格变化，均位于五件改稿道具的占格内。金锭只有中间一格的月桂纹发生变化。A 与 B 的同包对照只有 (6,2) 一格变化。未见摆位偏移、越界或相邻道具被遮挡。
- 工具与日志。三个定向套件合计 163 项断言通过。未观察到测试工具故障或预期负向用例日志。
- 未覆盖完整游戏回归、拖动、旋转、跨包交互、不同包底和玩家盲测。

本地证据根目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/`。初版和上轮截图分别在 `silversmith/` 与 `silversmith/after/`，A 版证据在 `ink-traces/fine/`，B 版截图、`ink-history.png`、`bags-{80,60,48}.png`、`proof.log` 和 `tests.log` 在 `ink-traces/`。
