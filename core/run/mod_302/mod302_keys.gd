## MOD-302：战利品装箱明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只在隔离副本上还原装箱与追加；不接管并箱或拾取，不占正式编号。
class_name Mod302Keys
extends RefCounted

const KEY := "assist.loot_capacity"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
