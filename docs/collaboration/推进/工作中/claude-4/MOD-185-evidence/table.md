# MOD-185 随机物品池与解锁展示分离（原入口 GameFlow.apply_item_locks / toggle_unlock_all / use_slot）

## 调用点

- begin：GameFlow.begin: Mod185Run.apply() instead of apply_item_locks() (pools of this run come from the current slot's eligibility)
- slot：GameFlow.use_slot end: Mod185Run.apply() (original leaves the previous slot's lock set in the item db until the next begin)
- toggle：settings unlock-all key: Mod185Run.toggle() instead of GameFlow.toggle_unlock_all() (settings write + apply, verified)
- codex：meta codex page: list Mod185Eligibility.codex(flow) (display only; never feeds a pool)

## 有门槛的道具（新档，有信仰 / 没有信仰）

| 道具 | 解锁 id | 有信仰：原因 | 进池 | 没信仰：原因 | 进池 | 图鉴列 | 内容限制 |
|---|---|---|---|---|---|---|---|
| blessed_longbow | — | — | 是 | faith | 否 | 是 | — |
| blessed_shield | — | — | 是 | faith | 否 | 是 | — |
| ironwood_sapling | — | — | 是 | faith | 否 | 是 | — |
| mithril_sword | ach_extract_3 | achievement | 否 | achievement | 否 | 是 | — |
| mithril_sword_brute | ach_extract_3 | achievement | 否 | achievement、faith | 否 | 否 | special |
| mithril_sword_earth | ach_extract_3 | achievement | 否 | achievement、faith | 否 | 否 | special |
| mithril_sword_sun | ach_extract_3 | achievement | 否 | achievement、faith | 否 | 否 | special |
| moonherb_seed | — | — | 是 | faith | 否 | 是 | — |
| pale_shard | ach_boss | achievement | 否 | achievement | 否 | 是 | — |
| thorn_seed | — | — | 是 | faith | 否 | 是 | — |
| tibia_violence | — | — | 是 | faith | 否 | 是 | — |
| warhammer | ach_first_extract | achievement | 否 | achievement | 否 | 是 | — |
| warhammer_brute | ach_first_extract | achievement | 否 | achievement、faith | 否 | 否 | special |
| warhammer_earth | ach_first_extract | achievement | 否 | achievement、faith | 否 | 否 | special |
| warhammer_sun | ach_first_extract | achievement | 否 | achievement、faith | 否 | 否 | special |

另有 460 件信仰派生件（赐福版等）内容限制本来就不进池，两种存档都不进、图鉴也不单列，不逐行列出。

## 场景（每行 = 原入口一次后的核对）

| 场景 | 锁几件 | 新锁 | 解开 | 各池候选数 | 核对 |
|---|---|---|---|---|---|
| 新档 | 9 | mithril_sword, mithril_sword_brute, mithril_sword_earth, mithril_sword_sun, pale_shard, warhammer, warhammer_brute, warhammer_earth, warhammer_sun | — | market 248，enemy 339 | 通过 |
| 图鉴点亮战锤（仅改显名） | 9 | — | — | market 248，enemy 339 | 通过 |
| 全部解锁 开 | 0 | — | mithril_sword, mithril_sword_brute, mithril_sword_earth, mithril_sword_sun, pale_shard, warhammer, warhammer_brute, warhammer_earth, warhammer_sun | market 251，enemy 342 | 通过 |
| 全部解锁 关 | 9 | mithril_sword, mithril_sword_brute, mithril_sword_earth, mithril_sword_sun, pale_shard, warhammer, warhammer_brute, warhammer_earth, warhammer_sun | — | market 248，enemy 339 | 通过 |
| 解锁战锤（成就） | 5 | — | warhammer, warhammer_brute, warhammer_earth, warhammer_sun | market 249，enemy 340 | 通过 |
| 没有信仰 | 474 | amethyst_geode_nature, antler_nature, armor_piercer_brute, armor_piercer_sun 等 469 件 | — | market 249，enemy 334 | 通过 |
| 没有信仰 + 全部解锁 开 | 472 | — | mithril_sword, pale_shard | market 251，enemy 336 | 通过 |
| 没有信仰 + 全部解锁 关 | 474 | mithril_sword, pale_shard | — | market 249，enemy 334 | 通过 |

## 换档（原 use_slot 不重设锁；档 1 解锁了战锤，档 2 没有）

| 步骤 | 战锤在 ids() 里 | 本层核对 |
|---|---|---|
| 第 1 轮 切到档 1 + 本层应用 | 是 | 通过 |
| 第 1 轮 原 use_slot 切到档 2（未应用） | 是（残留档 1） | — |
| 第 1 轮 档 2 本层应用 | 否 | 通过 |
| 第 2 轮 切到档 1 + 本层应用 | 是 | 通过 |
| 第 2 轮 原 use_slot 切到档 2（未应用） | 是（残留档 1） | — |
| 第 2 轮 档 2 本层应用 | 否 | 通过 |
