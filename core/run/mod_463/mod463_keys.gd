## MOD-463：置入序号明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明原地置新、实际放入与读回后的置入序号与发信；不改容器、不重编存档。
class_name Mod463Keys
extends RefCounted

const KEY := "assist.placement_clock"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
