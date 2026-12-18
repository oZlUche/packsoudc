## MOD-194：难度补记后「新开了哪几档」提示的候选开关。缺键 = 原样（提示清单照给）；布尔照用；别的值只停提示并说明原因。
## 只管提示；补记本身按原规则照做，成就开关、提示开关都拦不住。
class_name Mod194Keys
extends RefCounted

const KEY := "assist.difficulty_notice"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
