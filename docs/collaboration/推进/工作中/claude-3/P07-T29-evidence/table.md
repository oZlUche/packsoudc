# P07-T29 `--table` 输出

```

起点：[{ "key": "sw_a", "uid": 1, "id": "bone_broadsword", "why": "", "slots": [0], "seen": [], "seen_now": [], "all": 1 }, { "key": "sw_b", "uid": 2, "id": "bone_broadsword", "why": "", "slots": [0, 1], "seen": [], "seen_now": [], "all": 2 }, { "key": "kite", "uid": 3, "id": "kite_shield", "why": "", "slots": [1], "seen": [], "seen_now": [], "all": 2 }]
曲线：[10.0, 25.0, 50.0]

| row | acts | was | now | p4_cut | counted uids | left | fall | cross-check | verdict |
|---|---|---|---|---|---|---|---|---|---|
| none | [] | 10.0 | 10.0 | 0 | [] | 3 | 0.0 | agree | not_yet ["fall"] |
| a0_b0_b1 | [["sw_a", [0]], ["sw_b", [0]], ["sw_b", [1]]] | 10.0 | 8.0 | 2 | [1, 2] | 0 | 2.0 | agree | not_yet ["fall"] |
| a0_a0_b1 | [["sw_a", [0]], ["sw_a", [0]], ["sw_b", [1]]] | 10.0 | 8.0 | 2 | [1, 2] | 1 | 2.0 | agree | not_yet ["fall"] |
| a0_b1_k1 | [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]] | 10.0 | 7.0 | 3 | [1, 2, 3] | 0 | 3.0 | agree | met [] |

A2：每一项是「动作序列 → 结果」
- 鸢盾 0 号槽：slot_empty，剩 3
- 换顺序 k1 b1 a0，看第 1 次搜索：10.0 | 7.0 | 3 | [1, 2, 3] | 0 | 3.0 | agree
- 换顺序 k1 b1 a0，看第 2 次搜索：25.0 | 22.0 | 3 | [1, 2, 3] | 0 | 3.0 | agree
- 换顺序 k1 b1 a0，看第 3 次搜索：50.0 | 47.0 | 3 | [1, 2, 3] | 0 | 3.0 | agree
- 08P2+08P4，B 两槽一次：10.0 | 9.0 | 1 | [2] | 2 | 1.0 | agree
- 无 08P4，三件：10.0 | 10.0 | 0 | [1, 2, 3] | 0 | 0.0 | agree
- 次数用完后再看 A 0：why「」，10.0 | 8.0 | 2 | [1, 2] | 0 | 2.0 | agree
- 达成后进入下一章：10.0 | 10.0 | 0 | [] | 3 | 0.0 | agree；A 0 预览 { "why": "", "cost": 0, "again": true }
- 另一份只看过 B 0，换章后看 B 1：10.0 | 9.0 | 1 | [2] | 2 | 1.0 | agree
- 同一次确认再发：replay，剩 2
- 上一章的确认在新章再发：old_confirm
- 确认前取消：剩 3，动作 0
```
