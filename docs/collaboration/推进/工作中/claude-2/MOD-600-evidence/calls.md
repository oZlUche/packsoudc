# MOD-600 命令

Godot 4.7.1，无头，独立数据目录（XDG_DATA_HOME / CONFIG / CACHE / TMPDIR 指向临时目录）。

- 全套：`godot --headless --path . --script res://tools/mod_600_retry_diagnostics.gd -- --count 40 --rounds 2` → 退出 0（约 18 分钟），表见 `table.md`。原 generate 在这些根上都没有用尽，日志里没有 ERROR。
- 反例二：`… -- --sections counter2` → 退出 0，并进 `table.md` 同名一节。
- 本卡测试：`godot --headless --path . --script res://tests/run_tests.gd -- test_mod_600` → 75 项通过。
- 相关：`-- test_mod_600 test_layering test_class_cache test_ring_map test_map_generator` → 927 项 / 5 个套件通过（日志里的 ✗ 行来自别的套件自己的负向用例）。
- 静态警告：`WARN_PORT=6600 bash tools/warnings.sh` → 共 0 条。
- 全量：`tools/test.sh --full`（timeout 放到 3600），结果见记录。

计时：每规模先预热 3 根；每根五条路（原 generate、副本完整、按需重放不看诊断、按需重放 + 补诊断、只补可证不变的校验）按根轮流先跑；第二轮根倒序；中位数、P95 与「这条 / 原」的配对比值中位按轮分列。机器是云端容器，同时只跑这一个 Godot。
