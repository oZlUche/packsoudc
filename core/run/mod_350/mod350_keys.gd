## MOD-350：配装配对明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只逐种子记配对结果与连带变化；不归因单件，只用原有通用物品。
class_name Mod350Keys
extends RefCounted

const KEY := "assist.loadout_pair"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
