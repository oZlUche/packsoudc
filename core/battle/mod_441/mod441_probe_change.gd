## MOD-441：[ChangeResource] 的探针 —— 行为原样（[method apply] 只在前后各拍一次快照再调父类），
## 把每次施加的时机、伤害事件、各目标施加前后的资源记进 [member records]。只给核查与工具用，不进内容。
class_name Mod441ProbeChange
extends ChangeResource

## 每次 apply 一条：{event, event_amount, event_absorbed, owner_side, stat（amount_stat 读到的值，-1 = 缺）, stacks, targets: [{side, key, before, max, after, dead}]}
var records: Array = []


func apply(ctx: RuleContext) -> void:
	var rec := {"event": String(ctx.event.name) if ctx.event != null else "", "event_amount": ctx.event.get_int(&"amount") if ctx.event != null else 0,
		"event_absorbed": ctx.event.get_int(&"absorbed") if ctx.event != null else 0, "owner_side": ctx.owner.side,
		"stat": ctx.item_stat(amount_stat, -1) if amount_stat != &"" else -1, "stacks": ctx.source_stacks(), "targets": []}
	var whos := resolve_targets(ctx, target)
	for who in whos:
		(rec["targets"] as Array).append({"side": who.side, "key": String(resource_key), "before": who.resources.current(resource_key),
			"max": who.resources.maximum(resource_key), "dead": who.dead})
	super.apply(ctx)
	for i in whos.size():
		rec["targets"][i]["after"] = whos[i].resources.current(resource_key)
	records.append(rec)
