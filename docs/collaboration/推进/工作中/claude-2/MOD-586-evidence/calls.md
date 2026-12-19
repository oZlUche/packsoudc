# MOD-586 命令

Godot 4.7.1，独立数据目录（XDG_DATA_HOME / CONFIG / CACHE / TMPDIR 指向临时目录）。

- 工具：`godot --headless --path . --script res://tools/mod_586_quota_progress.gd -- --table` → 退出 0，表见 `table.md`。
- 本卡测试：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_586` → 84 项通过。
- 相关：`-- test_mod_586 test_ring_type_assigner test_layering test_class_cache` → 550 项 / 4 个套件通过（输出里那行 `✗ [coverage]` 是分配器测试自己的负向用例日志）。
- 静态警告：`WARN_PORT=6586 bash tools/warnings.sh` → 共 0 条。
- 全量：`tools/test.sh --full`（timeout 放到 3600），结果见记录。
