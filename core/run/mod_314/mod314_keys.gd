## MOD-314：地图距离明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只读距离查询对照；不新增寻路、不改图接口。
class_name Mod314Keys
extends RefCounted

const KEY := "assist.map_distance"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
