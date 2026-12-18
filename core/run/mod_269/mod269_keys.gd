## MOD-269：重量明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把单件与整板的重量拆开给人看；负重等级与行走倍率照原版总重，不倒推。
class_name Mod269Keys
extends RefCounted

const KEY := "assist.weight_parts"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
