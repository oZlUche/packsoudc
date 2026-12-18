## MOD-345：同档对战配对明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只回查每场木桩序号、敌人、种子与结果；仅离线小样本，不调数值。
class_name Mod345Keys
extends RefCounted

const KEY := "assist.matched_battles"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
