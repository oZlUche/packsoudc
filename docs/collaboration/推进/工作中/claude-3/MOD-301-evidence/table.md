# MOD-301 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_301_pick` | 103 项通过，EXIT 0 |
| 邻近 | `... -- test_builds_211 test_enemy_pool test_layering` | 2560 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 明细 | 与原 choose_items |
|---|---|---|
| 狂战士双锤（5 种子） | 固定 3 件，骨架两件收 | 同清单、同下一随机值 |
| 拾破烂坏套路（3 种子） | 不补保底武器 | 相同 |
| 无套路 4 种敌人 | 无骨架 | 相同 |
| 学徒法师招牌带杖 | 两池去杖，只一把杖 | 相同 |
| 通用池空 | common_empty，余数 0 | 相同 |
| 流派池空 | empty，全从通用 | 相同 |
| 不可重复 | 抽到的无重复 | 相同 |
| 武器上限 0 / 禁真伤 | 池里没有超限 / 真伤武器 | 相同 |
| 件数 1 / 0 | 只剩招牌 / 招牌 no_room | 相同 |
| 保底 99 把 | 固定段后全换武器，固定段原样 | 相同 |
