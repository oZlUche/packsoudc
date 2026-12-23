## TAMER-02 驯兽师质变【头狼】：头狼每次自主出手，其余宠物的冷却各推进自身间隔的 10%。
## 只推进已排进队列的冷却型规则；被推进的那一下照常出手，不再引出另一次推进（只有头狼的自主出手会推进）
extends RefCounted

const EFFECT := &"tamer_lead"
const PCT := 10


static func advance(ctx: BattleContext, owner: CombatantRuntime) -> void:
	var pets: Array = owner.tamer_lead.get("pets", [])
	for candidate: RuleRuntime in owner.rules:
		if candidate.buff != null or not pets.has(candidate.source_uid) or owner.stopped_uids.has(candidate.source_uid):
			continue
		if candidate.rule == null or not candidate.rule.is_valid() or not candidate.rule.cadence is CooldownCadence:
			continue
		var previous := int(candidate.state.get(CooldownCadence.READY_AT, -1))
		if previous < 0:
			continue
		var rc := RuleContext.create(ctx, owner, candidate)
		@warning_ignore("integer_division")
		var delta := (candidate.rule.cadence as CooldownCadence)._duration(rc) * PCT / 100
		if delta <= 0:
			continue
		var ready := ctx.schedule.advance_time(candidate, delta, ctx.now)
		if ready < 0 or ready == previous:
			continue
		candidate.state[CooldownCadence.READY_AT] = ready
		ctx.log.append(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, ctx.now, owner.side, {
			"effect": EFFECT, "uid": candidate.source_uid, "previous_ready": previous, "ready_at": ready,
		}))
