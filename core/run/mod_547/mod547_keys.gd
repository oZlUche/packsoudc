## MOD-547：路线改型后实际保底份额明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明每条有保底类型的路线从初配到终图每次改型后的分母、保底数与达标情况，以及低于保底的原因；不改路网、类型与随机数。
class_name Mod547Keys
extends RefCounted

const KEY := "assist.route_share_floor"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
