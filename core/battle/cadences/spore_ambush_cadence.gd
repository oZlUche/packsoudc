## GARDENER-04【菌灵】伏击：同一只菌袋的孢子已经蓄好、还没到点自己射出去的那一小段时间里才放行（配 [OnBeforeDamage] 用）
class_name SporeAmbushCadence
extends Cadence


## 同一只菌袋按节奏发射的那条规则
static func shooter(ctx: RuleContext) -> RuleRuntime:
	for rt: RuleRuntime in ctx.owner.rules:
		if rt.buff == null and rt.source_uid == ctx.source_uid() and rt.rule != null and rt.rule.cadence is SporeCadence:
			return rt
	return null


func can_fire(ctx: RuleContext, now: int) -> bool:
	var rt := shooter(ctx)
	if rt == null:
		return false
	var due := int(rt.state.get(CooldownCadence.READY_AT, -1))
	return now <= due and now >= due - StatMath.from_float((rt.rule.cadence as SporeCadence).wait)


func commit(_ctx: RuleContext, _now: int) -> void:
	pass
