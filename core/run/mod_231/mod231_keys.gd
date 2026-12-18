## MOD-231：耐力对照的明细开关（逐件预估行、跳过明细）。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管明细；编译与出手照旧，开关怎么拨都一样。
class_name Mod231Keys
extends RefCounted

const KEY := "assist.stamina_report"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
