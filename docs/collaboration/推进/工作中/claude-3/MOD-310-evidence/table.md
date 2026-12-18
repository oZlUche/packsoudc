# MOD-310 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_310_chase` | 38 项通过，EXIT 0 |
| 邻近 | `... -- test_hunters test_hunter_search_wait test_layering` | 164 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 追击结果 | 剩余积累 | 与原代码 |
|---|---|---|---|
| 速度 0 | no_speed | 0 | 相同 |
| 驻守 | guarding | — | 相同 |
| 速度 2、30% | not_full | 60 | 相同 |
| 刚出现 / 歇着 | fresh / cooldown | 不变 | 相同 |
| 40 + 60 | moved，chased +1 | 0 | 相同 |
| 90 + 60（150 封顶） | moved | 0 | 相同 |
| 窗口 99 / 恰好等于 | close | 100 | 相同 |
| 窗口小一步 | moved | 0 | — |
| 无合法路 | no_move | 100 | 相同 |
| 行为站着 | stood，chased 不加 | 0 | 相同 |
| 跨回合读回 | 30 → 60 | — | 相同 |
