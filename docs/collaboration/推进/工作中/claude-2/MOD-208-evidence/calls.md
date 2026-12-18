# MOD-208 调用

```
var g := Mod208ForgeToken.new(flow)
g.look(node)                                  # {open, why}，只读
var q := g.quote(node, [timing, effect, value], [from0, from1, from2], flow.run.storage)
# q = {ok, why, slots: [{slot, uid, def, why}], ench, ticket}
var r := g.confirm(node, q["ticket"], "req-1")
# r = {ok, why, replayed, token_uid, sources: [{slot, uid, def, from, basis}], token: {def, value, basis, ench}, node, landed, saved}
```

拒绝码：mod208:no_run / off / not_here / not_rest / used / no_token_def / empty / not_in / same_uid / is_token / locked / cant_forge / bad_target / no_room / not_free / stale / write_failed。

开关：共享设置 `run.forge_token`，没写 = 开；false 只拒铸牌，休息与神坛不受影响。
