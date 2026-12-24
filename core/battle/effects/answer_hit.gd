## RIDGE-BOSS-03（会答话的号）：这件武器打中后，过 [member seconds] 秒再打一下，伤害是刚才那一下的 [member percent]%。
## 挂在「这件出手」的规则上，读的是那一下实际打掉多少（被护甲挡掉的也算）
class_name AnswerHit
extends CombatEffect

@export var seconds: float = 3.0
@export var percent: int = 40


func apply(ctx: RuleContext) -> void:
	if ctx.event == null or ctx.event.name != BattleEvent.ITEM_FIRED:
		return
	var hit := 0
	var type := &""
	for i in range(ctx.battle.log.size() - 1, -1, -1):
		var e := ctx.battle.log[i]
		if e.seq <= ctx.event.seq:
			break
		if e.name == BattleEvent.DAMAGE and e.side != ctx.owner.side and e.get_int(&"source_side", -1) == ctx.owner.side \
				and e.get_int(&"uid") == ctx.source_uid() and DamagePacket.event_is_attack(e):
			hit += e.get_int(&"amount") + e.get_int(&"absorbed")
			type = e.get_name(&"type")
	if hit <= 0:
		ctx.state().erase(CooldownCadence.READY_AT)     # 没打中不算用掉
		return
	WeaponHabits.answer(ctx, StatMath.from_float(seconds), StatMath.mul(hit, StatMath.from_percent(percent)), type)


func describe() -> String:
	return UiText.t("fx.answer_hit") % [TextTemplate.num(seconds), percent]


## 151：估值 —— 按自己伤害的百分之几
func estimated_value(ctx: PowerContext) -> float:
	if ctx.stats == null:
		return 0.0
	return StatMath.to_float(ctx.stats.total_of(BattleStats.DAMAGE, 0)) * percent / 100.0
