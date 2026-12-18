# MOD-282 对照表

`godot --headless --path . --script res://tools/mod_282_map_choice.gd -- --table`（Godot 4.7.1，退出 0；负向用例的 push_error 与 test_map_source 同名，已在 tools/expected_errors.txt）

| 来源 | 种子 | 请求规模 | 实际规模 | 认得 | 点数 | 环 / 层 | 内容种子 | 地形指纹 | 内容指纹 | 结论 | = 原入口 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 自由模式（环形） | 7 | small | small | 是 | 27 | 5 | generated | 30233d42 | e22b7bed | ok | 是 |
| 自由模式（环形） | 7 | large | large | 是 | 95 | 10 | generated | e929d547 | 2653f5e2 | ok | 是 |
| 自由模式（环形） | 7 | small | small | 是 | 27 | 5 | generated | 30233d42 | e22b7bed | ok | 是 |
| 自由模式（环形） | 7 | — | medium | 是 | 49 | 7 | generated | 9b781586 | 3db7a6e9 | ok | 是 |
| 自由模式（环形） | 7 | no_such_scale | medium | 否 | 49 | 7 | generated | 9b781586 | 3db7a6e9 | ok | 是 |
| 发条沙漏 | 7 | small | small | 是 | 26 | 4 | generated | 1cdc51fa | e2cc73c4 | ok | 是 |
| 发条沙漏 | 7 | large | large | 是 | 68 | 8 | generated | f846efdd | 493b8b1f | ok | 是 |
| 发条沙漏 | 7 | — | — | 是 | 35 | 6 | generated | 4f9239f1 | 620bcdde | ok | 是 |
| 序章预设 · 重掷 | 1 | — | — | 是 | 7 | 7 | reroll | 5361313c | 55f98277 | ok | 是 |
| 序章预设 · 重掷 | 2 | — | — | 是 | 7 | 7 | reroll | 5361313c | 13b5fcb8 | ok | 是 |
| 序章预设 · 固定 | 1 | — | — | 是 | 7 | 7 | fixed | 5361313c | 7fef332c | ok | 是 |
| 序章预设 · 固定 | 2 | — | — | 是 | 7 | 7 | fixed | 5361313c | 7fef332c | ok | 是 |
| 无效生成器 | 5 | — | medium | 是 | 0 | 0 | generated |  |  | no_generator | 是 |
| 预设缺文件 | 1 | — | — | 是 | 0 | 0 | reroll |  |  | preset_missing | 是 |
| 预设不连通（临时文件） | 1 | — | — | 是 | 0 | 0 | reroll |  |  | preset_invalid | 是 |
| 同一路径修好后 | 1 | — | — | 是 | 7 | 7 | reroll | 5361313c | 55f98277 | ok | 是 |
章节资产（配置、last_error）前后：一样。指纹只列前 8 位。
隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对原入口 一致
