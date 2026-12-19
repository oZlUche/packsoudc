## MOD-479：定点舍入明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明定点乘除、末端取整每一步的商、余数与舍入方向，以及逐步与末端取整的差；不改乘区与伤害公式。
class_name Mod479Keys
extends RefCounted

const KEY := "assist.fixed_rounding"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
