# 双窗格径和容器高度

2026-12-19，Godot 4.7.2，1920 × 1080。沿用[上轮的同一套满载背包和容器](2026-12-19-dual-layout.md)，只改变布局。

## 复现及结果

1. 创建输出目录，在项目根目录运行 Godot，参数为 `--rendering-method gl_compatibility --resolution 1920x1080 --audio-driver Dummy --fixed-fps 48 --quit-after 260 --script res://tools/field_kit/preview_player.gd -- 输出目录 --dual`。确认 FULL_54、PLAYER_BOARD_OK，检查无脚本断言失败。
2. 预览用 1778 × 1000 设计坐标。3×2 与 6×4 原来每格 94，9×6 为 83，8×12 为 70。新版四种均为 83。玩家窗统一为 827 × 772，右侧不含角色属性卡。小搜索窗 364 × 440，双窗中心同高，拾取键在左窗内。容器行数不超过玩家行数一半时使用这种布局。
3. 长容器一次显示 6 行，滚动到底的偏移为 498，拿空后隐藏全部拾取。模拟设置滚动位置并调用拾取操作。中型和大型窗口上下沿对齐。超过九列的容器开启横向滚动，避免为宽容器进一步缩小图标。
4. 无头回归参数为 `--headless --script res://tests/run_tests.gd -- test_board_art.gd test_stats_strip_216.gd test_panels_nine_255.gd test_node_screens.gd test_report_428.gd test_run_ui_layout.gd test_take_all_162.gd test_search_reveal.gd test_loot_loose_cells.gd`。9 套 580 项断言通过，跳过 0。
5. 本机证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/individual/bags/rims/player/attributes/hd/layout/dual/fixed`。index.html 使用父目录旧截图与本次截图，检查 7 个场景的修改前、修改后和并排模式共 21 个视图，原图均为 1920 × 1080。参考 shots.log、shots.err、tests.log、tests.err。

## 问题与边界

- 游戏布局。旧版随容器改变格径，过小容器留白明显，本轮已修正。长容器的多格物品可能跨越可视区边缘，需要滚动查看。
- 测试工具。仓库用例仍有锚点警告，Godot 退出时存在资源和 RID 残留，未排查根因。
- 无需单列的预期负向用例日志。满载时拾取后落地沿用既有规则。
- 未覆盖所有窗口分辨率、手动跨窗拖拽及实体鼠标滚动。超宽容器仅验证滚动模式和格径。
