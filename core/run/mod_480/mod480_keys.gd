## MOD-480：事件区间条件明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明步数、段位、侵蚀深度三条区间条件各自的现值、合法范围与首条失败原因；不改条件、事件与行动点。
class_name Mod480Keys
extends RefCounted

const KEY := "assist.event_ranges"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
