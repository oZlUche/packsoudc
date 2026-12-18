# MOD-298 魔晶石滚品与次数逐件对照表

命令：`godot --headless --path . --script res://tools/mod_298_crystal_explain.gd -- --table`（退出 0）。真物品库；真库里没有魔晶石的赐福版，同家族也全是 1×2，所以「已赐福」和「形状不同」两组在另起的物品库里造了 fire_crystal_mod298（blessed_of = fire_crystal）和 fire_crystal_dot298（火家族、1×1）。「= 原函数」= 同种子 EnemyPlacer.roll_crystals（敌人）或 CrystalRoll.reroll_ids + roll_charges_of（搜索派生流）的结果和之后的下一个随机值一样。

| 组 | 位 | 原物品 | 判断 | 候选 | 挑到 | 结果 | 满 | 抽到 | = 原函数 |
|---|---|---|---|---|---|---|---|---|---|
| 敌人 · 无上限 | 0 | fire_crystal | 换品 | fire_crystal,fire_crystal_high,fire_crystal_low | fire_crystal | fire_crystal | 27 | 1 | 是 |
| 敌人 · 无上限 | 1 | ice_crystal_low | 换品 | ice_crystal,ice_crystal_high,ice_crystal_low | ice_crystal_high | ice_crystal_high | 27 | 5 | 是 |
| 敌人 · 无上限 | 2 | fire_crystal | 换品 | fire_crystal,fire_crystal_high,fire_crystal_low | fire_crystal | fire_crystal | 27 | 24 | 是 |
| 敌人 · 无上限 | 3 | quartz_cluster | no_family | — | quartz_cluster | quartz_cluster | 27 | 20 | 是 |
| 敌人 · 无上限 | 4 | raw_amber | no_family | — | raw_amber | raw_amber | 27 | 24 | 是 |
| 敌人 · 无上限 | 5 | heart_of_guoguo | no_wear | — | heart_of_guoguo | heart_of_guoguo | — | — | 是 |
| 敌人 · 无上限 | 6 | knife | not_crystal | — | knife | knife | — | — | 是 |
| 敌人 · 无上限 | 7 | no_such_item_298 | not_found | — | no_such_item_298 | no_such_item_298 | — | — | 是 |
| 敌人 · 上限 3 | 0 | fire_crystal | 换品 | fire_crystal,fire_crystal_low | fire_crystal | fire_crystal | 27 | 22 | 是 |
| 敌人 · 上限 3 | 1 | ice_crystal_low | 换品 | ice_crystal,ice_crystal_low | ice_crystal | ice_crystal | 27 | 21 | 是 |
| 敌人 · 上限 3 | 2 | fire_crystal | 换品 | fire_crystal,fire_crystal_low | fire_crystal_low | fire_crystal_low | 27 | 8 | 是 |
| 敌人 · 上限 1（全滤） | 0 | fire_crystal | capped_empty | — | fire_crystal | fire_crystal | 27 | 4 | 是 |
| 敌人 · 上限 1（全滤） | 1 | ice_crystal_low | capped_empty | — | ice_crystal_low | ice_crystal_low | 27 | 10 | 是 |
| 敌人 · 写死火 | 0 | fire_crystal | 写死 | — | fire_crystal | fire_crystal | 27 | 13 | 是 |
| 敌人 · 写死火 | 1 | ice_crystal_low | 换品 | ice_crystal,ice_crystal_high,ice_crystal_low | ice_crystal | ice_crystal | 27 | 25 | 是 |
| 敌人 · 写死火 | 2 | fire_crystal | 写死 | — | fire_crystal | fire_crystal | 27 | 15 | 是 |
| 造 · 赐福 + 异形（种子 1） | 0 | fire_crystal_mod298 | blessed | — | fire_crystal_mod298 | fire_crystal_mod298 | 27 | 7 | 是 |
| 造 · 赐福 + 异形（种子 1） | 1 | fire_crystal | 换品 | fire_crystal,fire_crystal_dot298,fire_crystal_high,fire_crystal_low | fire_crystal | fire_crystal | 27 | 5 | 是 |
| 造 · 赐福 + 异形（种子 1） | 2 | fire_crystal | 换品 | fire_crystal,fire_crystal_dot298,fire_crystal_high,fire_crystal_low | fire_crystal | fire_crystal | 27 | 10 | 是 |
| 造 · 赐福 + 异形（种子 3） | 0 | fire_crystal_mod298 | blessed | — | fire_crystal_mod298 | fire_crystal_mod298 | 27 | 4 | 是 |
| 造 · 赐福 + 异形（种子 3） | 1 | fire_crystal | 换品 | fire_crystal,fire_crystal_dot298,fire_crystal_high,fire_crystal_low | fire_crystal_high | fire_crystal_high | 27 | 13 | 是 |
| 造 · 赐福 + 异形（种子 3） | 2 | fire_crystal | 换品 | fire_crystal,fire_crystal_dot298,fire_crystal_high,fire_crystal_low | fire_crystal_dot298（形状不同，不换） | fire_crystal | 27 | 9 | 是 |
| 搜索 · 派生流 | 0 | fire_crystal | 换品 | fire_crystal,fire_crystal_high,fire_crystal_low | fire_crystal_high | fire_crystal_high | 27 | 12 | 是 |
| 搜索 · 派生流 | 1 | ice_crystal_high | 换品 | ice_crystal,ice_crystal_high,ice_crystal_low | ice_crystal_high | ice_crystal_high | 27 | 16 | 是 |
| 搜索 · 派生流 | 2 | quartz_cluster | no_family | — | quartz_cluster | quartz_cluster | 27 | 4 | 是 |
| 搜索 · 派生流 | 3 | heart_of_guoguo | no_wear | — | heart_of_guoguo | heart_of_guoguo | — | — | 是 |
| 搜索 · 派生流 | 4 | knife | not_crystal | — | knife | knife | — | — | 是 |

| 读回 | 记录 | 满 | 得 | 夹回 |
|---|---|---|---|---|
| fire_crystal | 缺（= 商店满货） | 27 | 27 | 否 |
| fire_crystal | 12 | 27 | 12 | 否 |
| fire_crystal | 99 | 27 | 27 | 是 |
| fire_crystal | -4 | 27 | 0 | 是 |
| fire_crystal | 5.0 | 27 | 5 | 否 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对原函数 一致
