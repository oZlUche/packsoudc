## MOD-205：账单里「搜过的点」逐行明细的开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管明细；搜点计数（计分用）照样记，开关怎么拨都一样。
class_name Mod205Keys
extends RefCounted

const KEY := "assist.search_tally"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
