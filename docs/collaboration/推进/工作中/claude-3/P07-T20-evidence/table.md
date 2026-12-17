# P07-T20 --table（Godot 4.7.1，`godot --headless --path . --script res://tools/p07/p07_trial_ransom.gd -- --table`）

A21 = 铜锭 A，B22 = 望远镜 B（L2-16 样本托盘的真实物品定义，估价按样本）。每一动作后一行：goods/neg/credit/need/saves/pay/wits use/over 为预览（成交后为回执，over 是 L2-16 `waste` 原值，含讨价没用上的部分）；sent 为这一步发出的请求；wallet/wits 为玩家副本；dealt = 成交请求 → 交出的实例键。


| way | act | refused | scale | haggle | goods | neg | credit | need | saves | pay | wits use | over | sent | wallet | wits | dealt | verdict | gaps |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 只交 B，不讨价 | put B22 |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 1 |  | none | deal |
| 只交 B，不讨价 | ask |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 1 |  | none | deal |
| 只交 B，不讨价 | confirm |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 | r1 ok | 40 | 1 | r1 → B22 | not_yet | lost |
| 只交 B，想开讨价 | put B22 |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 1 |  | none | deal |
| 只交 B，想开讨价 | haggle | haggle:covered | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 1 |  | none | deal |
| 只交 B，想开讨价 | ask |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 1 |  | none | deal |
| 只交 B，想开讨价 | confirm |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 | r1 ok | 40 | 1 | r1 → B22 | not_yet | lost |
| 只交 A，不讨价 | put A21 |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 只交 A，不讨价 | ask |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 只交 A，不讨价 | confirm |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 | r1 ok | 0 | 1 | r1 → A21 | not_yet | paid |
| 只交 A，讨价 | put A21 |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 只交 A，讨价 | haggle |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 |  | 40 | 1 |  | none | deal |
| 只交 A，讨价 | ask |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 |  | 40 | 1 |  | none | deal |
| 只交 A，讨价 | confirm |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 | r1 ok | 40 | 0 | r1 → A21 | met |  |
| 两件都交 | put A21 |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 两件都交 | put B22 |  | A21, B22 | off | 110 | B22 +35 | 145 | 0 | 0 | 0 | 0 | 45 |  | 40 | 1 |  | none | deal |
| 两件都交 | ask |  | A21, B22 | off | 110 | B22 +35 | 145 | 0 | 0 | 0 | 0 | 45 |  | 40 | 1 |  | none | deal |
| 两件都交 | confirm |  | A21, B22 | off | 110 | B22 +35 | 145 | 0 | 0 | 0 | 0 | 45 | r1 ok | 40 | 1 | r1 → A21, B22 | not_yet | lost |
| 空托盘 | ask |  |  | off | 0 |  | 0 | 100 | 40 | 100 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 空托盘 | confirm |  |  | off | 0 |  | 0 | 100 | 40 | 100 | 0 | 0 | r1 short | 40 | 1 |  | not_yet | deal |
| 只交 A 讨价后重发、读回、新请求 | put A21 |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 只交 A 讨价后重发、读回、新请求 | haggle |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 |  | 40 | 1 |  | none | deal |
| 只交 A 讨价后重发、读回、新请求 | ask |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 |  | 40 | 1 |  | none | deal |
| 只交 A 讨价后重发、读回、新请求 | confirm |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 | r1 ok | 40 | 0 | r1 → A21 | met |  |
| 只交 A 讨价后重发、读回、新请求 | resend |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 | r1 ok (replay) | 40 | 0 | r1 → A21 | met |  |
| 只交 A 讨价后重发、读回、新请求 | reload |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 | r1 ok (replay) | 40 | 0 | r1 → A21 | met |  |
| 只交 A 讨价后重发、读回、新请求 | new |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 | r2 done | 40 | 0 | r1 → A21 | met |  |
| 报价后改盘再确认 | put A21 |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 报价后改盘再确认 | ask |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 报价后改盘再确认 | put B22 |  | A21, B22 | off | 110 | B22 +35 | 145 | 0 | 0 | 0 | 0 | 45 |  | 40 | 1 |  | none | deal |
| 报价后改盘再确认 | confirm | stale | A21, B22 | off | 110 | B22 +35 | 145 | 0 | 0 | 0 | 0 | 45 |  | 40 | 1 |  | none | deal |
| 报价后改盘再确认 | cancel |  | A21, B22 | off | 110 | B22 +35 | 145 | 0 | 0 | 0 | 0 | 45 |  | 40 | 1 |  | none | deal |
| 钱包 39：只交 A 不讨价，再开讨价 | put A21 |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 39 | 1 |  | none | deal |
| 钱包 39：只交 A 不讨价，再开讨价 | ask |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 39 | 1 |  | none | deal |
| 钱包 39：只交 A 不讨价，再开讨价 | confirm |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 | r1 short | 39 | 1 |  | not_yet | deal |
| 钱包 39：只交 A 不讨价，再开讨价 | haggle |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 |  | 39 | 1 |  | not_yet | deal |
| 钱包 39：只交 A 不讨价，再开讨价 | ask |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 |  | 39 | 1 |  | not_yet | deal |
| 钱包 39：只交 A 不讨价，再开讨价 | confirm |  | A21 | on | 40 | A21 +20 | 60 | 40 | 40 | 0 | 1 | 0 | r2 ok | 39 | 0 | r2 → A21 | met |  |
| 没有余量：只交 B | put B22 |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 0 |  | none | deal |
| 没有余量：只交 B | ask |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 0 |  | none | deal |
| 没有余量：只交 B | confirm |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 | r1 ok | 40 | 0 | r1 → B22 | not_yet | lost |
| 没有余量：只交 A 想讨价 | put A21 |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 0 |  | none | deal |
| 没有余量：只交 A 想讨价 | haggle | haggle:no_left | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 0 |  | none | deal |
| 没有余量：只交 A 想讨价 | ask |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 |  | 40 | 0 |  | none | deal |
| 没有余量：只交 A 想讨价 | confirm |  | A21 | off | 40 | A21 +20 | 60 | 40 | 40 | 40 | 0 | 0 | r1 ok | 0 | 0 | r1 → A21 | not_yet | paid |
| 开价 2：空托盘想讨价 | haggle | haggle:no_saving |  | off | 0 |  | 0 | 2 | 0 | 2 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 开价 2：空托盘想讨价 | ask |  |  | off | 0 |  | 0 | 2 | 0 | 2 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 开价 2：空托盘想讨价 | confirm |  |  | off | 0 |  | 0 | 2 | 0 | 2 | 0 | 0 | r1 ok | 38 | 1 | r1 →  | not_yet | paid |
| 只差一点：A 66 讨价 | put A21 |  | A21 | off | 66 | A21 +33 | 99 | 1 | 1 | 1 | 0 | 0 |  | 40 | 1 |  | none | deal |
| 只差一点：A 66 讨价 | haggle |  | A21 | on | 66 | A21 +33 | 99 | 1 | 1 | 0 | 1 | 39 |  | 40 | 1 |  | none | deal |
| 只差一点：A 66 讨价 | ask |  | A21 | on | 66 | A21 +33 | 99 | 1 | 1 | 0 | 1 | 39 |  | 40 | 1 |  | none | deal |
| 只差一点：A 66 讨价 | confirm |  | A21 | on | 66 | A21 +33 | 99 | 1 | 1 | 0 | 1 | 39 | r1 ok | 40 | 0 | r1 → A21 | met |  |
| 两件同价：先 A 后 B，再调换 | put A21 |  | A21 | off | 70 | A21 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 1 |  | none | deal |
| 两件同价：先 A 后 B，再调换 | put B22 |  | A21, B22 | off | 140 | A21 +35 | 175 | 0 | 0 | 0 | 0 | 75 |  | 40 | 1 |  | none | deal |
| 两件同价：先 A 后 B，再调换 | swap |  | B22, A21 | off | 140 | B22 +35 | 175 | 0 | 0 | 0 | 0 | 75 |  | 40 | 1 |  | none | deal |
| 两件同价：取回 A 再放 | put A21 |  | A21 | off | 70 | A21 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 1 |  | none | deal |
| 两件同价：取回 A 再放 | put B22 |  | A21, B22 | off | 140 | A21 +35 | 175 | 0 | 0 | 0 | 0 | 75 |  | 40 | 1 |  | none | deal |
| 两件同价：取回 A 再放 | off A21 |  | B22 | off | 70 | B22 +35 | 105 | 0 | 0 | 0 | 0 | 5 |  | 40 | 1 |  | none | deal |
| 两件同价：取回 A 再放 | put A21 |  | B22, A21 | off | 140 | B22 +35 | 175 | 0 | 0 | 0 | 0 | 75 |  | 40 | 1 |  | none | deal |
| 两件同价：取回 A 再放 | put A21 | dup | B22, A21 | off | 140 | B22 +35 | 175 | 0 | 0 | 0 | 0 | 75 |  | 40 | 1 |  | none | deal |

原样副本（每个样本各一份，只交 B、不讨价，请求 o1）：
- plain：dealt true · credit 105 · pay 0 · wallet 40 · wits 1 · not_yet
- c39：dealt true · credit 105 · pay 0 · wallet 39 · wits 1 · not_yet
- zero：dealt true · credit 105 · pay 0 · wallet 40 · wits 0 · not_yet
- p2：dealt true · credit 105 · pay 0 · wallet 40 · wits 1 · not_yet
- gap1：dealt true · credit 105 · pay 0 · wallet 40 · wits 1 · not_yet
- same：dealt true · credit 105 · pay 0 · wallet 40 · wits 1 · not_yet
退出码 0
