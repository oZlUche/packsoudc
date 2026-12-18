## MOD-346：猎手档位对照明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把实选档、候选档样本与参考档分开列；不把校准结论写回实局。
class_name Mod346Keys
extends RefCounted

const KEY := "assist.hunter_tier_fit"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
