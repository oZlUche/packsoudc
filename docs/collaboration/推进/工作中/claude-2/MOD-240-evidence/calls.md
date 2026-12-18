# MOD-240 调用

```
# 整场：照 BattleSim.run 的样子开一场，挂账、跑完、摘下，再按事件号对上原日志
var got := Mod240HitLedger.run(a, b, rng, switches, time_limit, overtime)
var r: BattleResult = got["result"]          # 和不挂账的 BattleSim.run 同种子逐条一样
var l: Mod240HitLedger = got["ledger"]       # 开关关时为 null

# 已开好的局：挂在 ctx.trace 上，原来的日志口照转（RULE_FIRE 等都还在）
var l := Mod240HitLedger.attach(ctx, switches)   # 开关关 → null，ctx 不动
...                                                # DamageResolver.resolve 每一包记一行
l.detach()                                         # 还原原来的 ctx.trace
l.join(ctx.log)                                    # 补 joined / pure / immune / counter / event_amount

l.of_victim(1)   # 挨打方 1 的逐击行
l.totals(1)      # {hits, block, aegis, absorbed, hp_lost, overkill, healed}
```

每行：i, event, t, victim, source_side, uid, type, route, direct, penetration, cancelled, inverted,
raw_in, raw, block, aegis, final, armor_before, armor_after, absorbed, hp_before, hp_after, hp_lost, healed, to_hp, overkill。
数值都是定点整数（StatMath），护甲前后读的是结算后真资源。

开关：`battle.hit_ledger`（switches 里给 false 关掉；不给 = 开）。
