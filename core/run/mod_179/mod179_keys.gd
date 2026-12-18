## MOD-179：本图规则卡自动展示的候选开关。缺键 = 原样（开）；布尔照用；别的值只停这一项并说明原因。
## 只管自动弹不弹；章节规则本身、通关与成就资格不归它管。
class_name Mod179Keys
extends RefCounted

const KEY := "assist.rules_card"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
