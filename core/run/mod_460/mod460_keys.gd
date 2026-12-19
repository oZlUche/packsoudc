## MOD-460：批量搬运观察明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明搬运期间两端发信的时点、次数与每次可见的物品归属；不改容器与搬运。
class_name Mod460Keys
extends RefCounted

const KEY := "assist.batch_observer"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
