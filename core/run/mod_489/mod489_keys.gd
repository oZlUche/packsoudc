## MOD-489：事件配方齐备明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明事件判配方齐备时按原件、重数列出的可用实例，以及正反两支的资格；不执行合成、不改配方。
class_name Mod489Keys
extends RefCounted

const KEY := "assist.event_recipe_stock"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
