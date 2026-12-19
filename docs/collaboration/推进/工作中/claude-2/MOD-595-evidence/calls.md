# MOD-595 命令

Godot 4.7.1，独立数据目录（XDG_DATA_HOME / CONFIG / CACHE / TMPDIR 指向临时目录）。

- 真实窗口（软件 OpenGL，llvmpipe）：`xvfb-run -a -s "-screen 0 3840x2160x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_595_resize_focus.gd -- --table --shots <证据目录>/shots` → 退出 0，表见 `table.md`，图见 `shots/`。
- 无头：`godot --headless --path . --script res://tools/mod_595_resize_focus.gd -- --table` → 退出 0，真实设置一节写「未测」。
- 本卡测试：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_595` → 174 项通过。
- 相关：`-- test_mod_595 test_layering test_class_cache test_danger_zones_278 test_map_backdrop_192 test_map_skin test_feedback_1012` → 361 项 / 7 个套件通过。
- 静态警告：`WARN_PORT=6595 bash tools/warnings.sh` → 共 0 条。
- 全量：`tools/test.sh --full`（timeout 放到 3600），结果见记录。

## 截图

`shots/<图>_<情形>_<步>_<窗口>.jpg`，整窗截下缩到 960 宽，中央十字 = 窗口正中。
图：`free31` = 自由模式种子 31，`hourglass31` = 钟表沙漏种子 31（格阵）。情形：`plain` = 开图后直接改，`drag` = 先拖一段再改。
步：`0_start` = 开图（启动窗口 1600×1000），`1_1920x1080` = 第一次在设置里选档，之后依次回启动尺寸、1280×720、2560×1440、回启动尺寸。0 → 1 两张对比就是视野被拉走的那一下。
