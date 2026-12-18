## MOD-198：「新的游戏」覆盖一个有档的位的候选开关。缺键 = 原样（能覆盖）；布尔照用；别的值只停这一项并说明原因。
## 只管覆盖；空位新开、删除档位不归它管。
class_name Mod198Keys
extends RefCounted

const KEY := "assist.slot_replace"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
