# MOD-215 调用

```
var g := Mod215WarehouseTidy.new(flow)
var pv := g.preview("all", page, mode)    # 或 "page"；mode 不给 = meta.tidy_sort
# pv = {ok, why, mode, scope, page, moved, plan: {uid: [页, x, y, 朝向]}, rows: [{uid, def, from, to}], ticket}
var r := g.confirm(pv["ticket"], "req-1")
# r = {ok, why, replayed, moved, saved, mode, scope, page}
```

拒绝码：mod215:no_meta / off / cross_off / read_only / bad_scope / bad_page / bad_mode / not_free / empty / cant_fit / stale / mismatch / write_failed。

开关：共享设置 `warehouse.tidy`（关 = 不整理，手动搬照旧）、`warehouse.tidy_cross`（关 = 不跨页，当前页照样整）。没写 = 开。
