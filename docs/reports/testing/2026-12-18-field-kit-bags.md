# 背包美术实机复核

在美术分支 8bd97b447 上替换 16 种背包的独立原稿及 60、160 像素两档资源。装饰放在包口和边缘。棋盘、道具定义、容量、放入限制和加成规则均未改动。

## 复现步骤及证据

1. 用基线的 assets/items 为输入，执行 Godot 4.7.2 `--headless --script res://tools/field_kit/render_ink.gd -- <基线目录> <输出目录> --direct`。仅取 16 个背包 ID 的双档结果。运行 `node tools/field_kit/atlas/build.mjs` 校验 426 件主图和 22 张状态图。
2. 本机证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/individual/bags/`，含 base、out、capture.gd、capture.log、三对截图及 gallery.html。项目目录运行 `--rendering-method gl_compatibility --resolution 624x504 --audio-driver Dummy --fixed-fps 48 --quit-after 400 --script <证据目录>/capture.gd -- <证据目录>`。在 10×8 GridInventory 内摆放全部 16 种背包，以 InventoryView 和 60 像素格截图。预览使用亚麻底板，关闭悬停及邻接提示。浏览器已验证三组切换和图片解码。
3. 空包、半满、满载的物品占格分别为 0、39、80。含背包的实例数分别为 16、25、62，替换前后一致。巨斧跨军用行囊和粗麻袋，板甲横跨军用行囊和皮革包。按规则用三组箭、线圈芯和晶石填入受限位置。满载时部分扣具会被物品挡住，包边仍可见。候选物未全部放入符合可用空间和标签规则。
4. 运行 `--headless --import` 和[六套回归测试](2026-12-17-field-kit-individual.md)。717 项断言通过。无头退出仍报告资源未释放，原因未定位。

未发现新增游戏问题。未新增预期负向用例，未覆盖拖放、加成数值、不同棋盘皮肤、导出包和完整局内流程。
