## MOD-262：包架明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只看包架的种类顺序、首件与读档差异；不改借包、返营回收与卖价。
class_name Mod262Keys
extends RefCounted

const KEY := "assist.rack_identity"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
