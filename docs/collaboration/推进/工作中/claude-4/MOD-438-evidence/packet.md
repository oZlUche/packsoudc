# MOD-438 同一伤害包多次改量与反转（工具 tools/mod_438_packet_modifiers.gd 生成）

通用双方：挨打一方生命 50 / 100，无格挡无甲；每包原量 20 点物理、攻击途径。每条改量是挨打一方一件道具上一条「受到伤害前」规则，登记次序 = 摆放次序。数值为原值（定点 ÷ 10000）。

| 组合 | 受伤前待结算 | 百分比合计 | 固定合计 | 反转次数 → 标志 | 取消 | 最终 | 生命实差 | 独立汇总 | 一致 |
|---|---|---|---|---|---|---|---|---|---|
| 正负百分比相抵 +50/−50 | 20.0 | +0% | 0.0 | 0 → false | false | 20.0 | -20.0 | 最终 20.0 / 生命 -20.0 | ✓ |
| 百分比合计 +30/−50 | 20.0 | -20% | 0.0 | 0 → false | false | 16.0 | -16.0 | 最终 16.0 / 生命 -16.0 | ✓ |
| 固定在前 −5，百分比 +50 在后 | 20.0 | +50% | -5.0 | 0 → false | false | 25.0 | -25.0 | 最终 25.0 / 生命 -25.0 | ✓ |
| 百分比 +50 在前，固定 −5 在后 | 20.0 | +50% | -5.0 | 0 → false | false | 25.0 | -25.0 | 最终 25.0 / 生命 -25.0 | ✓ |
| 同一效果内固定 −5 + 百分比 +50 | 20.0 | +50% | -5.0 | 0 → false | false | 25.0 | -25.0 | 最终 25.0 / 生命 -25.0 | ✓ |
| 单反转 | 20.0 | +0% | 0.0 | 1 → true | false | -20.0 | 20.0 | 最终 -20.0 / 生命 20.0 | ✓ |
| 双反转 | 20.0 | +0% | 0.0 | 2 → false | false | 20.0 | -20.0 | 最终 20.0 / 生命 -20.0 | ✓ |
| 三反转 | 20.0 | +0% | 0.0 | 3 → true | false | -20.0 | 20.0 | 最终 -20.0 / 生命 20.0 | ✓ |
| 反转 + 减半 | 20.0 | -50% | 0.0 | 1 → true | false | -10.0 | 10.0 | 最终 -10.0 / 生命 10.0 | ✓ |
| 取消 | 20.0 | +0% | 0.0 | 0 → false | true | 0.0 | 0.0 | 最终 0.0 / 生命 0.0 | ✓ |
| 取消与反转共存（反转在前） | 20.0 | +0% | 0.0 | 1 → true | true | 0.0 | 0.0 | 最终 0.0 / 生命 0.0 | ✓ |
| 取消与反转共存（取消在前） | 20.0 | +0% | 0.0 | 1 → true | true | 0.0 | 0.0 | 最终 0.0 / 生命 0.0 | ✓ |
| 超额固定 −30 | 20.0 | +0% | -30.0 | 0 → false | false | 0.0 | 0.0 | 最终 0.0 / 生命 0.0 | ✓ |
| 超额百分比 −150 | 20.0 | -150% | 0.0 | 0 → false | false | 0.0 | 0.0 | 最终 0.0 / 生命 0.0 | ✓ |
| 超额百分比 −150 + 固定 +30 | 20.0 | -150% | 30.0 | 0 → false | false | 20.0 | -20.0 | 最终 20.0 / 生命 -20.0 | ✓ |
| 超额扣减 + 反转 | 20.0 | +0% | -30.0 | 1 → true | false | 0.0 | 0.0 | 最终 0.0 / 生命 0.0 | ✓ |
| 反转治疗超出上限（+200%） | 20.0 | +200% | 0.0 | 1 → true | false | -60.0 | 50.0 | 最终 -60.0 / 生命 50.0 | ✓ |
| 固定 +5 再 −5 相抵 | 20.0 | +0% | 0.0 | 0 → false | false | 20.0 | -20.0 | 最终 20.0 / 生命 -20.0 | ✓ |

## 连续两包（火包带反转 / 取消 / +50%，之后两包物理） ✓

```
{
  "a": {
    "cancelled": true,
    "final": 0,
    "fired": [
      52,
      53,
      54,
      55
    ],
    "flat": 0,
    "hp_delta": 0,
    "inverted": true,
    "percent": 10000,
    "raw": 20,
    "seen_pending": 200000,
    "stack_after": true
  },
  "a_after": {
    "cancelled": true,
    "flat": 0,
    "inverted": true,
    "percent": 10000
  },
  "b": {
    "cancelled": false,
    "final": 300000,
    "fired": [
      55
    ],
    "flat": 0,
    "hp_delta": -300000,
    "inverted": false,
    "percent": 5000,
    "raw": 20,
    "seen_pending": 200000,
    "stack_after": true
  },
  "c": {
    "cancelled": false,
    "final": 300000,
    "fired": [
      55
    ],
    "flat": 0,
    "hp_delta": -200000,
    "inverted": false,
    "percent": 5000,
    "raw": 20,
    "seen_pending": 200000,
    "stack_after": true
  },
  "ok": true,
  "want_a": {
    "cancelled": true,
    "final": 0,
    "flat": 0,
    "hp_delta": 0,
    "inverted": true,
    "inverts": 1,
    "percent": 10000
  },
  "want_b": {
    "cancelled": false,
    "final": 300000,
    "flat": 0,
    "hp_delta": -300000,
    "inverted": false,
    "inverts": 0,
    "percent": 5000
  }
}
```

## 包外调用 ✓

```
{
  "before_any_packet": true,
  "first": {
    "cancelled": false,
    "final": 200000,
    "fired": [],
    "flat": 0,
    "hp_delta": -200000,
    "inverted": false,
    "percent": 0,
    "raw": 20,
    "seen_pending": 200000,
    "stack_after": true
  },
  "ok": true,
  "packet_after_late_call": {
    "cancelled": false,
    "flat": 0,
    "inverted": false,
    "percent": 0
  }
}
```

## 途径 ✓

```
{
  "effect_fire": {
    "cancelled": false,
    "final": 150000,
    "fired": [
      59
    ],
    "flat": 0,
    "hp_delta": -150000,
    "inverted": false,
    "percent": 5000,
    "raw": 10,
    "seen_pending": 100000,
    "stack_after": true
  },
  "effect_physical": {
    "cancelled": false,
    "final": 200000,
    "fired": [],
    "flat": 0,
    "hp_delta": -200000,
    "inverted": false,
    "percent": 0,
    "raw": 20,
    "seen_pending": 200000,
    "stack_after": true
  },
  "ok": true
}
```

不符 0 项
