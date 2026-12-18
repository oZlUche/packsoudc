# MOD-132 篝火烤肉预览与确认（free_mode；本层预览 → 确认 vs 原入口直接烤）

## 调用点

- look：InventoryPanel roast / roast-all buttons at a rest node: show Mod132Roast.look before acting (fire, raw UIDs, skipped + why, product, landing)
- roast：the same buttons on confirm: Mod132Run.roast(rid, ticket) instead of calling Roast.roast_on_board / roast_all_on_board directly
- save：run save: to_dict under key mod132 next to the run; load via Mod132Run.attach(run, saved)

## 预览、确认与原入口

| 情形 | 预览（UID 计数前后） | 确认回执 | 原入口烤后棋盘一致 |
|---|---|---|---|
| 单件 | 2 toad_leg → roast_meat_0（origin）（4 → 4） | 2 → 4 roast_meat_0（origin） | 是 |
| 三件整包 + 一件杂物 | 2 toad_leg → roast_meat_0（origin）；4 meat_scrap → roast_meat_0（origin）；6 fowl_wing → roast_meat_0（origin）（10 → 10） | 2 → 10 roast_meat_0（origin）；4 → 11 roast_meat_0（origin）；6 → 12 roast_meat_0（origin） | 是 |

## 其余情形

| 情形 | 结果 |
|---|---|
| 同名替换后确认 | stale；换上的 3 还在 |
| 同号确认两次 | 第一次 3 → 4 roast_meat_0（origin），第二次 回放 |
| 离开篝火 | 预览 not_at_fire；旧凭据 stale |
| 缺产物定义 | 5 跳过：no_product |
| 关烤制 | 预览 off；生肉能吃 false（开着 false） |
| 再重开 | 预览 可烤 |
| 关进食 | 进食模块 无；烤 2 → 3 roast_meat_0（origin） |
