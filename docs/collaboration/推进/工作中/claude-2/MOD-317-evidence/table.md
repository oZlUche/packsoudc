# MOD-317 信仰关闭时掉落与精英宝箱的过滤对照表

命令：`godot --headless --path . --script res://tools/mod_317_faith_filter.gd -- --table`（退出 0）。真一局 free_mode（布鲁图斯），同种子开两局，一局关信仰（`RunState.faith_enabled` 与 `NodeEvents.faith_enabled` 同为 false）、一局开。输入固定为赐福替换之后的一份：普通掉落 thorn_seed（信物）、knife、shortsword_brute（派生赐福版）、knife、no_such_item_317（缺定义），珍宝 blessed_longbow（手写赐福道具）、tibia_violence（信物），额外奖励 thorn_seed。「= 原函数」= 与 `NodeEvents._strip_faith` / `_faith_ok` 同输入结果一样。

| 处 | 位 | 物品 | 有定义 | 归神 | 赐福版 | 关信仰去向 | 落位 | 开信仰 |
|---|---|---|---|---|---|---|---|---|
| dropped | 0 | thorn_seed | 是 | 是（faith:nature） | 否 | removed | — | 留 |
| dropped | 1 | knife | 是 | 否 | 否 | kept | 0 | 留 |
| dropped | 2 | shortsword_brute | 是 | 是（faith:brute） | 是 | removed | — | 留 |
| dropped | 3 | knife | 是 | 否 | 否 | kept | 1 | 留 |
| dropped | 4 | no_such_item_317 | 否 | 否 | 否 | kept_missing | 2 | 留 |
| treasure | 0 | blessed_longbow | 是 | 是（faith:hunt） | 否 | removed | — | 留 |
| treasure | 1 | tibia_violence | 是 | 是（faith:brute） | 否 | removed | — | 留 |
| bounty | 0 | thorn_seed | 是 | 是（faith:nature） | 否 | removed | — | 留 |

尸体（直接掉落的实际去向）：关信仰 [&"knife", &"knife"]；开信仰 [&"thorn_seed", &"knife", &"shortsword_brute", &"knife", &"tibia_violence", &"blessed_longbow"]。

| 宝箱两件 | 关信仰 | 开信仰 | = 原函数 |
|---|---|---|---|
| thorn_seed / shortsword_brute | 空 / 空 | thorn_seed / shortsword_brute | 是 |
| knife / tibia_violence | knife / 空 | knife / tibia_violence | 是 |
| blessed_longbow / — | 空 / 空 | blessed_longbow / — | 是 |
| no_such_item_317 / knife | no_such_item_317 / knife | no_such_item_317 / knife | 是 |

开箱（必出 thorn_seed、多给 shortsword_brute）：关信仰 [&"oak_log"]；开信仰 [&"oak_log", &"thorn_seed", &"shortsword_brute"]；随机那几件一样：是。

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对原函数 一致
