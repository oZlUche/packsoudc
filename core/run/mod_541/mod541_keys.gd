## MOD-541：路线独占点分配明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明各路线独占点的候选、保底份额、余数分配、分配袋与实落类型，以及之后各步的保留；不改比例、类型与随机数。
class_name Mod541Keys
extends RefCounted

const KEY := "assist.route_share"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
