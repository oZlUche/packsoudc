## MOD-236：长战加时阶段提示开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管提示；结算、时序和胜负照旧，开关怎么拨都一样。
class_name Mod236Keys
extends RefCounted

const KEY := "assist.overtime_phases"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
