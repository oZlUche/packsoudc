# MOD-591 命令

Godot 4.7.1，独立数据目录（XDG_DATA_HOME / CONFIG / CACHE / TMPDIR 指向临时目录）。

- 真实渲染（软件 OpenGL，llvmpipe）：`xvfb-run -a -s "-screen 0 1600x1000x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_591_danger_render.gd -- --table --shots <证据目录>/shots` → 退出 0，表见 `table.md`，图见 `shots/`。
- 无头：`godot --headless --path . --script res://tools/mod_591_danger_render.gd -- --table` → 退出 0，像素列全部「未测」。
- 本卡测试：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_591` → 77 项通过。
- 相关：`-- test_mod_591 test_danger_zones_278 test_layering test_class_cache` → 150 项 / 4 个套件通过。
- 静态警告：`WARN_PORT=6591 bash tools/warnings.sh` → 共 0 条。
- 全量：`tools/test.sh --full`（timeout 放到 3600），结果见记录。

## 截图

`shots/<例>_<缩放>_<画法>.jpg`，1280×800 视口缩到 960 宽；同一例同一缩放的四张坐标相同。
画法：`full` = 真实地图视图（路、图标都画）；`zones` = 独立画布只画区块（原分组、原次序）；`reversed` = 同上反次序；`by_level` = 按节点等级分组。
十字是取样点：青色 = 节点外沿，白色 = 节点中心与交界。例名：adjacent（中危高危贴邻，无区表）、adjacent_zones（同图带区表）、outside（区外孤点）、split_same（无区表、同级不连通）、overlap（中危高危叠放，长路）、free_7 / free_11（自由模式种子 7、11）；z10 / z16 = 整图缩放 ×1.0 / ×1.6。
