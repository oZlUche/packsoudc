# MOD-129 对照表

`godot --headless --path . --script res://tools/mod_129_forge_credit.gd -- --table` → 退出 0（Godot 4.7.1）

每行新建真 GameFlow（free_mode，真配方 smith_shortsword / smith_warhammer），照 Commissions.take 接下「照抄也要做得出」（society_copy_recipe，选定 smith_shortsword，一步、一件）。第一行是原 GameFlow.forge 对照；委托列为最后状态。

| 情形 | 逐步 | 委托 | 扣钱 | 短剑 |
|---|---|---|---|---|
| 原 GameFlow.forge（对照） | shortsword：成 | ready · 进度 1 · 来源键 1 | 40 | 1 |
| 本卡：指定配方 | shortsword，记 1 行 | ready · 进度 1 · 来源键 1 | 40 | 1 |
| 非目标配方、再同配方两件 | warhammer，记 0 行 → shortsword，记 1 行 → shortsword，记 0 行 | ready · 进度 1 · 来源键 1 | 130 | 2 |
| 关委托锻造、重开再造 | 关：shortsword，记 0 行 → 开：shortsword，记 1 行 | ready · 进度 1 · 来源键 1 | 80 | 2 |
| 失败重试 | 缺料：素材不够 → 补料重试：shortsword，记 1 行 | ready · 进度 1 · 来源键 1 | 40 | 1 |
| 已造未写、同号重试 | 已造未写 → 重试：重放并写盘 | ready · 进度 1 · 来源键 1 | 40 | 1 |
| 读回后回放 | 造一件 → 读回 → 同号：重放 | ready · 进度 1 · 来源键 1 | 40 | 1 |

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变
