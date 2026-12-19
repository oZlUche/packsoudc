# MOD-443 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 目标 | `CombatEffect.resolve_targets` | 己方 → [施放方]；对手 → [对手]；双方 → [施放方, 对手]（先己方后对手） |
| 批量 | `RemoveStatus.apply`（all_buffs / all_debuffs） | 对每个目标先遍历 `buffs` 收 id（跳过 `def.system`，按 `is_debuff` 分），收完再逐个 `_remove(…, 0)`；开了批量就不看 `buff_id` |
| 单项 | `RemoveStatus.apply`（buff_id） | `_remove(who, id, stacks)`，层数 ≤ 0 = 全部 |
| 拿层 | `RemoveStatus._remove` → `take` → `CombatantRuntime.remove_buff_stacks` | 系统状态返回 0；最多拿 `removable()` = 层数 − 保底；扣光才 `_drop_buff`；拿到了才发 `status_unstacked`（原因 removed） |
| 连锁 | `OnStatusRemoved` | 听剩余 0 的 `status_unstacked`；事件排队，等这次净化收完、删完才派发，新加的状态不在这次集合里 |
| 本卡 | `core/run/mod_443/` `Mod443CleanseCheck` | 开战前挂状态（自建增 / 减 / 系统状态 + 保底），开战那一下放净化；独立按生效前清单列集合，对照事件与剩余 |
