## TAMER-02（雏燕）：这件道具的下一次出手提前 [member seconds] 秒 —— 只推进已经排进队列的冷却型规则，最早是此刻。
## 推进不算出手，不会引出别的跟随
class_name HastenItem
extends CombatEffect

@export var seconds: float = 0.15


func apply(ctx: RuleContext) -> void:
	var uid := ctx.source_uid()
	var delta := StatMath.from_float(seconds)
	if ctx.owner == null or uid == 0 or delta <= 0 or ctx.owner.stopped_uids.has(uid):
		return
	for candidate: RuleRuntime in ctx.owner.rules:
		if candidate.buff != null or candidate.source_uid != uid or candidate.rule == null or not candidate.rule.cadence is CooldownCadence:
			continue
		var ready := ctx.battle.schedule.advance_time(candidate, delta, ctx.battle.now)
		if ready >= 0:
			candidate.state[CooldownCadence.READY_AT] = ready


func describe() -> String:
	return UiText.t("fx.hasten_item") % TextTemplate.num(seconds)


## 151：估值 —— 只挪时刻，不单独估
func estimated_value(_ctx: PowerContext) -> float:
	return 0.0
