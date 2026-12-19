## MOD-497：同对节点多条路明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明同一对节点之间哪条路实际被走、意图种类与费用；不改地图、寻路与移动结算。
class_name Mod497Keys
extends RefCounted

const KEY := "assist.parallel_road"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
