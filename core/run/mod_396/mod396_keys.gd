## MOD-396：邻接说明明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只对照邻接说明写的受益者、条件、数量和实际定义；不改说明、不改结算。
class_name Mod396Keys
extends RefCounted

const KEY := "assist.adjacency_text"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
