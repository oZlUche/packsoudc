# MOD-272 调用

```
var l := Mod272VitalityLedger.attach(run.vitality)   # 连上原对象的 changed
l.spend(cost, &"battle_lost")      # 原样转给 run.vitality.spend，返回值照旧（实扣，正数）
l.restore(n, &"rest")              # 同上
l.change(delta, &"event")
l.set_max(m, &"level_card", false) # 只添空格；true = 补满
# 别的调用方直接动 run.vitality：只凭信号记一行（op = signal，requested = null）

l.rebind(new_run.vitality)         # 换局：解开旧的、绑上新的，账留着
var d := l.to_dict()               # 存账
var l2 := Mod272VitalityLedger.from_dict(d, run.vitality)   # 读回：行标 restored，不重放
l.detach()
```

每行：i, op（spend / restore / change / set_max / signal）, reason, requested（signal 行为 null）, actual, before, after,
max_before, max_after, signal（原对象发没发）, signal_delta, fill, filled（补满增量）, empty_added（只添的空格）,
truncated（下调截掉的）, depleted, bound（restored 只在读回的行上）。

不碰扣费规则和战斗内生命；战败照旧由原调用方查 `Vitality.is_depleted`。
