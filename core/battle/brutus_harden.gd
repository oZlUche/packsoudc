extends RefCounted

## 03P3【硬撑】：敌方可损血伤害首次把布鲁图斯从 >=40% 最大生命打到严格低于 40% 的正生命时，
## 回复越线时已损失生命的 25%。每战仅限一次。
static func on_damage(
		ctx: BattleContext,
		victim: CombatantRuntime,
		packet: DamagePacket,
		hp_before: int,
		to_hp: int,
		burn_triggered: bool
) -> void:
	if victim == null or packet == null:
		return
	if not victim.brutus_harden or victim.brutus_harden_spent:
		return
	if burn_triggered:
		return
	if to_hp <= 0:
		return
	if packet.source_side < 0 or packet.source_side == victim.side:
		return

	var hp_after := victim.resources.current(BattleStats.RES_HP)
	if hp_after <= 0 or hp_after >= hp_before:
		return

	var max_hp := victim.resources.maximum(BattleStats.RES_HP)
	if max_hp <= 0:
		return

	# 40% = 2/5。使用精确整数比较，避免 StatMath.mul 的取整改变小数阈值两侧的严格判定。
	var twice_max_hp := max_hp * 2
	if hp_before * 5 < twice_max_hp or hp_after * 5 >= twice_max_hp:
		return

	victim.brutus_harden_spent = true
	var missing := max_hp - hp_after
	var heal_amount := StatMath.mul(missing, StatMath.from_percent(25))
	if heal_amount > 0:
		victim.heal(ctx, heal_amount)
