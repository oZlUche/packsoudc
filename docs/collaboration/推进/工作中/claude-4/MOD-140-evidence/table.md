# MOD-140 待拾取的单拿、全拿、离屏与放弃（free_mode；本层预演 → 确认 vs 原入口直接调）

## 调用点

- look：loot window open / refresh: Mod140Loot.look(run, cfg) (per-item destinations for take, take all, drop; reasons for what cannot move)
- take：double click / drag to ground in the loot window: Mod140Run.take(rid, uid, ticket) instead of RunState.take_loot
- take_all：take-all button: Mod140Run.take_all(rid, ticket) instead of RunState.take_all_loot; refused (no_room / off) keeps the loot pending
- drop：closing the encounter loot inside an open search: Mod140Run.drop(rid, ticket) instead of RunState.drop_encounter_loot
- discard：explicit give-up only: Mod140Run.discard(rid, ticket) instead of RunState.discard_loot
- gift：event outcome hand-out of EventContext.items_given: ask Mod140Loot.gift_ok(cfg) first (normal drops never read loot.gift)
- save：run save: to_dict under key mod140 (pending_loot itself stays in the original save); load via Mod140Run.attach(run, cfg, saved)

## 全拿

| 情形 | 预演 | 本层 | 原入口 | 原入口后待拾取 / 丢掉 | 本层后待拾取 |
|---|---|---|---|---|---|
| 空板 | 上板 4 / 落地 0 / 留下 0 | 成 | 拿了 4（上板 4、落地 0） | 无 / 丢 0 件 | 无 |
| 满板（地面不限） | 上板 0 / 落地 4 / 留下 0 | 成 | 拿了 4（上板 0、落地 4） | 无 / 丢 0 件 | 无 |
| 满板 + 地面只剩一格 | 上板 0 / 落地 1 / 留下 3 | no_room | 拿了 1（上板 0、落地 1） | 无 / 丢 3 件 | 保留 4 件 |

## 其余情形

| 情形 | 结果 |
|---|---|
| 单拿带东西的药草囊 | 预演带走 [3, 5]；回执 { "2": "storage", "3": "storage", "5": "storage" }；清空 0 次 |
| 预览后待拾取里换同名件 | 单拿 stale；换上的 还在 |
| 没开搜索就离屏落地 | no_search |
| 搜索中途关战利品屏 | 成：{ "4": "storage", "6": "storage" }；同号再来 回放 |
| 关全拿 + 关赠礼 | 全拿 off；单拿 成；赠礼 停 |
| 明确放弃 | 放弃 UID [4]；清空 1 次 |
