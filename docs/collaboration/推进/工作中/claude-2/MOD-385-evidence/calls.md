# MOD-385 调用点

| 位置 | 用法 | 本卡核对 |
|---|---|---|
| `core/loot/drop_resolver.gd:403/412` | `pool.candidates(items, rarity_cap)`；`BagPool.pick(cands, rng, own, pool.own_bag_weight_mult)`（敌人自己背的包 × 倍率） | 部分加权、倍率 0 与负倍率 |
| `core/meta/market.gd:227` | `BagPool.pick(pool.candidates(items, rules.rarity_cap_at(lv)), rng)` | 不加权；上限按商店等级 |
| `core/enemies/enemy_placer.gd:350–377` | 先 candidates，再按能放下的子集 `pick` | 空候选不掷 |
| `BagPool.candidates` | 跳过空行、权重 ≤ 0、没道具库、查不到（`get_def` 会问改名表）、非包、稀有度 > 上限；保留表序，同包多行都留 | 逐行理由 |
| `BagPool.pick` | 空候选返回空、不掷；加权后合计 ≤ 0 时 `rng.randf()` 掷一次、取第一件 | 全零与负合计 |
| `MapRng.pick_index` | `roll = randf × 合计`，逐行 `roll -= w`，`roll ≤ 0` 命中；都没命中取最后一行 | 区间左开右闭；掷点 0 落第一行 |
