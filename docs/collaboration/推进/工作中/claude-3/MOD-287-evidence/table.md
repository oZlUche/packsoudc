# MOD-287 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_287_sense` | 34 项通过，EXIT 0 |
| 邻近 | `... -- test_hunters test_hunter_loss_134 test_hunter_search_wait test_layering` | 241 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | via | 选中 | 与原入口 |
|---|---|---|---|
| 未注入坐标 | steps | 一步那点 | 相同 |
| 图有坐标、系统未注入 | steps（inject_pending） | 一步那点 | 相同 |
| 注入后 | absolute | 三步那点（直线 1） | 相同 |
| 只缺一端 | steps | 按步数 2 比 | 相同 |
| 同点 | same | 脚下 | 相同 |
| 等距 | absolute | 先到的，另一点记并列 | 相同 |
| 断路（步数模式） | unreachable | 很大的数 | 相同 |
| 恰在感知边界 / 差半步 | — | 感知 / 不感知 | 相同 |
| 换图同点号 | 服务按新图 | — | 原度量用旧图缓存 |
| 读档未注入 → 重新注入 | steps → absolute | 一步 → 三步 | 相同 |
