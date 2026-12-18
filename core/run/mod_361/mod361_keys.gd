## MOD-361：配装生成取舍明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把流派木桩生成时每件的落位与舍弃摆出来；不改生成结果。
class_name Mod361Keys
extends RefCounted

const KEY := "assist.archetype_layout"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
