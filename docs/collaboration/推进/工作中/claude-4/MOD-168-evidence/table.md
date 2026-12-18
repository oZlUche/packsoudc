# MOD-168 尸体掉落与搜索收获合并（free_mode 构筑小样；原入口 RunState._offer_loot）

## 调用点

- corpse：RunState loot_ready handler: Mod168Run.offer(corpse, true) instead of _offer_loot(corpse) (new corpse batch: source loot, new affixes once, loot_commits +1)
- restore：RunState.from_dict open search haul: Mod168Run.offer(haul_grid, false) instead of _offer_loot(haul_grid, false) (no reroll, no commit, search source kept)
- save：run save: to_dict under key mod168 (receipts per batch key)

## 情形

| 情形 | 批次 | 件数（含已待取） | 新词条 | 并箱 | 尺寸 | 批次号后 | 待取事件 | 核对 |
|---|---|---|---|---|---|---|---|---|
| 空箱 | — | 0 | 0 | 否 | — | — | 0 | 通过 |
| 同名两件 | corpse | 2 | 2 | 否 | [5, 3] | 1 | 1 | 通过 |
| 同一份再通知 | corpse | 2 | 2 | 否 | [5, 3] | 回放 | 1 | 通过 |
| 背景包尸体并入 | corpse | 4 | 1 | 是 | [6, 4] | 2 | 1 | 通过 |
| 放不下扩高 | corpse | 18 | 0 | 是 | [6, 5] | 3 | 1 | 通过 |
| 关新词条 | corpse | 2 | 0 | 否 | [5, 3] | 1 | 1 | 通过 |
