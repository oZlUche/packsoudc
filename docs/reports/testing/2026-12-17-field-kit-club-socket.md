# 钉头托座与兽骨大棒复验

2026-12-17 · Godot 4.7.2 · codex/item-art-refresh · 基线 185ecbd59

每格 60 像素，以 alpha 大于 127 测量。钉头两侧尖端间距从 118 变为 117 像素，底部尖钉换成宽托座。沿主体长度 58% 至 82% 逐行统计，杆身最窄处由 22 降至 15 像素，平均宽度为 15.8 像素。更早的细柄稿最窄处为 16 像素。兽骨采用宽钝长骨和两圈短布，去除加固件。木大棒与雷纹骨铁大棒定稿图未修改。

## 复现及结果

核对 055 批次，再执行下列检查。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch 055
godot --headless --import
node tools/field_kit/atlas/build.mjs --check
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd test_content_snapshot.gd test_calibration.gd test_save_reliability_173.gd test_content_pipeline.gd test_ground_silhouette.gd test_ground_tilt_198.gd
godot --headless --script res://tools/check_balance_scenarios.gd
```

- 兽骨大棒去掉第一行的侧格，实占 1×5，骨端沿用骨铁系列的画布留边。burst/2/1 的横置兽骨原点下移一行，骨干仍在原位置。108 套均无非法布局。既有 16 套超重、burst/2/1 缺骨钢矛和 60 套中 52 套重造差异仍在，配装检查返回 2。未改装备组合和重量。
- 定向回归 9 套 1078 项断言通过。坏存档和缺失模块为预期负向用例，退出仍提示资源未释放。未跑全游戏。
- 图鉴核验 426 件和 22 张状态变体双档尺寸。Chromium 检查 138 件武器三种排序及五档视口，离线版按 V 核对新旧格数和详情。InventoryView 的 12×8 棋盘同包对比六件棍棒，下方横放三把剑。
- 本地证据位于 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/club-socket/`，含 compare.png、packed.png、armory.html、full.log、layout.log、width.cjs 和 stats.cjs。
