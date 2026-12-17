# 木棒占格与骨面雷纹复验

2026-12-17 · Godot 4.7.2 · codex/item-art-refresh · 基线 a7108e019

普通棍棒保留天然枝桩，取消横向校正。削制大棒采用整木圆头，连续曲线渐收。两件分别由 7 格和 8 格收至 1×5。钉头大棒保留双排侧钉和中轴，骨铁系列取消装饰铜环，雷纹沿骨面分叉。兽骨大棒不变。重量和效果不变。

按每格 60 像素测量主体全长 58% 至 82% 区间，逐行统计 alpha 大于 127 的像素数。大棒最窄处由 41 降至 12 像素，钉头大棒由 39 降至 16 像素。12×8 的 InventoryView 中并排放六件棍棒，空位填入小件，底部横排三把剑。雷纹末梢在小图较密，两骨端紧邻，未验证全套武器的所有相邻组合。

## 复现及结果

依次核对 045、053、055 批次，再执行下列检查。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch 055
godot --headless --import
node tools/field_kit/atlas/build.mjs --check
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd test_content_snapshot.gd test_calibration.gd test_save_reliability_173.gd test_content_pipeline.gd test_ground_silhouette.gd test_ground_tilt_198.gd
godot --headless --script res://tools/check_balance_scenarios.gd
```

- 首轮测试运行中切换了大棒画布，导致旧测试读取新尺寸。完成导入后重跑 9 套共 1073 项断言通过。坏存档和缺失模块为预期负向用例，退出仍提示资源未释放。
- 初检发现 blade、blade+drill、blade+sun 的 1/2 和 burst/3/0 旋转后占格冲突。沿原棒柄位置校正四处坐标，复跑校准套件通过 57 项。108 套均无非法摆放。配装检查仍退出 2，与[上轮](2026-12-17-field-kit-club-ratios.md)相同，16 套超重，60 份重造对照有 52 份差异。未跑全游戏和稀有度估算。
- 图鉴核验 426 件和 22 张状态变体双档尺寸。Chromium 检查 138 件武器三种排序及五档视口，离线版按 V 核对新旧格数和详情。
- 本地证据位于 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/club-fit/`，含 compare.png、packed.png、armory.html、full.log、cal.log、layout2.log 和 stats.cjs。
