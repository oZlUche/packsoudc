extends RefCounted

const Gate = preload("res://core/run/skills/remedy_gate.gd")

const SUPPORTED_PERCENTS: Array[int] = [25, 60]
const REMEDY_TAG: StringName = &"remedy"


static func _is_remedy_item(item: CompiledItem) -> bool:
	if item == null:
		return false
	if item.source_uid <= 0:
		return false
	if item.tags == null:
		return false
	return item.tags.has(REMEDY_TAG)


static func _is_eligible_rule(rule: AbilityRule) -> bool:
	if rule == null:
		return false
	if not Gate.eligible(rule):
		return false
	var trig: OnResourceBelow = rule.trigger as OnResourceBelow
	return trig != null


static func available(spec: CombatantSpec) -> bool:
	if spec == null or spec.items == null:
		return false
	for item: CompiledItem in spec.items:
		if not _is_remedy_item(item):
			continue
		if item.rules == null:
			continue
		for rule: AbilityRule in item.rules:
			if _is_eligible_rule(rule):
				return true
	return false


static func apply_to(spec: CombatantSpec, percent: int) -> int:
	if spec == null or spec.items == null:
		return 0
	if not SUPPORTED_PERCENTS.has(percent):
		return 0
	var changed_total: int = 0
	for item: CompiledItem in spec.items:
		if not _is_remedy_item(item):
			continue
		if item.rules == null:
			continue
		var new_rules: Array[AbilityRule] = []
		var item_changed: int = 0
		for rule: AbilityRule in item.rules:
			if not _is_eligible_rule(rule):
				new_rules.append(rule)
				continue
			var trig: OnResourceBelow = rule.trigger as OnResourceBelow
			if trig.percent == percent:
				new_rules.append(rule)
				continue
			var new_trig: OnResourceBelow = trig.duplicate(false) as OnResourceBelow
			var new_rule: AbilityRule = rule.duplicate(false) as AbilityRule
			if new_trig == null or new_rule == null:
				new_rules.append(rule)
				continue
			new_trig.percent = percent
			new_rule.trigger = new_trig
			new_rules.append(new_rule)
			item_changed += 1
		if item_changed > 0:
			item.rules = new_rules
			changed_total += item_changed
	return changed_total
