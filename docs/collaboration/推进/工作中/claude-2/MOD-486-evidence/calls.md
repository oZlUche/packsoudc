# MOD-486 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 一场节点战 | `NodeEvents._battle_at` | 关着战前准备：立即 `_fight`；开着：记 `pending_battle = {node, type, content, kind, loss_cost}`（只记显式参数，没写 = -1） |
| 暂存后开战 | `NodeEvents.start_pending_battle` | 取出暂存的类型、内容、显式参数，清掉暂存，再 `_fight` |
| 取代价 | `NodeEvents.loss_cost_for` | 参数不是 -1 用参数 → 内容有 `loss_cost` 用内容 → 核心点必死（-2）→ 规则表 `NodeRules.loss_cost_of`（缺 = 0）→ 没有规则 = 1 |
| 输了 | `NodeEvents._fight` | 必死：`_defeat`（核心点 boss_lost，其余 fatal_loss），不扣；代价 > 0：先看求饶（本卡关着）→ 非猎手且已免 < 配额：已免 +1 → 否则 `vitality.spend(max(1, 代价 − 减免), battle_lost)`；之后体力为 0 就 `_defeat(vitality_depleted)`；代价 ≤ 0 且不是 -2：什么都不做 |
| 配额与减免 | `RunHooks.run_context()` → `RunContext.free_losses / loss_discount` | 本卡用自己的一份上下文挂上去；已免次数在 `NodeEvents.losses_forgiven` |
| 体力流水 | `Vitality.change` → `changed(current, max, delta, reason)` | 实际变化为 0 不发 |
| 本卡 | `core/run/mod_486/` `Mod486LossCost` | 合成出生点 + 普通 / 精英 / 核心三点的小图（仓库真敌人、free_mode 规则表副本），自己取代价、自己算扣减，与真打的体力流水、已免次数、终局信号逐场比 |
