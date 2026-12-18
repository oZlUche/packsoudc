# MOD-135 拖拽合成悬停预览与放手确认（free_mode + war_pack；本层预览 → 确认 vs 原入口直接合）

## 调用点

- hover：InventoryPanel drag over a partner (board or ground): Mod135Fusion.look(run, a, b) for the hammer mark / result card only; move == normal -> plain placement
- drop：release on the partner after the confirm window: Mod135Run.drop(rid, ticket) instead of CraftingModule.fuse(a, b, expect); refused -> plain placement, nothing consumed
- save：run save: to_dict under key mod135; load via Mod135Run.attach(run, saved)

## 预览、确认与原入口

| 来源（手上 → 被压） | 成品 | 预计落点（UID 计数前后） | 确认回执 | 原入口合后状态一致 |
|---|---|---|---|---|
| 盘 → 盘 | twin_blades | 棋盘 [0, 0] 朝向 0（freed_both）（6 → 6） | 合了（事件 1 次） | 是 |
| 地 → 盘 | quenched_dagger | 棋盘 [0, 0] 朝向 0（freed）（6 → 6） | 合了（事件 1 次） | 是 |
| 盘 → 地 | quenched_dagger | 地上第 0 位（6 → 6） | 合了（事件 1 次） | 是 |
| 地 → 地 | quenched_dagger | 地上第 0 位（6 → 6） | 合了（事件 1 次） | 是 |

## 其余情形

| 情形 | 结果 |
|---|---|
| 自己压自己 | same，放手 = normal |
| 同一把刀同时预览两处，先合一处 | 另一处 stale、放手 = normal；磨刀石 还在 |
| 拖动中被压那件换成同名另一件 | stale；两件 都在 |
| 同号放手两次 | 第一次 合了，第二次 回放 |
| 开局关合成 | 预览 off，放手 = normal；普通移动 照常 |
