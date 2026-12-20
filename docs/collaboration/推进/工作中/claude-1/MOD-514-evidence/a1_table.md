# MOD-514 旧键迁入模块对照

底档：自由模式种子 5 真实开局；箱内物、暂存、携入、地图增益为【构造】。v2 对照为手工造（不走迁移代码）。

| 样例 | v1 旧键 | 升完旧键 | 保险箱 | 封存 | 各点暂存 | 携入 | 地图增益 | 迁移 vs 对照 | 再升一次 | 另存读回 |
|---|---|---|---|---|---|---|---|---|---|---|
| 全量 | safe, safe_locked, carry_in_value, node_storages, buffs.map | 无 | [[1, "shortsword"], [2, "ration"]] | [1, 2] | { "3": [[3, "shortsword"]], "7": [[4, "shortsword"]] } | 345 | [{ "id": "bleed", "left": 3 }] | 一致 | 不变 | 一致 |
| 只给锁定 | safe_locked, carry_in_value, node_storages, buffs.map | 无 | [] | [] | { "3": [[3, "shortsword"]], "7": [[4, "shortsword"]] } | 345 | [{ "id": "bleed", "left": 3 }] | 一致 | 不变 | 一致 |
| 只给库存 | safe, carry_in_value, node_storages, buffs.map | 无 | [[1, "shortsword"], [2, "ration"]] | [] | { "3": [[3, "shortsword"]], "7": [[4, "shortsword"]] } | 345 | [{ "id": "bleed", "left": 3 }] | 一致 | 不变 | 一致 |
| 空模块 |  | 无 | [] | [] | {  } | 0 | [] | 一致 | 不变 | 一致 |
| 未知字段 | safe, safe_locked, carry_in_value, node_storages, buffs.map | 无 | [[1, "shortsword"], [2, "ration"]] | [1, 2] | { "3": [[3, "shortsword"]], "7": [[4, "shortsword"]] } | 345 | [{ "id": "bleed", "left": 3 }] | 一致 | 不变 | 一致 |
| 【冲突】新旧键并存 | safe, safe_locked, carry_in_value, node_storages, buffs.map | 无 | [[1, "shortsword"], [2, "ration"]] | [1, 2] | { "3": [[3, "shortsword"]], "7": [[4, "shortsword"]] } | 345 | [{ "id": "bleed", "left": 3 }] | 一致 | 不变 | 一致 |
