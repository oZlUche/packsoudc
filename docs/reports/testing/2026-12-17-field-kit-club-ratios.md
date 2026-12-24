# 棍棒头柄比例与骨形复验

2026-12-17 · Godot 4.7.2 · codex/item-art-refresh · 基线 871bc3f1b

## 实机结果

六件均重绘普通与高清图。下列宽度按每格 60 像素的正式图测量。沿不透明主体全长的 58% 至 82% 逐行统计 alpha 大于 127 的像素数，取最小值，含描边与握把。该指标用于比较缩小后中下段的视觉厚度。

| 道具 | 最窄处变化（px） | 实占格数变化 | 形状调整 |
|---|---|---|---|
| 棍棒 | 11 → 21 | 7 → 7 | 短枝桩和轻微弯曲的粗木柄 |
| 大棒 | 24 → 41 | 7 → 8 | 方木段延长至第三行，柄缩短 |
| 兽骨大棒 | 17 → 30 | 7 → 6 | 股骨形，偏侧圆头、粗骨干、浅弧和双骨端 |
| 钉头大棒 | 22 → 39 | 7 → 9 | 双排对称侧钉与直柄共轴 |
| 骨铁大棒 | 23 → 29 | 8 → 6 | 宽铁箍和短钉围绕骨干对称 |
| 雷纹骨铁大棒 | 13 → 23 | 8 → 6 | 骨质长刃过中点，局部翼箍对称，握段变短 |

本轮保留原总长度、伤害、重量、价值和稀有度。两件骨铁棒按一列六格放置，画布两侧各留 0.2 格给轮廓与抗锯齿，测试限制实际越线不超过每侧 0.15 格。兽骨大棒的宽骨端落在左列，圆头伸进右上格。调整五件物品及其赐福衍生的形状记录、创作源和快照，同步 10 套参考配装的摆放，邻接可能改变。批次 055 的双斧移到 058 以免试排冲突。全武器 138 件实占总数从 790 到 788。

## 复现

在项目根目录执行。贴图分别检查批次 045、053、055、058，加 --write 可重导出。完整图鉴可在 tools/field_kit/atlas/index.html 切换到武器分类。

```sh
godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch 055
godot --headless --import
node tools/field_kit/atlas/build.mjs --check
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd test_content_snapshot.gd test_calibration.gd test_save_reliability_173.gd test_content_pipeline.gd test_ground_silhouette.gd test_ground_tilt_198.gd
godot --headless --script res://tools/check_balance_scenarios.gd
```

- 最终 9 套共 1073 项断言通过，跳过和未覆盖均为零。初跑的测试脚本有一处布尔类型推导错误，补充显式类型后复跑通过。存档负向用例的坏 JSON 和导入负向用例中的 no_such_module 属预期日志。退出时仍有资源未释放的提示。
- 检查配装时曾发现 blade+drill+phalera/3/2 的军功牌摆位不合法，恢复军功牌原位后 108 套均无非法布局。独立检查仍返回 2，与[上一轮](2026-12-17-field-kit-clubs.md)相同，92 套合法，16 套超重，burst/2/1 同时缺骨钢矛。60 份重造对照中 52 份不一致。未改动预算和强度公式，未复跑全游戏和稀有度估算清单测试。
- 图鉴核验 426 件和 22 张状态变体的双档尺寸。Chromium 检查 138 件武器按类别、稀有度、实占格数三种排列，360 至 1440 像素五档视口无页面横向溢出，离线版按 V 验证五件变形武器前后的格数与详情。
- 实机画面用 InventoryView 在 12×8 棋盘铺包，按图鉴顺序放入六件棍棒，邻格放小件，下面横放四把剑。截图和临时文件按项目约定不入库。本地证据在 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/club-ratios/`，含 compare.png、packed2.png、armory.html、reg2.log、layout2.log、stats.cjs。
