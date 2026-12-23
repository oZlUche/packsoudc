# P07-T39 对照表（`--table`，可测 6430e6885，退出码 0）

```
godot --headless --path . --script res://tools/p07/p07_trial_graft_offer.gd -- --table
```


原样：n2 后 { "shield": 3, "ids": ["black_bean"] }；n2、n1 后 { "shield": 9, "ids": ["black_bean", "dried_herbs", "datura_flower"] }

| 决定 | 拒绝 | 盾 | 计入 | 交出 | 剩新豆 | 判定 | 机会还在 |
|---|---|---|---|---|---|---|---|
| none |  | 3 | ["black_bean"] | [] | 3 | not_yet | true |
| use |  | 6 | ["black_bean", "mountain_pear"] | [{ "uid": 4, "id": "black_bean", "src": "natural", "at": "n2" }] | 2 | met | false |
| own | not_here | 3 | ["black_bean"] | [] | 3 | not_yet | true |
| same | same | 3 | ["black_bean"] | [] | 3 | not_yet | true |

A2 n1 后：{ "step": "n1", "why": "", "shield": 12, "ids": ["black_bean", "dried_herbs", "datura_flower", "mountain_pear"], "uid": 3, "id": "mountain_pear", "held_t": true, "live": true, "counts": true, "held": 8, "given": 1, "all": 9, "chapter": 1 }
A2 预览：{ "why": "", "give": 8, "give_id": "datura_flower", "uid": 2, "id": "honey_pomelo", "lapse": 3, "lapse_id": "mountain_pear", "lose": ["datura_flower", "mountain_pear"], "gain": ["honey_pomelo"], "from": 12, "to": 9 }
A2 确认：{ "step": "confirm", "why": "", "shield": 9, "ids": ["black_bean", "dried_herbs", "honey_pomelo"], "uid": 2, "id": "honey_pomelo", "held_t": true, "live": true, "counts": true, "held": 7, "given": 2, "all": 9, "chapter": 1 }
A2 取消：{ "step": "cancel", "why": "", "shield": 12, "ids": ["black_bean", "dried_herbs", "datura_flower", "mountain_pear"], "uid": 3, "id": "mountain_pear", "held_t": true, "live": true, "counts": true, "held": 8, "given": 1, "all": 9, "chapter": 1 }

A2 拒绝（实物、目标、盾 前 → 后；动作表不变；机会还在）
| case | why | counts | target | shield | acts same | chance |
|---|---|---|---|---|---|---|
| plain | no_event | [{ "held": 7, "given": 1, "all": 8 }, { "held": 7, "given": 1, "all": 8 }] | [3, 3] | [6, 6] | true | false |
| fresh_aim | not_here | [{ "held": 8, "given": 1, "all": 9 }, { "held": 8, "given": 1, "all": 9 }] | [3, 3] | [12, 12] | true | true |
| counted | counted | [{ "held": 8, "given": 1, "all": 9 }, { "held": 8, "given": 1, "all": 9 }] | [3, 3] | [12, 12] | true | true |
| again | used | [{ "held": 7, "given": 2, "all": 9 }, { "held": 7, "given": 2, "all": 9 }] | [2, 2] | [9, 9] | true | false |
| own_cost | not_here | [{ "held": 6, "given": 0, "all": 6 }, { "held": 6, "given": 0, "all": 6 }] | [0, 0] | [3, 3] | true | true |
| same_kind | same | [{ "held": 6, "given": 0, "all": 6 }, { "held": 6, "given": 0, "all": 6 }] | [0, 0] | [3, 3] | true | true |

A2 读回
| step | why | shield | kinds | target | id | target held | live | counts | held | given | all | chapter |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| n1 |  | 12 | ["black_bean", "dried_herbs", "datura_flower", "mountain_pear"] | 3 | mountain_pear | true | true | true | 8 | 1 | 9 | 1 |
| swap |  | 9 | ["black_bean", "dried_herbs", "honey_pomelo"] | 2 | honey_pomelo | true | true | true | 7 | 2 | 9 | 1 |
| resend | replay | 9 | ["black_bean", "dried_herbs", "honey_pomelo"] | 2 | honey_pomelo | true | true | true | 7 | 2 | 9 | 1 |
| end |  | 0 | [] | 2 | honey_pomelo | true | false | false | 7 | 2 | 9 | 2 |
| undo_end |  | 9 | ["black_bean", "dried_herbs", "honey_pomelo"] | 2 | honey_pomelo | true | true | true | 7 | 2 | 9 | 1 |
| undo_swap |  | 12 | ["black_bean", "dried_herbs", "datura_flower", "mountain_pear"] | 3 | mountain_pear | true | true | true | 8 | 1 | 9 | 1 |
| stale | old_confirm | 12 | ["black_bean", "dried_herbs", "datura_flower", "mountain_pear"] | 3 | mountain_pear | true | true | true | 8 | 1 | 9 | 1 |
| retry |  | 0 | [] | 0 |  | false | false | false | 3 | 0 | 3 | 1 |
