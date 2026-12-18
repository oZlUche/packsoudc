# MOD-358 试玩清单与整局可见物品

清单 slice_ruins（章节 slice_ruins，角色 andreus，清单道具 19 种）；种子 1～3。「同」= 复走见过的 id 与原 walk 相同；「通过」= 无越界、无没到的点、开得了局。
原 check_static（不带预设）：无问题


| 开局入口 | 种子 | 同 | 停因 | 撤出 | 到过 | 没到（有内容的） | 越界 | 通过 |
|---|---|---|---|---|---|---|---|---|
| 不带预设 | 1 | 是 | over vitality_depleted | 否 | 7 个 | 7（poison_vial, round_shield）、8、9、10、11（bag_leather, bag_leather, round_shield, knife, salve）、12 | 0 | 否 |
| 不带预设 | 2 | 是 | over time_out | 否 | 12 个 | 12 | 0 | 否 |
| 不带预设 | 3 | 是 | over time_out | 否 | 12 个 | 12 | 0 | 否 |
| 预设 强攻（slice_offense） | 1 | 是 | over time_out | 否 | 12 个 | 12 | 0 | 否 |
| 预设 强攻（slice_offense） | 2 | 是 | over time_out | 否 | 12 个 | 12 | 0 | 否 |
| 预设 强攻（slice_offense） | 3 | 是 | over time_out | 否 | 12 个 | 12 | 0 | 否 |
| 预设 坚守（slice_defense） | 1 | 是 | over time_out | 否 | 12 个 | 12 | 0 | 否 |
| 预设 坚守（slice_defense） | 2 | 是 | over time_out | 否 | 12 个 | 12 | 0 | 否 |
| 预设 坚守（slice_defense） | 3 | 是 | over time_out | 否 | 12 个 | 12 | 0 | 否 |

## 每个 id：静态来源与沿途首处（不带预设，种子 1）

| id | 静态来源 | 首处：节点 / 动作 / 盒子 / 第几步 |
|---|---|---|
| bag_leather | 点 2 encounter、点 3 items、点 6 items、点 11 items、点 11 items | 点 0 / start / board / 0 |
| bag_small | 点 1 items | 点 1 / arrive / pending / 1 |
| bandage | 开局 starting_items、点 4 shop_stock | 点 0 / start / board / 0 |
| cleaver | 点 2 encounter | 点 2 / event / pending / 2 |
| knife | 开局 starting_items、点 1 items、点 1 guaranteed_drops、点 2 encounter、点 6 items、点 11 items | 点 0 / start / board / 0 |
| leather_armor | 点 2 search_finds、点 4 shop_stock | 点 2 / search / search / 2 |
| linen_bolt | 点 2 search_finds | 点 2 / event / search / 2 |
| poison_vial | 点 4 shop_stock、点 7 search_finds | 点 4 / arrive / shop / 4 |
| ration | 开局 starting_items、点 4 shop_stock | 点 0 / start / board / 0 |
| round_shield | 点 4 shop_stock、点 6 items、点 7 search_finds、点 11 items | 点 4 / arrive / shop / 4 |
| salve | 点 1 items、点 3 items、点 4 shop_stock、点 11 items | 点 4 / arrive / shop / 4 |
| scimitar | 点 3 items | 没见到 |
| shortsword | 点 4 shop_stock | 点 4 / arrive / shop / 4 |
| whetstone | 点 2 search_finds、点 4 shop_stock | 点 2 / event / search / 2 |
