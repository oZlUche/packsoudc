## MOD-371：内部记录顺序明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把内部记录里的可见事件子序列与回放日志对照；不改记录。
class_name Mod371Keys
extends RefCounted

const KEY := "assist.trace_order"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
