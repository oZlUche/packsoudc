## MOD-449：只记录的状态条件探针。行为和 [StatusCondition] 完全一样（每处都先调原实现），
## 另外把每次尝试出手时双方的层数、原实现给的结果、条件付款前后的层数记下来，交给 [Mod449StatusGate] 对照。
class_name Mod449ProbeCondition
extends StatusCondition

## 每次尝试一条：{t, side, uid, order, mark, self_stacks, opp_stacks, has_opp, reached, actual, paid, before, after}
var attempts: Array[Dictionary] = []
## 不在一次尝试里的 can_pay 调用（预览等）
var stray: Array[Dictionary] = []


func on_attempt(ctx: RuleContext) -> void:
	super.on_attempt(ctx)
	var opp := ctx.opponent()
	var rt := ctx.runtime
	attempts.append({
		"t": ctx.battle.now, "side": ctx.owner.side,
		"uid": rt.source_uid if rt != null else 0, "order": rt.order if rt != null else -1,
		"mark": ctx.battle.trace.entries.size() if ctx.battle.trace != null else -1,
		"self_stacks": ctx.owner.stacks_of(buff_id) if buff_id != &"" else 0,
		"opp_stacks": opp.stacks_of(buff_id) if opp != null and buff_id != &"" else 0,
		"has_opp": opp != null,
		"reached": false, "actual": false, "paid": false, "before": [], "after": [],
	})


func can_pay(ctx: RuleContext) -> bool:
	var ok := super.can_pay(ctx)
	var open := _open(ctx)
	if open.is_empty():
		stray.append({"t": ctx.battle.now if ctx.battle != null else -1, "actual": ok})
	else:
		open["reached"] = true
		open["actual"] = ok
	return ok


func pay(ctx: RuleContext) -> void:
	var before := _both(ctx)
	super.pay(ctx)
	var open := _open(ctx)
	if not open.is_empty():
		open["paid"] = true
		open["before"] = before
		open["after"] = _both(ctx)


## 这次尝试（同一刻、同一侧、同一件、同一条规则的最后一条）
func _open(ctx: RuleContext) -> Dictionary:
	if attempts.is_empty() or ctx.battle == null:
		return {}
	var last: Dictionary = attempts[attempts.size() - 1]
	var rt := ctx.runtime
	if int(last["t"]) != ctx.battle.now or int(last["side"]) != ctx.owner.side:
		return {}
	if rt != null and (int(last["uid"]) != rt.source_uid or int(last["order"]) != rt.order):
		return {}
	return last


func _both(ctx: RuleContext) -> Array:
	if buff_id == &"":
		return [0, 0]
	var opp := ctx.opponent()
	return [ctx.owner.stacks_of(buff_id), opp.stacks_of(buff_id) if opp != null else 0]
