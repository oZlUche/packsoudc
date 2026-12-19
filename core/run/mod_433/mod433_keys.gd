## MOD-433：达标监听扣账明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明达标监听每次检查时的现有层、消耗方、实付与剩余；不改订阅、门槛与扣层算法。
class_name Mod433Keys
extends RefCounted

const KEY := "assist.threshold_cost"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
