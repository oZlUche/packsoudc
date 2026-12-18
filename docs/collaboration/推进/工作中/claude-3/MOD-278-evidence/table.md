# MOD-278 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_278_boss` | 30 项通过，EXIT 0 |
| 邻近 | `... -- test_difficulty_batch2_360 test_difficulty_a12_360 test_layering` | 324 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | will | 称号 | 持物 / 保底 | 与原入口 |
|---|---|---|---|---|
| 进阶十原数据（物品无定义） | upgrade | 写 | 不加 | 相同 |
| 换成有定义物品 | upgrade | 写 | 末尾追加 | 相同 |
| 未映射首领 | unmapped | — | — | 相同（不动） |
| 映射里的精英 | not_core | — | — | 不动 |
| 空标题 | upgrade | 不写，名牌用原名 | 追加 | 相同 |
| 已有保底 | upgrade | — | 原顺序 + 末尾 | 相同 |
| 已处理 / 读回 | done | — | 不再追加 | 原入口会再追加 |
