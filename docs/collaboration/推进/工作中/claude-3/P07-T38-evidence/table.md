# P07-T38 对照表（`--table`，可测 4d0e0a8f5，退出码 0）

```
godot --headless --path . --script res://tools/p07/p07_trial_soil.gd -- --table
```


原样：没亲采 { "shield": 3, "ids": ["black_bean"], "gold": 16 }；已亲采 { "shield": 3, "ids": ["black_bean"], "gold": 16 }

| 第二笔后 | 没有亲采 | 已亲采黑豆 |
|---|---|---|
| 保留原借地 | not_yet | 3 | ["black_bean"] | target black_bean held true | gold 16 | not_yet | 3 | ["black_bean"] | target black_bean held true | gold 16 |
| 改借白菜 | not_yet | 3 | ["cabbage"] | target cabbage held true | gold 16 | met | 6 | ["black_bean", "cabbage"] | target cabbage held true | gold 16 |

A2 拒绝（金、目标、盾 前 → 后；动作表不变）
| case | why | gold | target | shield | acts same |
|---|---|---|---|---|---|
| ore | not_plant | [14, 14] | [4, 4] | [3, 3] | true |
| own | not_here | [16, 16] | [4, 4] | [3, 3] | true |
| last | not_here | [16, 16] | [4, 4] | [3, 3] | true |
| no_card | not_held | [18, 18] | [0, 0] | [0, 0] | true |
| again | used | [14, 14] | [5, 5] | [3, 3] | true |
| walked | no_event | [16, 16] | [4, 4] | [3, 3] | true |

A2 读回（没亲采）
| step | why | gold | target | id | held | live | counts | kinds | shield | deal open | chapter |
|---|---|---|---|---|---|---|---|---|---|---|---|
| undecided |  | 16 | 4 | black_bean | true | true | true | ["black_bean"] | 3 | true | 1 |
| preview |  | 16 | 4 | black_bean | true | true | true | ["black_bean"] | 3 | true | 1 |
| cancel |  | 16 | 4 | black_bean | true | true | true | ["black_bean"] | 3 | true | 1 |
| moved |  | 16 | 5 | cabbage | true | true | true | ["cabbage"] | 3 | true | 1 |
| drop |  | 16 | 5 | cabbage | false | true | false | [] | 0 | false | 1 |
| pick |  | 16 | 5 | cabbage | true | true | true | ["cabbage"] | 3 | false | 1 |
| resend | replay | 16 | 5 | cabbage | true | true | true | ["cabbage"] | 3 | false | 1 |
| end |  | 16 | 5 | cabbage | true | false | false | [] | 0 | false | 2 |
| undo |  | 16 | 5 | cabbage | true | true | true | ["cabbage"] | 3 | false | 1 |
| stale | old_confirm | 16 | 5 | cabbage | true | true | true | ["cabbage"] | 3 | false | 1 |
| sell |  | 17 | 5 | cabbage | false | true | false | [] | 0 | false | 1 |
| retry |  | 20 | 0 |  | false | false | false | [] | 0 | false | 1 |

A2 读回（已亲采）
| step | why | gold | target | id | held | live | counts | kinds | shield | deal open | chapter |
|---|---|---|---|---|---|---|---|---|---|---|---|
| undecided |  | 16 | 4 | black_bean | true | true | false | ["black_bean"] | 3 | true | 1 |
| preview |  | 16 | 4 | black_bean | true | true | false | ["black_bean"] | 3 | true | 1 |
| cancel |  | 16 | 4 | black_bean | true | true | false | ["black_bean"] | 3 | true | 1 |
| moved |  | 16 | 8 | cabbage | true | true | true | ["black_bean", "cabbage"] | 6 | true | 1 |
| drop |  | 16 | 8 | cabbage | false | true | false | ["black_bean"] | 3 | false | 1 |
| pick |  | 16 | 8 | cabbage | true | true | true | ["black_bean", "cabbage"] | 6 | false | 1 |
| resend | replay | 16 | 8 | cabbage | true | true | true | ["black_bean", "cabbage"] | 6 | false | 1 |
| end |  | 16 | 8 | cabbage | true | false | false | [] | 0 | false | 2 |
| undo |  | 16 | 8 | cabbage | true | true | true | ["black_bean", "cabbage"] | 6 | false | 1 |
| stale | old_confirm | 16 | 8 | cabbage | true | true | true | ["black_bean", "cabbage"] | 6 | false | 1 |
| sell |  | 17 | 8 | cabbage | false | true | false | ["black_bean"] | 3 | false | 1 |
| retry |  | 20 | 0 |  | false | false | false | [] | 0 | false | 1 |
