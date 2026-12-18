## MOD-340：章节事件布点明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只数开局地图上定进节点的事件；不重做生成算法，不算走到才揭晓的。
class_name Mod340Keys
extends RefCounted

const KEY := "assist.event_census"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
