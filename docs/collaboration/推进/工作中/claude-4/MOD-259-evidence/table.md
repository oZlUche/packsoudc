# MOD-259 独一道具再次发放前的资格

每行一局新档（free_mode 种子 7），只改刹那放在哪儿。原闸 = UniqueItems.can_give。工具：`tools/mod_259_unique_eligibility.gd`。

| 情形 | 本卡 | 原因 | 件数 | 件（身份与视图） | 原闸 | 差异 | 对账 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 哪儿都没有 | 能给 | free | 0 | — | 能给 | — | 无差 |
| 待领 | 不给 | owned | 1 | uid:1（reward_pending） | 不给 | — | 无差 |
| 仓库 | 不给 | owned | 1 | uid:1（warehouse） | 不给 | — | 无差 |
| 地上 | 不给 | owned | 1 | uid:1（ground） | 不给 | — | 无差 |
| 节点存放 | 不给 | owned | 1 | uid:1（node_store） | 不给 | — | 无差 |
| 战利品暂存 | 不给 | owned | 1 | uid:1（pending_loot） | 不给 | — | 无差 |
| 开着的店（现场 + 存档） | 不给 | owned | 1 | uid:12（shop_live+shop_save） | 不给 | — | 无差 |
| 敌人带着 + 待战那一场 | 不给 | owned | 1 | enemy:0:0（pending_battle+enemy） | 不给 | — | 无差 |
| 市场货架 | 不给 | owned | 1 | market:0（market） | 不给 | — | 无差 |
| 缺物品表：仅仓库档，市场货架上一件 | 不给 | owned | 1 | market:0（market） | 能给 | original_skips_id_only | 无差 |
| 缺物品表、也没定义 | 不给 | no_def | 1 | market:0（market） | — | — | 无差 |
