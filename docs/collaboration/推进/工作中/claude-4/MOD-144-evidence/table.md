# MOD-144 负重对走图与开场（free_mode；本层分项 / 落地 vs 原入口）

## 调用点

- view：load line on the map / departure screen: Mod144Load.view(run, cfg) (per-source weight and capacity, level, travel mult, free step, opening mods)
- depart：departure confirm (GameFlow.begin after layout) and every load-changing commit: Mod144Run.depart(rid, ticket) instead of calling refresh_encumbrance directly
- lock：battle start (before_battle): Mod144Run.lock(battle_id) once; later switch / layout changes do not recompile that battle
- save：run save: to_dict under key mod144 (cfg + receipts + locked battle summaries); on load attach(run, cfg, saved) then resume() before the first move and the first battle compile (no second departure)
- switch：formal wiring reuses MOD-06 map.encumbrance: load.effects maps to the same effective value (one write point); a switch change calls set_config (silent, UI refresh only)

## 装卸跨档（安德烈乌斯副本，上限 9）

| 战锤 | 开关 | 通用 / 其他 / 总重 | 上限 | 级别（分项 / 生效 / 原入口） | 走路倍数（生效 / 旅程） | 开场减益（道具 / 基线） | 出发通知 | 开场耐力上限 |
|---|---|---|---|---|---|---|---|---|
| 0 | 开 | 0 / 0 / 0 | 9 | 0 / 0 / 0 | 1 / 1 | 0 / 0 | 0 | 1100000 |
| 0 | 关 | 0 / 0 / 0 | 9 | 0 / 0 / 0 | 1 / 1 | 0 / 0 | 0 | 1100000 |
| 1 | 开 | 12 / 0 / 12 | 9 | 1 / 1 / 1 | 1 / 1 | 1 / 1 | 0 | 1100000 |
| 1 | 关 | 12 / 0 / 12 | 9 | 1 / 0 / 0 | 1 / 1 | 0 / 0 | 1 | 1100000 |
| 2 | 开 | 24 / 0 / 24 | 9 | 3 / 3 / 3 | 2 / 2 | 1 / 2 | 0 | 880000 |
| 2 | 关 | 24 / 0 / 24 | 9 | 3 / 0 / 0 | 1 / 1 | 0 / 0 | 1 | 1100000 |

## 其余情形

| 情形 | 结果 |
|---|---|
| 容量为零 + 一把战锤 | 上限 0，级别 0，倍数 1 |
| 马库斯操练 + 一把战锤 | 分项 { "generic": 15, "pct_rules": -2, "earth": 0, "total": 13 }；原 carry_weight 13 |
| 出发前换同名件 | stale |
| 锁定后关开关 | b1 级别 3 → 回放 3（耐力上限 880000 → 880000）；b2 级别 0（耐力上限 1100000） |
