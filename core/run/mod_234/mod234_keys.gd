## MOD-234：战报证据定位开关（每条事实跳到哪一行）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管定位；战报事实照旧，开关怎么拨都一样。
class_name Mod234Keys
extends RefCounted

const KEY := "assist.fact_links"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
