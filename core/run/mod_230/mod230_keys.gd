## MOD-230：邻接去向的明细开关（谁给谁、给了几条）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管明细；邻接照常生效，开关怎么拨都一样。
class_name Mod230Keys
extends RefCounted

const KEY := "assist.neighbor_detail"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
