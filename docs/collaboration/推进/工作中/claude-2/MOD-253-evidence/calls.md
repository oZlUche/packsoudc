# MOD-253 调用

```
# 整场：照 BattleSim.run 的样子开一场，挂账、跑完、摘下
var got := Mod253ThresholdLedger.run(a, b, rng, switches, time_limit, overtime)
var r: BattleResult = got["result"]               # 和不挂账同种子逐事件一样
var l: Mod253ThresholdLedger = got["ledger"]      # 开关关时为 null

# 已开好的局：挂上时把双方资源阈值规则换成旁听件（照抄设定，判定仍走原扳机，只调一次）
var l := Mod253ThresholdLedger.attach(ctx, switches)
...
l.detach()                                        # 规则还原、日志口还原

l.of_rule(side, uid, order)   # 这条规则实例的逐次求值行（uid 0 = buff / 套装规则，用 order 区分）
l.counts(side, uid)           # {events（被听那方这种资源的变化事件数）, evals, matched, fired, cadence, refused}
```

每行：i, t, event（事件号）, event_t, side, uid, order, watch（看哪一方）, key, delta, reason,
event_current（事件里带的值）, eval_current（求值时读到的值）, max, threshold, mode（below / above / full）,
percent, absolute, matched, result（fired / cadence / refused / no_match / other_side）, short（付不起时缺什么）。

开关：`battle.threshold_ledger`（switches 里给 false 关掉；不给 = 开）。
内部日志照转，旁听件的类名写回 `OnResourceBelow`。
