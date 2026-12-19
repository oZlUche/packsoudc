
# MOD-470 资产目录枚举与按类型装载

运行环境：编辑器式（res:// 直接读源文件）。导出后（源 .tres 不在、只剩 .remap）没有跑，下面「.remap」一节只核枚举与重数。

## 隔离样本

写入顺序：z_last.tres, a_first.res, B_upper.tres, item10.tres, item2.tres, m.v2.tres, plain.tres, mid.res, UPPER.TRES, old.tres.bak, notes.txt, icon.png.import, a_first.json, two.dots.json, Cap.JSON, skip.json.bak；另有子目录 sub/inner.tres、目录 folder.tres。

| 筛选 | 枚举 | 独立枚举 | 实际类型 | 筛后 | 独立筛后 | 一致 |
|---|---|---|---|---|---|---|
| BuffDef | B_upper.tres, a_first.res, item10.tres, item2.tres, m.v2.tres, mid.res, plain.tres, z_last.tres | B_upper.tres, a_first.res, item10.tres, item2.tres, m.v2.tres, mid.res, plain.tres, z_last.tres | RecipeDef, BuffDef, BuffDef, BuffDef, RecipeDef, RecipeDef, Resource, BuffDef | a_first.res, item10.tres, item2.tres, z_last.tres | a_first.res, item10.tres, item2.tres, z_last.tres | 是 |
| RecipeDef | B_upper.tres, a_first.res, item10.tres, item2.tres, m.v2.tres, mid.res, plain.tres, z_last.tres | B_upper.tres, a_first.res, item10.tres, item2.tres, m.v2.tres, mid.res, plain.tres, z_last.tres | RecipeDef, BuffDef, BuffDef, BuffDef, RecipeDef, RecipeDef, Resource, BuffDef | B_upper.tres, m.v2.tres, mid.res | B_upper.tres, m.v2.tres, mid.res | 是 |

作者 id：["a_first", "two.dots"]（独立 ["a_first", "two.dots"]）。子目录 sub：["inner.tres"]。
空目录：[]；缺目录：[]。

## .remap（只核枚举与重数）

文件：a.tres、a.tres.remap、b.res.remap、c.json.remap、d.tres.remap.remap。
resource_names = ["a.tres", "a.tres", "b.res"]（独立 ["a.tres", "a.tres", "b.res"]），重复 ["a.tres"]；ids_in = []。

## 真实目录（只读）

| 目录 | 个数 | 枚举一致 | 装载顺序一致 | 类型 | 筛选 | 筛后一致 | 筛掉 |
|---|---:|---|---|---|---|---|---:|
| res://data/forge | 3 | 是 | 是 | {"ForgeTable":3} | （不筛） | 是 | — |
| res://data/recipes | 33 | 是 | 是 | {"RecipeDef":33} | RecipeDef | 是 | 0 |
| res://data/smith_recipes | 35 | 是 | 是 | {"SmithRecipeDef":35} | SmithRecipeDef | 是 | 0 |
| res://data/market_stalls | 6 | 是 | 是 | {"StallDef":6} | StallDef | 是 | 0 |
| res://data/factions | 8 | 是 | 是 | {"FactionDef":8} | FactionDef | 是 | 0 |
| res://data/items | 426 | 是 | 是 | {"ItemDef":426} | （不筛） | 是 | — |

| 作者目录 | id 数 | 一致 |
|---|---:|---|
| res://data/authoring/items | 426 | 是 |
| res://data/authoring/events | 56 | 是 |
| res://data/authoring/buffs | 33 | 是 |
| res://data/authoring/chapters | 5 | 是 |

真实目录与 export_presets.cfg（md5 b136cbd40a0a6833a85e6c5a1e51b51c）没被改动：是。

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对照 一致
