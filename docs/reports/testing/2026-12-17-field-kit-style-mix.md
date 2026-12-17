# 秘银锭高光与跨类别画风复核

2026-12-17 · 美术分支 a5b03c36c · Godot 4.7.2

仅秘银锭正式更新。对原稿烘焙结果中亮度高于 0.72 的部分，将超过阈值的量压缩 32%，按相同比例调节三个颜色通道。两档逐像素检查透明度不变，阈值以下 RGB 不变，单通道最多降低 23。008 批重烘焙后仅该物品的两张贴图有差异。

## 复现及观察

1. 执行 `godot --headless --script res://tools/field_kit/bake_valuables_six.gd -- --batch 008`、`godot --headless --import` 和 `node tools/field_kit/atlas/build.mjs --check`。426 件和 22 张状态贴图双档核对通过。
2. 执行 `godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_ground_silhouette.gd test_ground_tilt_198.gd`。四套共 237 项断言通过，无预期负向用例。
3. 本地证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/style-mix/`。打开 style.html，按空格切换，按 0 对照。用 final.gd 在 InventoryView 同一 12×6 棋盘摆放 41 个实例，每格 40、60、80 像素各截图两次。finala 为上轮正式稿，finalb 为本轮方案。verify.cjs 检查秘银锭，changed.cjs 核对其余格，review.mjs 验证六个页面状态。
4. 新试稿包括卷心菜、圆盾、铁钉桶、毒药瓶、镶钉皮甲、治愈药剂、宝石王冠、星盘。用原图 alpha 超过一半的外接矩形定位和缩放，保持原有占格。卷心菜与星盘俯视，其他六件正视。瓶塞顶面可见的初稿已弃用。八件仅在预览进程内替换，未覆盖正式图。
5. 40、60 像素下仅九件目标道具所在的 29 格有差异。80 像素下另有 232 个像素位于血色红宝石格（从零计坐标 4,4），两次截取时动效相位不同。首次页面检查早于截图写完，待输出完成后复跑通过。未验证战斗、旋转、正式上线后的动效或其他道具重绘。
