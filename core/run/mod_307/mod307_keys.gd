## MOD-307：猎手战败明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只列预告档与逐项后果；不重抽档、不重做抵达恢复。
class_name Mod307Keys
extends RefCounted

const KEY := "assist.hunter_loss"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
