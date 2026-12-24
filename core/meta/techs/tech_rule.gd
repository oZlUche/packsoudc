## TECH-LAB-01：规则写在别处、由用它的地方问 [method TechService.level] 的科技（拆样制模 [PrepList] / [CraftSwap]、路标拓印 [WaymarkModule]、错峰装填 [Stagger]）。
## 自己不改局外数据，只管说明面板那一行
class_name TechRule
extends TechEffect

@export var rule: String = ""


func derive(_meta: MetaState, _level: int) -> void:
	pass


func describe() -> String:
	return describe_level(1)


func describe_level(level: int, _buff_defs: Dictionary = {}) -> String:
	return UiText.t("techrule.%s_%d" % [rule, maxi(1, level)])


func applies_next_run() -> bool:
	return rule in ["waymark", "stagger", "rehearsal", "quick_release", "spare_handles"]
