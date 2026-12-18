## MOD-173：教学提示订阅的候选开关。缺键 = 原样（开）；布尔照用；别的值只停这一项并说明原因。
## 只管提示；合成、入库、coach_done 不归它管。
class_name Mod173Keys
extends RefCounted

const KEY := "assist.coach_hints"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
