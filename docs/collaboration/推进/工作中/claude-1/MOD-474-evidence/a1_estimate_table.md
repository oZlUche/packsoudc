## MOD-474 单条规则估值：逐项来源 vs 原实现

共 9 条规则；对不上 0 条。数值保留 4 位。

| 来源 | 规则 | 扳机 / 频率层 | 自发 | 事件频率 | 冷却上限 | 封顶 | 频率 | 按层 | 消耗与条件 | 消耗积 | 条件积 | 效果 | 拆算 | 原实现 | 替身 | 对上 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 状态 bleed | 0 | OnSchedule / CooldownCadence | 是 |  | 1.0000 |  | 1.0000 |  | — | 1.0000 | 1.0000 | DealDamage·-1.0000×1.0000 | -1.0000 | -1.0000 |  | 是 |
| 状态 poison | 0 | OnSchedule / CooldownCadence | 是 |  | 1.0000 |  | 1.0000 |  | — | 1.0000 | 1.0000 | DealDamage·-1.0000×1.0000 | -1.0000 | -1.0000 |  | 是 |
| 状态 scorch | 0 | OnSchedule / CooldownCadence | 是 |  | 1.0000 |  | 1.0000 |  | — | 1.0000 | 1.0000 | DealDamage·-1.0000×1.0000 | -1.0000 | -1.0000 |  | 是 |
| 状态 scorched_blood | 0 | OnSchedule / CooldownCadence | 是 |  | 1.0000 |  | 1.0000 |  | — | 1.0000 | 1.0000 | DealDamage·-1.0000×1.0000 | -1.0000 | -1.0000 |  | 是 |
| 样例 受击 + 冷却 4 秒 | 0 | OnDamage / CooldownCadence |  | 1.0000 | 0.2500 | 是 | 0.2500 |  | — | 1.0000 | 1.0000 | DealDamage·4.0000×1.0000 | 1.0000 | 1.0000 | trigger_rate,assumed_stacks | 是 |
| 样例 耐力 30 + 条件 | 0 | OnSchedule / CooldownCadence | 是 |  | 2.0000 |  | 2.0000 |  | 显·ResourceCost·0.2722；显·StatusCondition（条件）·0.6000 | 0.2722 | 0.6000 | DealDamage·6.0000×1.0000 | 1.9600 | 1.9600 | condition:StatusCondition,assumed_stacks | 是 |
| 样例 装载免消耗 | 0 | OnSchedule / CooldownCadence | 是 |  | 2.0000 |  | 2.0000 |  | 显·ResourceCost·1.0000（免）；显·StatusCondition（条件）·0.6000 | 1.0000 | 0.6000 | DealDamage·6.0000×1.0000 | 7.2000 | 7.2000 | condition:StatusCondition,assumed_stacks | 是 |
| 样例 到 4 层吃层 | 0 | OnStacksAtLeast / CooldownCadence |  | 0.5000 | 1.0000 |  | 0.5000 | 4.0000 | 显·ResourceCost·1.0000；隐·StatusStackCost·0.5000 | 0.5000 | 1.0000 | DealDamage·3.0000×1.0000 | 0.7500 | 0.7500 | trigger_rate | 是 |
| 样例 多效果含无估值 | 0 | OnSchedule / CooldownCadence | 是 |  | 1.0000 |  | 1.0000 |  | — | 1.0000 | 1.0000 | DealDamage·4.0000×1.0000；GuardStatus·无估值；DealDamage·2.0000×1.0000 | 6.0000 | 6.0000 | assumed_stacks | 是 |
