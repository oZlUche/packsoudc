# MOD-340 证据表（种子 1～12）

| 章节 | 成功 / 失败 | 事件点（空） | 随机点（不计入） | 别的类型带事件 | 固定事件 | 事件种数 |
|---|---|---|---|---|---|---|
| free_mode | 12 / 0 | 71（0） | 19 | 251 | 0 | 17 |
| clockwork_hourglass | 12 / 0 | 69（0） | 43 | 146 | 12 | 17 |

| 章节 | 事件 | 有它的图 | 出现率 | 一共几处 | 一张图最多 |
|---|---|---|---|---|---|
| free_mode | event_ambush | 6 | 0.50 | 7 | 2 |
| free_mode | event_cracked_foundry | 8 | 0.67 | 8 | 1 |
| free_mode | search_default（不在事件点） | 12 | 1.00 | 176 | 16 |
| clockwork_hourglass | event_clock_room（固定） | 12 | 1.00 | 12 | 1 |
| clockwork_hourglass | event_rest_spot | 8 | 0.67 | 8 | 1 |
| clockwork_hourglass | extract_default（不在事件点） | 12 | 1.00 | 48 | 4 |

| 样例 | 结果 |
|---|---|
| 空批次 | 成功 0、事件空、与原 survey 同 |
| 种子 [3, 3, 5] | 三张图，重复种子 [3]，两张种子 3 事件相同 |
| map_source 为空 | 成功 0、失败 2（种子 1、2） |
| diff 改第二张计数 | index 1、种子 2 |
