# MOD-421 作者配置与运行资产的差异定位

## 正式目录（只读）

| 种类 | 份数 | 原检查条数 | 本模块问题份数 | 多处差异份数 | 近似放过份数 |
| --- | --- | --- | --- | --- | --- |
| tags | 55 | 0 | 0 | 0 | 0 |
| damage_types | 8 | 0 | 0 | 0 | 0 |
| belt_skills | 4 | 0 | 0 | 0 | 0 |
| faiths | 7 | 0 | 0 | 0 | 0 |
| buffs | 33 | 0 | 0 | 0 | 0 |
| reactions | 10 | 0 | 0 | 0 | 0 |
| rule_parts | 18 | 0 | 0 | 0 | 0 |
| run_buffs | 231 | 0 | 0 | 0 | 0 |
| forge | 3 | 0 | 0 | 0 | 0 |
| items | 426 | 0 | 0 | 0 | 0 |
| recipes | 33 | 0 | 0 | 0 | 0 |
| smith_recipes | 35 | 0 | 0 | 0 | 0 |
| loadouts | 12 | 0 | 0 | 0 | 0 |
| characters | 3 | 0 | 0 | 0 | 0 |
| difficulties | 13 | 0 | 0 | 0 | 0 |
| reward_pools | 11 | 0 | 0 | 0 | 0 |
| events | 56 | 0 | 0 | 0 | 0 |
| enemies | 54 | 0 | 0 | 0 | 0 |
| enemy_pools | 3 | 0 | 0 | 0 | 0 |
| hunters | 2 | 0 | 0 | 0 | 0 |
| barks | 56 | 0 | 0 | 0 | 0 |
| drop_rules | 3 | 0 | 0 | 0 | 0 |
| carry_rules | 1 | 0 | 0 | 0 | 0 |
| bag_pools | 1 | 0 | 0 | 0 | 0 |
| encumbrance_rules | 1 | 0 | 0 | 0 | 0 |
| node_rules | 3 | 0 | 0 | 0 | 0 |
| economy_rules | 3 | 0 | 0 | 0 | 0 |
| meta_rules | 1 | 0 | 0 | 0 | 0 |
| base_rules | 5 | 0 | 0 | 0 | 0 |
| market_stalls | 6 | 0 | 0 | 0 | 0 |
| chest_skins | 5 | 0 | 0 | 0 | 0 |
| chapters | 5 | 0 | 0 | 0 | 1 |
| achievements | 7 | 0 | 0 | 0 | 0 |
| techs | 18 | 0 | 0 | 0 | 0 |
| help_pages | 60 | 0 | 0 | 0 | 0 |
| npcs | 4 | 0 | 0 | 0 | 0 |
| factions | 8 | 0 | 0 | 0 | 0 |
| commissions | 30 | 0 | 0 | 0 | 0 |

共 1234 份。

- 近似放过：chapters/free_mode map_source.generator_config.routes[2].risk_band[0]：JSON 0.80000000000000004，导出 0.79999999999999993
- 近似放过：chapters/free_mode map_source.generator_config.routes[2].reward_band[0]：JSON 0.80000000000000004，导出 0.79999999999999993

## 双向清单（临时副本 damage_types，加一份只有 JSON、一份只有资产）

| id | JSON | 资产 | 结论 |
| --- | --- | --- | --- |
| fire | 有 | 有 | same |
| ice | 有 | 有 | same |
| mod421_extra | 有 | 无 | missing_asset |
| mod421_orphan | 无 | 有 | orphan |

## 场景（临时副本）

| 场景 | 原检查结论 | 原检查首差 | 全部差异（路径：JSON 值 → 导出值，种类） | 首差一致 | 文本一致 |
| --- | --- | --- | --- | --- | --- |
| 键序变化（JSON 键倒写） | same | — | — | 是 | 否 |
| 对象数组前两件对调 | differ | "entries[0].bag：JSON 是 \"bag_long\"，资产是 \"bag_small\"" | `entries[0].bag`："bag_long" → "bag_small"（value）<br>`entries[0].weight`：4.0 → 6.0（value）<br>`entries[1].bag`："bag_small" → "bag_long"（value）<br>`entries[1].weight`：6.0 → 4.0（value） | 是 | 否 |
| 对象数组删中间一件 | differ | "entries 件数不同（JSON 14，资产 15）" | `entries`：14 → 15（size，首个差异下标 2）<br>`entries[2].bag`："sack" → "bag_leather"（value）<br>`entries[2].weight`：4.0 → 6.0（value）<br>`entries[3].bag`："belt_potion" → "sack"（value）<br>`entries[3].weight`：2.0 → 4.0（value）<br>`entries[4].bag`："fanny_pack" → "belt_potion"（value）<br>`entries[5].bag`："quiver" → "fanny_pack"（value）<br>`entries[5].weight`：1.5 → 2.0（value）<br>`entries[6].bag`："tool_roll" → "quiver"（value）<br>`entries[7].bag`："herb_pouch" → "tool_roll"（value）<br>`entries[7].weight`：2.0 → 1.5（value）<br>`entries[8].bag`："studded_satchel" → "herb_pouch"（value）<br>`entries[8].weight`：（无） → 2.0（asset_only）<br>`entries[9].bag`："rune_pouch" → "studded_satchel"（value）<br>`entries[9].weight`：0.15 → （无）（json_only）<br>`entries[10].bag`："etched_rune_bag" → "rune_pouch"（value）<br>`entries[10].weight`：0.8 → 0.15（value）<br>`entries[11].bag`："hunting_bag" → "etched_rune_bag"（value）<br>`entries[11].weight`：（无） → 0.8（asset_only）<br>`entries[12].bag`："treasure_satchel" → "hunting_bag"（value）<br>`entries[12].weight`：0.4 → （无）（json_only）<br>`entries[13].bag`："war_pack" → "treasure_satchel"（value）<br>`entries[13].weight`：0.15 → 0.4（value） | 是 | 否 |
| 字符串数组少末件 | differ | "items 件数不同（JSON 5，资产 6）" | `items`：5 → 6（size，首个差异下标 5） | 是 | 否 |
| JSON 显式写默认值 | differ | "difficulty_bonus 只在 JSON 里有（值 0.05）" | `difficulty_bonus`：0.05 → （无）（json_only） | 是 | 否 |
| 资产改回默认值 | differ | "treasure_chance 只在 JSON 里有（值 0.0）" | `treasure_chance`：0.0 → （无）（json_only） | 是 | 否 |
| 资产三处改动 | differ | "display_name：JSON 是 \"标准包池\"，资产是 \"mod421\"" | `display_name`："标准包池" → "mod421"（value）<br>`entries`：15 → 14（size，首个差异下标 3）<br>`entries[3].weight`：4.0 → 9.0（value）<br>`entries[5].bag`："fanny_pack" → "quiver"（value）<br>`entries[5].weight`：2.0 → 1.5（value）<br>`entries[6].bag`："quiver" → "tool_roll"（value）<br>`entries[7].bag`："tool_roll" → "herb_pouch"（value）<br>`entries[7].weight`：1.5 → 2.0（value）<br>`entries[8].bag`："herb_pouch" → "studded_satchel"（value）<br>`entries[8].weight`：2.0 → （无）（json_only）<br>`entries[9].bag`："studded_satchel" → "rune_pouch"（value）<br>`entries[9].weight`：（无） → 0.15（asset_only）<br>`entries[10].bag`："rune_pouch" → "etched_rune_bag"（value）<br>`entries[10].weight`：0.15 → 0.8（value）<br>`entries[11].bag`："etched_rune_bag" → "hunting_bag"（value）<br>`entries[11].weight`：0.8 → （无）（json_only）<br>`entries[12].bag`："hunting_bag" → "treasure_satchel"（value）<br>`entries[12].weight`：（无） → 0.4（asset_only）<br>`entries[13].bag`："treasure_satchel" → "war_pack"（value）<br>`entries[13].weight`：0.4 → 0.15（value） | 是 | 否 |
| 数写成字符串 | differ | "entries[0].weight：JSON 是 \"6.0\"，资产是 6.0" | `entries[0].weight`："6.0" → 6.0（type） | 是 | 否 |
| 数差 1e-5 以内 | same | — | `entries[0].weight`：6.00001 → 6.0（approx） | 是 | 否 |
| 大整数差 1（补件） | same | — | `entries[0].weight`：1000001.0 → 1000000.0（int_approx） | 是 | 否 |
| JSON 不是对象 | parse_fail | — | — | 是 | 否 |
| 资产文件不在 | load_fail | — | — | 是 | 否 |
| 语法坏：JSON | parse_fail | — | — | — | — |
| 语法坏：资产 | load_fail | — | — | — | — |

资产改回默认值前 treasure_chance = 0.0。
