# MOD-285 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_285_filter` | 38 项通过，EXIT 0 |
| 邻近 | `... -- test_battle_narrator_272 test_replay_book_472 test_layering` | 共 147 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 结果 |
|---|---|
| 同刻同名两件 | 各一行、各自 uid 与组，按件筛不合并 |
| 双方交错 | 对方出手与施加同组，原行序保留 |
| 持续伤害 | kind dot，uid 0 |
| 每个播放下标 | 已贴行数 = 原栏；无未来行 |
| 末行战报 | 放完才出现 |
| 前跳再回退 / 改筛选 | 重算，旧视图判旧 |
| 读回同场 | 视图与指纹相同 |
| 450 次出手 | 留最后 400 行，筛选在截断后 |
