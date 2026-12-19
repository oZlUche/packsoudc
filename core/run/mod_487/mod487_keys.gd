## MOD-487：事件锁定原因明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明选项的条件与后果被查询的先后、首条原因与资格；不改条件、后果与事件屏。
class_name Mod487Keys
extends RefCounted

const KEY := "assist.event_lock_order"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
