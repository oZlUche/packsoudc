# MOD-368 估值对照表

`godot --headless --path . --script res://tools/mod_368_carrier_value.gd -- --table`（Godot 4.7.1，默认 PowerWeights，主人 20 伤害/秒、2 下/秒），退出 0。


## 两个视角
| 视角 | dps | 出手/秒 | 对面 dps | 每下 | 挨的每下 | 挨打/秒 | 每下退回 | 0.01 下限 |
|---|---:|---:|---:|---:|---:|---:|---|---|
| 主人（20/2） | 20 | 2 | 12 | 10 | 12 | 1 | 否 | 否 |
| 对手 for_carrier(false) | 12 | 1 | 20 | 12 | 10 | 2 | 否 | 否 |
| 主人 0 下/秒 | 20 | 0 | 12 | 12 | 12 | 1 | 是 | 否 |
| 对手（主人 5/0） | 12 | 1 | 5 | 12 | 500 | 0 | 否 | 是 |
换边带过去：weights，own_dps，own_hz，buffs；重置：stacks→1.0，stats→空；深度 +1

## 属性修饰（每秒原估值）
| 属性 | 模式 | 量 | 主人 | 对手 | 单位 | 依据 | 模式被用到 | 上下文符号 |
|---|---|---:|---:|---:|---|---|---|---:|
| damage | ADD | 3 | 6 | 3 | 伤害/秒 | hz | 是 | 1 |
| damage | MULT | 10 | 2 | 1.2 | 伤害/秒 | dps | 是 | 1 |
| haste | ADD | 0.1 | 2 | 1.2 | 伤害/秒 | dps | 是 | 1 |
| haste | MULT | 10 | 2 | 1.2 | 伤害/秒 | dps | 是 | 1 |
| cooldown | ADD | 0.5 | -10 | -4 | 伤害/秒 | dps+hz | 是 | -1 |
| cooldown | MULT | 10 | -2 | -1.2 | 伤害/秒 | dps | 是 | -1 |
| block | ADD | 2 | 2 | 4 | 伤害/秒 | hits_taken | 是 | 1 |
| block | MULT | 10 | 0 | 0 | — | （不计） | 是 | 0 |
| max_hp | ADD | 30 | 0.333 | 0.333 | 折算回复/秒 | heal_weight/horizon | 是 | 1 |
| max_hp | MULT | 10 | 0.111 | 0.111 | 折算回复/秒 | assumed_hp | 是 | 1 |
| regen_hp | ADD | 2 | 0.666 | 0.666 | 折算回复/秒 | heal_weight | 是 | 1 |
| regen_stamina | ADD | 4 | 0.5 | 0.5 | 折算耐力/秒 | stamina_weight | 是 | 1 |
| crit_chance | ADD | 0.1 | 2 | 1.2 | 伤害/秒 | dps | 否 | 1 |
| crit_chance | MULT | 10 | 200 | 120 | 伤害/秒 | dps（同固定） | 否 | 1 |
| crit_damage | ADD | 0.5 | 0.5 | 0.3 | 伤害/秒 | crit_rate+dps | 否 | 1 |
| stamina_cost | ADD | 2 | -0.5 | -0.25 | 折算耐力/秒 | hz | 是 | -1 |
| stamina_cost | MULT | 10 | -0.1 | -0.1 | 折算耐力/秒 | stamina_regen | 是 | -1 |
| no_such_stat | ADD | 5 | 0 | 0 | — | （不计） | 是 | 0 |

## 一层轴（正层），与调用方给 2 层时
| 轴 | 步长 | 主人一层 | 对手一层 | 给自己 +2 层 | 给对手 2 层（调用方 −） |
|---|---:|---:|---:|---:|---:|
| attack_speed | 3 | 0.6 | 0.36 | 1.2 | -0.72 |
| damage_dealt | 3 | 0.6 | 0.36 | 1.2 | -0.72 |
| damage_taken | 5 | -0.6 | -1 | -1.2 | 2 |
| regen_hp | 1 | 0.333 | 0.333 | 0.666 | -0.666 |
| regen_hp_pct | 1 | 0.333 | 0.333 | 0.666 | -0.666 |
| regen_stamina | 1 | 0.125 | 0.125 | 0.25 | -0.25 |
| crit_chance | 0.01 | 0.2 | 0.12 | 0.4 | -0.24 |
| crit_damage | 0.05 | 0.05 | 0.03 | 0.1 | -0.06 |
| physical_damage | 3 | 0 | 0 | 0 | 0 |
| fire_damage | 3 | 0 | 0 | 0 | 0 |
| ice_damage | 3 | 0 | 0 | 0 | 0 |
| lightning_damage | 3 | 0 | 0 | 0 | 0 |
| poison_damage | 3 | 0 | 0 | 0 | 0 |
| stamina_cost | 97 | 0.03 | 0.03 | 0.06 | -0.06 |
| block | 1 | 1 | 2 | 2 | -4 |
| max_hp | 1 | 0.0111 | 0.0111 | 0.0222 | -0.0222 |
| max_mana | 1 | 0 | 0 | 0 | 0 |
| no_such_axis | 0 | 0 | 0 | 0 | 0 |

## 反伤 50% + 1
| 视角 | 每下 | 挨打/秒 | 每秒 |
|---|---:|---:|---:|
| 主人（20/2） | 7 | 1 | 7 |
| 对手 for_carrier(false) | 6 | 2 | 12 |
| 主人 0 下/秒 | 7 | 1 | 7 |
| 对手（主人 5/0） | 251 | 0 | 0 |
隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 手算 合上
