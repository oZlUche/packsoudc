## MOD-375：形状落地明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只把形状四向占格、重心与落地朝向的独立计算摆出来；不改落点与装包坐标。
class_name Mod375Keys
extends RefCounted

const KEY := "assist.shape_rest"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
