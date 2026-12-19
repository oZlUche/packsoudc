## MOD-422：出手监听明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每条出手事件上谁在听、谁被哪一条条件挡下、谁真的响应；不接管派发。
class_name Mod422Keys
extends RefCounted

const KEY := "assist.fired_filter"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
