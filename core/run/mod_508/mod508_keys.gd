## MOD-508：多源扩散明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明 MapGraph.spread 的距离、队列、范围与截止，以及调用处传入的初值；不改扩散与寻路。
class_name Mod508Keys
extends RefCounted

const KEY := "assist.spread_frontier"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
