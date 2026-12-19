## MOD-446：开战次序明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明开战前后各阶段的资源值与首次改变发生在哪一段；不改开战派发与时间轮。
class_name Mod446Keys
extends RefCounted

const KEY := "assist.opening_order"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
