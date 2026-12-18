## MOD-196：旧科技退还后「退了多少见识」提示的候选开关。缺键 = 给提示；布尔照用；别的值只停提示并说明原因。
## 只管提示；退还本身是旧档权益，这一项、科技研究、科技效果等开关都拦不住。
class_name Mod196Keys
extends RefCounted

const KEY := "assist.tech_refund_notice"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
