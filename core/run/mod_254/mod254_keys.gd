## MOD-254：改型明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只管把每包伤害的原类型、攻方改型、类型加成与最后通知类型列出来；不重派受伤前事件，出手次序照旧。
class_name Mod254Keys
extends RefCounted

const KEY := "assist.type_steps"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
