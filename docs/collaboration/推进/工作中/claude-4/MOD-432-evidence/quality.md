# MOD-432 品质对规则效果：逐件对照（工具 tools/mod_432_quality.gd 生成）

定义：规则 0 每下（每秒，付 1 耐力）；规则 1 开战一次。零档 / 正档（品质 2）两件同一定义，经原 BattleCompiler.compile。

## 数值（编译后）

| 规则 | 效果 | 零档 | 正档 |
|---|---|---|---|
| 0 OnSchedule | apply | mod432_mark ×1 | mod432_mark ×3 |
| 0 OnSchedule | shift | crit_damage +1 | crit_damage +3 |
| 0 OnSchedule | shift | crit_chance -1 | crit_chance -3 |
| 0 OnSchedule | shift | regen_stamina +0 | regen_stamina +2 |
| 0 OnSchedule | fixed | 3.0 | 5.0 |
| 0 OnSchedule | stat | 读 damage（amount 0.0） | 读 damage（amount 0.0） |
| 0 OnSchedule | 耐力价 | [{ "res": "stamina", "amount": 1.0 }] | [{ "res": "stamina", "amount": 1.0 }] |
| 1 OnBattleStart | apply | mod432_mark ×2 | mod432_mark ×4 |
| 1 OnBattleStart | shift | crit_damage +2 | crit_damage +4 |
| 1 OnBattleStart | shift | crit_chance -2 | crit_chance -4 |
| 1 OnBattleStart | shift | regen_stamina +0 | regen_stamina +2 |
| 1 OnBattleStart | fixed | 5.0 | 7.0 |
| 1 OnBattleStart | fixed | 0.0 | 0.0 |
| 1 OnBattleStart | prime | 2.0 | 4.0 |
| 1 OnBattleStart | 耐力价 | [] | [] |

## 对象边界（true = 与定义同一对象）

| 档 | 规则 | 规则 | 效果数组 | 各效果 | 消耗数组 | 消耗 | 扳机 | 频率 | 状态定义 |
|---|---|---|---|---|---|---|---|---|---|
| q0 | 0 | true | true | [true, true, true, true, true, true] | true | true | true | true | true |
| q0 | 1 | true | true | [true, true, true, true, true, true, true] | true | true | true | true | true |
| q2 | 0 | false | false | [false, false, false, false, false, false] | true | true | true | true | true |
| q2 | 1 | false | false | [false, false, false, false, false, false, false] | true | true | true | true | true |

## 实战（种子 11，4.5 秒，单件）

- 品质 0：出手 每下 4 / 开战 1；耗耐力 40000；对手印 6 层；对手轴 { "up": 6, "down": -6, "zero": 0 }；伤害属性 100000
  - 开战：{ "applied": 2, "up": 2, "down": -2, "zero": 0, "fixed": [50000], "stat": [], "crit": [] }
  - 第 1 下：{ "applied": 1, "up": 1, "down": -1, "zero": 0, "fixed": [30000], "stat": [120000], "crit": [false] }；读属性 { "raw": [120000], "crit": [false], "want_plain": 120000 }
  - 第 2 下：{ "applied": 1, "up": 1, "down": -1, "zero": 0, "fixed": [30000], "stat": [100000], "crit": [false] }；读属性 { "raw": [100000], "crit": [false], "want_plain": 100000 }
  - 第 3 下：{ "applied": 1, "up": 1, "down": -1, "zero": 0, "fixed": [30000], "stat": [150000], "crit": [true] }；读属性 { "raw": [150000], "crit": [true], "want_plain": 100000 }
  - 第 4 下：{ "applied": 1, "up": 1, "down": -1, "zero": 0, "fixed": [30000], "stat": [100000], "crit": [false] }；读属性 { "raw": [100000], "crit": [false], "want_plain": 100000 }
- 品质 2：出手 每下 4 / 开战 1；耗耐力 40000；对手印 16 层；对手轴 { "up": 16, "down": -16, "zero": 10 }；伤害属性 120000
  - 开战：{ "applied": 4, "up": 4, "down": -4, "zero": 2, "fixed": [70000], "stat": [], "crit": [] }
  - 第 1 下：{ "applied": 3, "up": 3, "down": -3, "zero": 2, "fixed": [50000], "stat": [160000], "crit": [false] }；读属性 { "raw": [160000], "crit": [false], "want_plain": 160000 }
  - 第 2 下：{ "applied": 3, "up": 3, "down": -3, "zero": 2, "fixed": [50000], "stat": [120000], "crit": [false] }；读属性 { "raw": [120000], "crit": [false], "want_plain": 120000 }
  - 第 3 下：{ "applied": 3, "up": 3, "down": -3, "zero": 2, "fixed": [50000], "stat": [180000], "crit": [true] }；读属性 { "raw": [180000], "crit": [true], "want_plain": 120000 }
  - 第 4 下：{ "applied": 3, "up": 3, "down": -3, "zero": 2, "fixed": [50000], "stat": [120000], "crit": [false] }；读属性 { "raw": [120000], "crit": [false], "want_plain": 120000 }

## 对照项

- ✓ q0.rows：got （见上表） / want 同
- ✓ q2.rows：got （见上表） / want 同
- ✓ q0.damage：got 100000 / want 100000
- ✓ q2.damage：got 120000 / want 120000
- ✓ q0.r0.shared_rule：got true / want true
- ✓ q0.r0.shared_effects：got true / want true
- ✓ q2.r0.own_rule：got false / want false
- ✓ q2.r0.own_effects：got false / want false
- ✓ q2.r0.own_effects_array：got false / want false
- ✓ q2.r0.shared_cost：got true / want true
- ✓ q2.r0.shared_trigger：got true / want true
- ✓ q2.r0.shared_cadence：got true / want true
- ✓ q2.r0.shared_buff：got true / want true
- ✓ q0.r1.shared_rule：got true / want true
- ✓ q0.r1.shared_effects：got true / want true
- ✓ q2.r1.own_rule：got false / want false
- ✓ q2.r1.own_effects：got false / want false
- ✓ q2.r1.own_effects_array：got false / want false
- ✓ q2.r1.shared_cost：got true / want true
- ✓ q2.r1.shared_trigger：got true / want true
- ✓ q2.r1.shared_cadence：got true / want true
- ✓ q2.r1.shared_buff：got true / want true
- ✓ pair.rules_distinct：got false / want false
- ✓ pair.buff_shared：got true / want true
- ✓ pair.cost_shared：got true / want true
- ✓ rev.q0.rows：got （见上表） / want 同
- ✓ rev.q2.rows：got （见上表） / want 同
- ✓ twice.rows：got （见上表） / want 同
- ✓ twice.distinct：got false / want false
- ✓ again.rows：got （见上表） / want 同
- ✓ q1.rows：got （见上表） / want 同
- ✓ def.unchanged：got （见上表） / want 同
- ✓ def.same_objects：got true / want true
- ✓ boundary.q2_write_isolated：got 1 / want 1
- ✓ boundary.q0_write_leaks：got 11 / want 11
- ✓ boundary.q2_cost_write_leaks：got 6.0 / want 6.0
- ✓ fight.q0.once_applied：got 2 / want 2
- ✓ fight.q0.once_axes：got [2, -2, 0] / want [2, -2, 0]
- ✓ fight.q0.once_fixed：got [50000] / want [50000]
- ✓ fight.q0.hit_applied：got true / want true
- ✓ fight.q0.hit_axes：got true / want true
- ✓ fight.q0.hit_fixed：got true / want true
- ✓ fight.q0.hit_stat_plain：got true / want true
- ✓ fight.q0.stamina：got 40000 / want 40000
- ✓ fight.q0.fired：got true / want true
- ✓ fight.q2.once_applied：got 4 / want 4
- ✓ fight.q2.once_axes：got [4, -4, 2] / want [4, -4, 2]
- ✓ fight.q2.once_fixed：got [70000] / want [70000]
- ✓ fight.q2.hit_applied：got true / want true
- ✓ fight.q2.hit_axes：got true / want true
- ✓ fight.q2.hit_fixed：got true / want true
- ✓ fight.q2.hit_stat_plain：got true / want true
- ✓ fight.q2.stamina：got 40000 / want 40000
- ✓ fight.q2.fired：got true / want true
- ✓ fight.same_fires：got [4, 1] / want [4, 1]
- ✓ fight.def_unchanged：got （见上表） / want 同

共 56 项，不符 0 项
