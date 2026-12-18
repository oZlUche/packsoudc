# MOD-151 背包试摆到真实摆放的一次确认（free_mode；本层确认 vs 原 LayoutTrial.confirm）

## 调用点

- open：bag screen trial key: Mod151Run.open() instead of Mod09Assist.trial (null/disabled -> no trial bench, move real items as before)
- edit：trial window drag / rotate / undo: session.preview / move / undo (draft only); details: session.look() + last measure (existing block fix, no new display)
- confirm：trial window confirm key: Mod151Run.confirm(rid, ticket) with the current Mod09Config; demo layout keeps using sandbox and is always refused
- save：run save: to_dict under key mod151 (receipts only; an open trial bench is not saved and becomes stale after load)

## 情形

| 情形 | 确认 | 实物 | 离开的 UID |
|---|---|---|---|
| 商店开着 | shop_open（） | 没动 | — |
| 途中关项 | disabled（disabled） | 没动 | — |
| 演示布局 | demo（trial.demo_refuse） | 没动 | — |
| 开台后原局变了 | stale（archive） | 没动 | — |
| 地上同名件换进包（3 ↔ 2） | 成 | 已交回 | [2] |
| 同号再确认 | 成 | 没动 | [2] |
| 新号连续确认 | stale（done） | 没动 | — |

## 成交后

- 格位：3 在 (0, 0) 朝向 0；2 在地上 true
- 最后一次试算合计：{"cost":0.0,"fill":11.1111111111111,"free":8,"hp":25.0,"regen":8.0,"used":1,"weight":1}
- 确认后重编译合计：{"cost":0.0,"fill":11.1111111111111,"free":8,"hp":25.0,"regen":8.0,"used":1,"weight":1}
