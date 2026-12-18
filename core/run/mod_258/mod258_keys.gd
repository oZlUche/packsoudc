## MOD-258：额外行动明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把每次出手分成额外 / 自主 / 其他并对账；不重放、不改排期与支付。
class_name Mod258Keys
extends RefCounted

const KEY := "assist.extra_actions"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
