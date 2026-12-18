# MOD-293 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_293_cover` | 55 项通过，EXIT 0 |
| 邻近 | `... -- test_lattice_maps test_hourglass_chapter_210 test_layering` | 1870 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 图 | 明细 | 与原校验 |
|---|---|---|---|
| 原样 | 塔、沙漏 | 无失败，覆盖表有来源 | 相同 |
| 同层两个商店 | 沙漏 | quota over，列层号与两个节点 | 相同 |
| 一条边两端精英 | 沙漏 | adjacent，列那条边 | 相同 |
| 上限 = 最远步数 | 塔 | 不报，列恰在上限的点 | 相同 |
| 上限少一步 | 塔 | coverage 一条，多一步的点 = 恰在上限的点 | 相同 |
| 无休息点 | 塔 | coverage，no_source；全部到不了或免查 | 相同 |
| 断开一个点 | 塔 | 该点到不了 | 相同 |
| 高危层放休息点 | 沙漏（中段 danger 2） | haven 一处；免查点列出 | 相同 |
| 旧图无规则 | 塔 | no_rules | 原校验也不判 |
| 生成后改配置 / 读档 | 塔 | 仍按图内规则、结果不变 | — |
