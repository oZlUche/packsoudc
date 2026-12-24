extends RefCounted

static func eligible(rule: AbilityRule) -> bool:
	if rule == null:
		return false
	var trigger: Object = rule.trigger
	if not (trigger is OnResourceBelow):
		return false
	var orb: OnResourceBelow = trigger as OnResourceBelow
	if orb.resource_key != &"hp":
		return false
	if not orb.on_self:
		return false
	if orb.full:
		return false
	if orb.direction != OnResourceBelow.Direction.BELOW:
		return false
	if orb.percent < 1 or orb.percent > 100:
		return false
	if rule.free_when_loaded:
		return false
	var costs: Array[Cost] = rule.costs
	if costs == null or costs.size() != 1:
		return false
	var cost: Object = costs[0]
	if not (cost is UsesCost):
		return false
	var uses_cost: UsesCost = cost as UsesCost
	if uses_cost.max_uses <= 0:
		return false
	var effects: Array[CombatEffect] = rule.effects
	if effects == null or effects.size() != 1:
		return false
	var effect: Object = effects[0]
	if not (effect is ChangeResource):
		return false
	var change: ChangeResource = effect as ChangeResource
	if change.target != CombatEffect.Target.SELF:
		return false
	if change.resource_key != &"hp":
		return false
	if not (change.amount > 0 and is_finite(change.amount)):
		return false
	if change.amount_stat != StringName():
		return false
	if change.per_stack:
		return false
	if change.percent_of_damage != 0.0:
		return false
	return true
