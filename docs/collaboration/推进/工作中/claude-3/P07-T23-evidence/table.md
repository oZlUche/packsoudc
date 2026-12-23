# P07-T23 --table（Godot 4.7.1，`godot --headless --path . --script res://tools/p07/p07_trial_headstart.gd -- --table`）

每个场景 × 洞察 1 / 2，按事件先后逐个调用 L2-17 `P07AndreusCombosDodge`（`fresh` head 开、see 1、insight 1 / 2；`mine` / `foe` / `other_loss`）。blow in = 原防御之后待扣生命，抽样 99；head no. / head + 为回执的先手次序与加伤。


| scene | insight | event | side / kind | hit | segs | head no. | head + | blow in | see stops | life lost | lost so far | see used | head over |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| main | 1 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| main | 1 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 6 | 2 | 2 | true | true |
| main | 1 | m2 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 2 | true | true |
| main | 2 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| main | 2 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 8 | 0 | 0 | true | false |
| main | 2 | m2 | me own | true | 1 | 2 | 6 | 0 | 0 | 0 | 0 | true | false |
| self_loss | 1 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| self_loss | 1 | x1 | loss  |  | 1 | 0 | 0 | 1 | 0 | 1 | 1 | false | true |
| self_loss | 1 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 6 | 2 | 3 | true | true |
| self_loss | 1 | m2 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 3 | true | true |
| self_loss | 2 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| self_loss | 2 | x1 | loss  |  | 1 | 0 | 0 | 1 | 0 | 1 | 1 | false | true |
| self_loss | 2 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 8 | 0 | 1 | true | true |
| self_loss | 2 | m2 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 1 | true | true |
| prefix | 1 | x1 | loss  |  | 1 | 0 | 0 | 1 | 0 | 1 | 1 | false | true |
| prefix | 1 | m1 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 1 | false | true |
| prefix | 1 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 6 | 2 | 3 | true | true |
| prefix | 1 | m2 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 3 | true | true |
| prefix | 2 | x1 | loss  |  | 1 | 0 | 0 | 1 | 0 | 1 | 1 | false | true |
| prefix | 2 | m1 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 1 | false | true |
| prefix | 2 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 8 | 0 | 1 | true | true |
| prefix | 2 | m2 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 1 | true | true |
| zero | 1 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| zero | 1 | f1 | foe hit |  | 1 | 0 | 0 | 0 | 0 | 0 | 0 | false | false |
| zero | 1 | m2 | me own | true | 1 | 2 | 6 | 0 | 0 | 0 | 0 | false | false |
| zero | 2 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| zero | 2 | f1 | foe hit |  | 1 | 0 | 0 | 0 | 0 | 0 | 0 | false | false |
| zero | 2 | m2 | me own | true | 1 | 2 | 6 | 0 | 0 | 0 | 0 | false | false |
| counter | 1 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| counter | 1 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 6 | 2 | 2 | true | true |
| counter | 1 | c1 | me counter | true | 1 | 0 | 0 | 0 | 0 | 0 | 2 | true | true |
| counter | 1 | m2 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 2 | true | true |
| counter | 2 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| counter | 2 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 8 | 0 | 0 | true | false |
| counter | 2 | c1 | me counter | true | 1 | 0 | 0 | 0 | 0 | 0 | 0 | true | false |
| counter | 2 | m2 | me own | true | 1 | 2 | 6 | 0 | 0 | 0 | 0 | true | false |
| miss | 1 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| miss | 1 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 6 | 2 | 2 | true | true |
| miss | 1 | m2 | me own | false | 1 | 0 | 0 | 0 | 0 | 0 | 2 | true | true |
| miss | 1 | m3 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 2 | true | true |
| miss | 2 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| miss | 2 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 8 | 0 | 0 | true | false |
| miss | 2 | m2 | me own | false | 1 | 0 | 0 | 0 | 0 | 0 | 0 | true | false |
| miss | 2 | m3 | me own | true | 1 | 2 | 6 | 0 | 0 | 0 | 0 | true | false |
| multi | 1 | m1 | me own | true | 3 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| multi | 1 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 6 | 2 | 2 | true | true |
| multi | 1 | m2 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 2 | true | true |
| multi | 2 | m1 | me own | true | 3 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| multi | 2 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 8 | 0 | 0 | true | false |
| multi | 2 | m2 | me own | true | 1 | 2 | 6 | 0 | 0 | 0 | 0 | true | false |
| tail | 1 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| tail | 1 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 6 | 2 | 2 | true | true |
| tail | 1 | m2 | me own | true | 1 | 0 | 0 | 0 | 0 | 0 | 2 | true | true |
| tail | 1 | f2 | foe hit |  | 1 | 0 | 0 | 1 | 0 | 1 | 3 | true | true |
| tail | 2 | m1 | me own | true | 1 | 1 | 3 | 0 | 0 | 0 | 0 | false | false |
| tail | 2 | f1 | foe hit |  | 1 | 0 | 0 | 8 | 8 | 0 | 0 | true | false |
| tail | 2 | m2 | me own | true | 1 | 2 | 6 | 0 | 0 | 0 | 0 | true | false |
| tail | 2 | f2 | foe hit |  | 1 | 0 | 0 | 1 | 0 | 1 | 1 | true | true |

各场景结论（全部揭晓后）：
- main · 洞察 1：两次自主命中先手 [3, 0]，合计 3，掉血 2，识破已用，洞察仍 1
- main · 洞察 2：两次自主命中先手 [3, 6]，合计 9，掉血 0，识破已用，洞察仍 2
- self_loss · 洞察 1：两次自主命中先手 [3, 0]，合计 3，掉血 3，识破已用，洞察仍 1
- self_loss · 洞察 2：两次自主命中先手 [3, 0]，合计 3，掉血 1，识破已用，洞察仍 2
- prefix · 洞察 1：两次自主命中先手 [0, 0]，合计 0，掉血 3，识破已用，洞察仍 1
- prefix · 洞察 2：两次自主命中先手 [0, 0]，合计 0，掉血 1，识破已用，洞察仍 2
- zero · 洞察 1：两次自主命中先手 [3, 6]，合计 9，掉血 0，识破未用，洞察仍 1
- zero · 洞察 2：两次自主命中先手 [3, 6]，合计 9，掉血 0，识破未用，洞察仍 2
- counter · 洞察 1：两次自主命中先手 [3, 0]，合计 3，掉血 2，识破已用，洞察仍 1
- counter · 洞察 2：两次自主命中先手 [3, 6]，合计 9，掉血 0，识破已用，洞察仍 2
- miss · 洞察 1：两次自主命中先手 [3, 0]，合计 3，掉血 2，识破已用，洞察仍 1
- miss · 洞察 2：两次自主命中先手 [3, 6]，合计 9，掉血 0，识破已用，洞察仍 2
- multi · 洞察 1：两次自主命中先手 [3, 0]，合计 3，掉血 2，识破已用，洞察仍 1
- multi · 洞察 2：两次自主命中先手 [3, 6]，合计 9，掉血 0，识破已用，洞察仍 2
- tail · 洞察 1：两次自主命中先手 [3, 0]，合计 3，掉血 3，识破已用，洞察仍 1
- tail · 洞察 2：两次自主命中先手 [3, 6]，合计 9，掉血 1，识破已用，洞察仍 2

原题判定：洞察 2 → met []；洞察 1 → not_yet ["block", "loss", "second"]
退出码 0
