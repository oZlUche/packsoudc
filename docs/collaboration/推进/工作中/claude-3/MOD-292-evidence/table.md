# MOD-292 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_292_erode` | 30 项通过，EXIT 0 |
| 邻近 | `... -- test_erosion test_layering` | 224 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 预言 | 副本试走 | 真局 |
|---|---|---|---|
| 两把同款短剑 + 锁定小刀 | ok，抽中一件 | 同一 UID、层数 +1 | 不变 |
| 停在原地 | stayed | 不加层 | 不变 |
| 差一层到限 | destroyed 真 | 损毁 + 通知，读档不复活 | 不变 |
| 换位 | — | 层数保留 | — |
| 旧档无上限 | 上限取难度 2 | 首次命中写上限 | 不变 |
| 战败 / 撤离收尾 | — | 保留 / 清零 | — |
| 无候选 | none | 不加层 | 不变 |
