# MOD-302 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_302_pack` | 64 项通过，EXIT 0 |
| 邻近 | `... -- test_loot test_search_session test_layering` | 全过（727 项含本卡） |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 明细 | 与原 add |
|---|---|---|
| 2×2 放 4 件 1×1 | 不加高，一轮 | 大小、落点、未装入相同；返回原板 |
| 2×2 放 5 件 | 高 2 → 3，第五件第二轮 | 相同；返回新板 |
| 2×1 放 5 件 | 高 1 → 2，剩 1 | 相同 |
| 同名三件 + 缺定义 + 长条 | no_def 不占位，三件各自落位 | 相同 |
| 有旋转旧物的板（标识 7） | 旧物原样，标识保留，原板不动 | 相同 |
| 第二批 base_height 2 / 不给 | 最高 4 / 按当前高度 | 相同 |
| 读回 | 容量相同、编号不重发 | — |
| 每次查询 | 正式编号计数不动 | — |
