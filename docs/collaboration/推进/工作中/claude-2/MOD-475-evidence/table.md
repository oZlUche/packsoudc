
# MOD-475 规则构件四槽、合法性与编辑预览

## 导入样本（键序 = 赋值次序）

| 样本 | 键序 | 已填（固定槽序） | 类型 | filled | 首项 | root | 预览 | 只留首项的预览 | 一致 | 导入 | 登记 | 预览非空但不合法 |
|---|---|---|---|---:|---|---|---|---|---|---|---|---|
| 扳机 | trigger | trigger | on_schedule | 1 | trigger | Trigger | 自发 | 自发 | 是 | 通过 | 是 |  |
| 节奏·冷却 | cadence | cadence | cooldown | 1 | cadence | Cadence | 每 1.5 秒 | 每 1.5 秒 | 是 | 通过 | 是 |  |
| 节奏·每次 | cadence | cadence | always | 1 | cadence | Cadence | 每次都行 | 每次都行 | 是 | 通过 | 是 |  |
| 节奏·轮读 | cadence | cadence | cycle | 1 | cadence | Cadence | 每 2.0 秒 | 每 2.0 秒 | 是 | 通过 | 是 |  |
| 费用·资源 | cost | cost | resource | 1 | cost | Cost | 消耗 5 耐力 | 消耗 5 耐力 | 是 | 通过 | 是 |  |
| 费用·限次 | cost | cost | uses | 1 | cost | Cost | 每场最多 1 次 | 每场最多 1 次 | 是 | 通过 | 是 |  |
| 检查·概率 | cost | cost | chance | 1 | cost | Cost | 50% 几率 | 50% 几率 | 是 | 通过 | 是 |  |
| 检查·资源条件 | cost | cost | resource_condition | 1 | cost | Cost | 若你的生命 | 若你的生命 | 是 | 通过 | 是 |  |
| 效果 | effect | effect | deal_damage | 1 | effect | CombatEffect | 造成物理伤害 | 造成物理伤害 | 是 | 通过 | 是 |  |
| 全空 |  |  |  | 0 |  |  |  |  | 是 | 报错 | 是 |  |
| 两槽 扳机+节奏 | trigger, cadence | trigger, cadence | on_schedule, cooldown | 2 | trigger | Trigger | 自发 | 自发 | 是 | 报错 | 是 | **是** |
| 两槽 节奏+扳机（换序） | cadence, trigger | trigger, cadence | on_schedule, cooldown | 2 | trigger | Trigger | 自发 | 自发 | 是 | 报错 | 是 | **是** |
| 两槽 效果+费用 | effect, cost | cost, effect | resource, deal_damage | 2 | cost | Cost | 消耗 5 耐力 | 消耗 5 耐力 | 是 | 报错 | 是 | **是** |
| 四槽 | trigger, cadence, cost, effect | trigger, cadence, cost, effect | on_schedule, cooldown, resource, deal_damage | 4 | trigger | Trigger | 自发 | 自发 | 是 | 报错 | 是 | **是** |
| 四槽（倒序） | effect, cost, cadence, trigger | trigger, cadence, cost, effect | on_schedule, cooldown, resource, deal_damage | 4 | trigger | Trigger | 自发 | 自发 | 是 | 报错 | 是 | **是** |
| 缺 id | effect | effect | deal_damage | 1 | effect | CombatEffect | 造成物理伤害 | 造成物理伤害 | 是 | 报错 | 否 | **是** |
| 槽里放错基类 | trigger |  |  | 0 |  |  |  |  | 是 | 报错 | 是 |  |
| 槽里未知类型 | effect |  |  | 0 |  |  |  |  | 是 | 报错 | 是 |  |
| 效果多一个未知字段 | effect | effect | deal_damage | 1 | effect | CombatEffect | 造成物理伤害 | 造成物理伤害 | 是 | 报错 | 是 | **是** |
| 构件里引用构件 | trigger |  |  | 0 |  |  |  |  | 是 | 报错 | 是 |  |

诊断：
- 全空：一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 0 个）
- 两槽 扳机+节奏：一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 2 个）
- 两槽 节奏+扳机（换序）：一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 2 个）
- 两槽 效果+费用：一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 2 个）
- 四槽：一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 4 个）
- 四槽（倒序）：一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 4 个）
- 缺 id：规则构件必须有 id
- 槽里放错基类：认不得的 type 'deal_damage'（可用：on_axis_at_least, on_battle_start, on_before_damage, on_damage, on_item_fired, on_overtime, on_resource_below, on_schedule, on_stacks_at_least, on_status_applied, on_status_removed）；一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 0 个）
- 槽里未知类型：认不得的 type 'nope'（可用：apply_status, change_resource, convert_damage_type, convert_status, deal_damage, fire_enchant, fire_loaded, grant_aegis, guard_status, low_hp_empower, modify_damage, prime_next_hit, reflect_damage, remove_status, shift_axis）；一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 0 个）
- 效果多一个未知字段：未知字段（可用：target, damage_type, amount, damage_stat, per_stack, direct_override, percent_of, percent, percent_of_target, per_target_stack, pure, penetration）
- 构件里引用构件：构件里不能再引用构件（@on_schedule）；一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 0 个）

## 内存赋值次序

| 赋值次序 | 已填（固定槽序） | 首项 | root | 预览 | 一致 |
|---|---|---|---|---|---|
| trigger, effect | trigger, effect | trigger | Trigger | 自发 | 是 |
| effect, trigger | trigger, effect | trigger | Trigger | 自发 | 是 |
| cost, cadence | cadence, cost | cadence | Cadence | 每 1.5 秒 | 是 |
| cadence, cost | cadence, cost | cadence | Cadence | 每 1.5 秒 | 是 |
| effect, cost, cadence, trigger | trigger, cadence, cost, effect | trigger | Trigger | 自发 | 是 |
| trigger, cadence, cost, effect | trigger, cadence, cost, effect | trigger | Trigger | 自发 | 是 |

## 引用两槽构件 `@two`（节奏 + 扳机，导入报错但已登记）

- 放进 trigger：通过，得到 on_schedule
- 放进 cadence：报错（规则构件 '@two' 是 Trigger，这里要的是 Cadence）

## 预览相同、数据不同

- 伤害 3 / 伤害 9：「造成物理伤害」/「造成物理伤害」，都合法 是
- 冷却 2 秒 / 轮读 总 2 秒 单次 0.5 秒：「每 2.0 秒」/「每 2.0 秒」，都合法 是

## 真实构件库（data/rule_parts，只读）

| id | 槽 | 类型 | 预览 | 一致 | 合法 |
|---|---|---|---|---|---|
| always | cadence | always | 每次都行 | 是 | 是 |
| apply_status_bleed | effect | apply_status | 施加 1 层流血 | 是 | 是 |
| apply_status_chill | effect | apply_status | 施加 1 层寒冷 | 是 | 是 |
| apply_status_numb | effect | apply_status | 施加 1 层麻痹 | 是 | 是 |
| apply_status_poison | effect | apply_status | 施加 1 层中毒 | 是 | 是 |
| apply_status_scorch | effect | apply_status | 施加 1 层灼伤 | 是 | 是 |
| cooldown_0_8s | cadence | cooldown | 每 0.8 秒 | 是 | 是 |
| cooldown_1s | cadence | cooldown | 每 1.0 秒 | 是 | 是 |
| cooldown_2s | cadence | cooldown | 每 2.0 秒 | 是 | 是 |
| deal_damage | effect | deal_damage | 造成物理伤害 | 是 | 是 |
| on_battle_start | trigger | on_battle_start | 开战时 | 是 | 是 |
| on_item_fired | trigger | on_item_fired | 你的其他道具出手时 | 是 | 是 |
| on_resource_below_40 | trigger | on_resource_below | 你的生命低于 40% 时 | 是 | 是 |
| on_schedule | trigger | on_schedule | 自发 | 是 | 是 |
| on_status_applied_bleed | trigger | on_status_applied | 你给对手施加流血时 | 是 | 是 |
| resource_5 | cost | resource | 消耗 5 耐力 | 是 | 是 |
| resource_6 | cost | resource | 消耗 6 耐力 | 是 | 是 |
| uses_1 | cost | uses | 每场最多 1 次 | 是 | 是 |

共 18 份；与作者数据 id 一一对应：是。

编辑器下拉 `parts_for` 的顺序（注释说按 id 排）：
- Trigger：on_item_fired, on_battle_start, on_schedule, on_resource_below_40, on_status_applied_bleed（字面序 不一致：on_battle_start, on_item_fired, on_resource_below_40, on_schedule, on_status_applied_bleed）
- Cadence：cooldown_2s, cooldown_1s, cooldown_0_8s, always（字面序 不一致：always, cooldown_0_8s, cooldown_1s, cooldown_2s）
- Cost：uses_1, resource_6, resource_5（字面序 不一致：resource_5, resource_6, uses_1）
- CombatEffect：deal_damage, apply_status_scorch, apply_status_poison, apply_status_numb, apply_status_bleed, apply_status_chill（字面序 不一致：apply_status_bleed, apply_status_chill, apply_status_numb, apply_status_poison, apply_status_scorch, deal_damage）

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对照 一致
