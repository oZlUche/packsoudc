## MOD-172：危险敌人替换的候选开关。缺键 = 原样（开）；布尔照用；别的值只停这一项并说明原因。
class_name Mod172Keys
extends RefCounted

const KEY := "danger.advanced_pool"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
