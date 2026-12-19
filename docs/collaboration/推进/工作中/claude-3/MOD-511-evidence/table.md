# MOD-511 证据

基线 6dd4aa4b3。台架图见 tests/run/test_mod_511_route_blend.gd 的 EDGES / ROUTES（环权重 battle 6、search 2）。命令：`godot --headless --path . -s res://tools/mod_511_route_blend.gd -- ...`。

| 参数 | 退出码 | 宿主风格 | 独立账风格 | 命中层 | 宿主权重 | 总量 |
|---|---|---|---|---|---|---|
| `--node=5` | 0 | fight | fight | 1 | `{"battle": 6.0, "elite": 1.0, "search": 1.0}` | 8.0 |
| `--node=4` | 0 | 无 | 无 | 1 | `{"battle": 6.0, "search": 2.0}` | 8.0 |
| `--node=6` | 0 | 无 | 无 | 1 | `{"battle": 6.0, "search": 2.0}` | 8.0 |
| `--node=8` | 0 | fight | fight | 1 | `{"battle": 6.0, "elite": 1.0, "search": 1.0}` | 8.0 |
| `--node=10` | 0 | fight | fight | 2 | `{"battle": 6.0, "elite": 1.0, "search": 1.0}` | 8.0 |
| `--node=12` | 0 | fight | fight | 4 | `{"battle": 6.0, "elite": 1.0, "search": 1.0}` | 8.0 |
| `--node=11` | 0 | 无 | 无 | -1 | `{"battle": 6.0, "search": 2.0}` | 8.0 |
| `--node=17` | 0 | 无 | 无 | 1 | `{"battle": 6.0, "search": 2.0}` | 8.0 |
| `--node=21` | 0 | zero | zero | 1 | `{"battle": 3.0, "search": 1.0}` | 4.0 |
| `--node=5 --off` | 0 | fight | - | - | `{"battle": 6.0, "elite": 1.0, "search": 1.0}` | 8.0 |
| `--real=3` | 0 | 真实图 3 条路线 | 路线外 13 点 | 写了 9 个 | 不一致 [] | |
| `--real=11` | 0 | 真实图 3 条路线 | 路线外 13 点 | 写了 8 个 | 不一致 [] | |
| `--node=99` | 2 | `M511 bad_arg` | | | | |
| `--node=x` | 2 | `M511 bad_arg` | | | | |
| `tests/run_tests.gd -- tests/run/test_mod_511_route_blend.gd` | 0 | 通过 44 项断言 | | | | |
