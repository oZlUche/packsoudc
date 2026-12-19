## MOD-437：事件订阅者明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每条事件派发时的起始名单、出生序号与实际响应；不改索引重建、派发顺序与出生过滤。
class_name Mod437Keys
extends RefCounted

const KEY := "assist.event_subscribers"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
