# MOD-133 背包口粮预览、食用与计时（free_mode；本层预览 → 确认 vs 原入口直接吃）

## 调用点

- look：InventoryPanel eat button / item tooltip: Mod133Ration.look(run, uid) before eating (bag, mult, steps, stats, weight after)
- eat：the eat button on confirm: Mod133Run.eat(rid, ticket) instead of FoodModule.eat(inst) directly
- active：buff bar / map status card: Mod133Ration.active(run) (read-only entries + compiled view; ticking stays on RunState.stepped)
- save：run save: to_dict under key mod133 next to modules.food; load via Mod133Run.attach(run, saved)

## 预览与原入口

| 情形 | 序号（预览前后） | 包 / 倍率 | 预计步数 | 预计属性 / 回血 | 负重 前 → 后 | 确认 | 原入口同局同序号的条目一致 |
|---|---|---|---|---|---|---|---|
| 口粮（散放） | 0 → 0 | bag_leather ×1.0 | 7 | max_stamina 80.0 regen_stamina 4.0；回血 [0.0, 0.0] | 1 → 0 | 吃了 | 是 |
| 口粮（药草囊） | 0 → 0 | herb_pouch ×1.25 | 7 | max_stamina 100.0 regen_stamina 5.0；回血 [0.0, 0.0] | 1 → 0 | 吃了 | 是 |
| 水果（野莓） | 0 → 0 | bag_leather ×1.0 | 4 | —；回血 [1.0, 0.0] | 1 → 0 | 吃了 | 是 |

## 其余情形

| 情形 | 结果 |
|---|---|
| 同名换件后确认 | stale；换上的 3 还在；序号 0 |
| 同号吃两次 | 第一次 吃了（7 步），第二次 回放；序号 1、生效 1 份 |
| 逐步计时 | 7（编译 max_stamina 80.0 regen_stamina 4.0） → 6（编译 max_stamina 80.0 regen_stamina 4.0） → 5（编译 max_stamina 80.0 regen_stamina 4.0） → 4（编译 max_stamina 80.0 regen_stamina 4.0） → 3（编译 max_stamina 80.0 regen_stamina 4.0） → 2（编译 max_stamina 80.0 regen_stamina 4.0） → 1（编译 max_stamina 80.0 regen_stamina 4.0） → 到期：0 份（编译 —） |
| 单停营地餐食 | 餐食模块 无；口粮 吃了 |
| 关进食 | 预览 no_food；确认 no_food；口粮 还在 |
