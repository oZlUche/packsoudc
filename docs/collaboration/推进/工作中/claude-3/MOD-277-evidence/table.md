# MOD-277 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_277_stream` | 31 项通过，EXIT 0 |
| 邻近 | `... -- test_erosion test_hunters test_layering` | 355 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | check | 真流计数 |
|---|---|---|
| 预演 / 取消 | — | 不变（整份存档相同） |
| 核对后取用 | ok | +1，种子 = 预演 = 原 next |
| 重复提交 | stale | 不变 |
| 原调用方先取 | stale | 原调用 +1 |
| 别的局 | seed | 不变 |
| 残缺 / 无源 / 关 | bad / no_rng / off | 不变 |
| 跨存读、序号未变 | ok | 读回局 +1，原局不变 |
| 多取 hunters | erosion 预演 ok | erosion 不变 |
