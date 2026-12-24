## TECH-TREE-02：这一局用哪种探索规则（只当另一种选法的效果）。记在 [member MetaState.tech_run_modes]，出征时交给 [TechModeModule]
class_name TechRunMode
extends TechEffect

const LOOK := &"look"
const LISTEN := &"listen"
const RATION := &"ration"
const MODES: Array[StringName] = [LOOK, LISTEN, RATION]

@export var mode: StringName = &""
## 各级的数，下标 0 = 第 1 级；级数比它多就用最后一个
@export var amounts: Array[int] = []
## 同时给的局外 buff（余粮照带一条加体力上限的）
@export var buffs: Array[StringName] = []


func amount_at(level: int) -> int:
	return amounts[clampi(level, 1, amounts.size()) - 1] if level > 0 and not amounts.is_empty() else 0


func derive(meta: MetaState, level: int) -> void:
	if meta == null:
		return
	meta.tech_run_modes.erase(String(mode))
	for id in buffs:
		meta.tech_buffs.erase(id)
	if level > 0:
		meta.tech_run_modes[String(mode)] = amount_at(level)
		meta.tech_buffs.append_array(buffs)


func describe_level(level: int, buff_defs: Dictionary = {}) -> String:
	var parts: Array[String] = []
	for id in buffs:
		var def: RunBuffDef = buff_defs.get(id, null)
		if def != null:
			parts.append(def.summary())
	parts.append(UiText.t("tech.mode_%s" % mode) % amount_at(level))
	return UiText.t("tech.mode_join").join(parts)


func applies_next_run() -> bool:
	return true
