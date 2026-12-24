# 全道具统一画风复核

2026-12-17 · 美术分支 · Godot 4.7.2 Compatibility · 基线 955b9e91c

## 范围

覆盖 426 件和 22 张状态图，两个分辨率共 896 张。13 件换用重绘母稿，包括麦酒、钢斧、圆盾、钢圆盾、锁子甲、镶钉皮甲、铁钉桶、卷心菜、大南瓜、毒药瓶、治愈药剂、宝石王冠、星盘。其余沿用原画结构。所有贴图统一离线渲染轮廓、次级线条、明暗分面和局部笔触。没有修改游戏数据、占格、旋转规则或动态效果。

## 验证

- 按[出图说明](../../../tools/field_kit/README.md)渲染，输出 INK_RENDER_OK 896。与基线对比，无缺图或尺寸差异。未换母稿的 870 张图透明通道完全相同，换稿的 26 张图按 alpha 大于 127 测得四边位置偏差不超过 1 像素。全部生产图与验收版本按字节相同。
- 执行 `node tools/field_kit/atlas/build.mjs --check`、`godot --headless --import` 和 `godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd test_ground_silhouette.gd test_ground_tilt_198.gd test_content_snapshot.gd`。六套 717 项断言通过，跳过 0，测试退出码 0。Godot 退出时仍有对象、纹理、字体与资源未释放的日志，未定位来源。
- 原截图布局按 40、60、80 像素每格各复验一对。钢斧与麦酒同屏时，原有刃面碎光与杯身大平涂的反差减弱。密集小刻纹也有减弱，不能据此认定每个细节都获得了人工确认。
- 12×9 试排用 InventoryView 和固定种子 711，依次在每页铺皮革包，不旋转物品，逐件尝试首个合法位置，剩余物品另起一页。两版各生成 14 页，均放完 410 件非背包道具。16 种背包另页展示。工具初次用 12×6，剩余 15 件长武器无法竖放，扩大测试棋盘后复验通过。没有改变游戏棋盘。
- Chromium 核验图鉴按类别、稀有度、占格各 426 张，切换前后图与详情、14 页混装和 16 种背包加载。22 张状态图核对静态资源，未逐项触发状态，未覆盖全游戏流程和动态表现。无预期负向用例。
- 本地证据在 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/axe-ale/`。index.html 为新旧图鉴，gallery.html 为混装与背包对照，按 V 切换。另有 kind.png、r.png、n.png、finalink60.png、finalbase60.png、mixed.gd、oldmix.gd、audit.cjs、tests.log、import.log。
