# MOD-274 守卫候选与布点对照

自由模式 + 进阶十二，真实敌人库与物品库。原因：空 = 候选。工具：`tools/mod_274_guard_path.gd`。

## 种子 1（池 standard_ruins，出生点 [1, 6, 11]，首领 [0]）

开局原 place_guard 挑 **46**；本服务副本挑 **46**；重布 成功；对账 无差；图与开局 一字相同。

| 精英 | 敌人 | 属性 | 原因 | 联动 | 增援 | 去掉后可达（出生点: 首领） |
| --- | --- | --- | --- | --- | --- | --- |
| 26 | marksman | — | 候选 | rally_horn | guard_horn | { 1: [0], 6: [0], 11: [0] } |
| 35 | witch_doctor | — | 候选 | rally_horn | guard_horn | { 1: [0], 6: [0], 11: [0] } |
| 46 | warden | — | 候选 | rally_horn | guard_horn | { 1: [0], 6: [0], 11: [0] } |

## 种子 2（池 standard_ruins，出生点 [1, 4, 7]，首领 [0]）

开局原 place_guard 挑 **27**；本服务副本挑 **27**；重布 成功；对账 无差；图与开局 一字相同。

| 精英 | 敌人 | 属性 | 原因 | 联动 | 增援 | 去掉后可达（出生点: 首领） |
| --- | --- | --- | --- | --- | --- | --- |
| 27 | berserker | — | 候选 | rally_horn | guard_horn | { 1: [0], 4: [0], 7: [0] } |
| 41 | lightning_spirit | — | 候选 | rally_horn | guard_horn | { 1: [0], 4: [0], 7: [0] } |

## 种子 3（池 standard_ruins，出生点 [1, 2, 7]，首领 [0]）

开局原 place_guard 挑 **28**；本服务副本挑 **28**；重布 成功；对账 无差；图与开局 一字相同。

| 精英 | 敌人 | 属性 | 原因 | 联动 | 增援 | 去掉后可达（出生点: 首领） |
| --- | --- | --- | --- | --- | --- | --- |
| 9 | pit_viper | poison | 候选 | beast_king_pact | guard_pact_poison | { 1: [0], 2: [0], 7: [0] } |
| 18 | pit_viper | poison | 候选 | beast_king_pact | guard_pact_poison | { 1: [0], 2: [0], 7: [0] } |
| 28 | cave_bear | — | 候选 | rally_horn | guard_horn | { 1: [0], 2: [0], 7: [0] } |
| 39 | shield_wall | — | 候选 | rally_horn | guard_horn | { 1: [0], 2: [0], 7: [0] } |

## 种子 4（池 standard_ruins，出生点 [3, 7, 9]，首领 [0]）

开局原 place_guard 挑 **37**；本服务副本挑 **37**；重布 成功；对账 无差；图与开局 一字相同。

| 精英 | 敌人 | 属性 | 原因 | 联动 | 增援 | 去掉后可达（出生点: 首领） |
| --- | --- | --- | --- | --- | --- | --- |
| 13 | apprentice_mage | — | not_bypassable | rally_horn | guard_horn | { 3: [], 7: [0], 9: [0] } |
| 37 | magus | — | 候选 | rally_horn | guard_horn | { 3: [0], 7: [0], 9: [0] } |

