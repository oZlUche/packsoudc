# MOD-368 调用方与上下文本值

| 位置 | 写法 | 符号谁给 |
|---|---|---|
| `core/battle/effects/shift_axis.gd:80` | `v += n * ctx.for_carrier(true).axis_value(axis) * stay` | 调用方 +，层数 n 可为负（减速等负层） |
| `core/battle/effects/shift_axis.gd:82` | `v -= n * ctx.for_carrier(false).axis_value(axis) * stay` | 调用方 −（挂对手身上） |
| `core/battle/effects/apply_status.gd:72/74` | `±n * buff.stack_value(ctx.for_carrier(...))` | 同上 |
| `core/battle/effects/convert_status.gd:48`、`remove_status.gd:77` | `ctx.for_carrier(on_owner)` | 由各自效果决定 |
| `PowerContext.stat_value` | 冷却、耗耐返回负值 | 上下文本值（不靠调用方） |
| `PowerContext.axis_value` | 受到伤害（易伤）返回负值 | 上下文本值；挂对手身上时与调用方 − 相乘得正 |
| `ReflectDamage.estimated_value` | `incoming_hit × 百分比 + 固定` | 每下的值；没乘挨打频率 |

`for_carrier` 新建上下文：带过去 weights / own_dps / own_hz / buffs，is_owner 按边翻，stacks 固定 1、incoming 回到默认真、applied_rate 为空、stats 换新空表、depth + 1。
