## MOD-533：路线校准逐轮明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明路线校准每轮的候选、试换分值、胜出节点与停止原因，以及校准后整图是否放行；不改权重、类型与随机数。
class_name Mod533Keys
extends RefCounted

const KEY := "assist.route_calibration"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
