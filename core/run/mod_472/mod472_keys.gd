## MOD-472：配方选取明细开关。缺键 = 开着；布尔照用；别的值只停这一项并说明原因。
## 只说明两件输入命中了哪些配方、按目录次序选了哪条；不改配方、导入与合成。
class_name Mod472Keys
extends RefCounted

const KEY := "assist.recipe_choice"


static func resolve(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or not (raw as Dictionary).has(KEY):
		return {"on": true, "why": "default"}
	var v: Variant = (raw as Dictionary)[KEY]
	if v is bool:
		return {"on": v, "why": "set"}
	return {"on": false, "why": "bad_value"}
