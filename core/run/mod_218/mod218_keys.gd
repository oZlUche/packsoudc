## MOD-218：整包搬动的明细开关（包里每件落在哪）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管明细；搬动照做，开关怎么拨都一样。
class_name Mod218Keys
extends RefCounted

const KEY := "assist.bag_move_detail"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
