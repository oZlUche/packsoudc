# 双窗顶端对齐与容器边框

2026-12-19，Godot 4.7.2，1920 × 1080。沿用[上轮格径与背包配置](2026-12-19-dual-scale.md)，小窗改为顶端对齐。双窗撤下淡黄色底板，左侧复用各容器原有九宫格边框并收窄，右侧使用玩家棋盘凹槽。

## 复现及结果

1. 创建输出目录并运行 Godot，参数为 `--rendering-method gl_compatibility --resolution 1920x1080 --audio-driver Dummy --fixed-fps 48 --quit-after 260 --script res://tools/field_kit/preview_player.gd -- 输出目录 --dual`。确认 FULL_54、PLAYER_BOARD_OK，检查无脚本断言失败。
2. 四组窗口上沿均为设计坐标 150，左右首行同高，每格 83。3×2 小窗高度 440，玩家窗高度 772。8×12 长容器显示六行，验证竖向滚动条在外框右边，设置滚动偏移到第十二行并检查拿空。另检查 6×4 铁角宝箱、9×6 生皮战利品和揭示遮罩。
3. 回归参数为 `--headless --script res://tests/run_tests.gd -- test_board_art.gd test_stats_strip_216.gd test_panels_nine_255.gd test_node_screens.gd test_report_428.gd test_run_ui_layout.gd test_take_all_162.gd test_search_reveal.gd test_loot_loose_cells.gd`。9 套 584 项断言通过。
4. 本地证据目录为 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/individual/bags/rims/player/attributes/hd/layout/dual/fixed/frames`。index.html 对照父目录旧截图，浏览器核验七组场景的修改前、修改后与并排共 21 个视图，原图均为 1920 × 1080。见 shots.log、shots.err、tests.log、tests.err。

## 问题与边界

- 游戏布局问题。上一版叠加底板，竖向滚动条压在边框上，小型窗垂直居中。本次修正并复查。
- 测试工具。仓库用例仍有锚点警告，Godot 退出时报资源和 RID 残留，未排查根因。
- 无需单列的预期负向用例日志。满载时拾取后落地沿用既有规则。
- 未验证实体鼠标拖拽、所有语言和分辨率、超宽双轴滚动及首领与金角宝箱的最终画面。
