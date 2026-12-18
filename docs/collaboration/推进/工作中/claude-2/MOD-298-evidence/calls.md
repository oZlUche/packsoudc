# MOD-298 调用说明

- `Mod298CrystalExplain.explain_enemy(placed, items, rng, fixed := [], rarity_cap := -1)`：照 `EnemyPlacer.roll_crystals` 逐条解释，条目先深复制（传入的不动），吃流方式和原函数一样；返回 `{entries, rows, draws}`，`entries` 与原函数同种子逐字一致。
- `explain_search_ids(ids, items, crng)` + `explain_search_charges(insts, crng)`：照搜索那一路（`CrystalRoll.reroll_ids` 再对新进实例 `roll_charges_of`）解释；实例不动。`search_stream(main, searches_done)` 照 `SearchSession` 由主流派生，不消耗主流。
- `restore_view(def, entry)`：照 `CrystalRoll.restore` 说明读回：`{has, raw, max, got, clamped}`；缺记录 = 满（新建实例和商店卖的一样），越界夹回 0～满。
- `check_enemy(...)` / `check_search(...)`：两份流副本分别跑解释和原函数，比结果与下一个随机值。
- 每行：`at, id, why（空 = 滚；not_found / not_crystal / no_wear）, fixed（套路写死）, keep_why（no_family / blessed / capped_empty；空 = 在家族里挑了）, cands（家族候选，已过滤赐福、封存和稀有度上限，按 id 排）, pick, picked, shape_kept（挑到的形状不同时原件不变）, out, max（按所得定义）, charges`。
- 开关键名 `loot.crystal_explain`（常量，供一线接线；本卡不读不写配置）。
