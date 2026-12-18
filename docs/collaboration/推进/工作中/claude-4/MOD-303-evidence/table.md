# MOD-303 战利品装袋需求与实际抽包

标准包池（fill_target 0.80、max_bags 3、补抽 0.50、自带 ×2.0），敌人 raider（档位见行内上限，首领不限），每行换一个随机数种子。工具：`tools/mod_303_drop_bags.gd`。

| 清单（格） | 首领 | 上限 | 物品格 | 已有包格 | 要格 | 缺口 | 候选 | 逐抽（掷数→包→容量 / 停因） | 抽到 | 原 bags_for | 下一随机值同 | 对账 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 空 | 否 | 1 | 0 | 0 | 0 | 0 | — | nothing | — | — | 是 | 无差 |
| 空 | 是 | -1 | 0 | 0 | 0 | 0 | — | nothing | — | — | 是 | 无差 |
| 1 | 否 | 1 | 1 | 0 | 2 | 2 | 9 | 0.971→herb_pouch→4/enough | herb_pouch | herb_pouch | 是 | 无差 |
| 1 | 是 | -1 | 1 | 0 | 2 | 2 | 15 | 0.299→bag_long→4/enough | bag_long | bag_long | 是 | 无差 |
| 包+恰好 | 否 | 1 | 1 | 2 | 2 | 0 | — | enough | — | — | 是 | 无差 |
| 包+恰好 | 是 | -1 | 1 | 2 | 2 | 0 | — | enough | — | — | 是 | 无差 |
| 6+6 | 否 | 1 | 12 | 0 | 15 | 15 | 9 | 0.626→sack→6/chance | sack | sack | 是 | 无差 |
| 6+6 | 是 | -1 | 12 | 0 | 15 | 15 | 15 | 0.291→bag_long→4/chance | bag_long | bag_long | 是 | 无差 |
| 4+4+4+6 | 否 | 1 | 18 | 0 | 23 | 23 | 9 | 0.958→herb_pouch→4/续 0.237；0.724→belt_potion→7/续 0.010；0.263→bag_long→11/max_bags | herb_pouch,belt_potion,bag_long | herb_pouch,belt_potion,bag_long | 是 | 无差 |
| 4+4+4+6 | 是 | -1 | 18 | 0 | 23 | 23 | 15 | 0.292→bag_long→4/chance | bag_long | bag_long | 是 | 无差 |
| 6×5 | 否 | 1 | 30 | 0 | 38 | 38 | 9 | 0.729→belt_potion→3/续 0.128；0.225→bag_long→7/chance | belt_potion,bag_long | belt_potion,bag_long | 是 | 无差 |
| 6×5 | 是 | -1 | 30 | 0 | 38 | 38 | 15 | 0.633→belt_potion→3/续 0.163；0.399→bag_leather→12/续 0.206；0.919→studded_satchel→16/max_bags | belt_potion,bag_leather,studded_satchel | belt_potion,bag_leather,studded_satchel | 是 | 无差 |
