# MOD-228 调用

```
var g := Mod228TicketRecovery.new(meta, flow.meta_path)   # 路径给空 = 只改内存
var l := g.look()      # {loose: [{where, page, uid, def, stack, origin, rot}], by_id, wallet, ver}，只读
var r := g.collect(l["ver"], "req-1")
# r = {ok, why, replayed, added: {id: 张数}, before, after, taken: {warehouse, board}, refused: [uid], board_cleared, saved}
```

拒绝码：mod228:no_meta / none / stale / write_failed。拿不出来的那一摞不算拒绝整单，记在 refused。

接线：`MetaState.from_dict` 里的 `_pocket_placed()` 换成读完后调本卡（读档后写一次）。
