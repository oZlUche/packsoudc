# MOD-417 规则构件引用还原与复制隔离

## 库里每一件（改一份实例的第一个数值字段后导出）

| id | 基类 | 类 | 两份 / 库共用 | 子资源 | 改的字段 | 导出 | 读回值 | 改动丢失 | 另一份 / 库不变 | 去标记后导出 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| always | Cadence | Always | 无 | 0 | （无数值字段） | `@always` | — | 否 | 是 | `{"type":"always"}` |
| apply_status_bleed | CombatEffect | ApplyStatus | 无 | 5 | stacks 1→8 | `@apply_status_bleed` | 1 | 是 | 是 | `{"buff":"bleed","stacks":8,"type":"apply_status"}` |
| apply_status_chill | CombatEffect | ApplyStatus | 无 | 1 | stacks 1→8 | `@apply_status_chill` | 1 | 是 | 是 | `{"buff":"chill","stacks":8,"type":"apply_status"}` |
| apply_status_numb | CombatEffect | ApplyStatus | 无 | 1 | stacks 1→8 | `@apply_status_numb` | 1 | 是 | 是 | `{"buff":"numb","stacks":8,"type":"apply_status"}` |
| apply_status_poison | CombatEffect | ApplyStatus | 无 | 5 | stacks 1→8 | `@apply_status_poison` | 1 | 是 | 是 | `{"buff":"poison","stacks":8,"type":"apply_status"}` |
| apply_status_scorch | CombatEffect | ApplyStatus | 无 | 5 | stacks 1→8 | `@apply_status_scorch` | 1 | 是 | 是 | `{"buff":"scorch","stacks":8,"type":"apply_status"}` |
| cooldown_0_8s | Cadence | CooldownCadence | 无 | 0 | seconds 0.8→1.05 | `@cooldown_0_8s` | 0.8 | 是 | 是 | `{"seconds":1.05,"type":"cooldown"}` |
| cooldown_1s | Cadence | CooldownCadence | 无 | 0 | seconds 1.0→1.25 | `@cooldown_1s` | 1.0 | 是 | 是 | `{"seconds":1.25,"type":"cooldown"}` |
| cooldown_2s | Cadence | CooldownCadence | 无 | 0 | seconds 2.0→2.25 | `@cooldown_2s` | 2.0 | 是 | 是 | `{"seconds":2.25,"type":"cooldown"}` |
| deal_damage | CombatEffect | DealDamage | 无 | 0 | amount 0.0→0.25 | `@deal_damage` | 0.0 | 是 | 是 | `{"amount":0.25,"type":"deal_damage"}` |
| on_battle_start | Trigger | OnBattleStart | 无 | 0 | （无数值字段） | `@on_battle_start` | — | 否 | 是 | `{"type":"on_battle_start"}` |
| on_item_fired | Trigger | OnItemFired | 无 | 0 | （无数值字段） | `@on_item_fired` | — | 否 | 是 | `{"type":"on_item_fired"}` |
| on_resource_below_40 | Trigger | OnResourceBelow | 无 | 0 | percent 40→47 | `@on_resource_below_40` | 40 | 是 | 是 | `{"percent":47,"type":"on_resource_below"}` |
| on_schedule | Trigger | OnSchedule | 无 | 0 | （无数值字段） | `@on_schedule` | — | 否 | 是 | `{"type":"on_schedule"}` |
| on_status_applied_bleed | Trigger | OnStatusApplied | 无 | 0 | （无数值字段） | `@on_status_applied_bleed` | — | 否 | 是 | `{"buff_id":"bleed","type":"on_status_applied"}` |
| resource_5 | Cost | ResourceCost | 无 | 0 | amount 5.0→5.25 | `@resource_5` | 5.0 | 是 | 是 | `{"amount":5.25,"type":"resource"}` |
| resource_6 | Cost | ResourceCost | 无 | 0 | amount 6.0→6.25 | `@resource_6` | 6.0 | 是 | 是 | `{"amount":6.25,"type":"resource"}` |
| uses_1 | Cost | UsesCost | 无 | 0 | max_uses 1→8 | `@uses_1` | 1 | 是 | 是 | `{"max_uses":8,"type":"uses"}` |

## 边界

- 标记指向库里没有的件：导出 `{"seconds":1.0,"type":"cooldown"}`
- 效果实例放进扳机位：导出 `@apply_status_bleed`；读回按扳机要 → 原导入器拒绝（错类别）
- 空库：parts_for(Cadence) 0 件、查标记 无、导出 `{"seconds":1.0,"type":"cooldown"}`；reset 后库 18 件
- reset 重读：引擎资源缓存给回同一个对象；实例导出 `@cooldown_1s`，值与库一致 是
- 按类别查询顺序：Cadence → cooldown_2s, cooldown_0_8s, cooldown_1s, always（不是字母序）；Effect / 空名 → 0 / 0 件

## 真实道具往返

- hand_axe：读入 无错；带标记 combat.rules[0].trigger=@on_schedule, combat.rules[0].effects[0]=@deal_damage, combat.rules[0].effects[1]=@apply_status_bleed；原文引用 @on_schedule, @deal_damage, @apply_status_bleed → 导出 @on_schedule, @deal_damage, @apply_status_bleed；再读一致 是
- bonecrusher_maul：读入 无错；带标记 combat.rules[0].trigger=@on_schedule；原文引用 @on_schedule → 导出 @on_schedule；再读一致 是
