# MOD-300 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_300_held` | 106 项通过，EXIT 0 |
| 邻近 | `... -- test_difficulty_drops_360 test_bag_drops_209 test_red_sources_281 test_layering` | 610 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 明细 | 与原 roll |
|---|---|---|
| 真实敌人（free_mode 局种 7，下限 0.2 / 0.8） | 逐件掷骰、补足 | 顺序、多重集合、珍宝、下一随机值相同 |
| 同名两件、下限 100% | M 3、K 0、补 3 | 相同 |
| 保底键不在身上 / 已掉 / 劣化 | not_carried / already / lesser | 相同 |
| 红武 | skip unique，不算 M | 相同 |
| 只带包 | 不掷骰；开关关不掉、开着掉；无候选 | 相同 |
| min_drops 3、只有 2 件 | 补 2 停 | 相同 |
| 5 件 × 0.19 / 0.20 / 0.21 / 0.40 / 0.41 | 目标 1 / 1 / 2 / 2 / 3 | 相同 |
| BOSS 保底 + 额外掉落 | 进珍宝；K 0、补 1 | 相同 |
| spoils 与持有物同名 | kept_src {spoils: 1}，只补 1 | 相同 |
| 珍宝必中 | 一件或记缺 | 下一随机值相同 |
