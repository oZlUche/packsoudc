## 火焰附魔（093，日神 1 / 3 级）：这件武器每出手一次，另造一次火焰伤害 = max([member fixed]，武器伤害 × [member percent]%)。
## 配 on_item_fired（只听自己）用。
##
## 105：祈祷攒的加成不再塞进这里（原来的 `bonus_percent`）—— 它是标准轴 `fire_damage`，
## 由 [DamageResolver] 按攻方读，所以灼烧之类别的火焰来源也一起吃到。
class_name FireEnchant
extends CombatEffect

@export var fixed: float = 3.0
@export var percent: int = 30
@export var target: Target = Target.OPPONENT
## 106 第八节：附魔是武器出手带的，所以默认是直接伤害（吃格挡）。−1 按来源定，0 / 1 强制
@export var direct_override: int = -1


func apply(ctx: RuleContext) -> void:
	var from_stat := ctx.item_stat(BattleStats.DAMAGE, 0)
	var by_percent := StatMath.mul(from_stat, StatMath.from_percent(percent)) if from_stat > 0 else 0
	var raw := maxi(StatMath.from_float(fixed), by_percent)
	if raw <= 0:
		return
	for victim in resolve_targets(ctx, target):
		DamageResolver.deal(ctx.battle, victim, raw, DamageTypes.FIRE, ctx.owner.side, ctx.source_uid(), route_of(ctx, direct_override), origin_of(ctx))


func estimated_damage(_stats: StatSet) -> float:
	return fixed


func describe() -> String:
	return UiText.t("fx.fire_enchant") % [percent, fixed]


## 151：估值 —— max(固定, 一下武器伤害的百分之几)
func estimated_value(ctx: PowerContext) -> float:
	return maxf(fixed, ctx.hit_size() * percent / 100.0) * side_sign(target)
