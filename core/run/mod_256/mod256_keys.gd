## MOD-256：胜负依据明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只读原版留下的战报，列出实际决胜的那一级；不调用模拟器，不改结果和胜场。
class_name Mod256Keys
extends RefCounted

const KEY := "assist.result_basis"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
