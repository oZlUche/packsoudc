# 全道具描边加粗

从美术分支 52bfa1cd1 的 assets/items 目录导出。覆盖 426 件主图和 22 张状态图，格宽 60 和 160 像素。保留手绘中间色，按透明边界向内加粗深褐外线，并较轻地扩展已有深色内线。细柄、弓弦和金属圈两侧接近时减弱加粗幅度。仅离线处理成品 PNG，不修改原稿、物品数据和游戏渲染代码。

## 复现及验证

1. 用 Godot 4.7.2 在项目目录执行 `--rendering-method gl_compatibility --audio-driver Dummy --script res://tools/field_kit/render_ink.gd -- <基线目录> <输出目录> --outline`。输入使用未加粗的成品和 @2x 子目录。每次从同一基线导出一次，避免重复加粗。
2. 核对 896 张结果。尺寸和全部 alpha 字节相同，每张都有主体像素变深。复制到 assets/items 后运行 `node tools/field_kit/atlas/build.mjs` 校验图鉴。运行 `--headless --import` 和[上轮报告](2026-12-17-field-kit-individual.md)的六套测试，717 项断言通过。
3. 本机证据位于 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/individual/bold/`，含 base、current、verify.cjs、gallery.html、截图和日志。用上一轮截图命令分别运行 capture.gd 和 thin.gd，比较 before0 至 before2 和对应 after 图片。Godot InventoryView 使用 12×9 棋盘、每格 60 像素。三组前后实例数分别为 50、51、58，未放入的填充候选逐组相同。浏览器实测全部、状态图、主图三个筛选结果为 448、22、426，图片解码和单幅切换通过。

## 观察与范围

首版小金属圈过暗，第二版扩大了窄结构保护范围。金属圈仍较原版暗，可见中心亮面。未发现新增缺口遮挡或护手越界。无头测试退出仍有资源未释放日志，原因未定位。未新增预期负向用例，未覆盖导出包、完整局内流程、其他 UI 缩放和全部动效周期。
