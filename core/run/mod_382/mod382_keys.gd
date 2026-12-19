## MOD-382：锻造材料格分配明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每格会分到哪几件、为什么；不消耗材料、不锻造、不改造价。
class_name Mod382Keys
extends RefCounted

const KEY := "assist.smith_slot_match"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
