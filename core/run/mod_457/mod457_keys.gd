## MOD-457：只受指定伤害类型的拦截明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明伤害改型前后的类型、限制生效点与护甲生命变化；不改伤害管线与运行单位。
class_name Mod457Keys
extends RefCounted

const KEY := "assist.type_gate"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
