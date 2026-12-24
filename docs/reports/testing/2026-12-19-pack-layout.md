# 背包功能入口与上下对齐

2026-12-19，Godot 4.7.2，美术分支，第一轮排版检查。

## 复现及结果

1. 在项目根目录运行 Godot，参数为 `--headless --script res://tests/run_tests.gd -- test_stats_strip_216.gd test_bag_window_232.gd test_footprints_239.gd test_boards_framed_227.gd test_panels_nine_255.gd test_character_card_223.gd test_board_art.gd test_board_grid_187.gd test_board_bags.gd test_ctrl_whole_bag_274.gd test_node_screens.gd test_card_wrap_437.gd test_run_ui_layout.gd test_p04_demo.gd`。14 套 919 项断言通过，跳过和未覆盖均为 0。
2. 建好输出目录，再运行 `--rendering-method gl_compatibility --resolution 1920x1080 --audio-driver Dummy --fixed-fps 48 --quit-after 260 --script res://tools/field_kit/preview_player.gd -- 输出目录`。自由模式测试局使用马库斯，跳过教学遮罩，从 8×6 开局切到九包 54 格满载。观察顶栏、名牌、底部统计和拖拽提示。记录 FULL_54、ALIGNED 64.0 676.0、TOOLS_OK、PLAYER_BOARD_OK，属性卡在深底内。右键顶栏后切联动、回普通、打开试摆均通过。
3. 本机证据目录 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/weapons/individual/bags/rims/player/attributes/hd/layout`。index.html 对照上版与本版，涵盖开局、满载、拖拽、战利品和工具入口。浏览器检查 10 个视图均载入 1920×1080 图。日志为 shots.log、shots.err、tests.log、tests.err。

## 问题与边界

- 游戏布局问题。首轮七列与九列角色的窗口宽度差约 1.15 设计像素，调整留白后固定尺寸回归通过。普通状态工具行已隐藏，统计条在对齐范围之外。
- 测试工具。离屏视口没有稳定的鼠标悬停，页签不接受键盘聚焦。顶栏用鼠标事件，后续按钮直接触发 pressed 信号，未验证实体鼠标完整点选。仓库用例仍有锚点警告，Godot 退出时报 RID、资源残留，未排查根因。
- 预期负向日志。非空包直接移除被拒绝，对应 test_board_bags.gd。
- 未覆盖所有界面、进阶组合、全语言及字号矩阵。战利品仅作对照。
