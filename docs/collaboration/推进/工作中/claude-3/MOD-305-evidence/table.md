# MOD-305 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_305_homes` | 54 项通过，EXIT 0 |
| 邻近 | `... -- test_hunters test_hunter_loss_134 test_layering` | 220 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 明细 | 与原版 |
|---|---|---|
| 三只、最低 3、半径 2 | 已占逐只累加，同距取先到的 | 家点、领地按 uid 相同；不取随机数 |
| 只数 = 点数 + 2 | 第 n 行 no_node | 原 spawn 也停在 n−1 只 |
| 最低距离 999 | relaxed | 相同 |
| 半径 0 / 负 | 整张图 | — |
| 两只半径 3 | 相交点列出并被挡 | allowed_moves 相同 |
| 领地边上 | outside_own | 相同 |
| 相邻点有另一只 / 它死了 | occupied / 放出来 | 相同 |
| 读回 | 家点、位置、领地、可走、首步、随机流 | 相同 |
| 重复查看 | 不重生、不动位置 | — |
