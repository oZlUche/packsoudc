# MOD-598 命令

Godot 4.7.1，独立数据目录（XDG_DATA_HOME / CONFIG / CACHE / TMPDIR 指向临时目录）。

- 真实窗口（软件 OpenGL，llvmpipe）：`xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_598_drawn_pick.gd -- --table --shots <证据目录>/shots` → 退出 0，鼠标投给窗口本身（push_input），表见 `table.md`，图见 `shots/`。
- 无头：`godot --headless --path . --script res://tools/mod_598_drawn_pick.gd -- --table` → 退出 0，鼠标投给 1600×1000 子视口（push_input），结果与窗口一致。
- 本卡测试：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_598` → 159 项通过（子视口投递）。
- 相关：`-- test_mod_598 test_map_editor test_layering test_class_cache` → 302 项 / 4 个套件通过。
- 静态警告：`WARN_PORT=6598 bash tools/warnings.sh` → 共 0 条。
- 全量：`tools/test.sh --full`（timeout 放到 3600），结果见记录。

## 截图

`shots/<情形>_<orig|rev>_<1_before|2_after>.jpg`，窗口里以点击点为中心截 720×480 再缩到 960 宽。
`1_before`：叠层把选边半径内「画出来的线」按距离依次画成红、蓝、绿、黄，白十字与小圈 = 点击点与选边半径；`2_after`：右键之后（编辑器已删）。
情形：`named_1_10` / `named_43_0` / `named_42_43`（种子 5381 卡上点名的三条），`oneway_10_19`（反向单行），`parallel_7_16`（平行传送，代价 3），`cross_0_24`（新加 0—24 横穿 25—31）；`orig` = 原边序，`rev` = 边序倒排。
