# MOD-224 调用

```
var g := Mod224OfferActions.new(run, flow.module_switches)
g.look()                         # {open, why, offer, qual, round, left, keys}，只读，不抽牌
var q := g.request("remove", 1)  # 或 "reroll" / "skip"；{ok, why, ticket}
var r := g.submit(q["ticket"], "req-1")
# r = {ok, why, replayed, op, at, before, after, gone, left, round_before, round_after, draws}
```

拒绝码：mod224:no_run / paused / none / not_drawn / special / bad_op / off / no_left / bad_index / stale / failed。

开关：`level.reroll` / `level.remove` / `level.skip`，没写 = 开；停哪样只拒哪样，正常选牌照旧。
