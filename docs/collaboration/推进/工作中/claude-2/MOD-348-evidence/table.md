# MOD-348 对照表

`godot --headless --path . --script res://tools/mod_348_scenario_audit.gd -- --table`（物品库 = ItemDatabase.load_dir() 独立一份；最小样例 = 无需包的 8x6，club + light_crossbow + sealed_wine_jar，picked 前两件）

## 正式木桩表（res://data/authoring/calibration/archetypes.json，108 份）

| allow_dropped | 合法 | 挡住 | 放过丢件后过 | 通过 | 原 legal / illegal | 表不变 |
|---|---:|---:|---:|---:|---|---|
| 关 | 107 | 1 | 0 | 107 | 107 / 1 | 是 |
| 开 | 107 | 0 | 1 | 108 | 107 / 1 | 是 |

| 木桩 | 问题 | 关：挡 | 开：挡 | 开：放过原因 |
|---|---|---|---|---|
| burst/2/1 | core_missing:bonesteel_spear，dropped:bonesteel_spear | core_missing:bonesteel_spear，dropped:bonesteel_spear | — | core_missing:bonesteel_spear=dropped_core，dropped:bonesteel_spear=dropped |

## 最小样例

| 情形 | 原 problems | 本表 | 摆放细节 | 关：挡 | 开：挡 |
|---|---|---|---|---|---|
| 合法 | — | — | — | — | — |
| 未知件 + 重叠 | unknown_item:no_such_item | unknown_item:no_such_item，illegal_layout | 4 club:overlap | unknown_item:no_such_item，illegal_layout | unknown_item:no_such_item，illegal_layout |
| 出界 | illegal_layout | illegal_layout | 3 club:out_of_board | illegal_layout | illegal_layout |
| 要包没包 | illegal_layout | illegal_layout，illegal_layout，illegal_layout，core_missing:club，core_missing:light_crossbow | 0 club:no_bag，1 light_crossbow:no_bag，2 sealed_wine_jar:no_bag，club 0/1，light_crossbow 0/1 | illegal_layout，core_missing:club，core_missing:light_crossbow | illegal_layout，core_missing:club，core_missing:light_crossbow |
| 独一件重复 | unique_repeat:chana | unique_repeat:chana | — | unique_repeat:chana | unique_repeat:chana |
| 同名核心缺一 | core_missing:club | core_missing:club | club 1/2 | core_missing:club | core_missing:club |
| 声明丢件 + 另缺一件 | core_missing:warhammer，core_missing:longsword，dropped:warhammer | core_missing:warhammer，core_missing:longsword，dropped:warhammer | warhammer 0/1，longsword 0/1 | core_missing:warhammer，core_missing:longsword，dropped:warhammer | core_missing:longsword |
| 格子预算 = 实际 | — | — | — | — | — |
| 格子预算 = 实际 - 1 | over_budget:cells | over_budget:cells | cells 14/13 | over_budget:cells | over_budget:cells |
| 负重 = 重量 | — | — | — | — | — |
| 负重 = 重量 - 1 | overweight:6/5 | overweight:6/5 | — | overweight:6/5 | overweight:6/5 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 与原口径 一致
