# MOD-307 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_307_loss` | 56 项通过，EXIT 0 |
| 邻近 | `... -- test_hunters test_hunter_loss_134 test_layering` | 220 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 明细 | 与原版 |
|---|---|---|
| 未感知 / 感知后 | 说明空 / = 这一档 | loss_hint 同 |
| 旧档缺档名 | fallback，第一档 | loss_option_of 同 |
| 同类三档 | 说明、遭遇各不同，正文对得上 | — |
| 击退 / 驱逐 / 驱逐并驻守 | 逐项后果 | 与空手真打的 fight 档名、位置、状态、体力全同 |
| 胜利 | 只移除 | — |
| 必杀 + 扣体力 | 后项 over 不执行 | 原 fight 同样局终、只扣本场 |
| 读回 | 档名、预告不变；不取随机数 | — |
