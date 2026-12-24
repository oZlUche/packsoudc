# 球形钉头与骨面雷纹复验

2026-12-17 · Godot 4.7.2 · codex/item-art-refresh · 基线 0a0fd8606

每格 60 像素，以 alpha 大于 127 测量。钉头两侧尖端间距均为 118 像素，高清版均为 315 像素。沿中心线从顶尖量至黄铜接头，约从 150 缩至 115 像素。新图的杆身也较粗，中下段最窄处约 22 像素。沿主体高度 58% 至 82% 逐行统计，整木大棒最窄处由 12 增至 15 像素。雷纹删去细枝，保留主纹折角和短分叉。

## 复现及结果

核对 045 与 055 批次，再执行下列检查。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch 055
godot --headless --import
node tools/field_kit/atlas/build.mjs --check
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd test_content_snapshot.gd test_calibration.gd test_save_reliability_173.gd test_content_pipeline.gd test_ground_silhouette.gd test_ground_tilt_198.gd
godot --headless --script res://tools/check_balance_scenarios.gd
```

- 球形钉头由第二、三行横展改到第一、二行，总计仍占九格。初检 blade、blade+drill、blade+sun 和 blade+drill+phalera 的 1/0 摆放冲突。调整四套位置与朝向后，108 套均无非法布局。既有 16 套超重和 60 套中 52 套重造差异仍在，配装检查返回 2。未改装备组合和重量。
- 定向回归 9 套 1073 项断言通过。坏存档和缺失模块为预期负向用例，退出仍提示资源未释放。最后微调钉头缩放后另跑四套图像相关检查。未跑全游戏。
- 图鉴核验 426 件和 22 张状态变体双档尺寸。Chromium 检查 138 件武器三种排序及五档视口，离线版按 V 核对新旧格数和详情。InventoryView 的 12×8 棋盘同包对比六件棍棒，下方横放三把剑。
- 本地证据位于 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/club-sphere/`，含 compare.png、packed.png、armory.html、full.log、finalart.log、layout2.log、width.cjs 和 stats.cjs。
