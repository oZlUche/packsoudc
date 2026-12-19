## MOD-473：家族查询明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明原件与赐福异体按 blessed_of 归成的家族、与可生成索引的差别；不改登记、生成池与配方。
class_name Mod473Keys
extends RefCounted

const KEY := "assist.variant_family"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
