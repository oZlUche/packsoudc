## MOD-214：仓库救援入库的明细开关（这件放在第几页、仓库多了几页）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管明细；入库照做，开关怎么拨都一样。
class_name Mod214Keys
extends RefCounted

const KEY := "assist.rescue_detail"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
