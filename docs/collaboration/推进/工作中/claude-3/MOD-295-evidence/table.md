# MOD-295 证据

| 项 | 命令 | 结果 |
|---|---|---|
| 本卡测试 | `godot --headless --path . --script res://tests/run_tests.gd -- test_mod_295_trip` | 53 项通过，EXIT 0 |
| 邻近 | `... -- test_map_grid_text test_layering` | 108 项通过 |
| 警告 | 收集器 + `check_scripts --remote-debug`，加探针 | 只见探针 `INTEGER_DIVISION` 一条 |
| 字表 | 对 `assets/fonts/charset.txt` | 无缺字 |

| 情形 | 入口 | why | 明细 |
|---|---|---|---|
| chapter01 原文 | 文本 | ok | 逐字节相同；跨环边、危险区、多个出生点 |
| 两个 P | 文本 | ok | 出生点 2 |
| 缺 [danger] | 文本 | text_changed | 图无差，导出补段 |
| 空格 / 坏符号 / 坏 links / 不认得的段 | 文本 | unsupported | 各列位置；坏符号导出成空格子 |
| 坏符号接着 \| | 文本 | format | 原报错说 \| |
| 没有段头 / 悬空 \| / 空文本 | 文本 | format | 原报错 |
| 先失败后成功 | 文本 | ok | error 与 last_error 为空 |
| 随机环形图 | 图 | ok | 再导一次不变 |
| 塔图 | 图 | unsupported_layout | — |
| 竖边穿过中间点 | 图 | nodes_lost | 丢 1,0，连带边对不上 |
| 少记一个出生点 | 图 | nodes_changed | 差在 entry |
