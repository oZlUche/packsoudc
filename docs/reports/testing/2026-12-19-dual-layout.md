# 搜索、容器和战利品双窗布局

2026-12-19，Godot 4.7.2，1920 × 1080，第一轮排版与功能。

## 复现及结果

1. 创建输出目录，用 Godot 运行 `--rendering-method gl_compatibility --resolution 1920x1080 --audio-driver Dummy --fixed-fps 48 --quit-after 260 --script res://tools/field_kit/preview_player.gd -- 输出目录 --dual`。自由模式测试局指定容器内容及尺寸，沿用同一 9×6 棋盘，九个包共 54 格全部占用。检查 PLAYER_BOARD_OK、无脚本断言错误。
2. 观察两窗上下沿、左右格径、操作与数据的中线。逐例断言等高对齐、位于视口内、两边格径相同、无角色属性卡。小搜索 3×2 和宝箱 6×4 每格 94 设计像素，战利品 9×6 每格 83，长搜索 8×12 每格 70，显示八行并验证滚动到底。满载全部拾取后 38 件转到地上，按钮隐藏，通知不遮标题。
3. 回归命令 `--headless --script res://tests/run_tests.gd -- test_board_art.gd test_stats_strip_216.gd test_panels_nine_255.gd test_node_screens.gd test_report_428.gd test_run_ui_layout.gd test_take_all_162.gd test_search_reveal.gd test_loot_loose_cells.gd`。9 套 564 项断言通过，跳过 0。
4. 本地证据在 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/individual/bags/rims/player/attributes/hd/layout/dual`。index.html 共八个视图，浏览器逐个检查图像均为 1920 × 1080。旧版截图为独立背景，其余使用地图测试局。日志为 shots.log、shots.err、tests.log、tests.err。

## 发现和边界

- 游戏问题。放大时未揭示物品的遮罩仍按 60 像素绘制，改用动态格径后复查通过。拾取通知与窗口标题重叠，标题居中并留出通知空间后复查通过。3×2 容器上下留白较多，待设计审阅。
- 测试工具。首轮示例数组类型不匹配已修复。仓库用例仍有锚点警告，退出时有资源和 RID 残留，未排查根因。
- 本轮未发现需单列的预期负向用例日志。满载落地是既有规则。
- 未覆盖所有分辨率、英文大字号、特殊首领场景和真实鼠标跨窗拖拽。测试局通过设置滚动位置与调用全部拾取来验证结果。
