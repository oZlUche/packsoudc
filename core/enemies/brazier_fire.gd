## 抱炉人的火盆（ELITE-02）：规则写在 data/authoring/run_buffs/brazier_fire.json，这里只把几条规则合成一句给人看的说明，数都从规则里读
class_name BrazierFire
extends RefCounted

const TRAIT := &"brazier_fire"


static func _buff_of(rule: AbilityRule) -> BuffDef:
	return (rule.effects[0] as ApplyStatus).buff


static func _num(x: float) -> String:
	return String.num(x, 1).trim_suffix(".0")


## 不是火盆 = 空
static func note(def: RunBuffDef) -> String:
	if def == null or def.id != TRAIT:
		return ""
	var stoke: AbilityRule = def.rules[0]
	var douse: AbilityRule = def.rules[2]
	var most := 0
	for cost in stoke.costs:
		if cost is StatusCondition and (cost as StatusCondition).buff_id == _buff_of(stoke).id:
			most = (cost as StatusCondition).stacks
	return UiText.t("brazier.intel") % [_num((stoke.cadence as CooldownCadence).seconds), _num(_buff_of(stoke).mods[0].amount), most,
		(douse.trigger as OnStacksAtLeast).stacks, _num(_buff_of(douse).duration_sec)]
