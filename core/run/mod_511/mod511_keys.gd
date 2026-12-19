## MOD-511：路线风格混合明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明路线外节点找最近路线风格与混合后的抽签权重；不改类型分配、抽签与键序。
class_name Mod511Keys
extends RefCounted

const KEY := "assist.route_blend"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
