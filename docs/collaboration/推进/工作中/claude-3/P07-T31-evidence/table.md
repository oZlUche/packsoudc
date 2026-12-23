# P07-T31 `--table` 输出

```

起点：[{ "key": "sw_a", "uid": 1, "id": "bone_broadsword", "why": "", "slots": [0], "rolls": [{ "id": "flat", "value": 1 }], "proc": 0, "hist": [] }, { "key": "sw_b", "uid": 2, "id": "bone_broadsword", "why": "", "slots": [0, 1], "rolls": [{ "id": "edge", "value": 2 }, { "id": "pct", "value": 5 }], "proc": 0, "hist": [] }, { "key": "mail", "uid": 4, "id": "chain_mail", "why": "trunk", "slots": [0], "rolls": [{ "id": "pct", "value": 5 }], "proc": 0, "hist": [] }, { "key": "sw_c", "uid": 8, "id": "bone_broadsword", "why": "", "slots": [0], "rolls": [{ "id": "pct", "value": 5 }], "proc": 0, "hist": [] }]
原样：{ "state": "done", "used": true, "ch": 1, "round": 1, "first": { "uid": 1, "slot": 0, "orig": "flat", "s1": "", "s2": false, "drawn": [{ "id": "edge", "value": 2 }] }, "second": {  }, "gave_up": [], "took": { "uid": 1, "slot": 0, "from": "flat", "to": "edge" } }

| way | acts | state | round | gave up | took | left | changed | verdict |
|---|---|---|---|---|---|---|---|---|
| take_first | [["appraise", "sw_a", 0], ["take", 0]] | done | round 1 | gave_up [] | took { "uid": 1, "slot": 0, "from": "flat", "to": "edge" } | used true other false | changed sw_a [{ "id": "flat", "value": 1 }]→[{ "id": "edge", "value": 2 }] | not_yet ["keep", "give", "take"] |
| keep | [["appraise", "sw_a", 0], ["take", -1], ["end"]] | done | round 1 | gave_up [] | took {  } | used true other false | changed  | not_yet ["give", "take"] |
| redraw | [["appraise", "sw_a", 0], ["take", -1], ["other", "sw_c", 0], ["take", 0]] | done | round 2 | gave_up [{ "id": "edge", "value": 2 }] | took { "uid": 8, "slot": 0, "from": "pct", "to": "edge" } | used true other false | changed sw_c [{ "id": "pct", "value": 5 }]→[{ "id": "edge", "value": 2 }] | met [] |
| refuse_twice | [["appraise", "sw_a", 0], ["take", -1], ["other", "sw_c", 0], ["take", -1]] | done | round 2 | gave_up [{ "id": "edge", "value": 2 }] | took {  } | used true other false | changed  | not_yet ["take"] |

A2：每一项是「动作 → 结果」
- 未拒就换丙 0：not_refused
- 拒绝后 others：[2, 8]
- 拒绝后换甲 0（同件）：same；换链甲：trunk
- 先看乙 0 拒绝后换乙 1（同件换槽）：same
- 三张都有：初选 [{ "id": "edge", "value": 2 }, { "id": "pct", "value": 5 }]；换丙 0 原权重 [{ "id": "flat", "cat": "numeric", "w": 40.0, "p": 0.61538461538462, "two": 0.90842490842491, "value": 1, "worth": 10000 }, { "id": "edge", "cat": "space", "w": 12.5, "p": 0.19230769230769, "two": 0.54578754578755, "value": 2, "worth": 20000 }, { "id": "room", "cat": "space", "w": 12.5, "p": 0.19230769230769, "two": 0.54578754578755, "value": 2, "worth": 20000 }]；单抽 [{ "id": "edge", "value": 2 }]，按 seed_of(…,2) 另算 ["edge"]，一致 true
- 没有另看一件：拒绝后 done | round 1 | gave_up [] | took {  } | used true other false | changed ，换丙 0：not_refused
- 没有第二件合格：refused | round 1 | gave_up [] | took {  } | used true other false | changed ，换丙 0：processed
- 换件后重发：replay
- 拒绝后主动结束：done | round 1 | gave_up [] | took {  } | used true other false | changed ，再换：not_refused
- 拒绝时读回：refused | round 1 | gave_up [] | took {  } | used true other true | changed 
- 拒绝时换章：done | round 1 | gave_up [] | took {  } | used true other false | changed ，再鉴定乙 0：used
- 重开后旧副本回调：stale
- 二次拒绝后取回初选：not_shown
```
