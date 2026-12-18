# MOD-276 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_276_tip` | 40 项通过，EXIT 0 |
| 邻近 | `... -- test_difficulty_a11_360 test_text_and_tooltips test_unified_resource_node_456 test_layering` | 520 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 来源 | hidden | board | 与原 text_for |
|---|---|---|---|---|
| 普通难度全图 × 中英 | 原优先级 | 否 | 有敌人即可 | 逐点相同 |
| 章节自定义有该类 | chapter | 否 | — | 相同 |
| 章节缺该类 | default | 否 | — | 相同 |
| 节点自带 | node | 否 | — | 相同 |
| 资源点三种 | kind | 否 | 否 | 相同 |
| 用过的点 | visited 类 | 否 | 否 | 相同 |
| 进阶十一远处未见（自带战斗占位） | hidden | 是 | 否 | 相同，存档不变 |
| 换站点未问过 | hidden，pending | 是 | 否 | 原入口会揭示，服务不写 |
| 揭示后 | 原优先级 | 否 | 是 | 相同 |
