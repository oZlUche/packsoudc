## GARDENER-02：恢复自己已损生命的 [member percent]%（果香烤肉、药食同源）
class_name HealMissing
extends CombatEffect

@export var percent: int = 25


func apply(ctx: RuleContext) -> void:
	var me := ctx.owner
	if me == null or me.dead:
		return
	var lost := maxi(0, me.resources.maximum(BattleStats.RES_HP) - me.resources.current(BattleStats.RES_HP))
	var got := me.heal(ctx.battle, ctx.dull(StatMath.mul(lost, StatMath.from_percent(percent))), BattleEvent.REASON_HEAL, ctx.owner.tags_of(ctx.source_uid()))
	if got > 0:
		ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, me.side, {"effect": "change_resource", "uid": ctx.source_uid(),
			"target_side": me.side, "key": String(BattleStats.RES_HP), "amount": got, "origin": origin_of(ctx)})


func describe() -> String:
	return UiText.t("fx.heal_missing") % percent


func estimated_value(_ctx: PowerContext) -> float:
	return 0.0
