# MOD-304 事件传送选点到落地触发

free_mode 开局，出生点旁的事件点挂起事件、选第 0 项。预览 = 原 option_state 那份新上下文抽一次；实落点 = 原 choose 同一份上下文（locked_reason 后）再抽。工具：`tools/mod_304_event_teleport.gd`。

| 事件 | 起点种子段 | 模式 | 候选 | 并列 | 预览 | 实落点 | 原 choose 落点 | 预览 = 实落 | 明细行动点 | 实花 | 核对 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| event_rift | 1 | random | 30 | 30 | 13 | 27 | 27 | 否 | 1 | 1 | 无差 |
| event_rift | 9 | random | 28 | 28 | 35 | 12 | 12 | 否 | 1 | 1 | 无差 |
| event_rift | 17 | random | 32 | 32 | 43 | 23 | 23 | 否 | 1 | 1 | 无差 |
| event_rift | 25 | random | 31 | 31 | 37 | 6 | 6 | 否 | 1 | 1 | 无差 |
| event_rift | 33 | random | 33 | 33 | 15 | 30 | 30 | 否 | 1 | 1 | 无差 |
| t304_rand | 1 | random | 48 | 48 | 38 | 37 | 37 | 否 | 1 | 1 | 无差 |
| t304_rand | 9 | random | 45 | 45 | 11 | 38 | 38 | 否 | 1 | 1 | 无差 |
| t304_rand | 17 | random | 48 | 48 | 14 | 46 | 46 | 否 | 1 | 1 | 无差 |
| t304_rand | 25 | random | 43 | 43 | 34 | 41 | 41 | 否 | 1 | 1 | 无差 |
| t304_rand | 33 | random | 43 | 43 | 7 | 25 | 25 | 否 | 1 | 1 | 无差 |
| t304_nearest | 1 | nearest | 48 | 2 | 3 | 14 | 14 | 否 | 0 | 0 | 无差 |
| t304_nearest | 9 | nearest | 45 | 2 | 9 | 9 | 9 | 是 | 0 | 0 | 无差 |
| t304_nearest | 17 | nearest | 48 | 1 | 21 | 21 | 21 | 是 | 0 | 0 | 无差 |
| t304_nearest | 25 | nearest | 43 | 2 | 10 | 10 | 10 | 是 | 0 | 0 | 无差 |
| t304_nearest | 33 | nearest | 43 | 2 | 22 | 12 | 12 | 否 | 0 | 0 | 无差 |
| t304_farthest | 1 | farthest | 48 | 1 | 0 | 0 | 0 | 是 | 0 | 0 | 无差 |
| t304_farthest | 9 | farthest | 45 | 4 | 0 | 45 | 45 | 否 | 0 | 0 | 无差 |
| t304_farthest | 17 | farthest | 48 | 1 | 2 | 2 | 2 | 是 | 0 | 0 | 无差 |
| t304_farthest | 25 | farthest | 43 | 5 | 41 | 22 | 22 | 否 | 0 | 0 | 无差 |
| t304_farthest | 33 | farthest | 43 | 8 | 17 | 36 | 36 | 否 | 0 | 0 | 无差 |
