## MOD-433：只读探针。原样继承「拥有 N 层时」，宿主判定照用 super；
## 过了状态名与方向的每次检查记一笔：事件序号、主人、顺序、检查时现有层、门槛、载荷层、命中、日志位置与本规则的层数消耗（隐含 + 显式）。
class_name Mod433Probe
extends OnStacksAtLeast

## 共享账本（数组按引用传，多条规则记进同一本）
var book: Array = []


func matches(ctx: RuleContext, event: BattleEvent) -> bool:
	var hit := super.matches(ctx, event)
	if event.get_name(&"buff") != buff_id or not ctx.event_on(event, on_self):
		return hit
	var b := ctx.battle
	var costs: Array = []
	for c in ctx.runtime.rule.effective_costs():
		if c is StatusStackCost:
			var s := c as StatusStackCost
			var payer := ctx.owner.side
			if not s.on_self:
				payer = 1 - payer
			costs.append({"buff": String(s.buff_id), "n": maxi(1, s.stacks), "payer": payer,
				"implied": consume and s.buff_id == buff_id and s.on_self == on_self and not ctx.runtime.rule.costs.has(c)})
	var p: Variant = null
	if event.payload.has("stacks"):
		p = int(event.payload["stacks"])
	book.append({"seq": event.seq, "t": b.now, "event": String(event.name), "side": ctx.owner.side, "uid": ctx.runtime.source_uid,
		"order": ctx.runtime.order, "buff": String(buff_id), "holder": ctx.side_of(on_self).side, "need": maxi(1, stacks),
		"have": ctx.side_of(on_self).stacks_of(buff_id), "payload": p, "hit": hit,
		"mark": b.trace.entries.size() if b.trace != null else -1, "costs": costs})
	return hit
