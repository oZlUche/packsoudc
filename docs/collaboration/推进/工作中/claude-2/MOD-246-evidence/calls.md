# MOD-246 调用

```
# 整场：照 BattleSim.run 的样子开一场，挂账、跑完、摘下
var got := Mod246PayLedger.run(a, b, rng, switches, time_limit, overtime)
var r: BattleResult = got["result"]          # 和不挂账的 BattleSim.run 同种子逐事件一样
var l: Mod246PayLedger = got["ledger"]       # 开关关时为 null

# 已开好的局：挂在 ctx.trace 上，原来的日志口照转
var l := Mod246PayLedger.attach(ctx, switches)   # 挂上时记下每条规则实例现有的蓄力、限次（下一行的「前」）
...
l.detach()

l.of_item(side, uid)      # 这一件的逐次行
l.totals(side, uid)       # {rows, fired, refused, cadence, free, spent: {资源: 实扣合计}}
l.fired_times(side, uid)  # 放了的时刻，和原日志 item_fired 对得上
```

每行：i, t, event, side, uid, order（规则实例）, buff, kind, parent, result（fired / refused / cadence / free）,
short（缺什么：原流程的 trace_info）, charge_n, charges_before, charges_after, charges_at_pay, uses_before, uses_after,
paid_costs, spent（实扣资源）, have（记账时资源）, ready_at。时刻、资源都是定点整数（StatMath）。

开关：`battle.pay_ledger`（switches 里给 false 关掉；不给 = 开）。
