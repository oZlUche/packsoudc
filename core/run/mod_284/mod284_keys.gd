## MOD-284：岔路口合并明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 关了只给开关结果；绘制层照旧直接调 MapJunctions.find。
class_name Mod284Keys
extends RefCounted

const KEY := "assist.junction_draw"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
